{ inputs, config, ... }:

{
  flake.lib.mkHost =
    {
      system ? "x86_64-linux",
      modules ? [ ],
    }:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit inputs; };
      modules = [
        config.flake.modules.nixos.core
      ]
      ++ modules;
    };
}
