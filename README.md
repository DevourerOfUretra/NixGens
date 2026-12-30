# Nix Generations

A Noctalia v5.8.0 plugin that shows NixOS generations and lets you inspect changes and run rebuild actions.

![Nix Generations panel](screenshots/panel.png)

## Requirements

- NixOS with `nixos-rebuild`

## Installation

```fish
noctalia msg plugins source add devourer-nix-gens git https://github.com/DevourerOfUretra/NixGens
noctalia msg plugins enable devourerofuretra/nix-gens
```

## Usage

Open the panel with:

```fish
noctalia msg panel-toggle devourerofuretra/nix-gens:panel
```

Or add the NixOS logo widget to a bar in the Noctalia settings.

The panel shows the generation list, a closures diff between neighboring generations, and Switch, Boot, and "Clean up" buttons. "Clean up" keeps the latest 5 generations and asks for confirmation. Actions run in a terminal.
