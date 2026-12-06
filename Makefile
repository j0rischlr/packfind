PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
APPDIR ?= $(PREFIX)/share/applications
HICOLOR ?= $(PREFIX)/share/icons/hicolor
ICONDIR ?= $(HICOLOR)/scalable/apps
DESTDIR ?=

.PHONY: install uninstall check test

install:
	install -d $(DESTDIR)$(BINDIR)
	install -m 755 packfind $(DESTDIR)$(BINDIR)/packfind
	install -d $(DESTDIR)$(APPDIR)
	sed -e 's|^Exec=packfind|Exec=$(BINDIR)/packfind|' \
	    -e 's|^Icon=packfind$$|Icon=$(ICONDIR)/packfind.svg|' \
	    packfind.desktop > $(DESTDIR)$(APPDIR)/packfind.desktop
	chmod 644 $(DESTDIR)$(APPDIR)/packfind.desktop
	install -d $(DESTDIR)$(ICONDIR)
	install -m 644 packfind.svg $(DESTDIR)$(ICONDIR)/packfind.svg
	@if [ -z "$(DESTDIR)" ] && command -v update-desktop-database >/dev/null 2>&1; then \
	  update-desktop-database -- "$(APPDIR)" 2>/dev/null || true; \
	fi
	@if [ -z "$(DESTDIR)" ] && command -v gtk-update-icon-cache >/dev/null 2>&1; then \
	  gtk-update-icon-cache -q -t -f -- "$(HICOLOR)" 2>/dev/null || true; \
	fi

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/packfind
	rm -f $(DESTDIR)$(APPDIR)/packfind.desktop
	rm -f $(DESTDIR)$(ICONDIR)/packfind.svg
	@if [ -z "$(DESTDIR)" ] && command -v update-desktop-database >/dev/null 2>&1; then \
	  update-desktop-database -- "$(APPDIR)" 2>/dev/null || true; \
	fi
	@if [ -z "$(DESTDIR)" ] && command -v gtk-update-icon-cache >/dev/null 2>&1; then \
	  gtk-update-icon-cache -q -t -f -- "$(HICOLOR)" 2>/dev/null || true; \
	fi

check:
	shellcheck packfind install.sh tests/test_packfind.sh tests/docker-arch.sh tests/docker-inner.sh

test: check
	./tests/test_packfind.sh
