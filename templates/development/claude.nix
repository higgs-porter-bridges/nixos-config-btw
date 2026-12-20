{ inputs, ... }:

{
  flake-file.inputs.llm-agents = {
    url = "github:numtide/llm-agents.nix";
  };

  den.aspects.claude.nixos =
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
        agents.claude-code
        claudeDs
      ];
    };
}
