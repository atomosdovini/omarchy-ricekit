# Contributing

Bug reports, templates and fixes are welcome.

## Run your copy

```sh
git clone https://github.com/atomosdovini/omarchy-ricekit
ln -s "$PWD/omarchy-ricekit" ~/.config/omarchy/plugins/io.github.atomosdovini.ricekit
omarchy-shell shell rescanPlugins && omarchy plugin enable io.github.atomosdovini.ricekit
```

Remove an installed copy first. After editing QML, run `omarchy-restart-shell`.

## Layout

| Path | What |
|---|---|
| `Overlay.qml`, `BarWidget.qml` | What the shell loads |
| `models/*.js` | Pure functions: shapes, colors, fields, text, setup files. All tested |
| `services/` | Capture, detection, settings |
| `studio/` | The interface |
| `render/` | The scene and the parts templates use |
| `templates/` | One file per template |
| `helpers/*.sh` | Everything that runs a program |

## Before a pull request

```sh
node --test tests/run.mjs
tests/helpers.sh
tests/redaction.sh      # covers the screen for about 15 s
omarchy plugin validate .
```

Then go through the parts of [docs/testing.md](docs/testing.md) your change touches.

## Rules worth knowing

- Text that comes from a file or a plugin is drawn with `Text.PlainText`.
- Programs get their arguments as a list. Never build a shell string from a value.
- Nothing from a setup file is run, loaded or installed.
- No network without a click that says so.
- No detected value is invented. Unknown is empty.
- Nothing runs or animates while idle.

Shaders are compiled with `scripts/build-shaders`, which needs `qt6-shadertools`.
