{
  den.aspects.performance = {
    nixos =
      { pkgs, ... }:
      {
        boot.kernel.sysctl."kernel.split_lock_mitigate" = 0;

        services.scx-loader = {
          enable = true;
          config.default_sched = "scx_lavd";
        };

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
