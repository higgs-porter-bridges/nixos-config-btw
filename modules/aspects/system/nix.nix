{ inputs, ... }:

{
  flake-file.inputs = {
    determinate = {
      url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
    };

    nix-auto-follow = {
      url = "github:fzakaria/nix-auto-follow";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  flake.modules.nixos.nix =
    {
      config,
      lib,
      pkgs,
      system,
      wrapCustom,
      ...
    }:
    let
      autoFollowModule = inputs.wrappers.lib.wrapModule {
        package = inputs.nix-auto-follow.packages.${system}.default;
      };
      autoFollow = wrapCustom "auto-follow" autoFollowModule { };
    in
    {
      imports = [
        inputs.determinate.nixosModules.default
      ];

      options.local.binaryCaches = lib.mkOption {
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
        description = "Binary-cached flake inputs; wires extra-substituters, trusted keys, and auto-follow --ignore.";
      };

      config = {
        nixpkgs.config.allowUnfree = true;

        local.binaryCaches.determinate = {
          url = "https://install.determinate.systems";
          publicKey = "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM=";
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

            extra-substituters = lib.mapAttrsToList (_: c: c.url) config.local.binaryCaches;
            extra-trusted-public-keys = lib.mapAttrsToList (_: c: c.publicKey) config.local.binaryCaches;
          };

          gc = {
            automatic = true;
            options = "--delete-older-than 7d";
          };
        };

        local.wrappers.auto-follow.flags."--ignore" = builtins.attrNames config.local.binaryCaches;

        environment.systemPackages = [
          autoFollow
          pkgs.nh
        ];
      };
    };
}
