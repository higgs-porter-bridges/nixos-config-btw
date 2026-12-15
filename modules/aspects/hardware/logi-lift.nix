{
  flake.modules.nixos.logi-lift = {
    # Enables udev rules and logitech wireless support
    hardware.logitech.wireless.enable = true;

    services.logiops = {
      enable = true;
      config = {
        devices = [
          {
            # Depending on your model, this is usually:
            # "LIFT VERTICAL ERGONOMIC MOUSE" or "LIFT For Business"
            name = "LIFT VERTICAL ERGONOMIC MOUSE";
            dpi = 1600; # Range: 400 to 4000 (in increments of 100)
            hiresscroll = {
              hires = true;
              invert = false;
              target = false;
            };
            # Optional: remap top DPI button (0x00fd) or side buttons (0x0053, 0x0056)
            buttons = [
              {
                cid = 253; # 0x00fd (top DPI cycle button)
                action = {
                  type = "CycleDPI";
                  dpis = [
                    200
                    400
                    800
                    1600
                  ];
                };
              }
            ];
          }
        ];
      };
    };
  };
}
