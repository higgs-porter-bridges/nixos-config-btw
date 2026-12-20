{
  den.aspects.performance = {
    nixos =
      { pkgs, ... }:
      {
        programs.gamemode = {
          enable = true;
          enableRenice = true;
          settings.general = {
            desiredgov = "performance";
            renice = 10;
          };
        };

        environment.systemPackages = with pkgs; [
          mangohud
          vulkan-tools
        ];
      };

    user.extraGroups = [ "gamemode" ];
  };
}
