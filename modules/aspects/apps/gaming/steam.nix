{
  den.aspects.steam.nixos =
    { pkgs, ... }:
    {
      programs.steam = {
        enable = true;
        package = pkgs.steam.override {
          extraProfile = ''
            export PROTON_ENABLE_WAYLAND=1
            export PROTON_USE_WOW64=1
          '';
        };
        extraCompatPackages = [ pkgs.proton-ge-bin ];
        gamescopeSession.enable = false;
        remotePlay.openFirewall = false;
      };

      environment.systemPackages = with pkgs; [
        gamescope
      ];
    };
}
