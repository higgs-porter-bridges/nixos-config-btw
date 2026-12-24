{ inputs, ... }:

let
  defaultColors = import ../packages/carbonfox.nix;
in
{
  flake-file.inputs.themix = {
    url = "github:higgs-porter-bridges/themix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.theme = {
    nixos =
      { config, pkgs, ... }:
      {
        imports = [
          inputs.themix.nixosModules.default
        ];

        themix = {
          enable = true;
          name = "carbonfox";
          polarity = "dark";
          colors = defaultColors;
          bright = {
            black = "#484848";
            red = "#f16da6";
            green = "#46c880";
            yellow = "#2dc7c4";
            blue = "#8cb6ff";
            magenta = "#c8a5ff";
            cyan = "#52bdff";
            white = "#e4e4e5";
          };

          fonts = {
            monospace = {
              package = pkgs.nerd-fonts.hasklug;
              name = "Hasklug Nerd Font";
            };
            sansSerif = {
              package = pkgs.noto-fonts;
              name = "Noto Sans";
              size = 10;
            };
          };

          cursor = {
            package = pkgs.bibata-cursors;
            name = "Bibata-Modern-Ice";
            size = 24;
          };

          opacity.terminal = 0.42;

          targets = {
            console.enable = true;
            fonts.enable = true;
          };
        };

        local.wrappers = config.themix.wrapperModules;

        _module.args.theme = config.themix.resolved;
      };

    hjem =
      { osConfig, ... }:
      {
        _module.args.theme = osConfig.themix.resolved;
      };
  };
}
