{
  den.aspects.amd-cpu.nixos =
    { config, lib, ... }:
    {
      hardware.cpu.amd = {
        ryzen-smu.enable = true;
        updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
      };
    };
}
