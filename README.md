# FreeCell for Sailfish OS (`harbour-freecell`)

Classic FreeCell solitaire card game for Sailfish OS 5.0 (`aarch64`), written in C++ and Qt Quick / Silica and compliant with Jolla Harbour requirements.

<p align="center">
  <img src="screenshots/freecell.png" alt="FreeCell on Sailfish OS" width="320" />
</p>

## Features

- Classic green felt card table with Portrait and Landscape auto-adapting layouts
- Authentic Microsoft FreeCell numbered deals (`#1`–`#1,000,000`) plus random deals
- Both tap-to-move (tap to select + tap destination, double-tap for Smart Move) and drag-and-drop (single cards and valid ordered stacks)
- Multi-card supermoves, unlimited undo, hints, and toggleable safe auto-move to foundations
- Game timer (auto-pauses when backgrounded), persistent statistics, and active Sailfish Cover

## Building

Built and validated for Sailfish OS 5.0 (`aarch64`) using `sailfish-runner`:

```bash
sailfish-runner build . --clean --test --validate
```

## License

MIT
