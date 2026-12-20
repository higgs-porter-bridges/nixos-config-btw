let
  defaultColors = import ../packages/carbonfox.nix;
in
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
          default = defaultColors;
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
