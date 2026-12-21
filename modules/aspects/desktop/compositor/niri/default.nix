{ inputs, ... }:

{
  flake-file.inputs = {
    niri = {
      url = "github:niri-wm/niri";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  den.aspects.niri = {
    nixos =
      {
        inputs',
        pkgs,
        lib,
        wrap,
        ...
      }:
      let
        wallpaper = ./config/wallpaper.jpeg;

        applyWallpaper = pkgs.writeShellApplication {
          name = "awww-apply-wallpaper";
          runtimeInputs = [ pkgs.awww ];
          text = ''
            for _ in $(seq 50); do
              awww query >/dev/null 2>&1 && break
              sleep 0.1
            done
            exec awww img ${wallpaper}
          '';
        };

        niri = wrap "niri" {
          settings = {
            include = "${./config}/config.kdl";
          };

          package = lib.mkForce (
            inputs'.niri.packages.default.overrideAttrs (_: {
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

        systemd.user.services = {
          awww-daemon = {
            description = "awww Wayland wallpaper daemon";
            after = [ "graphical-session.target" ];
            partOf = [ "graphical-session.target" ];
            wantedBy = [ "graphical-session.target" ];
            path = [ pkgs.awww ];
            unitConfig = {
              StartLimitIntervalSec = 60;
              StartLimitBurst = 5;
            };
            serviceConfig = {
              ExecStart = lib.getExe' pkgs.awww "awww-daemon";
              Restart = "on-failure";
              RestartSec = 1;
              TimeoutStopSec = 5;
            };
          };

          awww-wallpaper = {
            description = "Apply Niri desktop wallpaper via awww";
            after = [
              "graphical-session.target"
              "awww-daemon.service"
            ];
            requires = [ "awww-daemon.service" ];
            partOf = [
              "graphical-session.target"
              "awww-daemon.service"
            ];
            wantedBy = [ "graphical-session.target" ];
            restartTriggers = [ wallpaper ];
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
              ExecStart = lib.getExe applyWallpaper;
            };
          };
        };
      };

    hjem =
      { lib, ... }:
      let
        gtkSettings = lib.generators.toINI { } {
          Settings = {
            gtk-application-prefer-dark-theme = true;
            gtk-cursor-theme-name = "Bibata-Modern-Ice";
            gtk-cursor-theme-size = 24;
            gtk-font-name = "Noto Sans 10";
          };
        };
      in
      {
        xdg.config.files = {
          "gtk-3.0/settings.ini".text = gtkSettings;
          "gtk-4.0/settings.ini".text = gtkSettings;
        };
      };
  };
}
