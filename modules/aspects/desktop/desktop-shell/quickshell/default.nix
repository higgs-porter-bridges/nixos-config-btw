{
  inputs,
  config,
  lib,
  ...
}:
let
  flakeConfig = config;
  defaultColors = import ../../../../packages/carbonfox.nix;
  mkQuickshell =
    {
      pkgs,
      colors ? defaultColors,
    }:
    import ../../../../packages/quickshell {
      inherit
        pkgs
        lib
        inputs
        colors
        ;
    };
in
{
  perSystem =
    { pkgs, ... }:
    {
      packages.quickshell = mkQuickshell { inherit pkgs; };
    };

  flake.modules.nixos.quickshell =
    {
      config,
      pkgs,
      lib,
      system,
      theme,
      ...
    }:
    let
      shell =
        if theme.colors == defaultColors then
          flakeConfig.flake.packages.${system}.quickshell
        else
          mkQuickshell {
            inherit pkgs;
            colors = theme.colors;
          };
      qs = "${shell}/bin/qs";
      mkHexDictationCmd =
        action:
        pkgs.writeShellApplication {
          name = "hex-dictation-${action}";
          text = ''
            "${qs}" ipc call dictation ${action} >/dev/null 2>&1 &
            exec "${lib.getExe config.programs.hex.package}" dictation ${action}
          '';
        };
      mkIpcBind = title: args: {
        _attrs = {
          repeat = false;
          hotkey-overlay-title = title;
        };
        spawn = [
          qs
          "ipc"
          "call"
        ]
        ++ args;
      };
    in
    {
      environment.systemPackages = [ shell ];

      security.polkit.enable = true;
      services.upower.enable = true;

      systemd.user.services.quickshell = {
        description = "Quickshell desktop shell";
        after = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        unitConfig = {
          StartLimitIntervalSec = 60;
          StartLimitBurst = 5;
        };
        serviceConfig = {
          ExecStart = "${qs} --no-duplicate";
          Restart = "on-failure";
          RestartSec = 1;
          TimeoutStopSec = 5;
          # Keep detached apps launched from AppLauncher alive when quickshell restarts on rebuild.
          KillMode = "process";
        };
      };

      local.wrappers.niri.settings = {
        binds = lib.mkMerge [
          (
            {
              "Mod+D" = mkIpcBind "Open application launcher" [
                "launcher"
                "toggle"
              ];
              "Mod+N" = mkIpcBind "Toggle notification center" [
                "notifications"
                "toggle"
              ];
              "Mod+A" = mkIpcBind "Toggle control center" [
                "controlCenter"
                "toggle"
              ];
              "Mod+X" = mkIpcBind "Open power menu" [
                "power"
                "toggle"
              ];
            }
            // lib.optionalAttrs config.hardware.i2c.enable {
              XF86MonBrightnessUp = lib.mkForce {
                _attrs.allow-when-locked = true;
                spawn = [
                  qs
                  "ipc"
                  "call"
                  "brightness"
                  "step"
                  "10"
                ];
              };
              XF86MonBrightnessDown = lib.mkForce {
                _attrs.allow-when-locked = true;
                spawn = [
                  qs
                  "ipc"
                  "call"
                  "brightness"
                  "step"
                  "-10"
                ];
              };
            }
          )
          (lib.mkIf (config.programs.hex.enable or false) (
            lib.mkAfter {
              Control_R = {
                _attrs = {
                  hotkey-overlay-title = "Push to dictate";
                };
                press.spawn = [
                  (lib.getExe (mkHexDictationCmd "start"))
                ];
                release.spawn = [
                  (lib.getExe (mkHexDictationCmd "stop"))
                ];
              };
            }
          ))
        ];
      };
    };
}
