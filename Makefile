# bls - eza and GNU ls alternative written in Blood
#
# Override BLOOD if the compiler is not at ~/.blood/bin/blood:
#   make BLOOD=/path/to/blood build

BLOOD ?= $(if $(wildcard $(HOME)/.blood/bin/blood),$(HOME)/.blood/bin/blood,blood)
BIN := bls
PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
DATADIR ?= $(PREFIX)/share
MANDIR ?= $(DATADIR)/man/man1
BASHCOMPDIR ?= $(DATADIR)/bash-completion/completions
FISHCOMPDIR ?= $(DATADIR)/fish/vendor_completions.d
ZSHCOMPDIR ?= $(DATADIR)/zsh/site-functions

.PHONY: help all build check lint test integration install install-only uninstall clean

help:
	@echo "Targets:"
	@echo "  build       compile $(BIN) with Blood"
	@echo "  check       typecheck and ownership check"
	@echo "  lint        run Blood lints"
	@echo "  test        run Blood unit tests"
	@echo "  integration compile and run the GNU ls differential suite"
	@echo "  install     build and install $(BIN), man page and completions under $(PREFIX)"
	@echo "  uninstall   remove installed files from $(PREFIX)"
	@echo "  clean       remove the built binary"

all: build

build:
	$(BLOOD) build

check:
	$(BLOOD) check

lint:
	$(BLOOD) lint

test:
	$(BLOOD) test

integration: build
	bash tests/integration.sh

install: build install-only

# Only copies already-built files; safe to run with sudo when PREFIX is absolute.
install-only:
	@test -x "$(BIN)" || { echo "error: $(BIN) missing - run make build first" >&2; exit 1; }
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 0755 "$(BIN)" "$(DESTDIR)$(BINDIR)/$(BIN)"
	install -d "$(DESTDIR)$(MANDIR)"
	install -m 0644 man/bls.1 "$(DESTDIR)$(MANDIR)/bls.1"
	install -d "$(DESTDIR)$(BASHCOMPDIR)"
	install -m 0644 completions/bls.bash "$(DESTDIR)$(BASHCOMPDIR)/bls"
	install -d "$(DESTDIR)$(FISHCOMPDIR)"
	install -m 0644 completions/bls.fish "$(DESTDIR)$(FISHCOMPDIR)/bls.fish"
	install -d "$(DESTDIR)$(ZSHCOMPDIR)"
	install -m 0644 completions/bls.zsh "$(DESTDIR)$(ZSHCOMPDIR)/_bls"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/$(BIN)"
	rm -f "$(DESTDIR)$(MANDIR)/bls.1"
	rm -f "$(DESTDIR)$(BASHCOMPDIR)/bls"
	rm -f "$(DESTDIR)$(FISHCOMPDIR)/bls.fish"
	rm -f "$(DESTDIR)$(ZSHCOMPDIR)/_bls"

clean:
	rm -f "$(BIN)"
