{
  flake-file.inputs.dotmatrix = {
    url = "github:higgs-porter-bridges/font_DotMatrix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.fonts.nixos =
    { inputs', pkgs, ... }:
    {
      fonts.packages = with pkgs; [
        fira-code-symbols
        inputs'.dotmatrix.packages.default
        liberation_ttf
        nerd-fonts._0xproto
        nerd-fonts.fira-code
        nerd-fonts.hasklug
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-color-emoji
      ];
    };
}
