{ inputs, ... }:

let
  stashdTarget = {
    modes = [
      "nixos"
      "none"
    ];
    defaultMode = "nixos";
    autoEnableIf = [
      "services"
      "stashd"
      "enable"
    ];

    generate =
      {
        lib,
        theme,
        cfg,
        hasOption ? _: false,
        ...
      }:
      let
        c = theme.colors;

        settings = {
          theme = theme.polarity;
          accent_color = c.accent;
        };

        style = {
          popup.background = c.background;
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
      in
      {
        output = {
          inherit settings style;
        };

        nixos =
          lib.optionalAttrs
            (hasOption [
              "services"
              "stashd"
            ])
            (
              lib.mkIf (cfg.mode == "nixos") {
                services.stashd = {
                  settings = lib.mapAttrs (_: lib.mkDefault) settings;
                  style = {
                    popup.background = lib.mkDefault style.popup.background;
                    colors = lib.mapAttrs (_: lib.mkDefault) style.colors;
                  };
                };
              }
            );

        hjem = { };
      };
  };
in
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
      imports = [
        inputs.stashd.nixosModules.default
        (inputs.themix.lib.mkTargetModule "stashd" stashdTarget)
      ];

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
