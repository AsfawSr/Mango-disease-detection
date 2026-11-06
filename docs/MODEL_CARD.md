# Model card: inherited mango classifier

## Identity

- Asset: `my_tflit_app/assets/model_unquant.tflite` inside the imported project.
- SHA-256: `99d5028cdae5bf3281e560397b04007cb33801e7feca1f9e551a4fc527c89ece`.
- File size: 2,090,732 bytes. The root-level imported model has identical bytes.
- Class order: Gall Midge, Healthy, Sooty Mould.
- Upstream README describes a Teachable Machine export. The original training
  project, architecture, hyperparameters and training membership are unavailable.
- The filename contains `unquant`, but the filename alone does not prove the
  architecture, numerical precision throughout the graph, or model accuracy.

## Current application contract

- Exactly one float32 input with shape `[1, height, width, 3]`, dimensions read
  from the model at initialization. Exactly one float32 output `[1, 3]`.
- JPG/PNG only; maximum compressed size 20 MiB and decoded size 24 megapixels.
- Decode first frame, apply EXIF orientation, stretch to model dimensions using
  bilinear interpolation, RGB channel order and divide pixel values by 255.
- Pipeline ID: `rgb-exif-bilinear-mean0-std255-v1`.
- Normalization retains the original app's mean 0 / standard deviation 255.
  Its compatibility with the original export has **not** been established.
  The new explicit resize/orientation path also needs reference-output checking.
  Do not describe this implementation as validated preprocessing.
- Model SHA and ordered labels are checked before inference. Unexpected tensor
  types/shapes, invalid probabilities and unreadable images fail explicitly.
- Input preprocessing and native inference run off the UI thread. Each worker
  creates/closes an interpreter. This favors simple ownership and error cleanup;
  benchmark latency on target phones before optimizing interpreter reuse.
- Provisional acceptance: top score >= 0.70 and lead over second score >= 0.15.
  This policy is not calibrated and cannot guarantee rejection of unrelated input.

## Evidence status

No independent test set, accuracy report, calibrated confidence, fairness or
field robustness evidence exists. The inherited dataset has 55 files in each
of three class directories; those directory labels are not expert verification.
Near-duplicate/related leaf shots may exist even if exact hashes are unique.

The software tests use synthetic inputs and controlled classifier responses.
They verify software behavior, not the real model's disease-detection accuracy.
An APK build verifies packaging, not real-device inference or scientific validity.

## Intended use and exclusions

An experimental aid for inspecting mango-leaf photos within the three supported
classes. No support for other mango diseases, other plants, mixed infections,
fruit/trunk diagnosis or unrestricted scene understanding. No treatment advice
is generated. Confirm findings with an agricultural expert before acting.

## Next evidence required

1. Recover original export preprocessing/reference outputs, or train and export
   a replacement with documented data, architecture and input transformation.
2. Run the actual model and identical app pipeline on an Android phone.
3. Collect independent, reviewed validation and sealed final-test groups.
4. Freeze model/preprocessing/thresholds using development and validation data.
5. Report final-test class metrics, failures, coverage, interval and conditions.
6. Resolve redistribution permissions for inherited model, images and code.
