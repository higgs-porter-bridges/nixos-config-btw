{ inputs, ... }:

{
  flake-file.inputs.spicetify-nix = {
    url = "github:Gerg-L/spicetify-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.spotify.nixos =
    { inputs', ... }:
    {
      imports = [
        inputs.spicetify-nix.nixosModules.default
      ];

      themix.targets.spicetify.enable = true;

      programs.spicetify =
        let
          spicePkgs = inputs'.spicetify-nix.legacyPackages;
        in
        {
          enable = true;

          enabledExtensions = with spicePkgs.extensions; [
            aiBandBlocker
            spicyLyrics
            coverAmbience
            hidePodcasts
            keyboardShortcut
            loopyLoop
            powerBar
            romajiConvert
            sectionMarker
            shuffle
          ];
          enabledCustomApps = with spicePkgs.apps; [
            newReleases
            ncsVisualizer
          ];
          enabledSnippets = with spicePkgs.snippets; [
            pointer
          ];

          # Use Spicetify's stock layout with the themix color scheme.
          theme = spicePkgs.themes.default;
        };
    };
}
