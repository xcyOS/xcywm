PREFIX ?= /usr/local
BINDIR = $(PREFIX)/bin
DATADIR = $(PREFIX)/share
LIBDIR = $(PREFIX)/lib
SYSCONFDIR ?= /etc
# systemd user units are opt-in: xcyOS and Void run the session under runit
# (xcywm-session, or xcyos-session xcywm). `make install SYSTEMD=1` adds them.
SYSTEMD ?= 0

.PHONY: build install uninstall

TARGET_DIR = $(or $(CARGO_TARGET_DIR),target)

build:
	cargo build --release

install:
	install -Dm755 $(TARGET_DIR)/release/xcywm $(DESTDIR)$(BINDIR)/xcywm
	install -Dm755 resources/xcywm-session $(DESTDIR)$(BINDIR)/xcywm-session
	install -Dm644 resources/xcywm.desktop $(DESTDIR)$(DATADIR)/wayland-sessions/xcywm.desktop
	install -Dm644 resources/xcywm-portals.conf $(DESTDIR)$(DATADIR)/xdg-desktop-portal/xcywm-portals.conf
	if [ "$(SYSTEMD)" = 1 ]; then \
		install -Dm644 resources/xcywm.service $(DESTDIR)$(LIBDIR)/systemd/user/xcywm.service; \
		install -Dm644 resources/xcywm-shutdown.target $(DESTDIR)$(LIBDIR)/systemd/user/xcywm-shutdown.target; \
	fi
	rm -f $(DESTDIR)$(SYSCONFDIR)/xcywm/config.toml
	install -Dm644 config.reference.toml $(DESTDIR)$(SYSCONFDIR)/xcywm/config.reference.toml
	for f in extras/wallpapers/*.glsl extras/wallpapers/*/*.glsl; do \
		[ -e "$$f" ] || continue; \
		rel=$${f#extras/wallpapers/}; \
		install -Dm644 "$$f" "$(DESTDIR)$(DATADIR)/xcywm/wallpapers/$$rel"; \
	done

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/xcywm
	rm -f $(DESTDIR)$(BINDIR)/xcywm-session
	rm -f $(DESTDIR)$(DATADIR)/wayland-sessions/xcywm.desktop
	rm -f $(DESTDIR)$(DATADIR)/xdg-desktop-portal/xcywm-portals.conf
	rm -f $(DESTDIR)$(LIBDIR)/systemd/user/xcywm.service
	rm -f $(DESTDIR)$(LIBDIR)/systemd/user/xcywm-shutdown.target
	rm -rf $(DESTDIR)$(DATADIR)/xcywm
	rm -rf $(DESTDIR)$(SYSCONFDIR)/xcywm
