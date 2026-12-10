{ config
, lib
, pkgs
, ...
}:

let
  cfg = config.programs.xcywm;
in

{
  options.programs.xcywm = {
    enable = lib.mkEnableOption "xcywm, a trackpad-first infinite canvas Wayland compositor";

    package = lib.mkPackageOption pkgs "xcywm" { };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      cfg.package
    ] ++ lib.optional config.programs.xwayland.enable pkgs.xwayland-satellite;

    services.displayManager.sessionPackages = [ cfg.package ];

    # Required for Wayland sessions
    services.graphical-desktop.enable = lib.mkDefault true;
    security.polkit.enable = lib.mkDefault true;

    # Screen lockers like swaylock need PAM configuration to authenticate
    security.pam.services.swaylock = lib.mkDefault { };

    # XWayland support via xwayland-satellite
    programs.xwayland.enable = lib.mkDefault true;

    # Keyring for managing secrets, declared in xcywm-portals.conf
    services.gnome.gnome-keyring.enable = lib.mkDefault true;

    # Expose systemd user units provided by xcywm package
    systemd.packages = [ cfg.package ];

    # Stop xcywm service from clobbering the imported session PATH
    systemd.user.services.xcywm = {
      restartIfChanged = false;
      enableDefaultPath = false;
    };

    # XDG Desktop Portals integration
    xdg.portal = {
      enable = lib.mkDefault true;
      configPackages = lib.mkDefault [ cfg.package ];
      extraPortals = lib.mkDefault [
        pkgs.xdg-desktop-portal-gtk
        pkgs.xdg-desktop-portal-wlr
      ];
    };
  };
}
