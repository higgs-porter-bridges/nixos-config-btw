{ inputs, config, ... }:

{
  flake.lib.mkHost =
    {
      system ? "x86_64-linux",
      modules ? [ ],
    }:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit inputs system; };
      modules = [
        config.flake.modules.nixos.core
      ]
      ++ modules;
    };
}
