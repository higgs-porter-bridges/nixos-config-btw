{ inputs, ... }:

{
  flake-file.inputs.raito = {
    url = "github:higgs-porter-bridges/raito";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.modules.nixos.ddc-brightness =
    { pkgs, ... }:
    {
      hardware.i2c.enable = true;

      environment.systemPackages = [
        inputs.raito.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];

      local.wrappers.niri.settings.binds = {
        XF86MonBrightnessUp = {
          _attrs.allow-when-locked = true;
          spawn = [
            "raito"
            "set"
            "+10"
          ];
        };
        XF86MonBrightnessDown = {
          _attrs.allow-when-locked = true;
          spawn = [
            "raito"
            "set"
            "-10"
          ];
        };
      };
    };
}
