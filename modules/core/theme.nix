{
  flake.modules.nixos.core-theme =
    { config, lib, ... }:
    let
      cfg = config.local.theme;
      ansiNames = [
        "black"
        "red"
        "green"
        "yellow"
        "blue"
        "magenta"
        "cyan"
        "white"
      ];
      resolvedTheme = cfg // {
        # Spicetify and Limine expect hex without '#'.
        raw = lib.mapAttrs (_: lib.removePrefix "#") cfg.colors;
        ansi = map (name: cfg.colors.${name}) ansiNames;
        ansiBright = map (name: cfg.bright.${name}) ansiNames;
        inherit ansiNames;
      };
    in
    {
      options.local.theme = {
        name = lib.mkOption {
          type = lib.types.str;
          default = "carbonfox";
          description = "Active theme name.";
        };

        ghostty = lib.mkOption {
          type = lib.types.str;
          default = "Carbonfox";
          description = "Ghostty theme name.";
        };

        colors = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          # Carbonfox from EdenEast/nightfox.nvim
          default = rec {
            bg0 = "#0c0c0c";
            bg1 = "#161616";
            bg2 = "#252525";
            bg3 = "#353535";
            bg4 = "#535353";
            fg0 = "#f9fbff";
            fg1 = "#f2f4f8";
            fg2 = "#b6b8bb";
            fg3 = "#7b7c7e";
            sel0 = "#2a2a2a";
            sel1 = "#525253";
            comment = "#6e6f70";
            black = "#282828";
            red = "#ee5396";
            green = "#25be6a";
            yellow = "#08bdba";
            blue = "#78a9ff";
            magenta = "#be95ff";
            cyan = "#33b1ff";
            white = "#dfdfe0";
            orange = "#3ddbd9";
            pink = "#ff7eb6";

            background = bg1;
            foreground = fg1;
            surface = bg2;
            hover = bg3;
            border = bg4;
            muted = fg3;
            secondary = fg2;
            selection = sel0;
            accent = blue;
          };
          description = "Semantic and base color palette.";
        };

        bright = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = {
            black = "#484848";
            red = "#f16da6";
            green = "#46c880";
            yellow = "#2dc7c4";
            blue = "#8cb6ff";
            magenta = "#c8a5ff";
            cyan = "#52bdff";
            white = "#e4e4e5";
          };
          description = "Bright ANSI color palette.";
        };
      };

      config._module.args.theme = resolvedTheme;
    };
}
