{ den, ... }:

{
  den.aspects.profile-desktop.includes = with den.aspects; [
    apps
    audio
    fonts
    ghostty
    helium
    kiri
    ly
    mpv
    niri
    spotify
    stashd
    zathura
  ];
}
