# Release checklist

1. Update `version` in `manifest.json` and add the entry to `CHANGELOG.md`.
2. Run the automated tests and go through [testing.md](testing.md).
3. Look at every template at full size on three themes. Fix what looks off before writing about it.
4. Refresh `preview.png` and `docs/media` if anything visible changed. Use a staged desktop.
5. Commit, tag `vX.Y.Z`, push with tags, and create the GitHub release from the changelog entry.
6. First release only: open a submission at
   [omacom/omarchy-plugin-marketplace](https://github.com/omacom/omarchy-plugin-marketplace/issues/new/choose).
