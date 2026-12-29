{ inputs, ... }:

{
  imports = [
    inputs.den.flakeModule
    inputs.flake-file.flakeModules.default

    ./inputs.nix
    (inputs.import-tree ./core)
    (inputs.import-tree ./users)
    (inputs.import-tree ./aspects)
    (inputs.import-tree ./profiles)
    ./hosts
  ];

  den.systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];

  flake-file.outputs = "flake-parts";

  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;

      checks.fmt =
        pkgs.runCommand "check-fmt"
          {
            nativeBuildInputs = [ pkgs.nixfmt ];
          }
          ''
            find ${inputs.self} -type f -name '*.nix' -exec nixfmt --check {} +
            touch $out
          '';

      devShells.default = pkgs.mkShellNoCC {
        packages = [
          pkgs.nixfmt-tree
          pkgs.nh
        ];
      };
    };
}
