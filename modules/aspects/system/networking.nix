{
  den.aspects.networking.nixos = {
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
