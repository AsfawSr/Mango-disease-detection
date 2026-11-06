# Project plan

Goal: a reliable offline mango-leaf classifier with reproducible evaluation.
90% is an evaluation target, not an existing result or a guarantee.

## Commit sequence

1. **Baseline**: preserve the imported app, model and dataset with attribution;
   use the outer repository and preserve empty nested Git metadata as a backup.
2. **Plan and evidence requirements**: document scope, model provenance, data
   collection, independence rules, and the conditions for an accuracy claim.
3. **Reliable application**: isolate model inference from UI; wait for loading;
   handle cancellation, bad images, empty/invalid output and errors; prevent
   overlapping predictions; show confidence and uncertainty honestly. Replace
   the old plugin with a supported interpreter and make preprocessing explicit.
   Verify with meaningful classifier and widget tests, formatting and analysis.
4. **Evaluation tools**: build a hashed image manifest, detect duplicate and
   group leakage, run the exact application inference pipeline on device, and
   generate accuracy, per-class precision/recall/F1, confusion matrix,
   uncertainty coverage and a 95% Wilson interval. Test metrics and input checks.
   Existing data may support smoke tests only, never independent accuracy claims.
5. **Delivery**: document run/evaluation commands, add CI checks, record actual
   test/build results, and provide a phone and field-validation checklist.

## Acceptance and limits

- Predictions run on device without an API or database.
- One shared image preprocessing and inference implementation is used by the
  application and the evaluation runner.
- The existing model is retained. Its original export settings and training
  membership are not known. Preprocessing compatibility needs verification
  against original export evidence or a reproducibly retrained replacement.
- Confidence thresholds are provisional until selected on validation data.
  They do not detect every unsupported image and do not guarantee correctness.
- Do not retrain, select a threshold, or choose a model using the final test set.
- No new independently labelled photos are available (confirmed by the owner).
  Real-world testing and a 90% claim remain pending collection and expert review.
- A public release also needs redistribution permission for inherited assets,
  device checks and production signing. No remote push is part of this work.

## Completion record

1. `8cb7a86` — baseline import and attribution.
2. `e6b5fe0` — plan and independent-validation protocol.
3. `bbe8357` — reliable offline prediction flow, explicit preprocessing,
   confidence/uncertainty display and application tests.
4. `582820e` — data inventory/audit, shared on-device evaluation, complete-result
   metrics, Wilson interval, collection templates and evaluation tests.
5. Delivery commit — Android dependency/build compatibility, CI, model card,
   run/evaluation guide and release checklist.

Verified: formatting, static analysis, 16 unit/widget tests, and preparation of
the 165-image development manifest and embedded evaluation source. Android
debug APK build succeeded with Flutter 3.44.2 / JDK 21, and the model packaged in
the APK matches the recorded SHA-256. No real model accuracy was measured by
those software/build checks. CI is defined but has not run remotely.

Phone evaluation is pending at the owner's request. Device discovery on this
PC also failed due to an ADB server/protocol error. No independent labelled
data is available. Original-export preprocessing compatibility, field evidence,
model improvement/retraining if needed, asset permissions and production
signing remain explicit requirements before a validated public release.

## Browser portfolio companion

Added `web-demo/` as a separate Vercel-ready website: project overview,
photo/sample selection, actual TensorFlow Lite WebAssembly inference in a worker,
confidence/uncertainty, validation notes and credits. Ten browser-demo logic tests,
static integrity checks and local HTTP checks pass. The actual worker/engine
also passes a Node-VM synthetic-input smoke test. Browser UI automation was
unavailable, so responsive rendering, deployed CSP and real-browser compatibility
remain to be checked. Browser preprocessing equivalence and accuracy are unverified.
The existing Vercel login token was invalid; deployment remains with the owner.
