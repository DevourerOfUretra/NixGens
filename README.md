# Nix Generations

A Noctalia v5.8.0 plugin that shows NixOS generations and lets you inspect changes and run rebuild actions.

![Nix Generations panel](screenshots/panel.png)

## Requirements

- Noctalia v5.8.0 (plugin API 63)
- NixOS with `nix`, `nix-env`, `nix-collect-garbage`, `nixos-rebuild`, and `sudo` on `PATH`
- Flakes enabled (needed by `nix store diff-closures` and Switch/Boot with `--flake`)
- A NixOS system profile at `/nix/var/nix/profiles/system` (used to list and delete generations and to update the bootloader)
- `git` (Noctalia uses it to fetch git sources)

## Installation

```fish
noctalia msg plugins source add devourer-nix-gens git https://github.com/DevourerOfUretra/NixGens
noctalia msg plugins enable devourerofuretra/nix-gens
```

You can also add the repository URL as a git source in **Settings → Plugins**, then enable **Nix Generations**.

## Settings

- **NixOS flake** (`flake`, default `/etc/nixos#nixos`) — flake reference used by Switch and Boot. If your flake lives elsewhere (for example `/home/me/nixos#myhost`), change it in **Settings → Plugins**.
- **Generations to keep** (`keep_generations`, default `5`, range `1`–`50`) — number of latest generations kept by Clean up.

## Usage

Open the panel with:

```fish
noctalia msg panel-toggle devourerofuretra/nix-gens:panel
```

Or add the NixOS logo widget (`button`) to a bar in the Noctalia settings.

The panel shows the generation list, a closures diff between neighboring generations, and Switch, Boot, and "Clean up" buttons. "Clean up" keeps the configured number of latest generations and asks for confirmation. Actions run in a terminal.

## License

MIT — see [LICENSE](LICENSE).
