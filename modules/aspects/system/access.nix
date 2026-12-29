{
  den.aspects.access.nixos =
    {
      pkgs,
      lib,
      ...
    }:
    {
      security = {
        sudo.enable = false;

        doas = {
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
    };
}
