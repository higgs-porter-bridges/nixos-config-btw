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

        niriScreenshot = pkgs.writeShellApplication {
          name = "niri-screenshot";
          runtimeInputs = with pkgs; [
            coreutils
            satty
            wl-clipboard-rs
          ];
          text = ''
            mode="''${1:-region}"
            case "$mode" in
              region) action="screenshot" ;;
              screen) action="screenshot-screen" ;;
              window) action="screenshot-window" ;;
              *)
                echo "unknown screenshot mode: $mode" >&2
                exit 1
                ;;
            esac

            runtime_dir="''${XDG_RUNTIME_DIR:-/tmp}"
            pidfile="$runtime_dir/niri-screenshot.pid"
            if [ -f "$pidfile" ]; then
              old_pid="$(cat "$pidfile" 2>/dev/null || true)"
              if [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null; then
                kill "$old_pid" 2>/dev/null || true
              fi
            fi
            printf '%s\n' "$$" > "$pidfile"

            tmp="$(mktemp --tmpdir niri-screenshot-XXXXXX.png)"
            stream_pid=""
            cleanup() {
              if [ -n "$stream_pid" ]; then
                kill "$stream_pid" 2>/dev/null || true
              fi
              rm -f "$tmp"
              if [ "$(cat "$pidfile" 2>/dev/null || true)" = "$$" ]; then
                rm -f "$pidfile"
              fi
            }
            trap 'exit 0' INT TERM
            trap cleanup EXIT

            exec {stream_fd}< <(niri msg --json event-stream)
            stream_pid=$!

            niri msg action "$action" --send-notification false --path "$tmp"

            captured=0
            while IFS= read -r -u "$stream_fd" line; do
              if [[ "$line" == *'"ScreenshotCaptured"'* && "$line" == *"\"path\":\"$tmp\""* ]]; then
                captured=1
                break
              fi
            done

            kill "$stream_pid" 2>/dev/null || true
            stream_pid=""
            exec {stream_fd}<&-

            if [ "$captured" -eq 1 ] && [ -s "$tmp" ]; then
              mkdir -p "$HOME/user/media/screenshots"
              satty \
                --filename "$tmp" \
                --output-filename "$HOME/user/media/screenshots/%Y-%m-%d_%H-%M-%S.png" \
                --copy-command wl-copy \
                --actions-on-enter save-to-clipboard \
                --actions-on-enter save-to-file \
                --actions-on-enter exit \
                --actions-on-escape exit \
                --early-exit all
            fi
          '';
        };

        niriRustPlatform = pkgs.rustPlatform // {
          buildRustPackage = pkgs.rustPlatform.buildRustPackage.override {
            stdenv = pkgs.stdenvAdapters.useMoldLinker pkgs.stdenv;
          };
        };

        niri = wrap "niri" {
          settings = {
            extraConfig = ''include "${./config}/config.kdl"'';
          };

          package = lib.mkForce (
            (inputs'.niri.packages.default.override {
              rustPlatform = niriRustPlatform;
            }).overrideAttrs
              (_: {
                doCheck = false;
                CARGO_PROFILE_RELEASE_DEBUG = "0";
                CARGO_PROFILE_RELEASE_LTO = "false";
                CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "256";
                CARGO_PROFILE_RELEASE_OPT_LEVEL = "2";
              })
          );
        };
      in
      {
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

        local.wrappers.niri.settings.binds = {
          "Mod+S" = {
            _attrs = {
              repeat = false;
              hotkey-overlay-title = "Screenshot region (Satty)";
            };
            spawn = [
              (lib.getExe niriScreenshot)
              "region"
            ];
          };
          "Mod+Shift+S" = {
            _attrs = {
              repeat = false;
              hotkey-overlay-title = "Screenshot screen (Satty)";
            };
            spawn = [
              (lib.getExe niriScreenshot)
              "screen"
            ];
          };
          Print = {
            _attrs = {
              repeat = false;
              hotkey-overlay-title = "Screenshot window (Satty)";
            };
            spawn = [
              (lib.getExe niriScreenshot)
              "window"
            ];
          };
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
            satty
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
