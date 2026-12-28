# Vibeshell

Shell de desktop em Quickshell/QML. Porta o shell antigo em AGS (`~/.config/ags`) porque o Quickshell está no pacman. Responda em português.

O repositório é `git@github:theRealCarneiro/vibeshell.git`. O remote usa `git@github:`, não `git@github.com`, por causa do `~/.ssh/config`. Faça commit só quando o usuário pedir. Não reverta mudanças locais: há bastante trabalho ainda sem commit.

## Como rodar

- Config ativa: `~/.config/quickshell/vibeshell` aponta para este repositório.
- Instância viva: `qs -c vibeshell`. O Quickshell recarrega sozinho quando um arquivo QML muda.
- Log da instância: `/run/user/1000/quickshell/by-pid/<pid>/log.log`. O pid atual aparece em `pgrep -af 'qs -c vibeshell'`.
- Versão: Quickshell 0.3.2. Tela: 1920×1080.
- Não reinicie o shell do usuário sem necessidade. Para testar sem mexer na barra viva, copie o projeto para `/tmp/vs/test` e rode uma instância separada.

## Interface

- Fonte: CozetteVector, 26 px. Tamanhos de texto devem ser múltiplos de 13, o tamanho nativo da Cozette. A Cozette bitmap não escala no Qt.
- Barra: altura 46, padding horizontal 16. Cada módulo é uma pílula `BarModule`.
- Cores em `Theme.qml`, herdadas do Orchis-Dark. Textos da interface em português, exceto Lock, Log Out, Restart e Power Off, que já estão assim.
- Ícones usam só glifos da Cozette. `Glyphs.qml` mapeia nomes freedesktop para esses caracteres. Para achar outro: `tools/cozette-glyphs.py <termo>`.
- Qt/fontconfig troca caracteres com apresentação de emoji pelo Twemoji, mesmo quando a Cozette tem o glifo. Acrescente U+FE0E para forçar a forma de texto. O ícone do mouse é `"\u{1f439}\uFE0E"`.
- Ícones da bandeja continuam vindo do tema Papirus (`shell.qml`).
- Popup da barra: `components/BarPopup.qml`. Fecha com Esc ou clique fora. Não tem scroll próprio; o corpo cresce com o conteúdo. O grab de foco do Hyprland entra cerca de 100 ms depois do popup aparecer.
- Um módulo invisível ainda pode reservar espaço se o Loader da barra medir o `implicitWidth`. A bandeja vazia some e zera o próprio `implicitWidth` em `modules/Tray.qml`. Não faça `implicitWidth` do `BarModule` depender de `visible`, e não prenda `width: implicitWidth` nos controles embutidos: isso gerou loop de binding em `MouseControl` e `HeadphoneControl`.

## Layout da barra

Definido em `Config.qml`:

- Esquerda: CPU, memória, GPU, armazenamento. Cada um mostra uso e temperatura; o clique abre o detalhe.
- Centro: workspaces do Hyprland.
- Direita: pílula de dispositivos (G15, mouse, teclado, fone), bandeja, relógio, centro de controle.

O relógio abre calendário, previsão do tempo e a lista em `/tmp/updates_combined`. O centro de controle tem bateria, volume, microfone, brilho, VPN, Wi-Fi e Bluetooth. O menu de energia hoje tem Lock, Log Out, Restart e Power Off.

## Serviços e hardware

- Singleton de rede: `services/NetworkStatus.qml`. Não nomeie um singleton de `Network`: `import Quickshell.Networking` já exporta esse tipo. `NetworkStatus.qml` não importa `qs.services`.
- A locale é português. `nmcli` imprime `sim`/`não` e `--` para vazio. Normalize isso antes de tratar como booleano.
- O scan de Wi-Fi do Quickshell descarta SSID vazio. Redes ocultas vêm de `nmcli device wifi list --rescan no`, via `scripts/network-status.sh`.
- GPU: Ryzen 7 6800H com Radeon integrada e RTX 3060 Mobile. `scripts/hwstats.sh` só chama `nvidia-smi` quando a NVIDIA já está em D0 e o shell pediu a consulta. Não acorde a dGPU com `nvidia-smi` para trabalho de interface. Enquanto estiver ociosa, a próxima consulta espera.
- G15: daemon `g15pc`, socket `/tmp/g15.sock`. Reiniciar o daemon pede sudo; não faça isso sem o usuário.
- Mouse Pantera: `pantera` / `pantera-gtk`. Teclado: `kbd-settings`. Fone Havit: `havit` / `havit-gtk`. Os comandos `pantera bar`, `kbd-settings bar` e `havit bar` imprimem uma linha JSON no formato custom do Waybar.

## Rede

Menu completo em `modules/controlcenter/WifiMenu.qml`. Janela GTK 4 / libadwaita em `scripts/nm_gtk.py`, comando `nm-gtk`. Mudança simples aplica na hora. Grupo com vários campos (perfil de um Wi-Fi, IP manual) tem botão Salvar. Não há botão Aplicar global.

Pacote Arch: `packaging/arch/PKGBUILD`, nome `vibeshell-network`. Os links do paru estão em `/home/gabriel/Projects/pkgbuilds/vibeshell-network/`. O comando instalado fica em `/usr/sbin/nm-gtk`. `nm-gtk --help` não imprime ajuda: o GTK abre a janela. Para conferir a instalação, compare o arquivo instalado com `scripts/nm_gtk.py`.

Ao testar rede, não desligue o Wi-Fi, não desconecte, não esqueça rede real, não ligue hotspot e não desligue o networking. A VPN `casa` fica desconectada. A rede atual é Carneiro-PLUS em `wlp4s0`.

## O que o usuário já recusou

Na barra, ele não quer mídia, notificações, contador de atualizações, volume, data, tráfego de rede nem título da janela ativa. O único item da barra que interessou foi o inibidor de idle, e a conversa seguinte passou a ser sobre colocá-lo no centro de controle.

## Próximo passo

Ainda não foi implementado, e o usuário ainda não confirmou:

- Tile "Manter acordado" no centro de controle, no estilo dos tiles de VPN/Wi-Fi, acima do Wi-Fi. Ligado, impede a tela de apagar e a suspensão. Enquanto estiver ativo, um sinal no botão do centro de controle.
- Suspender no menu de energia. Apagar a tela e o tempo restante da bateria foram sugeridos; espere o usuário pedir.

`~/.config/hypr/hypridle.conf` suspende depois de 3600 s. O `hypridle` está no startup do Hyprland (`~/.config/hypr/lua/startup.lua`), mas em 28/12/2026 à tarde o processo não estava rodando. O inibidor só segura a suspensão automática com o `hypridle` ativo.

## Verificação

Depois de mudar a barra ou um popup, confira o log da instância viva e tire um print da região alterada com `grim`. Confirme o comportamento, não só o recarregamento. Não deixe janela de teste, `ydotoold` ou perfil de rede temporário para trás.
