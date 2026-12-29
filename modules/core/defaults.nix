{ den, lib, ... }:

{
  # Extend den user entities with metadata shared across aspects and enable both
  # OS-level `user` and `hjem` classes by default.
  den.schema.user = {
    classes = lib.mkDefault [
      "user"
      "hjem"
    ];

    imports = [
      (
        { config, ... }:
        {
          options = {
            description = lib.mkOption {
              type = lib.types.str;
              default = "";
              description = "User account description (GECOS).";
            };

            fullName = lib.mkOption {
              type = lib.types.str;
              default = "";
              description = "Full name for Git and similar tools.";
            };

            email = lib.mkOption {
              type = lib.types.str;
              default = "";
              description = "Email address for Git and similar tools.";
            };

            flakeDir = lib.mkOption {
              type = lib.types.str;
              default = "/home/${config.userName}/config";
              description = "Path to this NixOS flake repository.";
            };
          };
        }
      )
    ];
  };

  # Allow users' `provides.to-hosts` (e.g. session environment variables) to flow
  # cleanly onto the hosts they live on.
  den.schema.host.includes = [
    den.batteries.mutual-provider
  ];

  # Global defaults applied across every host and user entity.
  den.default = {
    includes = [
      den.batteries.hostname
      den.batteries.define-user
      den.batteries.inputs'
      den.batteries.self'
      den.batteries.host-aspects

      den.aspects.theme
      den.aspects.wrappers

      # Enable clobberByDefault on hosts that have at least one hjem user.
      (
        { host, ... }:
        lib.optionalAttrs ((host.hjem.enable or false) && host ? class) {
          ${host.class}.hjem.clobberByDefault = lib.mkDefault true;
        }
      )

      # Shared user baseline: account description, zsh login shell, and nh flake path.
      (
        { user, ... }:
        {
          user =
            { osConfig, ... }:
            {
              description = lib.mkDefault user.description;
              shell = lib.mkIf osConfig.programs.zsh.enable (lib.mkDefault osConfig.programs.zsh.package);
            };

          provides.to-hosts.nixos.environment.variables = {
            NH_FLAKE = lib.mkDefault user.flakeDir;
            NH_OS_FLAKE = lib.mkDefault user.flakeDir;
          };
        }
      )
    ];

    hjem.enable = lib.mkDefault true;
  };
}
