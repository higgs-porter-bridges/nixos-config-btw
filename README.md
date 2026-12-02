# Loki

NixOS configuration for the `loki` desktop and the `jx` account.

## Structure

- `modules/system/` holds the hardware, boot, disk layout, system settings, and user account as ordinary NixOS modules.
- `modules/aspects/` holds flake-parts modules for applications and features. Each aspect contributes its NixOS settings under `flake.modules.nixos`.
- `modules/inputs.nix` declares shared flake inputs.
- `modules/packages/noevf/` contains the vendored Neovim configuration.
- `templates/` holds inactive configurations and examples.

`import-tree` discovers the system modules and aspects automatically. To enable
an aspect, place it under `modules/aspects/`. To disable it, move it and its
assets to `templates/`. For a new file, use `git add -N` with its path so the
local Git flake can see it during evaluation.

## Neovim

Run the configured editor on its own with either command.

```sh
nix run .#neovf
nix run github:smoren-brk/nixos-config-btw#neovf
```

The package supports `x86_64-linux` and `aarch64-linux`. Build it with
`nix build .#neovf`, or install it with
`nix profile add github:smoren-brk/nixos-config-btw#neovf`.

