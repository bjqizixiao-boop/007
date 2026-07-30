# Stealth / Infiltration vertical slice

This directory contains the current playable core of the summer holiday secret-agent project: a third-person stealth infiltration prototype built in Godot 4.7.

Open `stealth/vertical_slice.tscn` or run the project to start playing. The old FPS prototype files have been removed to keep the repository clean.

## Controls

- **WASD** — move
- **Shift** — sprint
- **C** — crouch
- **Space** — jump
- **LMB** — fire
- **RMB** — aim
- **R** — reload
- **E** — interact (open doors)
- **Q** — enter / leave cover
- **F** — non-lethal rear takedown
- **V** — swap shoulder camera
- **Esc** — pause / free mouse

## Key gameplay contracts

- `WeaponDefinition` — weapon stats and configuration.
- `DamageEvent` — damage payloads.
- `StimulusEvent` — sounds / sights that alert guards.
- `AlertDirector` — global alert state manager.
- `CoverPoint3D` — cover spots used by the player and AI.
- `EnemyArchetype` / `GuardAI` — guard archetypes and behavior.
- `ThirdPersonPlayer` / `humanoid_animation_retargeter.gd` — player controller and animation retargeting.

Placeholder capsule bodies are built inside `_build_body()` / `_build_guard()` so the licensed `.glb` character and animation assets can be swapped in without changing gameplay code.

## House / level setup

The main level is built from `house/house.tscn`, which uses procedural room generation and `interactive_door.tscn` for openable doors. The house is instantiated inside `vertical_slice.tscn`.
