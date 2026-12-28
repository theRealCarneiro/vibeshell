# Instalação manual:   sudo make install
# Desinstalar:         sudo make uninstall
# Pacotes usam:        make install DESTDIR="$pkgdir" PREFIX=/usr
PREFIX  ?= /usr/local
DESTDIR ?=

NAME    = vibeshell-network
LIBDIR  = $(PREFIX)/lib/$(NAME)
BINDIR  = $(PREFIX)/bin
APPDIR  = $(PREFIX)/share/applications
DESKTOP = br.gabriel.VibeshellNetwork.desktop

.PHONY: install uninstall

install:
	install -Dm644 scripts/nm_gtk.py -t "$(DESTDIR)$(LIBDIR)"
	install -d "$(DESTDIR)$(BINDIR)"
	printf '#!/bin/sh\nexec python3 %s/nm_gtk.py "$$@"\n' "$(LIBDIR)" > "$(DESTDIR)$(BINDIR)/nm-gtk"
	chmod 755 "$(DESTDIR)$(BINDIR)/nm-gtk"
	install -Dm644 data/$(DESKTOP) "$(DESTDIR)$(APPDIR)/$(DESKTOP)"

uninstall:
	rm -rf "$(DESTDIR)$(LIBDIR)"
	rm -f "$(DESTDIR)$(BINDIR)/nm-gtk" "$(DESTDIR)$(APPDIR)/$(DESKTOP)"
