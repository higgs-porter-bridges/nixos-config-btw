{
  den.aspects.zsh = {
    nixos =
      {
        pkgs,
        wrap,
        ...
      }:
      let
        zsh = wrap "zsh" {
          settings = {
            env = { };

            completion = {
              enable = true;
              init = "autoload -U compinit && compinit -D";
            };

            autoSuggestions = {
              enable = true;
              strategy = [ "history" ];
            };

            integrations = {
              fzf.enable = true;
              zoxide = {
                enable = true;
                flags = [ "--cmd cd" ];
              };
            };

            history = {
              append = true;
              expireDupsFirst = true;
              findNoDups = true;
              ignoreAllDups = true;
              ignoreDups = true;
              ignoreSpace = true;
              file = "$HOME/.config/zsh/hist";
              save = 10000;
              saveNoDups = true;
              share = true;
              size = 10000;
            };

            shellAliases = {
              ls = "eza --icons --group-directories-first --oneline";
              nh-os-switch = "nh os switch --hostname loki --max-jobs 12 --cores 12 --keep-going";
              flake-update = "nix flake update && auto-follow -i";
              system-update = "flake-update && nh-os-switch";
              qsr = "systemctl --user restart quickshell";
            };
          };

          extraRC = ''
            bindkey '^H' backward-kill-word
            bindkey '^[[3;5~' kill-word
            bindkey "^[[1;5C" forward-word
            bindkey "^[[1;5D" backward-word

            nix-run-cwd() {
              [[ -n $BUFFER ]] && zle push-line
              BUFFER="nix run ."
              zle accept-line
            }
            zle -N nix-run-cwd
            bindkey -r '^N'
            bindkey '^N' nix-run-cwd

            source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
            source ${./p10k.zsh}
          '';
        };
      in
      {
        environment.systemPackages = with pkgs; [
          eza
          fzf
          zoxide
          zsh-powerlevel10k
        ];

        programs.zsh = {
          enable = true;
          package = zsh;
          enableGlobalCompInit = false;
        };
      };

    hjem.xdg.config.files."zsh" = {
      type = "directory";
      permissions = "0755";
    };
  };
}
