#!/usr/bin/env python3
"""Janela GTK 4 / libadwaita para as conexões do NetworkManager.

Lista os perfis salvos, mostra o estado dos dispositivos e edita nome,
autoconexão, Wi-Fi, IPv4 e IPv6. Senhas já gravadas não são exibidas: o
campo em branco mantém a senha atual.
"""

__version__ = "0.1.0"

import subprocess
import sys
import threading

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, GLib, Gtk  # noqa: E402

APP_ID = "br.gabriel.VibeshellNetwork"
START_CONNECTIONS = "--connections" in sys.argv

TYPE_LABEL = {
    "802-11-wireless": "Wi-Fi",
    "802-3-ethernet": "Cabo",
    "wireguard": "WireGuard",
    "vpn": "VPN",
}
TYPE_ICON = {
    "802-11-wireless": "network-wireless-symbolic",
    "802-3-ethernet": "network-wired-symbolic",
    "wireguard": "channel-secure-symbolic",
    "vpn": "channel-secure-symbolic",
}
IPV4_METHODS = [("auto", "Automático"), ("manual", "Manual"), ("disabled", "Desligado"), ("shared", "Compartilhado"), ("link-local", "Link local")]
IPV6_METHODS = [("auto", "Automático"), ("dhcp", "DHCP"), ("manual", "Manual"), ("ignore", "Ignorar"), ("disabled", "Desligado"), ("link-local", "Link local")]
WIFI_BANDS = [("", "Automática"), ("a", "5 GHz"), ("bg", "2,4 GHz")]
STATE_LABEL = {
    "connected": "conectado",
    "disconnected": "desconectado",
    "unavailable": "indisponível",
    "connecting": "conectando",
    "deactivating": "desconectando",
    "unmanaged": "sem gerência",
    "failed": "falhou",
    "need-auth": "pedindo senha",
    "prepare": "preparando",
    "config": "configurando",
    "ip-config": "obtendo endereço",
    "ip-check": "checando endereço",
    "secondaries": "aguardando",
    "activated": "ativado",
}
TYPE_DEVICE = {
    "wifi": "Wi-Fi",
    "ethernet": "Cabo",
    "wireguard": "WireGuard",
}
SECURITY_LABEL = {
    "": "Aberta",
    "none": "Aberta",
    "owe": "Oportunista",
    "wpa-psk": "Senha",
    "sae": "Senha",
    "wpa-eap": "Empresa",
    "wpa-eap-suite-b-192": "Empresa",
}


class NmError(Exception):
    pass


def nmcli(*args, timeout=20):
    result = subprocess.run(["nmcli", *args], capture_output=True, text=True, timeout=timeout)
    if result.returncode != 0:
        message = (result.stderr or result.stdout).strip().splitlines()
        raise NmError(message[-1] if message else f"nmcli saiu com código {result.returncode}")
    return result.stdout


def split_terse(line):
    parts, current, escaped = [], [], False
    for char in line:
        if escaped:
            current.append(char)
            escaped = False
        elif char == "\\":
            escaped = True
        elif char == ":":
            parts.append("".join(current))
            current = []
        else:
            current.append(char)
    parts.append("".join(current))
    return parts


def terse_rows(output):
    return [split_terse(line) for line in output.splitlines() if line.strip()]


BOOL_KEYS = {
    "connection.autoconnect",
    "802-11-wireless.hidden",
    "ipv4.ignore-auto-dns",
    "ipv6.ignore-auto-dns",
}


def fields(uuid):
    raw = nmcli("-m", "multiline", "connection", "show", uuid)
    data = {}
    for line in raw.splitlines():
        if ":" not in line:
            continue
        key, value = line.split(":", 1)
        key, value = key.strip(), value.strip()
        if value == "--":
            value = ""
        elif key in BOOL_KEYS:
            value = "yes" if value.lower() in ("yes", "sim", "true", "1") else "no"
        data[key] = value
    return data


def snapshot():
    connections = []
    for row in terse_rows(nmcli("-t", "-f", "UUID,NAME,TYPE,DEVICE", "connection", "show")):
        if len(row) < 4 or row[2] == "loopback":
            continue
        connections.append({
            "uuid": row[0],
            "name": row[1],
            "type": row[2],
            "device": row[3],
            "active": row[3] not in ("", "--"),
        })
    devices = []
    for row in terse_rows(nmcli("-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status")):
        if len(row) < 4 or row[1] in ("loopback", "wifi-p2p"):
            continue
        devices.append({"name": row[0], "type": row[1], "state": row[2], "connection": row[3]})
    return {
        "networking": nmcli("-t", "networking").strip() == "enabled",
        "wifi": nmcli("-t", "radio", "wifi").strip() == "enabled",
        "connections": connections,
        "devices": devices,
    }


def modify(uuid, changes):
    if not changes:
        return
    args = ["connection", "modify", uuid]
    for key, value in changes.items():
        args.extend([key, value])
    nmcli(*args)


def combo_row(title, options):
    row = Adw.ComboRow(title=title, model=Gtk.StringList.new([label for _, label in options]))
    row.options = options
    return row


def combo_value(row):
    index = row.get_selected()
    if index < 0 or index >= len(row.options):
        return row.options[0][0]
    return row.options[index][0]


def set_combo(row, value):
    for index, (key, _) in enumerate(row.options):
        if key == value:
            row.set_selected(index)
            return
    row.set_selected(0)


def entry_row(title):
    return Adw.EntryRow(title=title)


class Window(Adw.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="Rede", default_width=920, default_height=680)
        self.busy = False
        self.lock = threading.Lock()
        self.current = None
        self.loaded = None
        self.state = None
        self._syncing = False
        self._priority_timer = 0

        self.toasts = Adw.ToastOverlay()
        self.stack = Adw.ViewStack()
        self.stack.add_titled_with_icon(self._page_status(), "status", "Estado", "network-transmit-receive-symbolic")
        self.stack.add_titled_with_icon(self._page_connections(), "connections", "Conexões", "preferences-system-network-symbolic")
        self.stack.connect("notify::visible-child-name", self._page_changed)
        self.toasts.set_child(self.stack)

        header = Adw.HeaderBar()
        header.set_title_widget(Adw.ViewSwitcher(stack=self.stack, policy=Adw.ViewSwitcherPolicy.WIDE))
        self.reload_btn = Gtk.Button(icon_name="view-refresh-symbolic", tooltip_text="Ler de novo")
        self.reload_btn.connect("clicked", lambda *_: self.load())
        header.pack_start(self.reload_btn)
        self.new_btn = Gtk.MenuButton(icon_name="list-add-symbolic", tooltip_text="Nova conexão")
        self.new_btn.set_popover(self._new_popover())
        header.pack_start(self.new_btn)

        bar = Adw.ToolbarView()
        bar.add_top_bar(header)
        bar.set_content(self.toasts)
        self.set_content(bar)
        if START_CONNECTIONS:
            self.stack.set_visible_child_name("connections")
        self.load()

    def _new_popover(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4, margin_top=8, margin_bottom=8, margin_start=8, margin_end=8)
        for label, kind in (("Wi-Fi", "wifi"), ("Cabo", "ethernet")):
            button = Gtk.Button(label=label)
            button.connect("clicked", lambda _b, chosen=kind: self._new_connection(chosen))
            box.append(button)
        popover = Gtk.Popover()
        popover.set_child(box)
        return popover

    def _page_status(self):
        page = Adw.PreferencesPage()
        radios = Adw.PreferencesGroup(title="Rádios", description="Desligar a rede corta Wi-Fi, cabo e VPN.")
        self.networking_row = Adw.SwitchRow(title="Rede ligada")
        self.networking_row.connect("notify::active", self._networking_toggled)
        radios.add(self.networking_row)
        self.wifi_row = Adw.SwitchRow(title="Wi-Fi ligado")
        self.wifi_row.connect("notify::active", self._wifi_toggled)
        radios.add(self.wifi_row)
        page.add(radios)

        self.device_group = Adw.PreferencesGroup(title="Dispositivos")
        page.add(self.device_group)
        self.device_rows = []

        self.active_group = Adw.PreferencesGroup(title="Conexões ativas")
        page.add(self.active_group)
        self.active_rows = []
        return page

    def _page_connections(self):
        split = Adw.NavigationSplitView()
        split.set_min_sidebar_width(260)
        split.set_max_sidebar_width(340)

        self.conn_list = Gtk.ListBox(selection_mode=Gtk.SelectionMode.SINGLE)
        self.conn_list.add_css_class("navigation-sidebar")
        self.conn_list.connect("row-selected", self._connection_selected)
        scroll = Gtk.ScrolledWindow(vexpand=True, hscrollbar_policy=Gtk.PolicyType.NEVER)
        scroll.set_child(self.conn_list)
        split.set_sidebar(Adw.NavigationPage(title="Conexões", child=scroll))

        self.editor = Adw.PreferencesPage()
        self.empty_group = Adw.PreferencesGroup(title="Nenhuma conexão selecionada",
                                                description="Escolha um perfil na lista para editar.")
        self.editor.add(self.empty_group)

        self.general = Adw.PreferencesGroup(title="Perfil", description="Nome e interface são salvos juntos.")
        self.general.set_header_suffix(self._save_button(lambda *_: self._save_profile()))
        self.name_row = entry_row("Nome")
        self.general.add(self.name_row)
        self.iface_row = entry_row("Interface")
        self.general.add(self.iface_row)
        self.auto_row = Adw.SwitchRow(title="Conectar automaticamente")
        self.auto_row.connect("notify::active", lambda *_: self._apply_now({
            "connection.autoconnect": "yes" if self.auto_row.get_active() else "no",
        }))
        self.general.add(self.auto_row)
        self.priority_row = Adw.SpinRow.new_with_range(-999, 999, 1)
        self.priority_row.set_title("Prioridade")
        self.priority_row.connect("notify::value", self._priority_changed)
        self.general.add(self.priority_row)
        self.editor.add(self.general)

        self.wifi_group = Adw.PreferencesGroup(title="Wi-Fi", description="Nome da rede, senha e usuário são salvos juntos.")
        self.wifi_group.set_header_suffix(self._save_button(lambda *_: self._save_wifi()))
        self.ssid_row = entry_row("Nome da rede")
        self.wifi_group.add(self.ssid_row)
        self.hidden_row = Adw.SwitchRow(title="Rede oculta")
        self.hidden_row.connect("notify::active", lambda *_: self._apply_now({
            "802-11-wireless.hidden": "yes" if self.hidden_row.get_active() else "no",
        }, reactivate=True))
        self.wifi_group.add(self.hidden_row)
        self.band_row = combo_row("Banda", WIFI_BANDS)
        self.band_row.connect("notify::selected", lambda *_: self._apply_now({
            "802-11-wireless.band": combo_value(self.band_row),
        }, reactivate=True))
        self.wifi_group.add(self.band_row)
        self.security_row = Adw.ActionRow(title="Segurança")
        self.wifi_group.add(self.security_row)
        self.psk_row = Adw.PasswordEntryRow(title="Nova senha")
        self.wifi_group.add(self.psk_row)
        self.identity_row = entry_row("Usuário")
        self.wifi_group.add(self.identity_row)
        self.eap_row = Adw.PasswordEntryRow(title="Nova senha da empresa")
        self.wifi_group.add(self.eap_row)
        self.editor.add(self.wifi_group)

        self.wired_group = Adw.PreferencesGroup(title="Cabo")
        self.wired_group.set_header_suffix(self._save_button(lambda *_: self._save_wired()))
        self.mtu_row = entry_row("MTU")
        self.wired_group.add(self.mtu_row)
        self.editor.add(self.wired_group)

        self.vpn_group = Adw.PreferencesGroup(title="Túnel", description="A chave privada continua só no NetworkManager.")
        self.peer_row = Adw.ActionRow(title="Pares")
        self.peer_row.set_subtitle_lines(3)
        self.vpn_group.add(self.peer_row)
        self.listen_row = Adw.ActionRow(title="Porta local")
        self.vpn_group.add(self.listen_row)
        self.editor.add(self.vpn_group)

        self.ipv4 = Adw.PreferencesGroup(title="IPv4", description="Endereço, gateway e DNS são salvos juntos.")
        self.ipv4.set_header_suffix(self._save_button(lambda *_: self._save_ip("ipv4")))
        self.ipv4_method = combo_row("Método", IPV4_METHODS)
        self.ipv4_method.connect("notify::selected", lambda *_: self._method_changed("ipv4"))
        self.ipv4.add(self.ipv4_method)
        self.ipv4_addr = entry_row("Endereço")
        self.ipv4.add(self.ipv4_addr)
        self.ipv4_gw = entry_row("Gateway")
        self.ipv4.add(self.ipv4_gw)
        self.ipv4_dns = entry_row("DNS")
        self.ipv4.add(self.ipv4_dns)
        self.ipv4_search = entry_row("Busca DNS")
        self.ipv4.add(self.ipv4_search)
        self.ipv4_ignore = Adw.SwitchRow(title="Ignorar DNS automático")
        self.ipv4_ignore.connect("notify::active", lambda *_: self._apply_now({
            "ipv4.ignore-auto-dns": "yes" if self.ipv4_ignore.get_active() else "no",
        }, reactivate=True))
        self.ipv4.add(self.ipv4_ignore)
        self.editor.add(self.ipv4)

        self.ipv6 = Adw.PreferencesGroup(title="IPv6", description="Endereço, gateway e DNS são salvos juntos.")
        self.ipv6.set_header_suffix(self._save_button(lambda *_: self._save_ip("ipv6")))
        self.ipv6_method = combo_row("Método", IPV6_METHODS)
        self.ipv6_method.connect("notify::selected", lambda *_: self._method_changed("ipv6"))
        self.ipv6.add(self.ipv6_method)
        self.ipv6_addr = entry_row("Endereço")
        self.ipv6.add(self.ipv6_addr)
        self.ipv6_gw = entry_row("Gateway")
        self.ipv6.add(self.ipv6_gw)
        self.ipv6_dns = entry_row("DNS")
        self.ipv6.add(self.ipv6_dns)
        self.ipv6_ignore = Adw.SwitchRow(title="Ignorar DNS automático")
        self.ipv6_ignore.connect("notify::active", lambda *_: self._apply_now({
            "ipv6.ignore-auto-dns": "yes" if self.ipv6_ignore.get_active() else "no",
        }, reactivate=True))
        self.ipv6.add(self.ipv6_ignore)
        self.editor.add(self.ipv6)

        actions = Adw.PreferencesGroup()
        self.connect_btn = Gtk.Button(label="Conectar")
        self.connect_btn.add_css_class("suggested-action")
        self.connect_btn.connect("clicked", lambda *_: self._set_active(True))
        self.disconnect_btn = Gtk.Button(label="Desconectar")
        self.disconnect_btn.connect("clicked", lambda *_: self._set_active(False))
        self.forget_btn = Gtk.Button(label="Esquecer")
        self.forget_btn.add_css_class("destructive-action")
        self.forget_btn.connect("clicked", lambda *_: self._forget())
        buttons = Gtk.Box(spacing=8, halign=Gtk.Align.END)
        buttons.append(self.forget_btn)
        buttons.append(self.disconnect_btn)
        buttons.append(self.connect_btn)
        action_row = Adw.ActionRow(title="Esta conexão")
        action_row.add_suffix(buttons)
        actions.add(action_row)
        self.actions = actions
        self.editor.add(actions)

        split.set_content(Adw.NavigationPage(title="Conexão", child=self.editor))
        self._show_editor(False)
        return split

    def _show_editor(self, visible):
        for group in (self.general, self.wifi_group, self.wired_group, self.vpn_group, self.ipv4, self.ipv6, self.actions):
            group.set_visible(visible)
        self.empty_group.set_visible(not visible)

    def _save_button(self, callback):
        button = Gtk.Button(label="Salvar")
        button.add_css_class("flat")
        button.connect("clicked", callback)
        return button

    def _sync_ip_rows(self):
        manual4 = combo_value(self.ipv4_method) == "manual"
        self.ipv4_addr.set_visible(manual4)
        self.ipv4_gw.set_visible(manual4)
        manual6 = combo_value(self.ipv6_method) == "manual"
        self.ipv6_addr.set_visible(manual6)
        self.ipv6_gw.set_visible(manual6)

    def run(self, job, done, busy=True):
        if busy and self.busy:
            return
        if busy:
            self.busy = True
            self.reload_btn.set_sensitive(False)

        def worker():
            result, error = None, None
            with self.lock:
                try:
                    result = job()
                except Exception as exc:  # noqa: BLE001
                    error = exc
            GLib.idle_add(finish, result, error)

        def finish(result, error):
            if busy:
                self.busy = False
                self.reload_btn.set_sensitive(True)
            done(result, error)
            return False

        threading.Thread(target=worker, daemon=True).start()

    def toast(self, text):
        self.toasts.add_toast(Adw.Toast(title=text, timeout=4))

    def load(self, select_uuid=None):
        wanted = select_uuid or (self.current["uuid"] if self.current else None)

        def job():
            state = snapshot()
            detail = fields(wanted) if wanted else None
            return state, detail

        def done(result, error):
            if error:
                self.toast(f"Não consegui ler o NetworkManager: {error}")
                return
            state, detail = result
            self.populate(state, wanted, detail)

        self.run(job, done)

    def populate(self, state, wanted, detail):
        self.state = state
        self._syncing = True
        self.networking_row.set_active(state["networking"])
        self.wifi_row.set_active(state["wifi"])
        self._syncing = False

        for row in self.device_rows:
            self.device_group.remove(row)
        self.device_rows = []
        for device in state["devices"]:
            link = STATE_LABEL.get(device["state"], device["state"])
            kind = TYPE_DEVICE.get(device["type"], device["type"])
            row = Adw.ActionRow(title=device["name"], subtitle=f"{kind} · {link}")
            if device["connection"] not in ("", "--"):
                row.set_subtitle(f'{link} · {device["connection"]}')
            self.device_group.add(row)
            self.device_rows.append(row)

        for row in self.active_rows:
            self.active_group.remove(row)
        self.active_rows = []
        active = [item for item in state["connections"] if item["active"]]
        if not active:
            row = Adw.ActionRow(title="Nenhuma conexão ativa")
            self.active_group.add(row)
            self.active_rows.append(row)
        for item in active:
            row = Adw.ActionRow(title=item["name"], subtitle=TYPE_LABEL.get(item["type"], item["type"]))
            button = Gtk.Button(label="Desconectar")
            button.set_valign(Gtk.Align.CENTER)
            button.connect("clicked", lambda _b, uuid=item["uuid"]: self._connection_action(uuid, False))
            row.add_suffix(button)
            self.active_group.add(row)
            self.active_rows.append(row)

        while (child := self.conn_list.get_first_child()) is not None:
            self.conn_list.remove(child)
        selected = None
        order = ["802-11-wireless", "802-3-ethernet", "wireguard", "vpn"]
        grouped = sorted(state["connections"], key=lambda item: (order.index(item["type"]) if item["type"] in order else 9, item["name"].lower()))
        last_type = None
        for item in grouped:
            if item["type"] != last_type:
                header = Gtk.ListBoxRow(selectable=False, activatable=False)
                label = Gtk.Label(label=TYPE_LABEL.get(item["type"], item["type"]), xalign=0)
                label.add_css_class("dim-label")
                label.set_margin_start(12)
                label.set_margin_top(10)
                label.set_margin_bottom(4)
                header.set_child(label)
                self.conn_list.append(header)
                last_type = item["type"]
            row = Gtk.ListBoxRow()
            row.connection = item
            box = Gtk.Box(spacing=10, margin_top=8, margin_bottom=8, margin_start=10, margin_end=10)
            box.append(Gtk.Image(icon_name=TYPE_ICON.get(item["type"], "network-transmit-receive-symbolic")))
            text = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, hexpand=True)
            title = Gtk.Label(label=item["name"], xalign=0)
            title.set_ellipsize(3)
            subtitle = Gtk.Label(label="Conectada" if item["active"] else "Salva", xalign=0)
            subtitle.add_css_class("dim-label")
            text.append(title)
            text.append(subtitle)
            box.append(text)
            row.set_child(box)
            self.conn_list.append(row)
            if item["uuid"] == wanted:
                selected = row
        if not selected and self.stack.get_visible_child_name() == "connections":
            active = next((item for item in state["connections"] if item["active"]), None)
            if active:
                selected = next((row for row in self._connection_rows() if row.connection["uuid"] == active["uuid"]), None)
        if selected:
            self.conn_list.select_row(selected)
            if detail and selected.connection["uuid"] == wanted:
                self.show_connection(selected.connection, detail)
        elif self.current is None:
            self._show_editor(False)

    def _connection_rows(self):
        row = self.conn_list.get_first_child()
        rows = []
        while row is not None:
            if hasattr(row, "connection"):
                rows.append(row)
            row = row.get_next_sibling()
        return rows

    def _connection_selected(self, _list, row):
        if row is None or not hasattr(row, "connection"):
            return
        item = row.connection
        self.current = item

        def job():
            return fields(item["uuid"])

        def done(detail, error):
            if error:
                self.toast(f"Não consegui abrir {item['name']}: {error}")
                return
            if self.current and self.current["uuid"] == item["uuid"]:
                self.show_connection(item, detail)

        self.run(job, done)

    def show_connection(self, item, data):
        self.loaded = data
        self.current = item
        self._syncing = True
        self._show_editor(True)
        kind = data.get("connection.type", item["type"])
        self.name_row.set_text(data.get("connection.id", ""))
        self.iface_row.set_text(data.get("connection.interface-name", ""))
        self.auto_row.set_active(data.get("connection.autoconnect", "yes") == "yes")
        try:
            self.priority_row.set_value(int(data.get("connection.autoconnect-priority", "0") or 0))
        except ValueError:
            self.priority_row.set_value(0)

        wifi = kind == "802-11-wireless"
        wired = kind == "802-3-ethernet"
        vpn = kind in ("wireguard", "vpn")
        self.wifi_group.set_visible(wifi)
        self.wired_group.set_visible(wired)
        self.vpn_group.set_visible(vpn)
        if wifi:
            self.ssid_row.set_text(data.get("802-11-wireless.ssid", ""))
            self.hidden_row.set_active(data.get("802-11-wireless.hidden", "no") == "yes")
            set_combo(self.band_row, data.get("802-11-wireless.band", ""))
            key = data.get("802-11-wireless-security.key-mgmt", "")
            self.security_row.set_subtitle(SECURITY_LABEL.get(key, key or "Aberta"))
            psk = key in ("wpa-psk", "sae")
            eap = key in ("wpa-eap", "wpa-eap-suite-b-192")
            self.psk_row.set_visible(psk)
            self.psk_row.set_text("")
            self.identity_row.set_visible(eap)
            self.identity_row.set_text(data.get("802-1x.identity", ""))
            self.eap_row.set_visible(eap)
            self.eap_row.set_text("")
        if wired:
            self.mtu_row.set_text(data.get("802-3-ethernet.mtu", ""))
        if vpn:
            self.peer_row.set_subtitle(data.get("wireguard.peers", "") or data.get("vpn.service-type", "") or "Sem pares")
            self.listen_row.set_subtitle(data.get("wireguard.listen-port", "") or "–")

        set_combo(self.ipv4_method, data.get("ipv4.method", "auto"))
        self.ipv4_addr.set_text(data.get("ipv4.addresses", ""))
        self.ipv4_gw.set_text(data.get("ipv4.gateway", ""))
        self.ipv4_dns.set_text(data.get("ipv4.dns", ""))
        self.ipv4_search.set_text(data.get("ipv4.dns-search", ""))
        self.ipv4_ignore.set_active(data.get("ipv4.ignore-auto-dns", "no") == "yes")
        set_combo(self.ipv6_method, data.get("ipv6.method", "auto"))
        self.ipv6_addr.set_text(data.get("ipv6.addresses", ""))
        self.ipv6_gw.set_text(data.get("ipv6.gateway", ""))
        self.ipv6_dns.set_text(data.get("ipv6.dns", ""))
        self.ipv6_ignore.set_active(data.get("ipv6.ignore-auto-dns", "no") == "yes")
        self._sync_ip_rows()
        self.connect_btn.set_sensitive(not item["active"])
        self.disconnect_btn.set_sensitive(item["active"])
        self._syncing = False

    def _priority_changed(self, *_args):
        if self._syncing or not self.loaded:
            return
        if self._priority_timer:
            GLib.source_remove(self._priority_timer)
        self._priority_timer = GLib.timeout_add(400, self._priority_apply)

    def _priority_apply(self):
        self._priority_timer = 0
        self._apply_now({"connection.autoconnect-priority": str(int(self.priority_row.get_value()))})
        return False

    def _method_changed(self, family):
        self._sync_ip_rows()
        if self._syncing or not self.loaded:
            return
        method = combo_value(self.ipv4_method if family == "ipv4" else self.ipv6_method)
        if method == "manual":
            self.toast("Preencha o endereço e salve este bloco.")
            return
        self._apply_now({f"{family}.method": method}, reactivate=True)

    def _save_profile(self):
        name = self.name_row.get_text().strip()
        if not name:
            self.toast("O nome não pode ficar vazio")
            return
        self._apply_now({
            "connection.id": name,
            "connection.interface-name": self.iface_row.get_text().strip(),
        }, reload=True)

    def _save_wifi(self):
        changes = {"802-11-wireless.ssid": self.ssid_row.get_text().strip()}
        if self.psk_row.get_visible() and self.psk_row.get_text():
            changes["802-11-wireless-security.psk"] = self.psk_row.get_text()
        if self.identity_row.get_visible():
            changes["802-1x.identity"] = self.identity_row.get_text().strip()
        if self.eap_row.get_visible() and self.eap_row.get_text():
            changes["802-1x.password"] = self.eap_row.get_text()
        self._apply_now(changes, reactivate=True, reload=True)

    def _save_wired(self):
        self._apply_now({"802-3-ethernet.mtu": self.mtu_row.get_text().strip()}, reactivate=True, reload=True)

    def _save_ip(self, family):
        method = combo_value(self.ipv4_method if family == "ipv4" else self.ipv6_method)
        changes = {f"{family}.method": method}
        if method == "manual":
            address = (self.ipv4_addr if family == "ipv4" else self.ipv6_addr).get_text().strip()
            if not address:
                self.toast("Informe o endereço antes de salvar.")
                return
            changes[f"{family}.addresses"] = address
            changes[f"{family}.gateway"] = (self.ipv4_gw if family == "ipv4" else self.ipv6_gw).get_text().strip()
        changes[f"{family}.dns"] = (self.ipv4_dns if family == "ipv4" else self.ipv6_dns).get_text().strip()
        if family == "ipv4":
            changes["ipv4.dns-search"] = self.ipv4_search.get_text().strip()
        self._apply_now(changes, reactivate=True, reload=True)

    def _apply_now(self, changes, reactivate=False, reload=False):
        if self._syncing or not self.current or not self.loaded or self.busy:
            return
        pending = {}
        for key, value in changes.items():
            if key.endswith(".psk") or key.endswith(".password") or (value or "") != (self.loaded.get(key, "") or ""):
                pending[key] = value
        if not pending:
            if reload:
                self.toast("Nada mudou.")
            return
        uuid = self.current["uuid"]
        active = self.current["active"]

        def job():
            modify(uuid, pending)
            if reactivate and active:
                nmcli("connection", "up", uuid)
            return snapshot(), fields(uuid)

        def done(result, error):
            if error:
                self.toast(f"Não deu para salvar: {error}")
                self.load(uuid)
                return
            state, detail = result
            self.state = state
            self.loaded = detail
            if reload or "connection.id" in pending:
                item = next((entry for entry in state["connections"] if entry["uuid"] == uuid), self.current)
                self.populate(state, uuid, detail)
                self.show_connection(item, detail)
            self.toast("Salvo" + (" e reaplicado." if reactivate and active else "."))

        self.run(job, done)

    def _networking_toggled(self, row, _spec):
        if getattr(self, "_syncing", False) or self.state is None:
            return
        enabled = row.get_active()
        if enabled == self.state["networking"]:
            return

        def job():
            nmcli("networking", "on" if enabled else "off")
            return snapshot()

        def done(state, error):
            if error:
                self.toast(str(error))
            self.load()

        self.run(job, done)

    def _wifi_toggled(self, row, _spec):
        if getattr(self, "_syncing", False) or self.state is None:
            return
        enabled = row.get_active()
        if enabled == self.state["wifi"]:
            return

        def job():
            nmcli("radio", "wifi", "on" if enabled else "off")
            return snapshot()

        def done(state, error):
            if error:
                self.toast(str(error))
            self.load()

        self.run(job, done)

    def _set_active(self, up):
        if self.current:
            self._connection_action(self.current["uuid"], up)

    def _connection_action(self, uuid, up):
        def job():
            nmcli("connection", "up" if up else "down", uuid)
            return snapshot(), fields(uuid)

        def done(result, error):
            if error:
                self.toast(str(error))
                return
            state, detail = result
            item = next((entry for entry in state["connections"] if entry["uuid"] == uuid), None)
            self.populate(state, uuid, detail)
            if item:
                self.show_connection(item, detail)
            self.toast("Conectada." if up else "Desconectada.")

        self.run(job, done)

    def _page_changed(self, stack, _spec):
        if stack.get_visible_child_name() != "connections" or self.current or not self.state:
            return
        active = next((item for item in self.state["connections"] if item["active"]), None)
        if not active:
            return
        row = next((item for item in self._connection_rows() if item.connection["uuid"] == active["uuid"]), None)
        if row:
            self.conn_list.select_row(row)

    def _forget(self):
        if not self.current:
            return
        dialog = Adw.AlertDialog(heading="Esquecer esta conexão?",
                                 body=f'{self.current["name"]} sai da lista de perfis salvos.')
        dialog.add_response("cancel", "Cancelar")
        dialog.add_response("forget", "Esquecer")
        dialog.set_response_appearance("forget", Adw.ResponseAppearance.DESTRUCTIVE)
        dialog.set_default_response("cancel")
        dialog.set_close_response("cancel")
        dialog.connect("response", self._forget_answered)
        dialog.present(self)

    def _forget_answered(self, _dialog, response):
        if response != "forget" or not self.current:
            return
        uuid = self.current["uuid"]

        def job():
            nmcli("connection", "delete", uuid)
            return snapshot()

        def done(state, error):
            if error:
                self.toast(str(error))
                return
            self.current = None
            self.loaded = None
            self.populate(state, None, None)
            self._show_editor(False)
            self.toast("Conexão esquecida.")

        self.run(job, done)

    def _new_connection(self, kind):
        self.new_btn.get_popover().popdown()
        dialog = Adw.AlertDialog(heading="Nova conexão Wi-Fi" if kind == "wifi" else "Nova conexão de cabo")
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        name = Gtk.Entry(placeholder_text="Nome")
        box.append(name)
        secret = None
        if kind == "wifi":
            secret = Gtk.PasswordEntry(placeholder_text="Senha, se houver", show_peek_icon=True)
            box.append(secret)
        dialog.set_extra_child(box)
        dialog.add_response("cancel", "Cancelar")
        dialog.add_response("create", "Criar")
        dialog.set_response_appearance("create", Adw.ResponseAppearance.SUGGESTED)
        dialog.set_default_response("create")
        dialog.set_close_response("cancel")

        def answered(_dialog, response):
            if response != "create":
                return
            title = name.get_text().strip()
            password = secret.get_text() if secret else ""
            if not title:
                self.toast("Dê um nome para a conexão.")
                return

            def job():
                if kind == "wifi":
                    args = ["connection", "add", "type", "wifi", "con-name", title, "ssid", title]
                    if password:
                        args.extend(["wifi-sec.key-mgmt", "wpa-psk", "wifi-sec.psk", password])
                    nmcli(*args)
                else:
                    nmcli("connection", "add", "type", "ethernet", "con-name", title, "ifname", "enp3s0")
                created = terse_rows(nmcli("-t", "-f", "UUID,NAME", "connection", "show"))
                uuid = next(row[0] for row in created if row[1] == title)
                return uuid

            def done(uuid, error):
                if error:
                    self.toast(str(error))
                    return
                self.stack.set_visible_child_name("connections")
                self.load(uuid)
                self.toast("Conexão criada.")

            self.run(job, done)

        dialog.connect("response", answered)
        dialog.present(self)


class App(Adw.Application):
    def __init__(self):
        super().__init__(application_id=APP_ID)

    def do_activate(self):
        win = self.props.active_window or Window(self)
        win.present()


if __name__ == "__main__":
    sys.exit(App().run([sys.argv[0]]))
