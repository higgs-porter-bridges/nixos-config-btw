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
      pkgs,
      lib,
      system,
      wrap,
      ...
    }:
    let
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

    };
}
