{ config, ... }:

{
  flake.modules.nixos.profile-gaming = {
    imports = with config.flake.modules.nixos; [
      emulation
      performance
      steam
    ];
  };
}
