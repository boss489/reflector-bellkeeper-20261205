# 반사 종지기 / Reflector Bellkeeper

A three-room Godot 4 Web action game. Redirect signal orbs with a single-use plate to ring bells 1 → 2 → 3. Clear all three observatory rooms before the 90-second clock expires, while retaining health.

## Controls

- Keyboard: WASD or arrow keys to move; Space to place the reflector near a slot; R to restart. Enter/Space advances menus.
- Mouse: click a destination in the arena, then use the lower-right plate button.
- Touch: drag the lower-left directional pad and tap the lower-right plate button. Tap arena destinations as an alternative.
- Settings: mute, timer-free practice, reduced flash. Best score, unlocked room and settings persist locally in the browser. Browser storage can be cleared by the user.

The game scales uniformly from its 480×800 logical stage; the tested 320×640 viewport has letterboxing and keeps controls outside the arena.

## Development

Godot 4.7.2 was used. Open `project.godot`, or run:

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --script res://tests/test.gd
godot --headless --path . --export-release Web docs/index.html
python3 -m http.server 8176 --directory docs
```

`tests/playthrough.cjs` and `tests/failure.cjs` use Playwright Core installed externally and a local Chrome. They are verification harnesses, not shipped runtime dependencies.

All game graphics are authored in `Main.gd`; chimes are generated in code. The bundled Noto Sans KR variable TTF and `assets/OFL.txt` are from Google Fonts under the SIL Open Font License 1.1. The distributable site also carries `docs/OFL.txt`.
