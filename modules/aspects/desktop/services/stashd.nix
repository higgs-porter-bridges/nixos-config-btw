{ inputs, ... }:

{
  flake-file.inputs.stashd = {
    url = "github:d7omdev/stashd";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.stashd.nixos =
    {
      config,
      inputs',
      lib,
      ...
    }:
    {
      imports = [ inputs.stashd.nixosModules.default ];

      themix.targets.stashd.enable = true;

      services.stashd = {
        enable = true;
        package = inputs'.stashd.packages.stashd;
        compositorDecorations = true;

        style.popup = {
          opacity = 1.0;
          shadow = false;
          radius = 10;
        };
      };

      local.wrappers.niri.settings.binds."Mod+Shift+V" = {
        _attrs = {
          repeat = false;
          hotkey-overlay-title = "Open clipboard history";
        };
        spawn = [
          (lib.getExe config.services.stashd.finalPackage)
          "popup"
        ];
      };
    };
}
