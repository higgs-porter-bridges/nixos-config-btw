{ config, ... }:

{
  flake.modules.nixos.profile-desktop = {
    imports = with config.flake.modules.nixos; [
      apps
      audio
      bulletty
      fonts
      ghostty
      helium
      ly
      mpv
      niri
      quickshell
      screenshare
      spotify
      zathura
    ];
  };
}
