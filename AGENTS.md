# Repository Guidelines

## System Commands

- Never suggest or run `nixos-rebuild` (or similar legacy rebuild commands). This system uses `nh` (e.g. `nh os switch`, `nh os test`, `nh os boot`).

## Formatting, Locking & Verification

- Always run `nix fmt` after editing Nix files.
- Whenever creating new files, run `git add -N <path>` (intent-to-add) so Nix can see them during flake evaluation and testing (git flakes ignore untracked files).
- When adding or modifying a flake input, always run `nix run .#write-flake` to regenerate `flake.nix` (never hand-edit `flake.nix`), followed by `nix flake update && auto-follow -i`. Generally, whenever updating the flake, run `nix flake update && auto-follow -i` (`auto-follow` is wrapped with `--ignore` flags for inputs that have binary cache servers so cache hits are not invalidated).
- Verify NixOS changes evaluate cleanly (e.g. `nix eval .#nixosConfigurations.loki.config.system.build.toplevel.drvPath`).

## Architecture & Module Conventions

- **No Home Manager:** Never suggest or introduce Home Manager. This is a pure NixOS setup using `inputs.wrappers` (via `wrap` / `wrapCustom` helpers with cross-aspect/host overrides in `local.wrappers.<name>`) and `hjem` (`hjem.users.${config.local.user.name}.files` / `xdg.config.files`) for declarative user files.
- **Directory split:** Always honour `modules/core/`, `modules/aspects/`, `modules/profiles/`, and `modules/hosts/`.
  - Hardware-specific aspects live in `modules/aspects/hardware/` and are imported per-host in `modules/hosts/<host>/default.nix`.
  - General software/feature aspects are grouped into profiles under `modules/profiles/`.
- **Flake inputs:** Place any flake input meant for a specific aspect/module inside that module file via `flake-file.inputs.<name>` rather than in `modules/inputs.nix` (which is only for core framework inputs).
  - If a flake input has its own binary cache server (e.g. `determinate`, `llm-agents`), do not touch its inputs (avoid `follows` so binary cache hits stay intact), and register it via `local.binaryCaches.<input> = { url = ...; publicKey = ...; };` (which wires `extra-substituters`, `extra-trusted-public-keys`, and `auto-follow --ignore` together).
  - If a flake input does not have a binary cache server, add `follows` rules for `nixpkgs` and any common inputs already imported at the root (e.g. `flake-parts`).
- **Composable modules:** Keep modules self-contained and composable — settings, options, packages, and services may be set across multiple modules because the NixOS module system merges them, allowing profiles and hosts to mix and match cleanly.
- **`import-tree` discovery:** `modules/{core,aspects,profiles}` are auto-imported by `import-tree`. A new aspect file registers `flake.modules.nixos.<name>` automatically, but only takes effect once imported by a profile or host. Keep non-`flake-parts` helper `.nix` files outside `import-tree` directories (e.g. under `modules/packages/`).
- **Core abstractions:** Prefer using `config.local.user` and the `theme` module argument over hardcoding user info/paths or hex colors, unless doing so makes things inelegant or hacky.
- **Retiring modules:** When disabling or removing an aspect, archive it under `templates/` (and remove it from profiles/hosts) instead of deleting it or leaving `_`-prefixed files in `modules/`.

## Documentation

- Never add unrequested content or random notes to `README.md`.
