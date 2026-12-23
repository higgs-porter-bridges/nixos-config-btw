{ inputs, ... }:

{
  flake-file.inputs.stashd = {
    url = "github:higgs-porter-bridges/stashd";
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
    {
      imports = [ inputs.stashd.nixosModules.default ];

      services.stashd = {
        enable = true;
        package = inputs'.stashd.packages.stashd;
        compositorDecorations = true;

        settings = {
          theme = "dark";
          accent_color = theme.colors.accent;
        };

        style = {
          popup = {
            opacity = 1.0;
            shadow = false;
            background = theme.colors.background;
            radius = 10;
          };

          colors = {
            background = theme.colors.background;
            surface = theme.colors.surface;
            surfaceAlt = theme.colors.hover;
            well = theme.colors.bg0;
            fg = theme.colors.foreground;
            muted = theme.colors.muted;
            border = theme.colors.border;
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
