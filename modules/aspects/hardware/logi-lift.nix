{
  den.aspects.logi-lift.nixos = {
    # Temporary workaround for nixpkgs-unstable: flit-core 4.2.0 violates
    # hid-parser's `flit_core<4` upper bound (needed by solaar/logitech-udev-rules).
    nixpkgs.overlays = [
      (_: prev: {
        pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
          (_: pyPrev: {
            hid-parser = pyPrev.hid-parser.overridePythonAttrs (old: {
              postPatch = (old.postPatch or "") + ''
                substituteInPlace pyproject.toml --replace-fail "flit_core >=3.2,<4" "flit_core >=3.2"
              '';
            });
          })
        ];
      })
    ];

    # Installs solaar CLI/GUI for pairing/battery inspection and enables
    # hardware.logitech.wireless udev rules; userService stays off to avoid
    # conflicting with logid.service.
    programs.solaar.enable = true;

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
                    400
                    600
                    800
                    1000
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
