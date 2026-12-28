{ inputs, den, ... }:

{
  den.hosts.x86_64-linux.baldur = {
    users.tx = {
      description = "tx";
    };
  };

  den.aspects.baldur = {
    includes = with den.aspects; [
      profile-base
      audio
      bluetooth
      fonts
      gnome
      helium
    ];

    nixos = {
      imports = [
        inputs.disko.nixosModules.disko
        ./disko.nix
        ./hardware.nix
      ];

      system.stateVersion = "27.05";

      zramSwap.enable = true;

      services.openssh = {
        enable = true;
        settings = {
          PermitRootLogin = "no";
        };
      };
    };
  };
}
