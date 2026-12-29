{ den, ... }:

{
  den.aspects.profile-desktop.includes = with den.aspects; [
    apps
    audio
    fonts
    ghostty
    helium
    ly
    mpv
    niri
    quickshell
    spotify
    stashd
    zathura
  ];
}
