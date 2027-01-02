# Hyakki

A survivors-like set in Japan's Sengoku period. One warrior, one night, and the *Hyakki Yagyō*: the night parade of a hundred demons.

> **Status:** early development. There is no playable build yet.

## The game

Survive ten minutes against hordes of obake, then face Shuten-dōji. Choose who stands against them. Each warrior has their own upgrades:

| Warrior | How they fight |
|---|---|
| **Bushi** | A master of the blade |
| **Onmyōji** | A caster of talismans, foxfire and lightning |
| **Taishō** | A commander whose ashigaru, archers and samurai fight beside them |

Controls: **WASD** to move, **Space** to switch the army's order (Taishō only), **1 / 2 / 3** to pick an upgrade, **Esc** to pause, **C** to change warrior and **M** for the main menu, both from the pause or the end screen. Attacks are automatic.

There are four save slots. Each one is a session with the three warriors, and each warrior keeps their own records. On Windows they live in `%APPDATA%\Hyakki\saves`. A night left halfway does not count.

## Documents

Written in Spanish:

- [Design](docs/superpowers/specs/2026-12-30-hyakki-primera-noche-design.md): rules, numbers, art and scope.
- [Characters](docs/superpowers/specs/2027-01-01-personajes-design.md): the three warriors and the selection screen.
- [Saves](docs/superpowers/specs/2027-01-01-guardado-design.md): the main menu and the save slots.
- [Implementation plan](docs/superpowers/plans/2026-12-30-hyakki-primera-noche.md): nine test-driven tasks.

## Built with

- [Godot 4.8](https://godotengine.org/) and GDScript, with no addons.
- Art and audio from [Ninja Adventure](https://pixel-boy.itch.io/ninja-adventure-asset-pack) by Pixel-boy and AAA (CC0).

## Running the game

On Windows, from the project folder, `.\run.cmd` opens the game and `.\sandbox.cmd` opens a place to try things out: bring in any enemy, take any upgrade, skip minutes, be immortal and measure damage. The sandbox saves nothing.

## Running the tests

On Windows, from the project folder:

```
.\test.cmd
```

It expects Godot at `D:\Godot\Godot_v4.8-stable_win64_console.exe`. If yours is elsewhere, set the `GODOT` environment variable to its full path.

## License

Copyright © 2026 M0narc. All rights reserved. See [LICENSE.txt](LICENSE.txt).

Third-party assets and the Godot Engine keep their own licenses.
