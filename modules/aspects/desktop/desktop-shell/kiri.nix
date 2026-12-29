{ inputs, ... }:

{
  flake-file.inputs.kiri = {
    url = "github:higgs-porter-bridges/kiri";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.kiri.nixos =
    {
      config,
      lib,
      theme,
      ...
    }:
    let
      kiri = lib.getExe config.programs.kiri.finalPackage;
      mkIpcBind = title: args: {
        _attrs = {
          repeat = false;
          hotkey-overlay-title = title;
        };
        spawn = [
          kiri
          "ipc"
          "call"
        ]
        ++ args;
      };
    in
    {
      imports = [ inputs.kiri.nixosModules.default ];

      programs.kiri = {
        enable = true;
        inherit theme;
      };

      local.wrappers.niri.settings = {
        binds = lib.mkMerge [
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
          (lib.mkIf config.hardware.i2c.enable (
            lib.mkAfter {
              XF86MonBrightnessUp = {
                _attrs.allow-when-locked = true;
                spawn = [
                  kiri
                  "ipc"
                  "call"
                  "brightness"
                  "step"
                  "10"
                ];
              };
              XF86MonBrightnessDown = {
                _attrs.allow-when-locked = true;
                spawn = [
                  kiri
                  "ipc"
                  "call"
                  "brightness"
                  "step"
                  "-10"
                ];
              };
            }
          ))
        ];
      };
    };
}
