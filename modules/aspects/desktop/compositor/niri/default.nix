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
      config,
      ...
    }:
    let
      niri =
        (inputs.wrappers.wrapperModules.niri.apply {
          inherit pkgs;
          imports = [
            (config.local.wrappers.niri or { })
          ];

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
            inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (_: {
              doCheck = false;
            })
          );
        }).wrapper;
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
