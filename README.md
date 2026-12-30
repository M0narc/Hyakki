# Hyakki

A survivors-like set in Japan's Sengoku period. One samurai, one night, and the *Hyakki Yagyō*: the night parade of a hundred demons.

> **Status:** early development. There is no playable build yet.

## The game

Survive ten minutes against hordes of obake, then face Shuten-dōji. Every level-up offers a choice between three paths. Commit to one or mix them:

| Path | What you become |
|---|---|
| **Bushi** | A master of the blade |
| **Onmyōdō** | A caster of talismans, foxfire and lightning |
| **Army** | A commander whose ashigaru, archers and samurai fight beside you |

Planned controls: **WASD** to move, **Space** to switch the army's order, **1 / 2 / 3** to pick an upgrade, **Esc** to pause. Attacks are automatic.

## Documents

Written in Spanish:

- [Design](docs/superpowers/specs/2026-12-30-hyakki-primera-noche-design.md): rules, numbers, art and scope.
- [Implementation plan](docs/superpowers/plans/2026-12-30-hyakki-primera-noche.md): nine test-driven tasks.

## Built with

- [Godot 4.8](https://godotengine.org/) and GDScript, with no addons.
- Art and audio from [Ninja Adventure](https://pixel-boy.itch.io/ninja-adventure-asset-pack) by Pixel-boy and AAA (CC0).

## Running the tests

On Windows, from the project folder:

```
.\test.cmd
```

It expects Godot at `D:\Godot\Godot_v4.8-stable_win64_console.exe`. If yours is elsewhere, set the `GODOT` environment variable to its full path.

## License

Copyright © 2026 M0narc. All rights reserved. See [LICENSE.txt](LICENSE.txt).

Third-party assets and the Godot Engine keep their own licenses.
