{
  den.aspects.gamedev.nixos =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        godot_4_8-mono
        godot_4_8-mono.dotnet-sdk
      ];
    };
}
