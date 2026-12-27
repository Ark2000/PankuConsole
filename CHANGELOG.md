# Change Log

## [1.8.0] Community Update

Tested with Godot 4.3, 4.4, 4.5, 4.6, 4.7 and 4.8.

- [x] **Feat: colors and styles of `print_rich()` are shown in the native logger.** Requires Godot 4.5+.
See #133
- [x] **Feat: `print_debug()` shows the file and line in the native logger.**
Godot 4.4 and older only report them when the game is started from the editor. See #134
- [x] **Feat: logs can disappear from the screen overlay after a while.** Off by default, see `screen_overlay_lifetime`.
See #208
- [x] **Feat: expression buttons**, available as button groups in the expression monitor.
See #124
- [x] **Feat: open windows as OS windows by default**, see `os_window_by_default`. Their position and size are remembered.
See #182
- [x] **Feat: use your own shader instead of the CRT one**, e.g. `screen_crt_effect.set_shader("res://my.gdshader")`.
See #143
- [x] **Feat: alerts for leaked (orphan) nodes.** Off by default, see `orphan_node_alert`.
See #146
- [x] **Improve: the native logger doesn't need file logging in Godot 4.5+.**
- [x] **Bugfix: `toggle_console` doesn't close the console when it's in an OS window.**
- [x] **Bugfix: the escape key could close a window that is hidden or popped out.**

## [1.7.10] Maintenance Update

Tested with Godot 4.2, 4.3, 4.4, 4.5, 4.7 and 4.8.

- [x] **Feat: assignments in the developer console**, e.g. `player.position.x += 10`.
- [x] **Feat: access engine singletons in the developer console**, e.g. `Engine.max_fps`, `OS.get_name()`.
- [x] **Improve: script errors raised by an expression are reported as a failure**, with the file and line.
Requires Godot 4.5+ and a debug build.
- [x] **Improve: replaced the CRT shader with a new one under the MIT license.** The old one was licensed for non-commercial use only.
See #225
- [x] **Improve: script UIDs are included.**
See #220
- [x] **Bugfix: errors and warnings are shown as plain messages in the native logger in recent Godot versions.**
Errors reported by the engine, scripts and shaders are recognized now as well.
- [x] **Bugfix: the game freezes when a lot of messages are logged at once.**
See #188
- [x] **Bugfix: autoloads stored as UIDs are not recognized (Godot 4.4+).**
See #224
- [x] **Bugfix: broken config file prevents the console from loading.**
See #223
- [x] **Bugfix: `PankuConsolePlugin` can't be resolved in exported projects.**
See #222
- [x] **Bugfix: help text is not found for some names, e.g. `_HELP_PLAYER`.**
- Added automated tests. See #32
- Others. See #194 #196 #197 #198 #199 #204 #205 #207 #213 #214 #216 #217 #218

## [1.7.9] Maintenance Update

- [X] **Bugfix: Config loading does not work in exported projects**
See #178 #180

## [1.7.8] Maintenance Update

- [x] **Feat: scalable UI.**
See #165 #166 #169 #174 

- [x] **Feat: custom default config.**
See #173 

- [x] **Feat: disable plugin on release.**
See #159

- Others.
See #161 #162 #172

## [1.7.7] - 2024-01-07

- [x] **Feat: a snake game?**
See dc5d180, d08b9d6
- [x] **Improve: reworked variable tracker to adapt to more complicated scenarios**
See  #153  
#154
- [x] **Bugfix: uncaptured mouse in FPS games.**
See #147 
- [x] **Bugfix: ObjectDB instances leaked at exit.**
See #150 
- [x] **Bugfix: `Panku.notify` invalid tween.**
See #139 
- [x] **Bugfix: Assigning a key to an expression will trigger immediately.**
See #155 
- [x] **Bugfix: Open settings window twice and close then will cause crash**
See #156 

## [1.7.0] - 2023-11-16

### Added

- Track autoload variables and current scene automatically.
- Resident nofitications with id.
- Add side menu to dev console.

### Changed

- Better support for FPS-like games.

### Fixed

- Tons of bug fix.

## [1.5.161] - 2023-07-01

A total refactor of previous version by modularizing the code and adding more features. Now the project is much more readable, maintainable and extensible.

Full documentation is still under construction.

If you have any questions or suggestions, please feel free to post on discussion board or create an issue on github.

Some notable changes are:

### Added

- You can now create and manage expression monitor groups by typing`expression_monitor.open_window()`
- Press the window title to collapse or expand the window.

### Changed

- You can now type `general_settings.open()` to open settings.
- type `interactive_shell.open_launcher()` or `interactive_shell.open_window()` to get interactive shell of different styles.

### Fixed

- Smooth scrolling is now working perfectly.

## [1.4.106] - 2023-05-25

Missing changelog for this version.

## [1.4.85] - 2023-03-07

Missing changelog for this version.

## [1.3.64] - 2023-02-09

Missing changelog for this version.

## [1.3.61] - 2023-02-03

Missing changelog for this version.

## [1.2.32] - 2022-12-30

Missing changelog for this version.

## [1.1.23] - 2022-12-07

Missing changelog for this version.

## [1.0.1] - 2022-11-22

Missing changelog for this version.