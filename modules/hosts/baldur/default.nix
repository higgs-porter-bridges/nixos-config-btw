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

      # Acer InsydeH2O UEFI ignores/drops custom NVRAM entries and expects the
      # fallback \EFI\BOOT\BOOTX64.EFI path.
      boot.loader.limine.efiInstallAsRemovable = true;

      zramSwap.enable = true;

      programs.git.enable = true;

      services = {
        logind.settings.Login.HandleLidSwitchExternalPower = "ignore";

        openssh = {
          enable = true;
          settings = {
            PermitRootLogin = "no";
          };
        };
      };
    };
  };
}
