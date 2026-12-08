{
  flake.modules.nixos.performance =
    { config, pkgs, ... }:
    {
      programs.gamemode = {
        enable = true;
        enableRenice = true;
        settings.general = {
          desiredgov = "performance";
          renice = 10;
        };
      };

      users.users.${config.local.user.name}.extraGroups = [ "gamemode" ];

      environment.systemPackages = with pkgs; [
        mangohud
        vulkan-tools
      ];
    };
}
