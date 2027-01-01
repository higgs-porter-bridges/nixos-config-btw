# DO-NOT-EDIT. This file was auto-generated using github:denful/flake-file.
# Use `nix run .#write-flake` to regenerate it.
{
  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } ./modules;

  inputs = {
    aula-f75 = {
      url = "github:higgs-porter-bridges/aula-f75-vial";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    den.url = "github:denful/den";
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-file.url = "github:denful/flake-file";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    helium-browser = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    iets.url = "github:numtide/iets";
    import-tree.url = "github:denful/import-tree";
    kiri = {
      url = "github:higgs-porter-bridges/kiri";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    mpv-youtube-layout = {
      url = "github:Camren584/mpv-youtube-layout";
      flake = false;
    };
    neovim-orthos = {
      url = "github:higgs-porter-bridges/neovim-orthos";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        wrappers.follows = "wrappers";
      };
    };
    niri = {
      url = "github:niri-wm/niri";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    raito = {
      url = "github:higgs-porter-bridges/raito";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    self.submodules = true;
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    strata = {
      url = "github:higgs-porter-bridges/strata/feat/minimal-package";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    themix = {
      url = "github:higgs-porter-bridges/themix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    wrappers = {
      url = "github:lassulus/wrappers";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
