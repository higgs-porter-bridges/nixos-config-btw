{ inputs, ... }:

{
  flake-file.inputs.strata = {
    url = "github:lgse/strata";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.strata = {
    nixos =
      {
        config,
        lib,
        theme,
        ...
      }:
      {
        imports = [ inputs.strata.nixosModules.default ];

        themix.targets.strata = {
          enable = true;
          mode = "none";
        };

        programs.strata = {
          enable = true;
          features = {
            online = false;
            previews = false;
            plugins = false;
            rar = false;
            x11 = false;
            kdeBlur = false;
            cpuBoot = false;
          };
          build = {
            lto = false;
            codegenUnits = 256;
            optLevel = 2;
            debug = 0;
          };
          fileChooserPortal.enable = true;
          fileManagerService.enable = true;
          defaultFileManager = true;
          themes.themix = config.themix.targets.strata.output.themeFile;
          settings = {
            mode = "theme";
            theme = "themix";
            interface_font = theme.fonts.sansSerif.name;
            text_size = 14;
            corner_roundness = 100;
            element_glow = false;

            transparency_enabled = true;
            background_transparency = 35;
            raised_surface_transparency = 25;
            frosted_glass = true;
            unfocused_transparency_multiplier = 1.15;

            browser_mode = "columns";
            browser_density = "compact";
            frame_density = "compact";
            folders_first = true;
            natural_sort = true;
            columns_show_sizes = true;
            browser_column_width = 420;
            columns_width_ratio = "1, 1.5";
            remember_folder_views = false;
            single_click_previews = false;
            render_documents_by_default = false;
            folder_peeking = false;
            filter_include_subfolders = false;
            type_to_search = false;
            tenxer_mode = true;
            watch_network_folders = false;
            show_keybinding_hints = false;
            restore_tabs = true;

            sidebar_show_desktop = false;
            sidebar_show_music = false;
            sidebar_show_network = false;
            sidebar_show_pictures = false;
            sidebar_show_recent = false;
            sidebar_show_system_mounts = true;
            sidebar_show_trash = false;
            sidebar_show_videos = false;

            terminal = "ghostty";
            check_for_updates = false;
          };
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
          spawn = [ (lib.getExe config.programs.strata.finalPackage) ];
        };
      };
  };
}
