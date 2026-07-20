# Original Infiltration vertical slice

Open `vertical_slice.tscn` or run the project with Godot 4.7 stable. This slice replaces the old FPS entry point while preserving the original prototype files.

Controls: WASD move, Shift sprint, C crouch, RMB aim, LMB fire, V swap shoulder, Q enter/leave cover mode, and F non-lethal rear takedown.

The public gameplay contracts are `WeaponDefinition`, `DamageEvent`, `EnemyArchetype`, `StimulusEvent`, `AlertDirector`, and `CoverPoint3D`. Placeholder capsule characters are intentionally isolated inside `_build_body()` / `_build_guard()` so licensed `.glb` scenes and humanoid `AnimationTree` assets can replace them without changing gameplay code.

Run the lightweight contract test with:

```sh
/path/to/Godot --headless --path /path/to/project res://stealth/tests/ai_acceptance_test.tscn
```

The supplied undocumented pistol/audio assets are not referenced by this slice.
