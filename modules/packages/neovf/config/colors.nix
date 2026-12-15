{ lib, pkgs, ... }:
{
  vim = {
    # Nightfox is not in this nvf version's built-in theme registry.
    theme.enable = false;
    startPlugins = [
      # Workaround nixpkgs/neovim 0.13 require-check failure on nightfox's non-Neovim vim shim.
      (pkgs.vimPlugins.nightfox-nvim.overrideAttrs {
        nvimSkipModules = [ "nightfox.lib.vim.init" ];
      })
    ];
    luaConfigRC.theme = lib.nvim.dag.entryBefore [ "pluginConfigs" "lazyConfigs" ] ''
      require("nightfox").setup({ options = { transparent = true } })
      vim.cmd.colorscheme("carbonfox")
    '';
  };
}
