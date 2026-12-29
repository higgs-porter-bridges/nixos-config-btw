{ inputs, ... }:

{
  flake-file.inputs = {
    iets = {
      url = "github:numtide/iets";
    };
  };

  den.aspects.nix = {
    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        tomlFormat = pkgs.formats.toml { };
      in
      {
        imports = [
          inputs.iets.nixosModules.default
        ];

        options.local = {
          binaryCaches = lib.mkOption {
            type = lib.types.attrsOf (
              lib.types.submodule {
                options = {
                  url = lib.mkOption {
                    type = lib.types.str;
                    description = "Substituter URL.";
                  };
                  publicKey = lib.mkOption {
                    type = lib.types.str;
                    description = "Trusted public key for this substituter.";
                  };
                };
              }
            );
            default = { };
            description = "Binary-cached flake inputs; wires extra-substituters and trusted public keys.";
          };

          iets.settings = lib.mkOption {
            type = tomlFormat.type;
            default = { };
            description = "User-level iets.toml settings deployed via hjem.";
          };
        };

        config = {
          nixpkgs.config.allowUnfree = true;

          local.binaryCaches.iets = {
            url = "https://cache.numtide.com";
            publicKey = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
          };

          iets.classic = {
            enable = true;
            nix = pkgs.nixVersions.latest;
          };

          local.iets.settings = {
            workers = lib.mkDefault 4;
            cache = lib.mkDefault true;
            provenance = lib.mkDefault true;
            fix-hashes = lib.mkDefault "ask";
            shell-gc-root = lib.mkDefault true;
            build-gc-root = lib.mkDefault true;
          };

          nix = {
            channel.enable = false;
            settings = {
              experimental-features = [
                "nix-command"
                "flakes"
                "auto-allocate-uids"
                "pipe-operators"
              ];

              auto-optimise-store = true;
              keep-going = true;
              warn-dirty = false;
              accept-flake-config = false;
              use-xdg-base-directories = true;
              max-jobs = lib.mkDefault 1;
              cores = lib.mkDefault 6;

              extra-substituters = lib.unique (lib.mapAttrsToList (_: c: c.url) config.local.binaryCaches);
              extra-trusted-public-keys = lib.unique (
                lib.mapAttrsToList (_: c: c.publicKey) config.local.binaryCaches
              );
            };

          };

          programs.nh = {
            enable = true;
            clean = {
              enable = true;
              extraArgs = "--keep 5 --keep-since 7d";
            };
          };
        };
      };

    hjem =
      { osConfig, pkgs, ... }:
      let
        tomlFormat = pkgs.formats.toml { };
      in
      {
        xdg.config.files."iets/iets.toml".source =
          tomlFormat.generate "iets.toml" osConfig.local.iets.settings;
      };
  };
}
