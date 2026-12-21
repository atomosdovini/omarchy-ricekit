# Testing

## Automated

```sh
node --test tests/run.mjs      # models: shapes, colors, privacy filter, URLs, setup files, text
tests/helpers.sh               # capture and export helpers, in throwaway folders
tests/redaction.sh             # renders every template and looks for covered pixels; covers the screen for 15 s
omarchy plugin validate .
```

## By hand

Open with `'{"trace": true}'` and watch `journalctl --user -f | grep -i ricekit`. There should be no
`WARN` line that names a RiceKit file.

**Capture**
- [ ] Opens on the focused monitor, and RiceKit itself is not in the picture
- [ ] Scaled (1.25, 1.6, 2), rotated and ultrawide monitors
- [ ] A region; `Esc` while drawing brings the studio back
- [ ] `Ctrl R` captures again without the studio in the picture
- [ ] Pressing the shortcut twice does not open two

**Studio**
- [ ] Every template on a dark, a light and a monochrome theme
- [ ] 16:9, 1:1, 4:5, 9:16, 21:9, custom
- [ ] 1366 × 768 and a portrait monitor
- [ ] Tab reaches every control and the focus ring is visible
- [ ] Digits typed in a text field do not switch templates
- [ ] A long title, an empty title, details off, no plugins

**Privacy**
- [ ] A cover shows in every template, in the file and in the clipboard
- [ ] Pixelate and Blur leave no readable text on a password-sized line
- [ ] `ls $XDG_RUNTIME_DIR/ricekit` is empty after closing, exporting and cancelling
- [ ] Lock with the studio open, and while drawing a region: RiceKit is gone after unlocking
- [ ] The setup file holds no path, address or hardware

**Export**
- [ ] The file's pixel size equals the size shown under Share, on a scaled monitor too
- [ ] PNG, JPEG, WebP, a transparent page
- [ ] A folder with spaces and accents, and one that cannot be written to
- [ ] Copy, then paste in a browser

**Setup files**
- [ ] Save, open, compare. The example in `examples/` opens
- [ ] A broken file gives a message, not a crash
