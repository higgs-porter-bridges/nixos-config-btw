{ inputs, ... }:

{
  flake-file.inputs.neovim-orthos = {
    url = "github:higgs-porter-bridges/neovim-orthos";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.wrappers.follows = "wrappers";
  };

  den.aspects.neovim.nixos = {
    imports = [ inputs.neovim-orthos.nixosModules.default ];

    programs.orthos.enable = true;

    local.wrappers.zsh.settings.shellAliases.v = "nvim";
  };
}
