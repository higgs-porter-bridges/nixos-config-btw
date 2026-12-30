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
      theme,
      ...
    }:
    let
      c = theme.colors;
    in
    {
      imports = [
        inputs.stashd.nixosModules.default
      ];

      services.stashd = {
        enable = true;
        package = inputs'.stashd.packages.stashd;
        compositorDecorations = true;

        settings = {
          theme = theme.polarity;
          accent_color = c.accent;
        };

        style = {
          popup = {
            background = c.background;
            opacity = 1.0;
            shadow = false;
            radius = 10;
          };

          colors = {
            inherit (c)
              background
              surface
              muted
              border
              ;
            surfaceAlt = c.hover;
            well = c.bg0;
            fg = c.foreground;
          };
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
