{ inputs, ... }:

{
  flake-file.inputs.determinate = {
    url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
  };

  flake.modules.nixos.nix =
    { pkgs, ... }:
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

      environment.systemPackages = [
        pkgs.nh
      ];
    };
}
