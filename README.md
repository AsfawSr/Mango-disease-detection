# Mango disease detection

An offline Flutter application for classifying mango-leaf photos as Gall Midge,
Healthy, or Sooty Mould. The application lives in
`image-classification-mango-disease-detection-flutter/my_tflit_app`.

## Starting point and attribution

The starting files were present locally without commit history. Their README
references https://github.com/WinsWebsA/image-classification-mango-disease-detection-flutter.
Public upstream commits identify WinsWebsA / Amankwaa Ernest Winchester and
amankwaa (GitHub account winsweba). This repository's initial commit records a
local import, not authorship of the original application, model, or images.
No upstream license was included; permission to redistribute these materials
must be resolved before public release. No license is invented here.

The empty nested Git metadata was preserved in the ignored `.nested-git-backup`
directory. The outer repository is the working repository for all new commits.

## Accuracy status

**Unverified. No 90% accuracy claim is supported yet.** The existing dataset has
55 files per class (165 total); training membership, source permissions, and
label verification are unknown. It is development data only. There are currently
no independent labelled test photos. Prediction confidence is not measured
accuracy. No backend is required for on-device predictions.
