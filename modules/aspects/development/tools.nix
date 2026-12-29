{
  den.aspects.development-tools.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        haskell.compiler.ghc914
        pkgconf
        python3
      ];
    };
}
