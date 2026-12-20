{ inputs, ... }:

{
  flake.modules.nixos.core-wrappers =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      mkWrapper =
        name: module: extra:
        (module.apply (
          (builtins.removeAttrs extra [ "imports" ])
          // {
            inherit pkgs;
            imports = [
              (config.local.wrappers.${name} or { })
            ]
            ++ (extra.imports or [ ]);
          }
        )).wrapper;
    in
    {
      options.local.wrappers = lib.mkOption {
        type = lib.types.attrsOf lib.types.deferredModule;
        default = { };
        description = "Additional wrapper settings contributed by other aspects or hosts.";
      };

      config._module.args = {
        wrap = name: extra: mkWrapper name inputs.wrappers.wrapperModules.${name} extra;
        wrapCustom = mkWrapper;
      };
    };
}
