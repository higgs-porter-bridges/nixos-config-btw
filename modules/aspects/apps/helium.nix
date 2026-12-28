{ inputs, ... }:

{
  flake-file.inputs.helium-browser = {
    url = "github:oxcl/nix-flake-helium-browser";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.helium = {
    nixos =
      {
        config,
        inputs',
        lib,
        pkgs,
        ...
      }:
      let
        # Chromium reads initial_preferences next to the executable on first run.
        initialPreferences = builtins.toFile "helium-initial-preferences.json" (
          builtins.toJSON {
            helium.browser.layout = 2; # Vertical tabs
            session.restore_on_startup = 1; # Restore the last session
            download = {
              prompt_for_download = true;
            }
            // lib.optionalAttrs (config.environment.variables ? XDG_DOWNLOAD_DIR) {
              default_directory = config.environment.variables.XDG_DOWNLOAD_DIR;
            };
          }
        );

        webStoreExtension = {
          installation_mode = "normal_installed";
          update_url = "https://services.helium.imput.net/ext/";
        };
        toolbarExtension = webStoreExtension // {
          toolbar_pin = "default_pinned";
        };
        siteSearch = shortcut: name: url: { inherit shortcut name url; };
      in
      {
        imports = [ inputs.helium-browser.nixosModules.default ];

        environment.variables.BROWSER = "helium";

        programs.helium = {
          enable = true;
          package = inputs'.helium-browser.packages.helium.overrideAttrs (old: {
            postInstall = (old.postInstall or "") + ''
              ln -sf ${initialPreferences} "$out/opt/helium/initial_preferences"
            '';
            # Let Helium discover the Vulkan drivers installed by NixOS.
            preFixup = (old.preFixup or "") + ''
              gappsWrapperArgs+=(--prefix VK_ADD_DRIVER_FILES : "${pkgs.addDriverRunpath.driverLink}/share/vulkan/icd.d")
            '';
          });
          flags = [
            "--force-dark-mode"
            "--enable-features=ForceEnableWebGpuInterop"
          ];
          policies = {
            PasswordManagerEnabled = false;
            # Pre-resolve DNS and connect to likely destinations before navigation.
            NetworkPredictionOptions = 0;
            HardwareAccelerationModeEnabled = true;
            # Keep idle tabs in memory longer to avoid reloading them on return.
            MemorySaverModeSavings = 0;

            # Helium already ships uBlock Origin.
            ExtensionSettings = {
              nngceckbapebfimnlniiiahkandclblb = toolbarExtension; # Bitwarden
              eimadpbcbfnmbkopoojfekhnkhdbieeh = toolbarExtension; # Dark Reader
              mnjggcdmjocbbbhaepdhchncahnbgone = toolbarExtension; # SponsorBlock
            };
            SiteSearchSettings = [
              (siteSearch "yt" "YouTube" "https://www.youtube.com/results?search_query={searchTerms}")
              (siteSearch "13" "1337x" "https://1337x.to/search/{searchTerms}/1/")
              (siteSearch "np" "nixpkgs packages" "https://search.nixos.org/packages?query={searchTerms}")
              (siteSearch "no" "NixOS options" "https://search.nixos.org/options?query={searchTerms}")
              (siteSearch "nw" "NixOS Wiki" "https://wiki.nixos.org/w/index.php?search={searchTerms}")
              (siteSearch "mn" "MyNixos" "https://mynixos.com/search?q={searchTerms}")
            ];
          };
        };
      };

    hjem.xdg.mime-apps.default-applications = {
      "x-scheme-handler/http" = "helium.desktop";
      "x-scheme-handler/https" = "helium.desktop";
      "text/html" = "helium.desktop";
      "application/xhtml+xml" = "helium.desktop";
    };
  };
}
