{ inputs, ... }:
{
  flake.modules.nixos.quickshell =
    {
      config,
      pkgs,
      lib,
      theme,
      ...
    }:
    let
      colors = pkgs.writeTextDir "services/Colors.qml" (
        ''
          pragma Singleton
          import QtQuick
          import Quickshell

          Singleton {
        ''
        + lib.concatMapAttrsStringSep "\n" (
          name: color: "    readonly property color ${name}: ${builtins.toJSON color}"
        ) theme.colors
        + "\n}\n"
      );
      barConfig = pkgs.runCommand "quickshell-config" { } ''
        cp -r ${./_config} $out
        chmod -R u+w $out
        cp ${colors}/services/Colors.qml $out/services/Colors.qml
      '';
      shell = inputs.wrappers.lib.wrapPackage {
        inherit pkgs;
        package = pkgs.quickshell;
        binName = "quickshell";
        aliases = [ "qs" ];
        flags."--path" = toString barConfig;
      };
      qs = "${shell}/bin/qs";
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

      security.pam.services.quickshell = { };
      security.polkit.enable = true;

      local.wrappers.niri.settings = {
        spawn-at-startup = [
          [
            qs
            "--no-duplicate"
          ]
        ];
        binds = {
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
          "Mod+Alt+L" = mkIpcBind "Lock session" [
            "lock"
            "lock"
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
        };
      };
    };
}
