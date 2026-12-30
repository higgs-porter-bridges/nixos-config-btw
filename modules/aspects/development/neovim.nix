{ inputs, ... }:

{
  flake-file.inputs.neovim-orthos = {
    url = "github:higgs-porter-bridges/neovim-orthos";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.wrappers.follows = "wrappers";
  };

  den.aspects.neovim.nixos =
    { theme, ... }:
    {
      imports = [ inputs.neovim-orthos.nixosModules.default ];

      programs.orthos = {
        enable = true;
        # Keep pure upstream Carbonfox (#161616) instead of the 2x-darker terminal overrides,
        # while still auto-inheriting any other themix scheme.
        themix.enable = theme.scheme != "carbonfox";
      };

      local.wrappers.zsh.settings.shellAliases.v = "nvim";
    };
}
