{
  den.aspects.development-tools.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        pkgconf
        python3
      ];
    };
}
