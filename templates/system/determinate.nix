# Archived Determinate Nix aspect.
# To re-enable: move into `modules/aspects/system/`, include `determinate` in
# `profile-base`, and if used alongside `iets.classic`, override `nix.package`,
# `systemd.services.nix-daemon.serviceConfig.ExecStart`, and `/etc/xdg/nix/nix.conf`.
{ inputs, ... }:

{
  flake-file.inputs.determinate = {
    url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
  };

  den.aspects.determinate.nixos = {
    imports = [
      inputs.determinate.nixosModules.default
    ];

    local.binaryCaches.determinate = {
      url = "https://install.determinate.systems";
      publicKey = "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM=";
    };
  };
}
