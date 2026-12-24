{
  den.aspects.apps.nixos =
    { pkgs, ... }:
    {
      themix.targets = {
        imv.enable = true;
        yazi = {
          enable = true;
          mode = "hjem";
        };
      };

      environment.systemPackages = with pkgs; [
        bulletty
        imv
        transmission_4-gtk
        yazi
        yt-dlp
      ];
    };
}
