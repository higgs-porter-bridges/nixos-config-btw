{ inputs, ... }:

{
  flake-file.inputs.hex = {
    url = "github:anomalyco/hex";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.nixos.hex =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      hexWrapper = inputs.wrappers.lib.wrapModule (
        { config, lib, ... }:
        let
          jsonFmt = config.pkgs.formats.json { };
          settingsFile = jsonFmt.generate "hex-settings.json" config.settings;
        in
        {
          options.settings = lib.mkOption {
            type = jsonFmt.type;
            default = { };
            description = "Declarative settings applied to Hex via `hex settings apply`.";
          };

          config = {
            package = inputs.hex.packages.${config.pkgs.stdenv.hostPlatform.system}.hex;
            passthru.settingsFile = settingsFile;
          };
        }
      );

      hex =
        (hexWrapper.apply {
          inherit pkgs;
          imports = [
            (config.local.wrappers.hex or { })
          ];

          settings = {
            "transcription.model" = "cohere_transcribe_2_nano";
            "labs.live_typing" = true;
            "labs.unload_idle" = true;
            "labs.unload_idle_minutes" = 5;
            release_microphone_while_idle = true;
            paste_with_shift = true;
            indicator_position = "top";
            enable_on_launch = true;
          };
        }).wrapper;

      waitForSession = pkgs.writeShellApplication {
        name = "hex-wait-for-session";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.xprop
        ];
        text = builtins.readFile "${inputs.hex}/nix/wait-for-session.sh";
      };

      installModel = pkgs.writeShellApplication {
        name = "hex-install-model";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.systemd
        ];
        text = ''
          for _ in $(seq 60); do
            systemctl --system is-active --quiet network-online.target && break
            sleep 2
          done
          exec ${lib.getExe hex} model install
        '';
      };
    in
    {
      imports = [ inputs.hex.nixosModules.hex ];

      programs.hex = {
        enable = true;
        package = hex;
      };

      # Hex records through ALSA and expects PipeWire's ALSA plugin to route the default device.
      services.pipewire.alsa.enable = true;

      systemd.user.services.hex = {
        description = "Hex local voice dictation";
        after = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        reloadTriggers = [ hex.settingsFile ];
        unitConfig = {
          StartLimitIntervalSec = 60;
          StartLimitBurst = 5;
        };
        serviceConfig = {
          Type = "notify";
          NotifyAccess = "main";
          ExecStartPre = [
            (lib.getExe waitForSession)
            "${lib.getExe hex} settings apply ${hex.settingsFile}"
          ];
          ExecStart = "${lib.getExe hex} service";
          ExecReload = "${lib.getExe hex} settings apply ${hex.settingsFile}";
          EnvironmentFile = "-%h/.local/share/hex/session.env";
          TimeoutStartSec = 35;
          Restart = "on-failure";
          RestartSec = 5;
          TimeoutStopSec = 30;
          UMask = "0077";
        };
      };

      systemd.user.services.hex-model = {
        description = "Download Hex's selected transcription model";
        wantedBy = [ "default.target" ];
        serviceConfig = {
          Type = "exec";
          ExecStart = lib.getExe installModel;
          Restart = "on-failure";
          RestartSec = 60;
          UMask = "0077";
        };
      };

      local.wrappers.niri.settings.binds."Control_R" = {
        _attrs = {
          hotkey-overlay-title = "Push to dictate";
        };
        press.spawn = [
          (lib.getExe hex)
          "dictation"
          "start"
        ];
        release.spawn = [
          (lib.getExe hex)
          "dictation"
          "stop"
        ];
      };
    };
}
