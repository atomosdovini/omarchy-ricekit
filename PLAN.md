# RiceKit plan

One shortcut turns an Omarchy desktop into an image worth sharing.

## Decisions

| Question | Decision | Why |
|---|---|---|
| Interface | Large preview, narrow inspector on the right, live template strip below | A floating toolbar (A) hid the templates, which are the product. Contextual full-screen controls (C) looked good in stills but nothing said what to press first. |
| Rendering | One QML scene, scaled for the preview and grabbed at output size | Preview and export cannot drift apart, and text is drawn at the final resolution. Shader effects do not survive Qt's offscreen platform, so export happens in the live shell. |
| Encoding | Grab to an uncompressed file, compress with ImageMagick in the background | Qt's PNG encoder blocks the shell's only UI thread. |
| Redaction | Baked into the texture every template samples | A template cannot reach the original pixels, so it cannot leak them. |
| Annotations | Compositor geometry only | Blueprint labels what Hyprland says is there. Anything else is placed by hand. |
| Type | The user's own font | The image is about their setup, and it needs no bundled fonts. |
| Links | A plugin's own `repository` field, or a check the user asks for | An installed plugin may come from a private repository. |

## Status

- [x] Research, 4K export prototype
- [x] Models, detection, tests
- [x] Rendering and nine templates
- [x] Studio interface, keyboard, presets, undo
- [x] Redaction, sharing text, setup files
- [x] Visual QA across palettes, shapes, long and empty text
- [x] Documentation, media, launch kit
- [ ] Marketplace listing

After 1.0: see the roadmap in [docs/launch.md](docs/launch.md).
