{ config, ... }:

{
  flake.modules.nixos.core = {
    imports = with config.flake.modules.nixos; [
      core-wrappers
      core-theme
      core-user
    ];
  };
}
