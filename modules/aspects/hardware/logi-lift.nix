{
  flake.modules.nixos.logi-lift = {
    hardware.logitech.wireless.enable = true;

    services.logiops = {
      enable = true;
      config = {
        devices = [
          {
            name = "LIFT VERTICAL ERGONOMIC MOUSE";
            dpi = 800; # Range: 400 to 4000 (in increments of 100)
            hiresscroll = {
              hires = true;
              invert = false;
              target = false;
            };
            buttons = [
              {
                cid = 253; # 0x00fd (top DPI cycle button)
                action = {
                  type = "CycleDPI";
                  dpis = [
                    100
                    200
                    400
                    800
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
