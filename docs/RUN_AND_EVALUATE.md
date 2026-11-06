# Run and evaluate

## Environment

Use Flutter 3.44.2 / Dart 3.12.2 (the version checked during implementation),
Android SDK 36 and JDK 17 or 21. Android 7.0 / API 24 is the minimum app target.
Install the Android SDK components requested by Flutter and review any license
prompts yourself. iOS requires a Mac, signing and separate native validation.
Web is not a target: this app uses a native TensorFlow Lite interpreter.
Desktop platforms need additional native libraries and are not validated here.

Android builds use AGP 8.11.1, Gradle 8.14 and Kotlin 2.2.20. The project pins
the lifecycle plugin to a version compatible with Flutter's current embedding,
and aligns the TensorFlow Lite plugin's Kotlin target with its Java 11 target.
The Kotlin Gradle plugin still triggers a future-migration warning in Flutter;
keep the Flutter version pinned until a deliberate built-in-Kotlin migration
has been tested. Do not patch dependency files in the global pub cache.

From the repository root:

```powershell
cd image-classification-mango-disease-detection-flutter/my_tflit_app
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d DEVICE_ID
```

Connect an unlocked Android phone with USB debugging enabled, or start an
Android emulator first. Replace `DEVICE_ID` with its actual Flutter device ID.
Do not select Chrome or Windows for the Android validation workflow.

Build an installable development APK:

```powershell
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`. Release signing is not
configured: the inherited Gradle setup signs release builds with the debug key.
Do not distribute that as a production release.

## Development smoke evaluation

These commands run from the Flutter application directory. They do not need
Python or a backend. The generated manifest and image-containing test source
are ignored by Git. The test images are embedded in the generated integration
test, not the normal application. Never commit generated test source or photos.

```powershell
dart run tool/inventory.dart ../dataset ../../evaluation/generated/development.json
dart run tool/prepare_evaluation.dart ../../evaluation/generated/development.json
flutter drive --driver=test_driver/evaluation_driver.dart --target=integration_test/generated/evaluate_test.dart -d DEVICE_ID
dart run tool/report_evaluation.dart ../../evaluation/reports/device-results.json ../../evaluation/reports/development-summary.json
```

The inventory records all 165 inherited images as development data with unknown
provenance. Preparation checks actual file hashes, duplicate bytes, cross-split
groups, labels, file readability and the app model checksum. Hashing does not
detect visually similar or augmented copies. Every supplied split is audited;
only the development split is scored for this purpose.

The device test calls `TfliteLeafClassifier`, the same service the app uses.
It records class scores, image failures and elapsed prediction time. The driver
writes raw results plus a summary to `evaluation/reports/device-results.json`.
The report tool independently recomputes the summary from the raw results.
Initialization failures fail the run; image failures are retained in the results.
A failed driver/device run may leave an old results file: check the recorded
revision and remove/archive stale output before starting another run.

The generated test freezes the bytes and source revision at preparation time.
Regenerate after changing model, preprocessing, source or data. Reports explicitly
identify a dirty working tree. Preserve a matching Git revision for published
experiments. Large datasets may need multiple runs with a reviewed aggregation
protocol; this simple runner embeds the selected photos in one test build.

## Independent evaluation

Copy `evaluation/manifest.example.json` to a private/ignored manifest location.
Fill paths relative to that manifest (absolute file URIs are also supported),
unique image IDs, supported labels, group IDs, split, reviewer and label
verification. Include known training/validation images in the manifest audit to
detect cross-split duplicate or group leakage, even though only `test` is scored.

Set `purpose` to `independent-test` and `independence_confirmed` to true only
after documenting that the test groups were excluded from training, threshold
selection and model selection. An attestation is not proof; retain collection
and training records. Original model training membership is unknown, so use
newly collected images rather than relabelling inherited data as independent.

Run preparation with that manifest, run the same device command, then generate
a separately named summary. Report all classes, support, top-1 accuracy, Wilson
interval, confusion matrix, errors, coverage and accepted-only accuracy. The
summary flags whether all three classes were represented. A result from one
class cannot substantiate the three-class product claim.

JSON metrics are fractions (0.90 means 90%). Undefined precision/recall and
accepted-only accuracy are `null`. Matrix rows are true labels; columns are model
predictions. Image failures are outside the matrix but included in support,
recall and overall accuracy denominator. Rejected predictions retain their
top-1 label for overall metrics; acceptance-only metrics are reported separately.

The current report always warns about unverified original-export preprocessing.
Even independent test results require evidence review; there is no automatic
"90% guaranteed" or production-readiness certification.
