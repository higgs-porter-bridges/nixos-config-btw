{
  den.aspects.development-tools.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        devenv
        pkgconf
        python3
      ];
    };
}
