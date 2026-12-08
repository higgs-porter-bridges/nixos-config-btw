{
  flake.modules.nixos.core-user =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      user = config.local.user;
      homeDir = user.home;
      userDirs = {
        XDG_DESKTOP_DIR = "${homeDir}/user/xdg/desktop/";
        XDG_DOCUMENTS_DIR = "${homeDir}/user/docs/";
        XDG_DOWNLOAD_DIR = "${homeDir}/user/dl/";
        XDG_MUSIC_DIR = "${homeDir}/user/media/music/";
        XDG_PICTURES_DIR = "${homeDir}/user/media/pics/";
        XDG_PROJECTS_DIR = "${homeDir}/user/xdg/projects/";
        XDG_PUBLICSHARE_DIR = "${homeDir}/user/xdg/public/";
        XDG_TEMPLATES_DIR = "${homeDir}/user/xdg/templates/";
        XDG_VIDEOS_DIR = "${homeDir}/user/media/vids/";
      };
      userDirsFile = pkgs.writeText "user-dirs.dirs" (
        lib.generators.toKeyValue { } (lib.mapAttrs (_: path: ''"${path}"'') userDirs)
      );
      userDirsConf = pkgs.writeText "user-dirs.conf" "enabled=False\n";
    in
    {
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

        systemd.user.tmpfiles.users.${user.name}.rules = [
          "d %h/.config 0755 - - -"
          "L+ %h/.config/user-dirs.dirs - - - - ${userDirsFile}"
          "L+ %h/.config/user-dirs.conf - - - - ${userDirsConf}"
        ]
        ++ map (path: "d ${path} 0755 - - -") (lib.attrValues userDirs);

        environment.variables = userDirs // {
          NH_FLAKE = user.flakeDir;
          NH_OS_FLAKE = user.flakeDir;
        };
      };
    };
}
