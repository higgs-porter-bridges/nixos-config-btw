{
  den.aspects.gigabyte-b650m.nixos =
    { config, pkgs, ... }:
    {
      boot = {
        extraModulePackages = [ config.boot.kernelPackages.it87 ];
        kernelModules = [ "it87" ];
        # Allow it87 and i2c-piix4 access alongside Gigabyte's ACPI SMBus OpRegion.
        kernelParams = [ "acpi_enforce_resources=lax" ];
      };

      services.hardware.openrgb = {
        enable = true;
        motherboard = "amd";
      };

      environment.systemPackages = [ pkgs.lm_sensors ];
    };
}
