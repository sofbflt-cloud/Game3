# Changelog

## 0.4.0 — Premium showroom / configurable driving
- Added a procedural 3D vehicle showroom with panoramic glazing, architectural lighting, display plinth and three camera angles.
- Replaced the basic setup panel with a garage flow inspired by the supplied reference: white, racing red and silver paint finishes; driving-mode selector; traffic and license-plate toggles; centre-view and controls actions.
- Added Automatic, Manual PDK and Lane Assist Cruise modes.
- Added six-speed manual shifting through on-screen controls and Q/E keyboard bindings, with gear-aware speed caps.
- Added cruise-speed holding and lane-centering assistance; braking cancels cruise hold.
- Added optional traffic visibility/simulation and configurable front/rear AZURELINE plates.
- Added a control-reference overlay and mode telemetry.
- Updated the generated hero-car wheel material to racing red.
- Preserved the Android landscape target and Compatibility Renderer.
- Optimized repeated showroom trim with MultiMesh instances to reduce draw calls on mobile.
- GitHub Actions / Godot 4.4.1 headless import, Android ARM64 APK export and APK ZIP integrity validation passed; physical Android device performance remains unverified.

## 0.3.0 — Reference HUD / 911-inspired car / audio
- Replaced the starter car with an original 911 GT3 RS-inspired procedural GLB.
- Merged static meshes by PBR material to reduce mesh nodes from 151 to 28 while retaining four independent wheel pivots.
- Reworked the cockpit-style tachometer dial with digital speed, gear, and RPM readouts.
- Repositioned the HUD to match the supplied landscape reference: challenge stack, centre score meter, circular minimap, and large lower-right instrument dial.
- Added touch steering, brake, and throttle buttons, plus camera, sound, and pause controls.
- Added generated engine, coastal ambience, wind, and tire-contact audio layers.
- Kept point rewards tied to controlled clean-line driving on a fictional closed circuit.
- Bumped Android package version to 0.3.0.
- No APK build had been confirmed.

## 0.2.0
- First version of the coastal-loop driving project.
