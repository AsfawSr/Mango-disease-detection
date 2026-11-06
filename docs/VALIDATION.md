# Validation protocol

## Scope

The model supports Gall Midge, Healthy and Sooty Mould mango-leaf images only.
It does not diagnose all mango diseases or certify that a leaf is healthy.
An unrelated image can receive a high confidence score. Expert confirmation is
required before acting on a suspected disease. There is no validated accuracy
result in this repository.

## Collect independent data

Keep the inherited 165 images as `development`, with source and training use
marked unknown. A random split of these files cannot establish independence
from the existing pretrained model. Do not call it a test set.

Collect new photos with consent and record: image ID, leaf/tree/orchard group,
date, device, lighting, background, expected class, expert reviewer and review
status. Use stable non-identifying group IDs. Include different farms and trees,
phones, distances and lighting, not only clean close-ups. Label ambiguous cases
as unresolved and obtain review before including them in scored data. Keep
unsupported inputs separately for rejection checks rather than assigning them
one of the three supported labels.

Use separate training, validation and final-test groups. Keep the same leaf,
tree, burst sequence and augmented variants together. Prefer orchard-level
separation where possible. Detect exact duplicate hashes; manually inspect
near-duplicates, which file hashing cannot detect. Keep the final test set
sealed until preprocessing, model and decision thresholds are frozen.

Sample size must be chosen for the desired uncertainty and coverage. An initial
target of 100 independent images per class (300 total) is a planning example,
not a guarantee of sufficient sample size. Correlated photos from one tree are
not equivalent to independent samples from many trees.

## Measure the deployed pipeline

Freeze the model SHA-256, ordered labels, resize method, EXIF orientation,
normalization, rejection threshold, app revision and device/runtime. Verify the
original export's input contract or retrain/export a replacement with documented
settings. Evaluate the exported model through the same code used by the app.
Record image failures; never silently drop errors or rejected predictions.

Report top-1 accuracy across every supported-label test image; per-class
precision, recall, F1 and support; confusion matrix; accepted-prediction accuracy;
acceptance/rejection coverage; and a 95% Wilson interval for top-1 accuracy.
Accepted-only accuracy cannot replace accuracy across the complete test set.
Wilson intervals assume independent observations; clustered field data require
an analysis accounting for grouping before a strong population-level claim.

## Release decision

A point estimate of 90% does not prove the population accuracy is at least 90%.
Report the measured percentage, test size, conditions and interval. If the
requirement is statistical evidence of *at least* 90%, predefine a lower-bound
criterion and sample design before testing. Also predefine acceptable recall
for each disease so strong healthy-class results cannot hide missed diseases.

If the target fails, inspect errors on development/validation data, improve
labels/diversity, fine-tune or retrain, and evaluate the next candidate on a
fresh final test set. A backend is needed only if a tested deployment requirement
cannot be met on device; it does not create accuracy on its own.
