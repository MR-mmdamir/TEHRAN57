# TEHRAN 57

Mobile-first 3D driving game foundation using Godot 4.4.1 and the Compatibility renderer.

## Current state

This repository started empty. This commit establishes a **prototype foundation**, not the complete game.

Included:
- Procedural test street grid and simple buildings (not real Tehran GIS data).
- Procedural Peykan-inspired test mesh (not a production-quality historical model).
- Keyboard and on-screen touch controls.
- Basic arcade vehicle controller and seven camera presets.
- Local JSON save data and a test-credit button.
- GitHub Actions headless validation workflow.

Not yet implemented:
- OpenStreetMap import, accurate Tehran geometry, landmarks or building dataset.
- Detailed vehicle asset collection, wheel/suspension simulation and vehicle-specific physics.
- Functional dealership, owned-car selection and tuning parts.
- Full weather/time systems, reflections, AO, bloom and mobile graphics presets.
- Verified Android/iOS release builds and signing.

## Run locally

Install Godot 4.4.1, open this folder, and run the main scene at res://scenes/main.tscn.
The project uses the Compatibility renderer for broad mobile support.

## Android release

No APK or AAB is included in this initial foundation. Android export requires Godot export templates and Android SDK/JDK configuration. A signed release additionally requires a keystore and credentials stored as GitHub Actions secrets.
