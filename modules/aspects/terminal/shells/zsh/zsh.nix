{ inputs, ... }:

{
  flake.modules.nixos.zsh =
    { config, pkgs, ... }:
    let
      zsh =
        (inputs.wrappers.wrapperModules.zsh.apply {
          inherit pkgs;
          imports = [
            (config.local.wrappers.zsh or { })
          ];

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
            };
          };

          extraRC = ''
            mkdir -p "$HOME/.config/zsh"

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
        }).wrapper;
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
}
