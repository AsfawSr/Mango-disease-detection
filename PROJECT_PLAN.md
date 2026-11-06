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

Update this section with actual commit milestones and verification results.
Software completion must be distinguished from pending data and field evidence.
