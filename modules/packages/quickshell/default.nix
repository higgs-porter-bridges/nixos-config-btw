{
  pkgs,
  lib,
  inputs,
  colors ? import ../carbonfox.nix,
}:
let
  colorsQml = pkgs.writeTextDir "services/Colors.qml" (
    ''
      pragma Singleton
      import QtQuick
      import Quickshell

      Singleton {
    ''
    + lib.concatMapAttrsStringSep "\n" (
      name: color: "    readonly property color ${name}: ${builtins.toJSON color}"
    ) colors
    + "\n}\n"
  );

  shellConfig = pkgs.runCommand "quickshell-config" { } ''
    cp -r ${./config} $out
    chmod -R u+w $out
    cp ${colorsQml}/services/Colors.qml $out/services/Colors.qml

    mkdir -p $out/fonts
    ln -s "${pkgs.material-symbols}/share/fonts/truetype/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf" \
      $out/fonts/MaterialSymbolsRounded.ttf

    for frag in "$out"/shaders/*.frag; do
      [ -e "$frag" ] || continue
      ${lib.getExe' pkgs.qt6.qtshadertools "qsb"} --qt6 "$frag" -o "$frag.qsb"
    done
  '';
in
inputs.wrappers.lib.wrapPackage {
  inherit pkgs;
  package = pkgs.quickshell;
  binName = "quickshell";
  aliases = [ "qs" ];
  runtimeInputs = [ pkgs.cava ];
  flags."--path" = toString shellConfig;
}
