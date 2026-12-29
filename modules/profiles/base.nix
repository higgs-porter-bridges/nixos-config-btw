{ den, ... }:

{
  den.aspects.profile-base = {
    includes = with den.aspects; [
      access
      boot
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
          btrfs.autoScrub = {
            enable = true;
            interval = "monthly";
            fileSystems = [ "/" ];
          };
          fstrim.enable = true;
          fwupd.enable = true;
          speechd.enable = false;
          xserver.xkb.layout = lib.mkDefault "us";
        };
      };
  };
}
