{ inputs, ... }:

{
  flake-file.inputs.steam-config-nix = {
    url = "github:different-name/steam-config-nix";
    inputs = {
      nixpkgs.follows = "nixpkgs";
      flake-parts.follows = "flake-parts";
    };
  };

  flake.modules.nixos.steam =
    { lib, pkgs, ... }:
    let
      gamescopeBase = [
        (lib.getExe pkgs.gamescope)
        "-f"
        "-r"
        "180"
        "-w"
        "3440"
        "-W"
        "3440"
        "-h"
        "1440"
        "-H"
        "1440"
      ];
      gamescopeWrapper = gamescopeBase ++ [ "--" ];
    in
    {
      imports = [
        inputs.steam-config-nix.nixosModules.default
      ];

      programs.steam = {
        enable = true;
        package = pkgs.steam.override {
          extraProfile = ''
            export PROTON_ENABLE_WAYLAND=1
            export PROTON_USE_WOW64=1
          '';
        };
        extraCompatPackages = [ pkgs.proton-ge-bin ];
        gamescopeSession.enable = false;
        remotePlay.openFirewall = false;

        config = {
          enable = true;

          apps = {
            "211820" = {
              name = "Starbound";
              wrappers = gamescopeWrapper;
            };

            "239200" = {
              name = "Amnesia: A Machine for Pigs";
              wrappers = gamescopeWrapper;
            };

            "274190" = {
              name = "Broforce";
              wrappers = gamescopeWrapper;
            };

            "356190" = {
              name = "Middle-earth: Shadow of War";
              wrappers = gamescopeWrapper;
            };

            "729040" = {
              name = "Borderlands GOTY Enhanced";
              wrappers = gamescopeBase ++ [
                "--force-grab-cursor"
                "-s"
                "0.3"
                "--"
              ];
            };

            "884260" = {
              name = "Akane";
              wrappers = gamescopeWrapper;
            };

            "1283410" = {
              name = "Tails of Iron";
              compatTool = "proton_experimental";
              wrappers = gamescopeWrapper;
            };

            "1989270" = {
              name = "Slay the Princess - The Pristine Cut";
              wrappers = gamescopeWrapper;
            };

            "4704690" = {
              name = "MECCHA CHAMELEON";
              compatTool = "proton-stable";
              wrappers = gamescopeBase ++ [
                "--force-grab-cursor"
                "--"
              ];
            };
          };
        };
      };

      environment.systemPackages = with pkgs; [
        gamescope
      ];
    };
}
