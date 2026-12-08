{ config, ... }:

{
  flake.modules.nixos.profile-dev = {
    imports = with config.flake.modules.nixos; [
      ai
      development-tools
      git
      neovim
    ];
  };
}
