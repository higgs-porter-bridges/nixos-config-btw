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

    nixos =
      { lib, ... }:
      {
        imports = [
          inputs.disko.nixosModules.disko
          ./disko.nix
          ./hardware.nix
        ];

        system.stateVersion = "27.05";

        # AMD A10-9600P (4C/4T, 8 GiB RAM): cap iets eval workers to 2 to keep
        # evaluation memory pressure low while leaving headroom for the desktop.
        local.iets.settings.workers = 2;
        nix.settings.cores = 4;

        # Acer InsydeH2O UEFI ignores/drops custom NVRAM entries and expects the
        # fallback \EFI\BOOT\BOOTX64.EFI path.
        boot.loader.limine.efiInstallAsRemovable = true;

        zramSwap.enable = true;

        programs = {
          git.enable = true;

          dconf.profiles = {
            user.databases = [
              {
                settings = {
                  "org/gnome/settings-daemon/plugins/power" = {
                    sleep-inactive-ac-type = "nothing";
                    sleep-inactive-ac-timeout = lib.gvariant.mkInt32 0;
                  };
                  "org/gnome/desktop/session" = {
                    idle-delay = lib.gvariant.mkUint32 0;
                  };
                  "org/gnome/desktop/screensaver" = {
                    lock-enabled = false;
                  };
                };
              }
            ];

            gdm.databases = [
              {
                settings."org/gnome/settings-daemon/plugins/power" = {
                  sleep-inactive-ac-type = "nothing";
                  sleep-inactive-ac-timeout = lib.gvariant.mkInt32 0;
                };
              }
            ];
          };
        };

        services = {
          logind.settings.Login.HandleLidSwitchExternalPower = "ignore";

          openssh = {
            enable = true;
            settings = {
              PermitRootLogin = "no";
              PasswordAuthentication = false;
              KbdInteractiveAuthentication = false;
            };
          };
        };
      };
  };
}
