{ inputs, ... }:

{
  flake-file.inputs = {
    niri = {
      url = "github:sodiboo/niri-flake";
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
            extraConfig = ''include "${./config}/config.kdl"'';
          };

          package = lib.mkForce inputs'.niri.packages.niri-unstable;
        };
      in
      {
        local.binaryCaches.niri = {
          url = "https://niri.cachix.org";
          publicKey = "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964=";
        };

        themix.targets = {
          cursor.enable = true;
          gtk.enable = true;
          qt.enable = true;
          niri.enable = true;
        };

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
  };
}
