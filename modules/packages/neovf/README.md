# neovf

Loki's Neovim config uses [nvf](https://github.com/notashelf/nvf). The files
here came from [higgs-porter-bridges/neovf](https://github.com/higgs-porter-bridges/neovf) at
`efc7be0c5998de526ec568867d8aeff46f4d607d`. Edit them in this checkout.
Keymaps live in [bind.nix](config/bind.nix), language support in
[lsp.nix](config/lsp.nix), and plugins in [plugins.nix](config/plugins.nix).

To try a change from the repo root, run `nix run .#neovf`. To build the
editor, run `nix build .#neovf`. The package supports `x86_64-linux` and
`aarch64-linux`.

On another machine with Nix, you can run the editor directly from GitHub.

```sh
nix run github:higgs-porter-bridges/nixos-config-btw#neovf
```

Use `nix profile add github:higgs-porter-bridges/nixos-config-btw#neovf`
to keep it in your profile. Loki installs it with the system.
