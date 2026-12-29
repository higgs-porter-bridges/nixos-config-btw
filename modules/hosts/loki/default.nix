{ inputs, den, ... }:

{
  den.hosts.x86_64-linux.loki = {
    users.jx = {
      description = "usual main user";
      fullName = "Jovan Djokic-Sumarac";
      email = "sumarac@protonmail.com";
    };
  };

  den.aspects.loki = {
    includes = with den.aspects; [
      profile-base
      profile-desktop
      profile-dev
      profile-gaming

      amd-cpu
      amd-gpu
      aula-f75
      ddc-brightness
      gigabyte-b650m
      logi-lift
    ];

    nixos = {
      imports = [
        inputs.disko.nixosModules.disko
        ./disko.nix
        ./hardware.nix
      ];

      system.stateVersion = "27.05";

      # Ryzen 5 7600X (6C/12T): iets eval hits its scaling floor at 6 physical-core
      # workers (8-12 threads add SMT/arena contention without faster eval), while
      # Nix builds (especially Rust/LLVM) benefit from all 12 logical threads.
      local.iets.settings.workers = 6;
      nix.settings.cores = 0;

      local.wrappers.niri.settings.outputs."DP-1" = {
        mode = "3440x1440@180.000";
        scale = 1;
        transform = "normal";
        position = {
          _keys = true;
          x = 0;
          y = 0;
        };
        focus-at-startup = null;
        hot-corners.off = null;
        variable-refresh-rate = {
          _keys = true;
          on-demand = true;
        };
      };
    };
  };
}
