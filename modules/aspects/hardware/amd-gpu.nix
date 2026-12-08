{
  flake.modules.nixos.amd-gpu = {
    services.lact.enable = true;
    hardware.amdgpu.overdrive.enable = true;

    local.wrappers.mpv.flags."--hwdec" = "vaapi";
  };
}
