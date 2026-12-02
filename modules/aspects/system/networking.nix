{
  flake.modules.nixos.networking = {
    networking = {
      networkmanager.enable = true;
      stevenblack = {
        enable = false;
        block = [
          "fakenews"
          "gambling"
          "porn"
        ];
      };
    };
  };
}
