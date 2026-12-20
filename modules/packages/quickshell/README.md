# quickshell

Loki's custom desktop shell built with [Quickshell](https://quickshell.outfoxxed.me/) for Niri.
It bundles its own QML configuration, compiled GLSL shaders (`audio_wave.frag`, `dictation_edge.frag`),
`Material Symbols Rounded` icon font, Carbonfox theme palette, and `cava` runtime dependency.

To try a change from the repo root, run `nix run .#quickshell`. To build the package, run `nix build .#quickshell`.

On another NixOS machine, you can run the shell directly from GitHub:

```sh
nix run github:higgs-porter-bridges/nixos-config-btw#quickshell
```

Optional host integrations degrade cleanly if absent:

- **Niri** (`NIRI_SOCKET`): workspaces, active-output targeting, layout switcher, overview toggle
- **PipeWire** / **MPRIS**: audio mixer (output, mic, per-app streams), media controls, audio wave
- **UPower**: contextual low-battery badge & peripheral battery card
- **Polkit**: authentication dialog
- **`raito`**: DDC/CI display brightness
- **`hex`**: dictation edge-glow IPC (`qs ipc call dictation start|stop|toggle`)
- **`TERMINAL`**: terminal emulator used by the launcher (defaults to `ghostty`)
