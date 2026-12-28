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

        # Base layer (0):
        #   Knob press (0,14): tap toggles brightness layer (2), hold mutes audio
        #   F1..F4  (0,2..0,5):  Niri workspaces 1..4
        #   F5..F8  (0,6..0,9):  Cut / Copy / Paste / Undo
        #   F9..F12 (0,10..0,13): Screenshot / Battery bar / Next RGB FX / RGB toggle
        keymap."0" = {
          "0,2" = "LGUI(KC_1)";
          "0,3" = "LGUI(KC_2)";
          "0,4" = "LGUI(KC_3)";
          "0,5" = "LGUI(KC_4)";
          "0,6" = "LCTL(KC_X)";
          "0,7" = "LCTL(KC_C)";
          "0,8" = "LCTL(KC_V)";
          "0,9" = "LCTL(KC_Z)";
          "0,10" = "KC_PSCR";
          "0,11" = "BAT_SHOW";
          "0,12" = "RGB_MOD";
          "0,13" = "RGB_TOG";
          "0,14" = "TD(0)";
        };

        # Fn layer (1): Fn + F1..F12 outputs standard F1..F12
        keymap."1" = {
          "0,2" = "KC_F1";
          "0,3" = "KC_F2";
          "0,4" = "KC_F3";
          "0,5" = "KC_F4";
          "0,6" = "KC_F5";
          "0,7" = "KC_F6";
          "0,8" = "KC_F7";
          "0,9" = "KC_F8";
          "0,10" = "KC_F9";
          "0,11" = "KC_F10";
          "0,12" = "KC_F11";
          "0,13" = "KC_F12";
        };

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
        enable = false;
        theme = "fire";
      };
    };
  };
}
