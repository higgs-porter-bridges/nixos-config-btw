{
  den.aspects.ghostty.nixos =
    { wrap, ... }:
    {
      themix.targets.ghostty.enable = true;

      environment.systemPackages = [
        (wrap "ghostty" {
          settings = {
            confirm-close-surface = false;
            quit-after-last-window-closed = false;
            window-padding-x = 20;
            window-padding-y = 20;
            window-padding-balance = true;
            window-padding-color = "extend-always";
          };
        })
      ];
    };
}
