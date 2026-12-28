{
  den.aspects.gnome.nixos =
    { pkgs, ... }:
    {
      services = {
        displayManager.gdm.enable = true;
        desktopManager.gnome.enable = true;
        orca.enable = false;

        gnome = {
          core-apps.enable = false;
          core-developer-tools.enable = false;
          games.enable = false;
          gnome-initial-setup.enable = false;
          gnome-software.enable = false;
        };
      };

      environment.systemPackages = with pkgs; [
        gnome-console
        gnome-text-editor
        loupe
        nautilus
      ];
    };
}
