# AZURELINE DRIVE — Coastal Loop

A Godot 4.4, landscape-first 3D driving prototype for Android ARM64.

## Project

The full project source is in `AZURELINE-DRIVE/`. Start with `README_AR.md` and `BUILD_STATUS_AR.md`.

The car model is generated from original procedural geometry. From the project folder:

```bash
python -m pip install -r requirements.txt
python tools/generate_gt3_rs.py
```

Then open `project.godot` in Godot 4.4, wait for asset import, configure matching Android export templates and SDK/JDK tools, and export the preset `Android ARM64`.

Expected output:
`AZURELINE-DRIVE/build/AZURELINE-DRIVE-Android.apk`

## Current build status

- Source files are committed to this repository.
- The original full ZIP source package is available in the current ChatGPT conversation.
- A verified APK has **not** been produced yet.
- No Android device installation or performance test has been completed.

Please treat this as a development source, not a release-ready game.
