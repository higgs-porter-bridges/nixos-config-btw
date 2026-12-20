{
  den.aspects.emulation.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        azahar
        hactool
        lutris
        melonds
      ];
    };
}
