{
  den.aspects.zsh = {
    nixos =
      {
        pkgs,
        wrap,
        ...
      }:
      let
        starship = wrap "starship" {
          settings = {
            add_newline = true;
            format = "$directory$git_branch$git_status$line_break$character";
            right_format = "$status$cmd_duration$nix_shell";

            character = {
              success_symbol = "[❯](bold accent)";
              error_symbol = "[❯](bold red)";
              vimcmd_symbol = "[❮](bold accent)";
              vimcmd_visual_symbol = "[V](bold accent)";
              vimcmd_replace_one_symbol = "[▶](bold accent)";
              vimcmd_replace_symbol = "[▶](bold accent)";
            };

            directory = {
              style = "bold accent";
              truncation_length = 3;
              truncate_to_repo = true;
              read_only = " 󰌾";
              read_only_style = "red";
            };

            git_branch = {
              symbol = " ";
              format = "on [$symbol$branch]($style) ";
              style = "accent";
              truncation_length = 32;
            };

            git_status = {
              format = "([$all_status$ahead_behind]($style) )";
              style = "yellow";
              ahead = "⇡\${count}";
              behind = "⇣\${count}";
              diverged = "⇡\${ahead_count}⇣\${behind_count}";
              conflicted = "~\${count}";
              staged = "+\${count}";
              modified = "!\${count}";
              untracked = "?\${count}";
              stashed = "*\${count}";
              deleted = "✘\${count}";
            };

            status = {
              disabled = false;
              format = "[$symbol$status]($style) ";
              symbol = "✘ ";
              style = "red";
            };

            cmd_duration = {
              min_time = 3000;
              format = "took [$duration]($style) ";
              style = "yellow";
            };

            nix_shell = {
              symbol = " ";
              format = "[$symbol$state]($style)";
              style = "accent";
            };
          };
        };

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
              starship = {
                enable = true;
                package = starship;
              };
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
              flake-update = "nix flake update";
              system-update = "flake-update && nh os switch --keep-going";
              qsr = "systemctl --user restart kiri";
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
          '';
        };
      in
      {
        themix.targets.starship = {
          enable = true;
          mode = "wrapper";
        };

        environment.systemPackages = [
          pkgs.eza
          pkgs.fzf
          pkgs.zoxide
          starship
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
