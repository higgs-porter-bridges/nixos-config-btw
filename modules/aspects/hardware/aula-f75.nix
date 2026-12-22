{ inputs, ... }:

{
  flake-file.inputs.aula-f75 = {
    url = "github:higgs-porter-bridges/aula-f75-vial";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.aula-f75.nixos = {
    imports = [ inputs.aula-f75.nixosModules.default ];

    hardware.aula-f75 = {
      enable = true;
      installVial = true;

      settings = {
        autoApply = true;
        indicators = {
          connectionFlashes = true;
          capsLockLight = false;
          batteryLight = false;
        };
      };

      cava = {
        enable = true;
        theme = "fire";
      };
    };
  };
}
