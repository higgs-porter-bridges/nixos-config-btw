{ config, ... }:

{
  flake.modules.nixos.profile-desktop = {
    imports = with config.flake.modules.nixos; [
      apps
      audio
      fonts
      ghostty
      helium
      hyprwhspr
      ly
      mpv
      niri
      quickshell
      spotify
      zathura
    ];
  };
}
