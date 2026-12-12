# AZURELINE DRIVE

**Coastal Loop · Godot · Android ARM64 · Landscape**

This is the current development source for AZURELINE DRIVE.

## Restore the source archive

The compressed source archive is split into GitHub-friendly chunks in this repository.

On Linux / Ubuntu / Termux, download the repository files, place all `AZURELINE-DRIVE-source.tar.xz.part*` files in the same directory, then run:

```bash
cat AZURELINE-DRIVE-source.tar.xz.part* > AZURELINE-DRIVE-source.tar.xz
tar -xJf AZURELINE-DRIVE-source.tar.xz
```

The extracted project folder is `AZURELINE-DRIVE/`.

## Android export

The project contains an Android ARM64 export preset and targets landscape orientation. Use a matching Godot editor/export template version and configure Android export tools before exporting.

Expected output path:
`AZURELINE-DRIVE/build/AZURELINE-DRIVE-Android.apk`

## Build status

This repository commit contains the source archive only. An APK has **not** yet been built or device-tested. The source is an in-development prototype; performance and compatibility on Android hardware still need testing.
