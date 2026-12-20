{ inputs, ... }:

{
  flake.modules.nixos.core-user =
    {
      config,
      lib,
      ...
    }:
    let
      user = config.local.user;
      homeDir = user.home;
      userDirRelPaths = {
        XDG_DESKTOP_DIR = "user/xdg/desktop";
        XDG_DOCUMENTS_DIR = "user/docs";
        XDG_DOWNLOAD_DIR = "user/dl";
        XDG_MUSIC_DIR = "user/media/music";
        XDG_PICTURES_DIR = "user/media/pics";
        XDG_PROJECTS_DIR = "user/xdg/projects";
        XDG_PUBLICSHARE_DIR = "user/xdg/public";
        XDG_TEMPLATES_DIR = "user/xdg/templates";
        XDG_VIDEOS_DIR = "user/media/vids";
      };
      userDirs = lib.mapAttrs (_: rel: "${homeDir}/${rel}/") userDirRelPaths;
    in
    {
      imports = [
        inputs.hjem.nixosModules.default
      ];

      options.local.user = {
        name = lib.mkOption {
          type = lib.types.str;
          default = "jx";
          description = "Primary login username.";
        };

        description = lib.mkOption {
          type = lib.types.str;
          default = "usual main user";
          description = "Account description (GECOS).";
        };

        fullName = lib.mkOption {
          type = lib.types.str;
          default = "Jovan Djokic-Sumarac";
          description = "Full name for Git and similar tools.";
        };

        email = lib.mkOption {
          type = lib.types.str;
          default = "sumarac@protonmail.com";
          description = "Email address for Git and similar tools.";
        };

        home = lib.mkOption {
          type = lib.types.str;
          default = "/home/${user.name}";
          description = "Home directory path.";
        };

        flakeDir = lib.mkOption {
          type = lib.types.str;
          default = "${homeDir}/config";
          description = "Path to this NixOS flake repository.";
        };
      };

      config = {
        users.users.${user.name} = {
          inherit (user) description home;
          initialPassword = "honda nsx";
          isNormalUser = true;
          shell = lib.mkIf config.programs.zsh.enable config.programs.zsh.package;
          extraGroups = [
            "wheel"
          ];
        };

        hjem = {
          clobberByDefault = true;
          users.${user.name} = {
            enable = true;
            files = lib.genAttrs (lib.attrValues userDirRelPaths) (_: {
              type = "directory";
              permissions = "0755";
            });
            xdg.config.files = {
              "user-dirs.dirs".text = lib.generators.toKeyValue { } (
                lib.mapAttrs (_: path: ''"${path}"'') userDirs
              );
              "user-dirs.conf".text = "enabled=False\n";
            };
          };
        };

        environment.variables = userDirs // {
          NH_FLAKE = user.flakeDir;
          NH_OS_FLAKE = user.flakeDir;
        };
      };
    };
}
