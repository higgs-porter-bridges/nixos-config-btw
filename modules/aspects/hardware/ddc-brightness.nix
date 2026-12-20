{
  flake-file.inputs.raito = {
    url = "github:higgs-porter-bridges/raito";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.ddc-brightness.nixos =
    { inputs', ... }:
    {
      hardware.i2c.enable = true;

      environment.systemPackages = [
        inputs'.raito.packages.default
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
