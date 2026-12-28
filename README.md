# norse fleet

NixOS config using [den](https://github.com/denful/den), `flake-parts`, `import-tree`, `flake-file`, [hjem](https://github.com/feel-co/hjem), and [wrappers](https://github.com/lassulus/wrappers)

## Setup

Two hosts, loki and baldur, check `modules/hosts/`

## Packages

Neovim and Quickshell can be run directly:

```sh
nix run github:higgs-porter-bridges/nixos-config-btw#neovf
nix run github:higgs-porter-bridges/nixos-config-btw#quickshell
```

See [neovf](modules/packages/neovf/README.md) and [quickshell](modules/packages/quickshell/README.md).
