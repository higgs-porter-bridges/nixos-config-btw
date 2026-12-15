{
  flake.modules.nixos.apps = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      bulletty
      imv
      transmission_4-gtk
      yazi
      yt-dlp
    ];
  };
}
