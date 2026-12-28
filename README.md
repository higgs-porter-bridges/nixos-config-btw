# Loki

NixOS config using [den](https://github.com/denful/den), `flake-parts`, `import-tree`, `flake-file`, [hjem](https://github.com/feel-co/hjem), and [wrappers](https://github.com/lassulus/wrappers) (no Home Manager).

## Setup

- Compositor: [Niri](https://github.com/YaLTeR/niri)
- Desktop shell: [Quickshell](https://quickshell.outfoxxed.me/)
- Terminal & shell: Ghostty, Zsh
- Editor: Neovim ([nvf](https://github.com/notashelf/nvf))
- Browser & media: Helium, Spotify, mpv, Zathura
- Dictation: Hex
- Theme: Carbonfox
- Boot & disks: Limine, Disko

## Packages

Neovim and Quickshell can be run directly:

```sh
nix run github:higgs-porter-bridges/nixos-config-btw#neovf
nix run github:higgs-porter-bridges/nixos-config-btw#quickshell
```

See [neovf](modules/packages/neovf/README.md) and [quickshell](modules/packages/quickshell/README.md).
