# Loki

Pure NixOS flake configuration built around [`den`](https://github.com/denful/den), `flake-parts`, `import-tree`, `flake-file`, [`hjem`](https://github.com/feel-co/hjem), and [`wrappers`](https://github.com/lassulus/wrappers) — no Home Manager.

## Stack

| Area | Choice |
| --- | --- |
| **Compositor** | [Niri](https://github.com/YaLTeR/niri) (scrolling Wayland compositor) |
| **Desktop Shell** | Custom [Quickshell](https://quickshell.outfoxxed.me/) bar, launcher, per-app PipeWire audio mixer, control center, notifications, OSD, polkit, and GLSL shaders |
| **Terminal & Shell** | Ghostty, Zsh |
| **Editor** | Neovim configured with [nvf](https://github.com/notashelf/nvf) |
| **Browser & Media** | Helium, Spotify, mpv, Zathura |
| **Dictation** | Hex (push-to-talk with edge-glow shader) |
| **Theme** | Carbonfox palette shared across shell, terminal, bootloader, and apps |
| **Boot & Disks** | Limine, Disko |

## Standalone Packages

Both the Neovim and Quickshell configurations are exposed as standalone flake packages and can be run directly without adopting the full NixOS config:

```sh
# Neovim (nvf)
nix run github:higgs-porter-bridges/nixos-config-btw#neovf

# Quickshell desktop shell (Niri / NixOS)
nix run github:higgs-porter-bridges/nixos-config-btw#quickshell
```

See [modules/packages/neovf/README.md](modules/packages/neovf/README.md) and [modules/packages/quickshell/README.md](modules/packages/quickshell/README.md) for details.

## Repository Layout

```text
.
├── flake.nix                  # Generated via `nix run .#write-flake` (do not hand-edit)
├── modules/
│   ├── inputs.nix             # Core framework flake inputs
│   ├── core/                  # Shared Den defaults, schema/batteries, theme, and wrapper merging
│   ├── users/                 # User aspects (jx: primary-user, XDG user-dirs, session env)
│   ├── aspects/               # Composable Den aspects (nixos / user / hjem classes)
│   │   ├── apps/              # Desktop apps & gaming
│   │   ├── desktop/           # Niri, Quickshell, fonts, audio, Hex, Ly
│   │   ├── development/       # Neovim, git, AI & dev tooling
│   │   ├── hardware/          # Host hardware (AMD CPU/GPU, DDC/CI brightness, Logi Lift)
│   │   ├── system/            # Boot, networking, Nix/auto-follow, access
│   │   └── terminal/          # Ghostty, Zsh, SSH, CLI tools
│   ├── profiles/              # Role bundles (base, desktop, dev, gaming)
│   ├── hosts/                 # Host entities & hardware wiring (loki)
│   └── packages/              # Standalone package sources (neovf, quickshell, carbonfox palette)
└── templates/                 # Archived/retired modules kept for reference
```

## Common Commands

```sh
# Test or switch system configuration
nh os test
nh os switch

# Format Nix files
nix fmt

# Regenerate flake.nix after changing flake-file inputs
nix run .#write-flake

# Update inputs and deduplicate lockfile follows (ignoring binary-cached inputs)
nix flake update && auto-follow -i
```
