<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
    <img src="assets/logo-light.svg" alt="RiceKit" width="88">
  </picture>
</p>

<h1 align="center">RiceKit</h1>

<p align="center"><b>Your desktop. Ready to share.</b><br>
One shortcut turns your Omarchy setup into a poster, a blueprint or a collectible card,<br>
with your theme, font, bar, apps and plugins already filled in.</p>

![RiceKit: a Setup Card, a magazine cover and a blueprint made from three desktops](preview.png)

RiceKit answers "what theme is that?" before anyone asks. Press the shortcut, pick a template
with the arrow keys, press Enter. The picture is in your Pictures folder, and the post text is
one click away.

![Opening RiceKit, going through the templates, moving a mark and exporting](docs/media/demo.gif)

<sub>Every picture on this page was made with RiceKit from staged desktops running themes and wallpapers that ship with Omarchy.</sub>

## Install

```sh
omarchy plugin add https://github.com/atomosdovini/omarchy-ricekit --enable
```

Open it from a terminal:

```sh
omarchy-shell shell toggle io.github.atomosdovini.ricekit '{}'
```

RiceKit never touches your keybindings. `SUPER + SHIFT + PRINT` is free in a stock Omarchy, so if
you want it, add this line to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + PRINT", "RiceKit", "omarchy-shell shell toggle io.github.atomosdovini.ricekit '{}'")
```

The installer also asks where to put a small button on your bar. Left click captures the screen,
right click lets you draw a region.

<details>
<summary>Add RiceKit to the Omarchy menu</summary>

Put this in `~/.config/omarchy/extensions/omarchy-menu.jsonc`:

```jsonc
{
  "trigger.capture.ricekit": {
    "icon": "󰄀",
    "label": "RiceKit",
    "action": "omarchy-shell shell summon io.github.atomosdovini.ricekit '{}'"
  }
}
```

</details>

### Remove

```sh
omarchy plugin remove io.github.atomosdovini.ricekit
rm -r ~/.local/state/ricekit   # settings, presets and a kept "before" capture
```

Remove the keybinding and the menu entry too, if you added them. Your exported pictures stay.

## Templates

| | |
|---|---|
| **Studio**<br>A product shot with a caption.<br>![](docs/media/studio.jpg) | **Blueprint**<br>Measured and numbered. Drag the marks where you want them.<br>![](docs/media/blueprint.jpg) |
| **Bento**<br>Desktop, colors, type and plugins in tiles.<br>![](docs/media/bento.jpg) | **Terminal**<br>A fetch, with a picture.<br>![](docs/media/terminal.jpg) |
| **Cinema**<br>Afloat over your own wallpaper.<br>![](docs/media/cinema.jpg) | **Before & After**<br>Two captures and a seam you can drag.<br>![](docs/media/compare.jpg) |
| **Minimal**<br>Just the desktop, with even margins.<br>![](docs/media/minimal.jpg) | **Setup Card**<br>Its serial number comes from your theme's name and colors, so the same setup always gets the same one.<br><img src="docs/media/card.jpg" width="300"> |
| **Magazine**<br>Big type on an inverted page.<br><img src="docs/media/magazine.jpg" width="300"> | [Write your own](docs/templates.md). A template is one QML file. |

Each one works at 16:9, 1:1, 4:5, 9:16, 16:10, 4:3, 21:9, the screenshot's own shape or a custom
size, up to 4K. Text is drawn at the final size, not scaled up from the preview.

## Keyboard

| | |
|---|---|
| `Enter`, `Ctrl S` | Export |
| `Ctrl C` | Copy the picture |
| `←` `→`, `1` to `9` | Change template |
| `↑` `↓` | Change shape |
| `Ctrl R` | Capture again |
| `Ctrl E` | Cover private parts, crop |
| `Space` | Hide the controls |
| `Ctrl Z`, `Ctrl Shift Z` | Undo, redo |
| `Tab` | Move through the controls |
| `?` | Show this list |
| `Esc` | Go back, then close |

Letters and digits go to the text field while you are typing in one.

## Before you post

RiceKit does **not** look for private text in your screenshot. You do that:

1. Look at the preview at full size (`Space`).
2. Press `Ctrl E` and drag over anything private. **Cover** is a solid block and the only choice
   nobody can undo. Pixelate and Blur can be guessed for short text.
3. Export. Covers are part of the pixels in the file, in every template.

## Before & After

Compare two themes in three steps: open **Before & After** and choose *Keep this capture as
"before"*, change your theme, then open RiceKit again. The kept capture stays in
`~/.local/state/ricekit/before.png` until you replace or delete it. It is stored as captured,
without covers.

## Steal my setup

**Share → Save setup file** writes a small `.ricekit.json` with your theme, font, apps, colors and
plugins. Someone who opens it in RiceKit sees your setup as a card next to their own, with what
matches, what differs and which plugins they are missing.

```json
{
  "format": "ricekit-setup",
  "version": 1,
  "name": "Night shift",
  "setup": { "theme": "Tokyo Night", "font": "JetBrains Mono", "bar": "Archipelago" },
  "plugins": [
    {
      "id": "io.github.atomosdovini.archipelago",
      "name": "Archipelago",
      "repository": "https://github.com/atomosdovini/omarchy-archipelago"
    }
  ]
}
```

A setup file never installs, runs or changes anything. RiceKit can open a plugin's marketplace page
or copy the install commands for you to read first. [Full example](examples/night-shift.ricekit.json),
[schema](docs/setup-file.schema.json).

## Settings

RiceKit remembers your last style. Named presets are under **Style → Presets**. Files live in
`~/.local/state/ricekit`, exports in `Pictures/RiceKit` unless you choose another folder.

The shortcut accepts a starting point:

```sh
omarchy-shell shell toggle io.github.atomosdovini.ricekit '{"mode": "region"}'     # or "all"
omarchy-shell shell toggle io.github.atomosdovini.ricekit '{"monitor": "DP-1"}'
omarchy-shell shell toggle io.github.atomosdovini.ricekit '{"template": "card"}'
```

## Privacy

- Everything happens on your machine. No account, no upload, no telemetry, no ads.
- **One feature uses the network, and only when you press it:** *Check links* asks GitHub, GitLab,
  Codeberg or SourceHut, signed out, whether a plugin's page is public. Until then a link found
  only in a plugin's git settings is left out.
- RiceKit does not read your hostname, user name, addresses or shell history, and drops window
  titles from the list Hyprland gives it. A detected value that looks like a path, a login or an address is dropped.
- Hardware details are off until you turn them on.
- The clipboard is read only when you choose *Paste a picture*.
- Captures sit in a private folder in memory (`$XDG_RUNTIME_DIR/ricekit`), deleted when RiceKit closes.
  If the shell crashes, the next start deletes them.
- Locking the session closes RiceKit, cancels a capture on its way and deletes its captures. It only
  captures when the session is known to be unlocked.
- The "Made with RiceKit" credit is a switch, for pictures and for text.

## Requirements

Omarchy 4.6 or newer. Everything RiceKit uses ships with it:

| Tool | For | Without it |
|---|---|---|
| `grim` | Capturing | Required |
| `slurp` | Regions | Capture a whole screen |
| `wl-clipboard` | Copying | Export to a file |
| `jq` | Reading your setup | Required |
| `imagemagick` | Compressing, importing | Export to PNG only |
| `curl` | *Check links* | Links stay out |

Nothing runs while RiceKit is closed. The shell loads it when you open it and unloads it after. While
it is open, a small helper checks once a second whether the session was locked.

## Troubleshooting

**Nothing opens.** `omarchy plugin list` should show RiceKit as enabled. After an update, run
`omarchy-restart-shell`.

**A detail is wrong or missing.** Edit it under **Details**. The arrow next to it brings the
detected value back.

**See what is happening.** Open RiceKit with `'{"trace": true}'` and follow
`journalctl --user -f | grep ricekit`. It logs timings, never content.

## Contributing

Templates are the best place to start: [docs/templates.md](docs/templates.md). Then
[CONTRIBUTING.md](CONTRIBUTING.md) and the [testing guide](docs/testing.md).

## Also by atomosdovini

- [Archipelago](https://github.com/atomosdovini/omarchy-archipelago): floating islands for the Omarchy bar.
- [Currency Ticker](https://github.com/atomosdovini/omarchy-dolar-real): exchange rates in the bar.

[MIT](LICENSE) © [atomosdovini](https://github.com/atomosdovini)
