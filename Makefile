PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

.PHONY: install uninstall check test

install:
	install -d $(BINDIR)
	install -m 755 packfind $(BINDIR)/packfind

uninstall:
	rm -f $(BINDIR)/packfind

check:
	shellcheck packfind install.sh tests/test_packfind.sh tests/docker-arch.sh tests/docker-inner.sh

test: check
	./tests/test_packfind.sh
