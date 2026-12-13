# AZURELINE DRIVE — Coastal Loop

A Godot 4.4.1, landscape-first 3D coastal driving game prototype for Android ARM64.

## Project

The full project source is in `AZURELINE-DRIVE/`. Read `README_AR.md` and `BUILD_STATUS_AR.md` for setup and status.

Version 0.4.0 adds a procedural premium showroom, three paint finishes, racing-red wheels, Automatic / Manual PDK / Lane Assist Cruise driving modes, manual shifters, configurable traffic and license plates, and an in-game control guide.

The vehicle is generated from original procedural geometry. From the project folder:

```bash
python -m pip install -r requirements.txt
python tools/generate_gt3_rs.py
```

Then open `project.godot` in Godot 4.4.1, wait for asset import, configure matching Android export templates and SDK/JDK tools, and export the preset `Android ARM64`.

Expected output:
`AZURELINE-DRIVE/build/AZURELINE-DRIVE-Android.apk`

## Validation status

This is a development-source update. Godot import, APK export, Android installation, touch input and device performance still require a successful CI build and an actual device test. Do not treat the APK as release-ready until those checks pass.
