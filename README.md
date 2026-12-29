# chiral fleet

NixOS config using [den](https://github.com/denful/den), `flake-parts`, `import-tree`, `flake-file`, [hjem](https://github.com/feel-co/hjem), and [wrappers](https://github.com/lassulus/wrappers)

## Setup

Two hosts, loki and baldur, check `modules/hosts/`

## Packages

Neovim can be run directly:

```sh
nix run github:higgs-porter-bridges/qpid#neovf
```

See [neovf](modules/packages/neovf/README.md). The desktop shell lives in [kiri](https://github.com/higgs-porter-bridges/kiri).
