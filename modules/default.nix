{ inputs, ... }:

{
  imports = [
    inputs.flake-file.flakeModules.default
    inputs.flake-parts.flakeModules.modules

    ./inputs.nix
    (inputs.import-tree ./core)
    (inputs.import-tree ./aspects)
    (inputs.import-tree ./profiles)
    ./hosts
  ];

  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];
  flake-file.outputs = "flake-parts";

  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;
    };
}
