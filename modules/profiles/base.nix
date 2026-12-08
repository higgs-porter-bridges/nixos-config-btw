{ config, ... }:

{
  flake.modules.nixos.profile-base =
    { lib, ... }:
    {
      imports = with config.flake.modules.nixos; [
        access
        boot
        determinate
        fastfetch
        networking
        nix
        ssh
        terminal-tools
        zsh
      ];

      time.timeZone = lib.mkDefault "Europe/Belgrade";

      services = {
        speechd.enable = false;
        xserver.xkb.layout = lib.mkDefault "us";
      };
    };
}
