{ inputs, config, ... }:

let
  system = "x86_64-linux";
  pkgs = inputs.nixpkgs.legacyPackages.${system};
in
{
  imports = [
    inputs.flake-file.flakeModules.default
    inputs.flake-parts.flakeModules.modules

    ./inputs.nix
    (inputs.import-tree ./aspects)
  ];

  systems = [ system ];
  flake-file.outputs = "flake-parts";
  flake.formatter.${system} = pkgs.nixfmt-tree;

  flake.nixosConfigurations.loki = inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    specialArgs = { inherit inputs; };
    modules = [ (inputs.import-tree ./system) ] ++ builtins.attrValues config.flake.modules.nixos;
  };
}
