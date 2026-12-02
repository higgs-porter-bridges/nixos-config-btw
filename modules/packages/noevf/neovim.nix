{ pkgs, ... }:

{
  vim = {
    extraPackages = [
      pkgs.ripgrep
      pkgs.tree-sitter
    ];

    viAlias = false;
    vimAlias = true;

    clipboard = {
      enable = true;
      registers = "unnamedplus";
      providers.wl-copy = {
        enable = true;
        package = pkgs.wl-clipboard-rs;
      };
    };
  };
}
