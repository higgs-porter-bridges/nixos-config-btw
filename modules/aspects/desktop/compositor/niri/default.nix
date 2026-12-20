{ inputs, ... }:

{
  flake-file.inputs = {
    niri = {
      url = "github:niri-wm/niri";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  flake.modules.nixos.niri =
    {
      config,
      pkgs,
      lib,
      system,
      wrap,
      ...
    }:
    let
      gtkSettings = lib.generators.toINI { } {
        Settings = {
          gtk-application-prefer-dark-theme = true;
          gtk-cursor-theme-name = "Bibata-Modern-Ice";
          gtk-cursor-theme-size = 24;
          gtk-font-name = "Noto Sans 10";
        };
      };

      niri = wrap "niri" {
        settings = {
          include = "${./config}/config.kdl";
          spawn-at-startup = [
            [
              "sh"
              "-c"
              "sleep 1 && awww img ${./config/wallpaper.jpeg}"
            ]
          ];
        };

        package = lib.mkForce (
          inputs.niri.packages.${system}.default.overrideAttrs (_: {
            doCheck = false;
          })
        );
      };
    in
    {
      programs.niri = {
        enable = true;
        package = niri;
        useNautilus = false;
      };

      services.pipewire.enable = true;

      xdg.portal = {
        enable = true;
        xdgOpenUsePortal = true;
        config = {
          common.default = [
            "gnome"
            "gtk"
          ];
          niri.default = [
            "gnome"
            "gtk"
          ];
        };
        extraPortals = with pkgs; [
          xdg-desktop-portal-gnome
          xdg-desktop-portal-gtk
        ];
      };

      environment = {
        systemPackages = with pkgs; [
          awww
          bibata-cursors
          wl-clipboard-rs
          xwayland-satellite
        ];

        variables = {
          NIXOS_OZONE_WL = "1";
          XDG_CURRENT_DESKTOP = "niri";
        };
      };

      hjem.users.${config.local.user.name}.xdg.config.files = {
        "gtk-3.0/settings.ini".text = gtkSettings;
        "gtk-4.0/settings.ini".text = gtkSettings;
      };
    };
}
