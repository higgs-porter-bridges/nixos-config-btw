{
  den.aspects.ly.nixos =
    { lib, ... }:
    {
      themix.targets.ly.enable = true;

      services.displayManager = {
        enable = true;
        ly = {
          enable = true;
          settings = {
            session_log = "null";
            # Workaround upstream nixpkgs bug in ly.nix (ly 1.5.0 renamed tty -> x_vt,
            # leaving `finalConfig.tty` dangling in TTYPath).
            tty = lib.mkDefault 1;
          };
        };
      };
    };
}
