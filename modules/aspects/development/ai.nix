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
      in
      {
        local.binaryCaches.llm-agents = {
          url = "https://cache.numtide.com";
          publicKey = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
        };

        themix.targets.antigravity.enable = true;

        environment.systemPackages = [
          agents.antigravity-cli
          agents.antigravity-hub
          pkgs.ripgrep
        ];
      };
  };
}
