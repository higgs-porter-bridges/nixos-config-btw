{ config, ... }:

{
  flake.nixosConfigurations.loki = config.flake.lib.mkHost {
    system = "x86_64-linux";
    modules = [
      ./disko.nix
      ./hardware.nix

      config.flake.modules.nixos.profile-base
      config.flake.modules.nixos.profile-desktop
      config.flake.modules.nixos.profile-dev
      config.flake.modules.nixos.profile-gaming

      config.flake.modules.nixos.amd-cpu
      config.flake.modules.nixos.amd-gpu
      config.flake.modules.nixos.ddc-brightness
      config.flake.modules.nixos.logi-lift

      {
        networking.hostName = "loki";
        system.stateVersion = "27.05";

        local.wrappers.niri.settings.outputs."DP-1" = {
          mode = "3440x1440@180.000";
          scale = 1;
          transform = "normal";
          position = {
            _keys = true;
            x = 0;
            y = 0;
          };
          focus-at-startup = null;
          hot-corners.off = null;
          variable-refresh-rate = {
            _keys = true;
            on-demand = true;
          };
        };
      }
    ];
  };
}
