# bls - GNU ls rewrite in Blood
#
# Override BLOOD if the compiler is not at ~/.blood/bin/blood:
#   make BLOOD=/path/to/blood build

BLOOD ?= $(if $(wildcard $(HOME)/.blood/bin/blood),$(HOME)/.blood/bin/blood,blood)
BIN := bls
PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

.PHONY: help all build check lint test integration install install-only uninstall clean

help:
	@echo "Targets:"
	@echo "  build       compile $(BIN) with Blood"
	@echo "  check       typecheck and ownership check"
	@echo "  lint        run Blood lints"
	@echo "  test        run Blood unit tests"
	@echo "  integration compile and run the GNU ls differential suite"
	@echo "  install     build and install $(BIN) to $(BINDIR)"
	@echo "  uninstall   remove $(BIN) from $(BINDIR)"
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

# Only copies the built artifact; safe to run with sudo when PREFIX is absolute.
install-only:
	@test -x "$(BIN)" || { echo "error: $(BIN) missing - run make build first" >&2; exit 1; }
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 0755 "$(BIN)" "$(DESTDIR)$(BINDIR)/$(BIN)"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/$(BIN)"

clean:
	rm -f "$(BIN)"
