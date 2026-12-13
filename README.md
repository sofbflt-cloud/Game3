# AZURELINE DRIVE — Coastal Loop

A Godot 4.4 landscape-first 3D coastal driving game for Android ARM64 (v0.4.0).

## Project

The full project source is in `AZURELINE-DRIVE/`. Start with `README_AR.md` and `BUILD_STATUS_AR.md`.

Version 0.4.0 adds automatic/manual six-speed transmission, rechargeable Nitro, improved touch driving controls, additional coastal road details, and a locally saved personal-best score.

The original car model is generated from procedural geometry. From the project folder:

```bash
python -m pip install -r requirements.txt
python tools/generate_gt3_rs.py
```

Open `project.godot` in Godot 4.4, wait for asset import, configure the matching Android export templates and SDK/JDK tools, and export the preset `Android ARM64`.

Expected output:
`AZURELINE-DRIVE/build/AZURELINE-DRIVE-Android.apk`

## Current build status

- Source files are committed to this repository.
- The updated source branch is a development build, not a release.
- A verified APK has **not** been produced.
- No Android device installation or performance test has been completed.

Please treat this as a development source, not a release-ready game.
