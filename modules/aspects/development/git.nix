{ inputs, ... }:

{
  den.aspects.git = {
    includes = [
      (
        { user, ... }:
        {
          nixos =
            {
              pkgs,
              lib,
              theme,
              wrap,
              ...
            }:
            let
              yamlFmt = pkgs.formats.yaml { };
              lazygitConfig = yamlFmt.generate "lazygit-config.yml" {
                gui = {
                  nerdFontsVersion = "3";
                  border = "rounded";
                  theme = {
                    activeBorderColor = [
                      theme.colors.accent
                      "bold"
                    ];
                    inactiveBorderColor = [ theme.colors.border ];
                    searchingActiveBorderColor = [
                      theme.colors.magenta
                      "bold"
                    ];
                    optionsTextColor = [ theme.colors.accent ];
                    selectedLineBgColor = [ theme.colors.selection ];
                    cherryPickedCommitFgColor = [ theme.colors.accent ];
                    cherryPickedCommitBgColor = [ theme.colors.surface ];
                    unstagedChangesColor = [ theme.colors.red ];
                    defaultFgColor = [ theme.colors.foreground ];
                  };
                };
                git.diffRenderers = [
                  {
                    colorArg = "always";
                    command = "${lib.getExe pkgs.delta} --dark --paging=never --line-numbers --hyperlinks --hyperlinks-file-link-format=\"lazygit-edit://{path}:{line}\"";
                  }
                  {
                    colorArg = "always";
                    command = "${lib.getExe pkgs.delta} --dark --paging=never --side-by-side --line-numbers --hyperlinks --hyperlinks-file-link-format=\"lazygit-edit://{path}:{line}\"";
                  }
                ];
              };

              lazygit = inputs.wrappers.lib.wrapPackage {
                inherit pkgs;
                package = pkgs.lazygit;
                env.LG_CONFIG_FILE = toString lazygitConfig;
              };

              git = wrap "git" {
                settings = {
                  user = {
                    email = user.email;
                    name = user.fullName;
                  };
                  safe.directory = "${user.flakeDir}/";

                  core = {
                    compression = 9;
                    editor = "nvim";
                    pager = lib.getExe pkgs.delta;
                    whitespace = "error";
                    preloadindex = true;
                  };

                  interactive = {
                    diffFilter = "${pkgs.delta}/bin/delta --color-only";
                  };

                  advice = {
                    addEmptyPathSpec = false;
                    pushNonFastForward = false;
                    statusHints = false;
                  };

                  merge = {
                    conflictStyle = "zdiff3";
                    ff = false;
                  };

                  status = {
                    submoduleSummary = true;
                    branch = true;
                    showStash = true;
                    showUntrackedFiles = "all";
                  };

                  push = {
                    autoSetupRemote = true;
                    default = "current";
                    followTags = true;
                  };

                  pull = {
                    default = "current";
                    rebase = true;
                  };

                  rebase = {
                    autoStash = true;
                    missingCommitsCheck = "warn";
                  };

                  log = {
                    abbrevCommit = true;
                    graphColors = "blue,yellow,cyan,magenta,green,red";
                  };

                  alias = {
                    d = "!lumen diff";
                    stat = "status -sb";
                    graph = "log --graph --all --pretty=format:'%C(magenta)%h %C(white) %an %ar%C(auto) %D%n%s%n'";
                    amend = "commit -S --amend";
                    blame = "blame -w -C -C -C";
                    maid = "fetch --force --refetch --prune --prune-tags -j6 --progress --all";
                    remaster = "!git switch master && git pull -j8";
                  };

                  init = {
                    defaultBranch = "master";
                  };

                  rerere = {
                    enabled = true;
                  };

                  branch = {
                    sort = "-committerdate";
                  };
                };
              };
            in
            {
              environment.systemPackages = [
                pkgs.delta
                pkgs.gh
                pkgs.lumen
                git
                lazygit
              ];

              local.wrappers.zsh.settings.shellAliases = {
                gd = "lumen diff";
                lg = "lazygit";
              };
            };
        }
      )
    ];
  };
}
