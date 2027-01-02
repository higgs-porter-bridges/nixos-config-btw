{
  den.aspects.audio.nixos =
    { pkgs, ... }:
    {
      security.rtkit.enable = true;

      services.pipewire = {
        enable = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };

      environment.systemPackages = with pkgs; [
        pavucontrol
        wiremix
      ];
    };
}
