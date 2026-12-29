{
  den.aspects.boot.nixos =
    { pkgs, ... }:
    {
      themix.targets.limine.enable = true;

      boot = {
        loader = {
          limine = {
            enable = true;
            maxGenerations = 7;
            style.wallpapers = [ ];
          };
          efi.canTouchEfiVariables = true;
        };
        kernelPackages = pkgs.linuxPackages_latest;
      };
    };
}
