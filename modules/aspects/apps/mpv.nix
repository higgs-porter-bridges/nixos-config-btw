{
  den.aspects.mpv = {
    nixos =
      {
        pkgs,
        lib,
        theme,
        wrap,
        ...
      }:
      {
        hardware.graphics.enable = true;

        environment.systemPackages = [
          (wrap "mpv" {
            scripts = [ pkgs.mpvScripts.mpris ];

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
              gpu-api = "vulkan";
              gpu-context = "waylandvk";

              ao = "pulse";
              volume-max = 150;
              volume = 100;

              cache = "yes";
              demuxer-max-bytes = "2G";
              demuxer-max-back-bytes = "1G";

              osd-back-color = ''"${theme.colors.background}"'';
              osd-border-color = ''"${theme.colors.background}"'';
              osd-color = ''"${theme.colors.foreground}"'';
              osd-shadow-color = ''"${theme.colors.background}"'';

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
