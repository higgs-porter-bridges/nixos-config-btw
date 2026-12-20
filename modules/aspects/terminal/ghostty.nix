{
  flake.modules.nixos.ghostty =
    {
      pkgs,
      theme,
      wrap,
      ...
    }:
    {
      fonts.packages = [ pkgs.nerd-fonts.hasklug ];

      environment.systemPackages = [
        (wrap "ghostty" {
          settings = {
            theme = theme.ghostty;
            background-opacity = 0.65;
            confirm-close-surface = false;
            font-family = "Hasklug Nerd Font";
            quit-after-last-window-closed = false;
            window-padding-x = 20;
            window-padding-y = 20;
          };
        })
      ];
    };
}
