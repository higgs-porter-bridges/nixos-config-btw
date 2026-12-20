{
  den.aspects.terminal-tools.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        bitwarden-cli
        btop
        btrfs-progs
        exfat
        fastfetch
        gitfetch
        gnutar
        killall
        libarchive
        nix-search-tv
        tealdeer
        tree
        unzip
        xdg-user-dirs
      ];

      local.wrappers.zsh.settings.shellAliases.ns =
        "nix-search-tv print | fzf --preview 'nix-search-tv preview {}' --scheme history";
    };
}
