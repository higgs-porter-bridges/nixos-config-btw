{ den, ... }:

{
  den.aspects.profile-base = {
    includes = with den.aspects; [
      access
      boot
      fastfetch
      networking
      nix
      ssh
      terminal-tools
      zsh
    ];

    nixos =
      { lib, ... }:
      {
        time.timeZone = lib.mkDefault "Europe/Belgrade";

        services = {
          speechd.enable = false;
          xserver.xkb.layout = lib.mkDefault "us";
        };
      };
  };
}
