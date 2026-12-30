{
  den.aspects.apps = {
    nixos =
      { pkgs, ... }:
      {
        themix.targets = {
          imv = {
            enable = true;
            mode = "hjem";
          };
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

    hjem.xdg.mime-apps.default-applications = {
      "application/x-bittorrent" = "transmission-gtk.desktop";
      "x-scheme-handler/magnet" = "transmission-gtk.desktop";
    };
  };
}
