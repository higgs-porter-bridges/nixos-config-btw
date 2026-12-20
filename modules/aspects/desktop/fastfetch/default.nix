{
  flake.modules.nixos.fastfetch =
    { wrap, ... }:
    {
      environment.systemPackages = [
        (wrap "fastfetch" {
          "config.jsonc".path = "${./config.jsonc}";
        })
      ];

      local.wrappers.zsh.settings.shellAliases.ff = "fastfetch";
    };
}
