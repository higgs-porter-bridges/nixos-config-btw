{
  flake.modules.nixos.bulletty =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        bulletty
      ];
    };
}
