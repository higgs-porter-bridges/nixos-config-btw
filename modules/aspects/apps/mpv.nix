{ inputs, ... }:

{
  flake-file.inputs.mpv-youtube-layout = {
    url = "github:Camren584/mpv-youtube-layout";
    flake = false;
  };

  den.aspects.mpv = {
    nixos =
      {
        pkgs,
        lib,
        wrap,
        theme,
        ...
      }:
      let
        c = theme.colors;

        # Convert "#RRGGBB" to ASS byte order "BBGGRR".
        toAssColor =
          hex:
          let
            h = lib.removePrefix "#" hex;
          in
          lib.toUpper "${builtins.substring 4 2 h}${builtins.substring 2 2 h}${builtins.substring 0 2 h}";

        mpvYoutubeLayout = pkgs.mpvScripts.buildLua {
          pname = "mpv-youtube-layout";
          version = inputs.mpv-youtube-layout.shortRev or "dirty";
          src = inputs.mpv-youtube-layout;
          scriptPath = "mpv-youtube-layout.lua";
          postPatch = ''
            substituteInPlace mpv-youtube-layout.lua \
              --replace-fail 'or "mpv"' 'or "${lib.getExe pkgs.mpv.unwrapped}"' \
              --replace-fail 'local red,white,black = opts.seekbarFgColor, "FFFFFF","000000"' \
                'local red,white,black = opts.seekbarFgColor, "${toAssColor c.foreground}","${toAssColor c.background}"'
          '';
        };

        scriptOpts = {
          font = theme.fonts.sansSerif.name;
          seekbarFgColor = toAssColor c.accent;
          skipBy = 2;
        };
      in
      {
        hardware.graphics.enable = true;

        themix.targets.mpv.enable = true;

        environment.systemPackages = [
          (wrap "mpv" {
            scripts = [
              pkgs.mpvScripts.mpris
              mpvYoutubeLayout
            ];

            flags."--script-opts-append" = lib.mapAttrsToList (
              k: v: "mpv-youtube-layout-${k}=${if lib.isBool v then (if v then "yes" else "no") else toString v}"
            ) scriptOpts;

            patchHook = ''
              source ${pkgs.makeWrapper}/nix-support/setup-hook
              rm "$out/bin/umpv"
              makeWrapper ${pkgs.mpv.unwrapped}/bin/umpv "$out/bin/umpv" \
                --set MPV "$out/bin/mpv"
            '';

            "input.conf".content = ''
              LEFT no-osd seek -2 exact
              RIGHT no-osd seek 2 exact
            '';

            "mpv.conf".content = lib.generators.toKeyValue { } {
              osc = "no";
              osd-bar = "no";
              keep-open = "yes";
              keepaspect-window = "no";

              gpu-api = "vulkan";
              gpu-context = "waylandvk";

              ao = "pulse";
              volume-max = 150;
              volume = 100;

              cache = "yes";
              demuxer-max-bytes = "2G";
              demuxer-max-back-bytes = "1G";

              slang = "enm,en,eng,de,deu,ger";
              alang = "ja,jp,jpn,en,eng,de,deu,ger";
            };
          })
        ];
      };

    hjem.xdg.mime-apps.default-applications = {
      "video/mp4" = "mpv.desktop";
      "video/x-matroska" = "mpv.desktop";
      "video/webm" = "mpv.desktop";
      "video/quicktime" = "mpv.desktop";
      "audio/mpeg" = "mpv.desktop";
      "audio/flac" = "mpv.desktop";
      "audio/ogg" = "mpv.desktop";
      "audio/opus" = "mpv.desktop";
      "audio/wav" = "mpv.desktop";
    };
  };
}
