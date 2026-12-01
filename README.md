# Anatomy Prototype

Standalone Flutter skeleton viewer. This repository does not change the Nabil app or the admission portal.

## Scope

Arabic RTL interface, local 3D skeleton, orbit/pinch zoom, tap selection, selected-bone highlight, English source label and FMA identifier, name/FMA search, individual hide, restore all, camera reset and attribution.

v0.2.0 adds: tap a selected part (or تركيز) to frame it, عزل/فك العزل isolate toggle, saved scenes (camera pose, hidden parts and selection, persisted locally via shared_preferences) and an Arabic UI polish pass. Saved scenes stay on the device; nothing is uploaded.

202 source mesh parts, not a claim of a complete skeleton. The catalogue has two entries called hyoid bone, distinguished by unique source file IDs. Coccyx, ear ossicles and sesamoids were not identified in the selected source. No clinical/anatomical expert review has been performed. This is not a diagnostic tool.

## Build

Flutter 3.50.1 stable, Java 17. CI creates the Android scaffold, enables Flutter GPU, initializes flutter_scene, analyzes, tests, validates GLB and builds the APK. The initial APK is debug-key signed by Flutter's scaffold for testing, not Play Store distribution. CI publishes a prerelease inside this private repository, not a public release. The redundant Actions artifact upload is omitted because the account artifact-storage quota is full; private release assets provide the download route.

```
flutter create . --platforms=android --org app.nabil.anatomy
python3 tool/configure_android.py
flutter pub get
dart run flutter_scene:init --no-skills
flutter run --enable-flutter-gpu
```

The GLB and catalogue are bundled. No remote model fetch, analytics, database or account is used by the app. Flutter GPU support and performance must be checked on the target Android device. Web/PWA is not part of this Android prototype acceptance gate.

## Acceptance on a phone

- Start in airplane mode. Confirm a full skeleton appears.
- Orbit front/back and zoom in/out, check mesh surfaces and orientation.
- Tap small and overlapping bones, verify the label matches the highlighted part.
- Search by English name and FMA, select a result.
- Hide several parts; restore all. Reset camera.
- Rotate the device; check RTL layout, text overflow, gestures and thermal/frame-rate behavior.

CI cannot establish medical accuracy or physical-device usability. Expansion is gated on phone testing and the owner's next approval.

## Source and licence

BodyParts3D, © The Database Center for Life Science licensed under CC Attribution 4.0 International

- https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html
- https://dbarchive.biosciencedbc.jp/jp/bodyparts3d/lic.html
- https://creativecommons.org/licenses/by/4.0/

Adapted from BodyParts3D 4.0 partof OBJ 99% data: selected bone meshes, converted OBJ to GLB, metres/Y-up coordinates, recalculated normals, unique node IDs. Source labels retained in the catalogue.
