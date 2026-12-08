{ inputs, config, ... }:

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

  flake.modules.nixos.neovim =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        config.flake.packages.${pkgs.stdenv.hostPlatform.system}.neovf

        ripgrep
        tree-sitter
        haskell.compiler.ghc914
      ];

      local.wrappers.zsh.settings.shellAliases.v = "nvim";
    };
}
