{ inputs, ... }:

{
  flake-file.inputs.llm-agents = {
    url = "github:numtide/llm-agents.nix";
  };

  den.aspects.ai = {
    nixos =
      {
        inputs',
        pkgs,
        ...
      }:
      let
        agents = inputs'.llm-agents.packages;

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
        local.binaryCaches.llm-agents = {
          url = "https://cache.numtide.com";
          publicKey = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
        };

        environment.systemPackages = [
          agents.antigravity-cli
          agents.antigravity-hub
          agents.claude-code
          claudeDs
          pkgs.ripgrep
        ];
      };

    hjem =
      { pkgs, theme, ... }:
      let
        jsonFmt = pkgs.formats.json { };
      in
      {
        files = {
          ".gemini/config/plugins/carbonfox-theme/plugin.json" = {
            type = "copy";
            permissions = "0644";
            generator = jsonFmt.generate "antigravity-carbonfox-plugin.json";
            value = {
              name = "carbonfox-theme";
              displayName = "Carbonfox";
              description = "Carbonfox dark theme generated from the NixOS system palette.";
            };
          };

          ".gemini/config/plugins/carbonfox-theme/themes/carbonfox.json" = {
            type = "copy";
            permissions = "0644";
            generator = jsonFmt.generate "antigravity-carbonfox-theme.json";
            value = {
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
          };
        };
      };
  };
}
