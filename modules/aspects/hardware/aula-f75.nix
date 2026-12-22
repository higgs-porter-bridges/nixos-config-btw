{ inputs, ... }:

{
  flake-file.inputs.aula-f75 = {
    url = "github:higgs-porter-bridges/aula-f75-vial";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.aula-f75.nixos = {
    imports = [ inputs.aula-f75.nixosModules.default ];

    hardware.aula-f75 = {
      enable = true;
      installVial = true;

      settings = {
        autoApply = true;
        indicators = {
          connectionFlashes = true;
          capsLockLight = false;
          batteryLight = false;
        };

        # Knob press (0,14): tap toggles brightness layer (2), hold mutes audio
        keymap."0"."0,14" = "TD(0)";

        tapDance."0" = {
          onTap = "TG(2)";
          onHold = "KC_MUTE";
          tappingTerm = 200;
        };

        encoders = {
          "0" = {
            ccw = "KC_VOLD";
            cw = "KC_VOLU";
          };
          "2" = {
            ccw = "KC_BRID";
            cw = "KC_BRIU";
          };
        };
      };

      cava = {
        enable = true;
        theme = "fire";
      };
    };
  };
}
