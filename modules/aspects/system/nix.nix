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
    { config, pkgs, ... }:
    let
      autoFollow =
        (inputs.wrappers.lib.wrapModule {
          inherit pkgs;
          imports = [
            (config.local.wrappers.auto-follow or { })
          ];
          package = inputs.nix-auto-follow.packages.${pkgs.stdenv.hostPlatform.system}.default;
        }).wrapper;
    in
    {
      imports = [
        inputs.determinate.nixosModules.default
      ];

      nixpkgs.config.allowUnfree = true;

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

          extra-substituters = [ "https://install.determinate.systems" ];
          extra-trusted-public-keys = [
            "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
          ];
        };

        gc = {
          automatic = true;
          options = "--delete-older-than 7d";
        };
      };

      local.wrappers.auto-follow.flags."--ignore" = [ "determinate" ];

      environment.systemPackages = [
        autoFollow
        pkgs.nh
      ];
    };
}
