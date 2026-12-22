{
  den.aspects.emulation.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        azahar
        dusklight
        hactool
        lutris
        melonds
      ];
    };
}
