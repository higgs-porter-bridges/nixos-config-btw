{ inputs, ... }:

{
  flake-file.inputs.strata = {
    url = "github:lgse/strata";
  };

  den.aspects.strata = {
    nixos =
      { config, lib, ... }:
      {
        imports = [ inputs.strata.nixosModules.default ];

        local.binaryCaches.strata = {
          url = "https://strata.cachix.org";
          publicKey = "strata.cachix.org-1:XQpDy5O4pFmh+obrlLbSOyYdUetActO5nHEb6RjitJk=";
        };

        themix.targets.strata = {
          enable = true;
          activation = "settings";
        };

        programs.strata = {
          enable = true;
          fileChooserPortal.enable = true;
          fileManagerService.enable = true;
          defaultFileManager = true;
        };

        xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [
          "strata"
          "*"
        ];

        local.wrappers.niri.settings.binds."Mod+Y" = {
          _attrs = {
            repeat = false;
            hotkey-overlay-title = "Open file manager";
          };
          spawn = [ (lib.getExe config.programs.strata.package) ];
        };
      };

    hjem =
      { theme, ... }:
      {
        xdg.config.files."strata/settings.toml".text = ''
          interface_font = "${theme.fonts.sansSerif.name}"
          corner_roundness = 100
          element_glow = false

          transparency_enabled = true
          background_transparency = 35
          raised_surface_transparency = 25
          frosted_glass = true
          unfocused_transparency_multiplier = 1.15

          browser_mode = "columns"
          browser_density = "compact"
          frame_density = "compact"
          folders_first = true
          natural_sort = true
          columns_show_sizes = true
          single_click_previews = true
          show_keybinding_hints = false
          restore_tabs = true

          terminal = "ghostty"
          check_for_updates = false
        '';
      };
  };
}
