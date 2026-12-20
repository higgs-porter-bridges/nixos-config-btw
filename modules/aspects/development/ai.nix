{ inputs, ... }:

{
  flake-file.inputs.llm-agents = {
    url = "github:numtide/llm-agents.nix";
  };

  flake.modules.nixos.ai =
    {
      config,
      pkgs,
      theme,
      ...
    }:
    let
      agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      jsonFmt = pkgs.formats.json { };

      carbonfoxPluginJson = jsonFmt.generate "antigravity-carbonfox-plugin.json" {
        name = "carbonfox-theme";
        displayName = "Carbonfox";
        description = "Carbonfox dark theme generated from the NixOS system palette.";
      };

      carbonfoxThemeJson = jsonFmt.generate "antigravity-carbonfox-theme.json" {
        id = "carbonfox";
        label = "Carbonfox";
        mode = "dark";
        seeds = {
          background = theme.colors.bg1;
          foreground = theme.colors.fg1;
          primary = theme.colors.accent;
          primaryForeground = theme.colors.bg0;
          codeForeground = theme.colors.cyan;

          sidebar = theme.colors.bg0;
          card = theme.colors.bg2;
          homeGlow = "${theme.colors.accent}22";
          border = "${theme.colors.bg4}55";
          cardBorder = "${theme.colors.bg4}77";
          sidebarStrong = theme.colors.bg0;
          cardStrong = theme.colors.bg2;
          borderStrong = "${theme.colors.bg4}aa";
          cardBorderStrong = "${theme.colors.bg4}cc";
          link = theme.colors.blue;
          success = theme.colors.green;
          warning = theme.colors.orange;
          error = theme.colors.red;
        };
        syntax = {
          comment = theme.colors.fg3;
          punctuation = theme.colors.fg2;
          property = theme.colors.cyan;
          deleted = theme.colors.red;
          inserted = theme.colors.green;
          tag = theme.colors.pink;
          constant = theme.colors.orange;
          number = theme.colors.orange;
          string = theme.colors.green;
          attrName = theme.colors.cyan;
          builtin = theme.colors.cyan;
          operator = theme.colors.fg2;
          variable = theme.colors.fg1;
          attrValue = theme.colors.green;
          keyword = theme.colors.magenta;
          function = theme.colors.blue;
          className = theme.colors.yellow;
          regex = theme.colors.pink;
        };
      };

      claudeDs = inputs.wrappers.lib.wrapPackage {
        inherit pkgs;
        package = agents.claude-code;
        binName = "claude-ds";

        env = {
          ANTHROPIC_BASE_URL = "https://api.deepseek.com/anthropic";
          ANTHROPIC_MODEL = "deepseek-flash[1m]";
          ANTHROPIC_DEFAULT_OPUS_MODEL = "deepseek-flash[1m]";
          ANTHROPIC_DEFAULT_SONNET_MODEL = "deepseek-flash[1m]";
          ANTHROPIC_DEFAULT_HAIKU_MODEL = "deepseek-flash";

          CLAUDE_CODE_SUBAGENT_MODEL = "deepseek-flash";
          CLAUDE_CODE_EFFORT_LEVEL = "max";
          CLAUDE_CODE_AUTO_COMPACT_WINDOW = "786432";
        };
      };
    in
    {
      nix.settings = {
        extra-substituters = [ "https://cache.numtide.com" ];
        extra-trusted-public-keys = [
          "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        ];
      };

      local.wrappers.auto-follow.flags."--ignore" = [ "llm-agents" ];

      environment.systemPackages = [
        agents.antigravity-cli
        agents.antigravity-hub
        agents.claude-code
        claudeDs
        pkgs.ripgrep
      ];

      systemd.user.tmpfiles.users.${config.local.user.name}.rules = [
        "d %h/.gemini/config/plugins/carbonfox-theme/themes 0755 - - -"
        "C+ %h/.gemini/config/plugins/carbonfox-theme/plugin.json 0644 - - - ${carbonfoxPluginJson}"
        "C+ %h/.gemini/config/plugins/carbonfox-theme/themes/carbonfox.json 0644 - - - ${carbonfoxThemeJson}"
      ];
    };
}
