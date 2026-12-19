{ inputs, ... }:

{
  # Keep upstream's pinned nixos-26.05 nixpkgs (its typer override triggers a huge
  # source rebuild cascade including duckdb/scikit-learn on nixos-unstable), but
  # deduplicate its nixos-unstable nixpkgs-llama input.
  flake-file.inputs.hyprwhspr = {
    url = "github:goodroot/hyprwhspr";
    inputs.nixpkgs-llama.follows = "nixpkgs";
  };

  flake.modules.nixos.hyprwhspr =
    {
      config,
      lib,
      pkgs,
      theme,
      ...
    }:
    let
      hyprwhsprWrapper = inputs.wrappers.lib.wrapModule (
        { config, lib, ... }:
        let
          upstreamPackage = inputs.hyprwhspr.packages.${config.pkgs.stdenv.hostPlatform.system}.default;
          rawPackage = upstreamPackage.overrideAttrs (old: {
            postInstall = (old.postInstall or "") + ''
              cp ${./pill.py} "$out/lib/hyprwhspr/lib/mic_osd/visualizations/pill.py"
              ${config.pkgs.python3}/bin/python3 ${./patch-osd.py} "$out/lib/hyprwhspr/lib/mic_osd"
            '';
          });
          jsonFmt = config.pkgs.formats.json { };
          configFile = jsonFmt.generate "hyprwhspr-config.json" config.settings;
          micOsdCss = config.pkgs.writeText "mic-osd.css" ''
            @define-color background-color ${theme.colors.bg0}EB;
            @define-color border-color ${theme.colors.border};
            @define-color bar-color-left ${theme.colors.accent};
            @define-color bar-color-right ${theme.colors.cyan};
            @define-color recording-dot ${theme.colors.red};
            @define-color text-color ${theme.colors.fg0};
            @define-color paused-dot ${theme.colors.yellow};
            @define-color processing-dot ${theme.colors.accent};
            @define-color error-dot ${theme.colors.red};
            @define-color success-dot ${theme.colors.green};
          '';
          configDir = config.pkgs.linkFarm "hyprwhspr-config" [
            {
              name = "hyprwhspr/config.json";
              path = configFile;
            }
            {
              name = "hyprwhspr/theme/mic-osd.css";
              path = micOsdCss;
            }
          ];
        in
        {
          options.settings = lib.mkOption {
            type = jsonFmt.type;
            default = { };
            description = "Configuration written to hyprwhspr/config.json.";
          };

          config = {
            package = rawPackage;
            env.XDG_CONFIG_HOME = toString configDir;
            passthru.configDir = configDir;
            patchHook = ''
              source ${config.pkgs.makeWrapper}/nix-support/setup-hook
              rm "$out/bin/hyprwhspr-tray"
              makeWrapper ${rawPackage}/bin/hyprwhspr-tray "$out/bin/hyprwhspr-tray" \
                --set XDG_CONFIG_HOME "${configDir}"
            '';
          };
        }
      );

      hyprwhspr =
        (hyprwhsprWrapper.apply {
          inherit pkgs;
          imports = [
            (config.local.wrappers.hyprwhspr or { })
          ];

          settings = {
            transcription_backend = "cohere-transcribe";
            cohere_transcribe_model = "2.0-nano";
            cohere_transcribe_device = "cpu";
            external_bindings = true;
            recording_mode = "continuous";
            continuous_silence_seconds = 1.0;
            mic_osd_style = "pill";
          };
        }).wrapper;
    in
    {
      imports = [ inputs.hyprwhspr.nixosModules.default ];

      services.hyprwhspr = {
        enable = true;
        package = hyprwhspr;
        users = [ config.local.user.name ];
      };

      # Upstream module checks %E/hyprwhspr/config.json before ExecStart runs;
      # point it at the wrapped config in the Nix store instead.
      systemd.user.services.hyprwhspr.unitConfig.ConditionPathExists =
        lib.mkForce "${hyprwhspr.configDir}/hyprwhspr/config.json";

      local.wrappers.niri.settings.binds."Mod+Shift+D" = {
        _attrs = {
          repeat = false;
          hotkey-overlay-title = "Toggle voice dictation";
        };
        spawn = [
          (lib.getExe hyprwhspr)
          "record"
          "toggle"
        ];
      };
    };
}
