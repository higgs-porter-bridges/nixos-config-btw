{
  den.aspects.zathura = {
    nixos =
      { wrap, ... }:
      {
        themix.targets.zathura = {
          enable = true;
          mode = "wrapper";
        };

        environment.systemPackages = [
          (wrap "zathura" {
            settings = {
              adjust-open = "best-fit";
              pages-per-row = 1;

              scroll-page-aware = true;
              scroll-full-overlap = 0.01;
              scroll-step = 50;

              recolor-reverse-video = true;
              recolor-keephue = true;
              render-loading = false;
            };

            extraConfig = "unmap f";

            mappings = {
              "i" = "recolor";
              "f" = "toggle_fullscreen";
              "[fullscreen] f" = "toggle_fullscreen";
            };
          })
        ];
      };

    hjem.xdg.mime-apps.default-applications = {
      "application/pdf" = "org.pwmt.zathura.desktop";
    };
  };
}
