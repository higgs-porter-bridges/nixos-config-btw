{
  den.aspects.amd-gpu.nixos = {
    services.lact.enable = true;

    hardware.amdgpu = {
      initrd.enable = true;
      opencl.enable = true;
      overdrive.enable = true;
    };

    local.wrappers.mpv.flags."--hwdec" = "vaapi";
  };
}
