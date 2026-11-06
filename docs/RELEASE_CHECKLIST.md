# Release checklist

## Software verification

- [x] Starting code and upstream attribution preserved in Git.
- [x] Plan and staged implementation committed independently.
- [x] Loading, retry, cancellation, uncertainty and prediction failure tests.
- [x] RGB normalization and malformed-image tests.
- [x] Metric, interval, data leakage and complete-result tests.
- [x] Inherited 165-image development inventory and bundle generation exercised.
- [x] Static analysis passes; 16 unit/widget tests pass.
- [x] CI definition added for format, audit, analysis, tests and debug APK build.
- [x] Android debug APK builds successfully with Flutter 3.44.2 / JDK 21;
      packaged model SHA-256 matches the recorded asset.
- [ ] Run the real model on an Android phone/emulator.

## Phone checks

- [ ] Camera and gallery selection, permission denial, cancellation and retry.
- [ ] Background/foreground recovery, including Android camera activity recreation.
- [ ] Small-screen layout, text scaling and readable error messages.
- [ ] Airplane-mode classification with no network dependency.
- [ ] Portrait/landscape EXIF photos, low light, blur, corrupt and large images.
- [ ] Representative low-memory phone; record startup and prediction latency.
- [ ] Generated device evaluation with complete raw image-level results.
- [ ] Verify preprocessing against original export reference outputs or replace
      the model with a documented training/export pipeline.

## Accuracy and data evidence

- [ ] New independent photos collected across trees, orchards and conditions.
- [ ] Labels reviewed by a qualified person; unresolved labels excluded with reasons.
- [ ] Near-duplicates manually reviewed; related leaves/trees kept in one split.
- [ ] Model, preprocessing and thresholds selected without looking at final test data.
- [ ] Sealed final test evaluated with all three classes represented.
- [ ] Report per-class precision/recall/F1, confusion matrix, errors, coverage,
      top-1 accuracy, confidence interval and test conditions.
- [ ] Review per-disease recall and statistical uncertainty against predefined criteria.
- [ ] Keep unsupported-image rejection tests separate from supported-class accuracy.

## Distribution

- [ ] Confirm permission/license for inherited code, images and model.
- [ ] Configure a production application identifier and private release signing.
- [ ] Verify target-phone/native-library compatibility and release-mode inference.
- [ ] Keep private manifests, generated test source and photos out of commits.
- [ ] Ensure public accuracy wording matches actual independent evaluation evidence.
- [ ] If iOS is required: verify minimum deployment target, build/sign on a Mac,
      test the native interpreter and camera/photo permissions on an iPhone.
