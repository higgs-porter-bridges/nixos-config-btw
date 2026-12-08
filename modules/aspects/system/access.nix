{
  flake.modules.nixos.access =
    {
      pkgs,
      lib,
      ...
    }:

    {
      security.doas = {
        enable = true;
        extraRules = [
          {
            groups = [ "wheel" ];
            keepEnv = false;
            persist = true;
            runAs = "root";
          }
          {
            groups = [ "wheel" ];
            keepEnv = false;
            noPass = true;
            cmd = lib.getExe pkgs.nh;
            runAs = "root";
          }
        ];
      };
    };
}
