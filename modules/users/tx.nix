{ den, lib, ... }:

{
  den.aspects.tx = {
    includes = [
      den.batteries.primary-user

      (
        { user, ... }:
        {
          user =
            { osConfig, ... }:
            {
              description = user.description;
              initialPassword = "changeme";
              shell = lib.mkIf osConfig.programs.zsh.enable osConfig.programs.zsh.package;
            };

          provides.to-hosts.nixos.environment.variables = {
            NH_FLAKE = user.flakeDir;
            NH_OS_FLAKE = user.flakeDir;
          };
        }
      )
    ];
  };
}
