# Mango Leaf Check

Offline mango-leaf classification for Gall Midge, Healthy and Sooty Mould.
Accuracy has not been independently verified. Prediction confidence is not
measured accuracy.

## Run

Use Flutter 3.44.2 and an Android phone/emulator (API 24 or later):

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d DEVICE_ID
```

See the repository's [run and evaluation guide](../../docs/RUN_AND_EVALUATE.md),
[model card](../../docs/MODEL_CARD.md), and [project plan](../../PROJECT_PLAN.md).

No backend is required. This app does not upload photos or save diagnosis history.
