# Native Logger

![Native Logger](./assets/logger.png)

With this logger, there's no need to modify any code. It receives logs directly from the engine (Godot 4.4 and older: from the log file, so file logging has to be enabled), which means it automatically monitors Godot's native log functions like `print`, `printt`, `push_warning` and `push_error`.

To help you easily filter through logs, you can use tags.

Colors and styles of `print_rich` are supported in Godot 4.5+, older versions show plain text. `print_debug` shows the file and line it was called from.

If the overlay covers too much of your game, set `screen_overlay_lifetime` to make logs disappear from it after a few seconds. They stay in the logger window.

## Related Commands

- `native_logger.open_window()`

    Open the logger window.

- `native_logger.toggle_overlay()`

    Toggle the logger overlay.

- `native_logger.clear()`

    Clear the logger output.

You can change more settings in [general settings](./general_settings.md).

## Related Files

`panku_console/modules/native_logger/*`