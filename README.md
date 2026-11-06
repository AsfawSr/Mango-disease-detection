# Mango Leaf Check

An Android app that checks mango-leaf photos for **Gall Midge**, **Healthy**, or
**Sooty Mould** using a TensorFlow Lite model on the device. This repository is
maintained by Asfaw.

Choose a photo from the gallery or take one with the camera to see a predicted
class and its confidence. The app processes photos locally without a backend.

## Features

- Camera and gallery input with loading, retry, and error handling.
- On-device prediction with confidence and an uncertainty message.
- Model checksum, label-order, and input/output compatibility checks.
- Dataset auditing and an on-device evaluation workflow using the app's prediction code.

## Validation status

**Model accuracy has not been independently verified.** A confidence score is
not a measured accuracy result, and the project does not currently support a
90% accuracy claim.

Static analysis, all 16 software tests, and the Android debug APK build passed.
Phone testing is pending. The existing 165 images are development data with
unverified training membership and labels. New independently reviewed photos
and verification of the original model's expected preprocessing are still needed.

The model supports only the three listed classes. Other diseases or unrelated
photos can produce incorrect results, including high-confidence results.
Confirm suspected disease with an agricultural expert.

## Run locally

Use Flutter **3.44.2**, Dart **3.12.2**, Android SDK **36**, and JDK **17 or 21**.
Connect an Android phone with USB debugging enabled, or start an emulator.
Android **7.0 / API 24** or later is required.

From this repository's root:

```sh
cd "image-classification-mango-disease-detection-flutter/my_tflit_app"
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

Replace `DEVICE_ID` with the Android device ID reported by Flutter.

## Check and build

Run these commands from the Flutter application directory:

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The APK is written to `build/app/outputs/flutter-apk/app-debug.apk` inside that
directory. Production signing and release validation are pending.

## Project layout

| Location | Contents |
| --- | --- |
| `image-classification-mango-disease-detection-flutter/my_tflit_app/` | Flutter app, tests, and evaluation tools |
| `image-classification-mango-disease-detection-flutter/dataset/` | Inherited development images |
| `evaluation/` | Data-collection and manifest templates |
| `docs/` | Model details, validation protocol, and run instructions |
| `.github/workflows/` | Automated software and Android build checks |
| `web-demo/` | Standalone interactive browser demo, ready for Vercel |

## Portfolio demo

The [browser companion](web-demo/README.md) lets visitors try the model with a
photo or three development samples without installing the Android app. It is a
separate JavaScript/WebAssembly implementation, with local image processing,
confidence scores, project notes and Vercel deployment configuration.

Its browser-specific preprocessing has not been established as numerically
equivalent to the mobile pipeline. Neither implementation has independently
verified accuracy. See the demo guide for checks completed and remaining browser
validation. No live Vercel deployment is claimed yet.

## Documentation

- [Project plan](PROJECT_PLAN.md)
- [Run and evaluation guide](docs/RUN_AND_EVALUATE.md)
- [Model card](docs/MODEL_CARD.md)
- [Validation protocol](docs/VALIDATION.md)
- [Release checklist](docs/RELEASE_CHECKLIST.md)

## Privacy and scope

The app does not upload photos or save diagnosis history. Accounts, cloud sync,
and an expert-review service are outside the current offline application scope.
Android is the mobile app's current target; iOS and desktop have not been
validated. The native Flutter app does not support web; `web-demo/` provides a
separate browser companion.

## Acknowledgements

See [source attribution and provenance](NOTICE.md) for the starting code, model,
and dataset. Redistribution permissions remain unresolved.
