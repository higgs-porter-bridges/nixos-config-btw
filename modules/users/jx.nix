{ den, lib, ... }:

let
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
in
{
  den.aspects.jx = {
    includes = [
      den.batteries.primary-user

      (
        { user, ... }:
        let
          homeDir = "/home/${user.userName}";
          userDirs = lib.mapAttrs (_: rel: "${homeDir}/${rel}/") userDirRelPaths;
        in
        {
          user =
            { osConfig, ... }:
            {
              description = user.description;
              initialPassword = "honda nsx";
              shell = lib.mkIf osConfig.programs.zsh.enable osConfig.programs.zsh.package;
            };

          hjem = {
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

          provides.to-hosts.nixos.environment.variables = userDirs // {
            NH_FLAKE = user.flakeDir;
            NH_OS_FLAKE = user.flakeDir;
          };
        }
      )
    ];
  };
}
