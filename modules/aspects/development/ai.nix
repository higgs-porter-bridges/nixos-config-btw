{ inputs, ... }:

{
  flake-file.inputs.llm-agents = {
    url = "github:numtide/llm-agents.nix";
  };

  flake.modules.nixos.ai =
    { pkgs, ... }:
    let
      agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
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

      environment.systemPackages = [
        agents.antigravity-cli
        agents.antigravity-hub
        agents.claude-code
        claudeDs
        pkgs.ripgrep
      ];
    };
}
