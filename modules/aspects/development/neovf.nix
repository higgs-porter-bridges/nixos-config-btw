{ inputs, ... }:

{
  flake-file.inputs.nvf = {
    url = "github:notashelf/nvf";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  perSystem =
    { pkgs, ... }:
    {
      packages.neovf =
        (inputs.nvf.lib.neovimConfiguration {
          inherit pkgs;
          modules = [
            ../../packages/neovf/neovim.nix
            (inputs.import-tree ../../packages/neovf/config)
          ];
        }).neovim;
    };

  den.aspects.neovim.nixos =
    { self', ... }:
    {
      environment.systemPackages = [
        self'.packages.neovf
      ];

      local.wrappers.zsh.settings.shellAliases.v = "nvim";
    };
}
