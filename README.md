# Machine Learning-Based Engine Health Monitoring Using MATLAB

## Final project status (Stage 15)

This project is a MATLAB software simulation for monitoring six engine sensor values. A saved Decision Tree predicts numeric dataset labels; independent percentile checks flag individual readings; automatic readings travel through genuine MathWorks Virtual 1 CAN channels before inference. The dashboard supports manual readings, six graphs, runtime scenario injection, optional Windows SAPI voice alerts, and CSV session logging.

**Final verification:** 142 regression tests passed, 0 failed and 0 incomplete. Code Analyzer scanned 81 MATLAB files and reported 0 issues. The deterministic 60-sample CAN integration reconstructed all 60 samples and delivered 420 TX and 420 RX frames, with 32 anomalous and 28 within-reference samples and zero duplicates, incomplete samples, transport errors, or ML inference errors. Both protected artifacts match the accepted SHA-256 values. See the [Stage 15 verification report](results/reports/stage15_final_verification_report.md).

### Requirements and launch

- MATLAB R2025b Update 3 on Windows.
- Statistics and Machine Learning Toolbox for classification and training/evaluation.
- Vehicle Network Toolbox and MathWorks Virtual 1 channels for automatic CAN monitoring.
- Windows SAPI is optional for voice alerts. Simulink is not used.

The saved model and reference ranges in `data/processed/` are local ignored artifacts. Follow the [reproducibility guide](docs/reproducibility_guide.md) to obtain publisher CSVs and regenerate them if needed. In Windows CMD:

```cmd
cd /d "C:\Machine Learning-Based Engine Health Monitoring"
matlab
```

At the MATLAB prompt, launch the full dashboard with `app = run_stage14;`.
The [demonstration guide](docs/final_demonstration_guide.md) provides a 5–10 minute walkthrough. `matlab -wait -batch "run_stage12"` runs the deterministic non-UI CAN demonstration.

### Verified model performance

The final Decision Tree uses six standardized features, `MaxNumSplits=30`, Gini criterion, minimum leaf size 1, and empirical priors. On 3,907 held-out publisher test rows it achieved accuracy **0.659841**, macro F1 **0.596498**, and balanced accuracy **0.597122**. The confusion matrix (actual rows, predicted columns, class order `[0,1]`) is `[515 929; 400 2063]`. The majority Class 1 baseline scored 0.630407 accuracy, 0.386656 macro F1, and 0.500000 balanced accuracy. The publisher does not verify the physical meaning of either class.

### Completed features and limitations

- Manual input and automatic seeded monitoring; all six sensor graphs.
- Model predictions, decision-path explanations, independent statistical anomaly checks, and inspection suggestions.
- Seven-frame genuine Virtual 1 transmission and reception before inference.
- Runtime scenario, severity, and duration selection; automatic expiry/recovery and manual cancellation.
- Optional voice alerts, alert history, `%.17g` CSV logging, session summaries, and lifecycle controls.

This is not physical CAN hardware validation, confirmed physical engine fault diagnosis, an automotive cybersecurity intrusion detector, or a certified safety system. Sensor units, label meanings, and split independence are not fully established. Percentile ranges are not safety limits. Physical hardware and a Simulink model are future scope, not implemented features.

### Final documentation

- [Demonstration guide](docs/final_demonstration_guide.md)
- [System architecture](docs/final_system_architecture.md)
- [Viva guide](docs/project_viva_guide.md)
- [Reproducibility guide](docs/reproducibility_guide.md)
- [Stage 15 verification report](results/reports/stage15_final_verification_report.md)
- [Final model evaluation](results/reports/final_model_evaluation.txt)
- [Dataset provenance](docs/dataset_provenance.txt)
- [Model limitations](docs/model_limitations.md)

This academic project compares supervised classifiers on six engine sensor
features. It includes dataset verification, preprocessing and EDA, candidate
training, held-out evaluation, command-window prediction, and a native MATLAB
dashboard. The approved Decision Tree has a 30-split cap and achieved held-out
accuracy **0.659841**, macro F1 **0.596498**, and balanced accuracy **0.597122**.
The dashboard displays numeric classes and uncalibrated scores. Physical class
meanings and real-world reliability remain unverified.

## Stage 11: automatic virtual sensor simulation

Stage 11 adds seeded, software-only synthetic engine sensor scenarios and
continuous monitoring through the existing inference, anomaly, explainability,
and alert-message pipeline. Generated values are for academic demonstration;
they are not validated physical engine measurements and have no asserted
physical units. See [automatic simulation](docs/automatic_sensor_simulation.md)
and [scenario catalog](docs/simulation_scenarios.md).

Run the automatic 60-second mixed demonstration quickly with
`matlab -batch "run_stage11"`. For a timer-paced run at one-second intervals,
use `matlab -batch "run_stage11(struct(),true)"`. Run all supported profiles
with `matlab -batch "run_stage11_demo"`. Stage 11 does not modify the Stage 10
dashboard, model, reference thresholds, or datasets. Runtime verification is
recorded in `results/reports/stage11_simulation_report.txt`.

Stage 11 independently passed final Windows MATLAB verification. Targeted
tests passed **8**, with 0 failed and 0 incomplete (6.2936 seconds); the full
regression passed **68**, with 0 failed and 0 incomplete (86.6968 seconds).
Code Analyzer reported zero issues across all six Stage 11 MATLAB files. The
default simulation produced 60 samples: 32 anomalous, 28 within reference
ranges, and 0 simulation errors. Both protected artifact SHA-256 hashes
matched. `git diff --check` found no whitespace errors and printed only its
LF-to-CRLF notification. Stage 11 is independently verified.

## Stage 12: virtual CAN sensor acquisition

Stage 12 sends each Stage 11 generated sample over genuine Vehicle Network
Toolbox channels on MathWorks Virtual 1 (transmit channel 1, receive channel 2).
The receiver validates and reconstructs the complete seven-frame transaction
before calling the existing ML, statistical anomaly, explanation, and alert
pipeline. `run_stage12` and `run_stage12_demo` run the default 60-sample
demonstration. The protocol and verification commands are in
[Stage 12 CAN architecture](docs/stage12_can_architecture.md). Runtime
verification status is recorded in
`results/reports/stage12_verification_report.md`.

Stage 12 is independently verified and accepted. Final independent Windows
MATLAB verification passed 22 targeted tests (0 failed, 0 incomplete; 6.5983
seconds) and 90 full regression tests (0 failed, 0 incomplete; 89.1672
seconds). Code Analyzer reported zero issues across all six Stage 12 MATLAB
files. The default simulation and demonstration passed with 60 generated and
reconstructed samples, 420 transmitted and received frames (seven per sample),
100% frame delivery, 32 anomalous samples, 28 within-reference samples, and
zero transport errors, unexpected duplicates, incomplete samples, or ML
inference errors. See the [Stage 12 verification report](results/reports/stage12_verification_report.md)
for coverage, protected artifact hashes, and the documented Virtual 1
error-frame limitation. Earlier 4-test/72-test results are retained there as
historical baseline evidence.

## Stage 14: scenario injection and session logging

**Stage 14 is complete and accepted.** Run `app = run_stage14;` for the Stage 13 dashboard with runtime synthetic sensor injection and optional session CSV recording. Injection uses genuine MathWorks Virtual 1 software CAN; it does not require or validate physical CAN hardware. Severity is defined as 0.25, 0.50, or 1.00 times the learned reference interval width and does not represent physical damage severity or a safety limit. Use `run_stage14_demo` for the deterministic 10-sample example. See [Stage 14 architecture](docs/stage14_architecture.md), the [scenario guide](docs/scenario_injection_user_guide.md), [CSV schema](docs/csv_logging_schema.md), and the [final verification report](results/reports/stage14_verification_report.md). Runtime session CSVs are stored under `results/sessions/`, which is excluded from Git.

Automated acceptance: Stage 14 passed **25/25 tests twice in one MATLAB process**; the full regression passed **142/142**; Code Analyzer scanned 81 MATLAB files with **0 issues**; and the sequential CAN isolation reproducer passed **5/5 repetitions**. The deterministic integration generated and reconstructed 60 samples and exchanged 420 TX and 420 RX frames, with 32 anomalous and 28 within-reference samples and zero transport, duplicate, incomplete-sample, or ML inference errors. User-confirmed desktop acceptance included a 60-second mixed-scenario run, complete history on all six graphs, exact 60-row CSV logging, live injection/recovery/cancellation, working Pause/Resume/Stop/Reset, audible voice alerts, and the scrollable control panel. These results validate the software simulation workflow only; physical engine diagnosis and physical CAN hardware are not validated.

## Quick start

Use MATLAB R2025b Update 3 on Windows with Statistics and Machine Learning
Toolbox. Open the checkout as MATLAB's Current Folder. With the approved
`data/processed/final_engine_model.mat` in place:

```matlab
run_stage5_demo
run_stage6
```

For a fresh reproduction, download the two publisher CSVs described below
and run these commands from normal Windows CMD. Substitute the local checkout
path for `<project-root>`.

```cmd
cd /d "<project-root>"
matlab -wait -batch "run_stage1; run_stage2; run_stage3; run_stage4"
```

To regenerate only the final artifact, run `run_stage4` with both CSVs in
place. Git tracks source and reports. The original CSVs, generated MAT files,
and regenerable Stage 2?4 figures stay local. Preserve an existing approved
MAT file for routine demonstration and verification.

## Documentation

- [Reproducibility guide](docs/reproducibility_guide.md)
- [System architecture](docs/system_architecture.md)
- [User guide](docs/user_guide.md)
- [Model limitations](docs/model_limitations.md)
- [Sensor anomaly detection (Stage 8)](docs/sensor_anomaly_detection.md)
- [Project readiness report](results/reports/project_readiness_report.md)

## Problem and objectives

Engine condition is difficult to infer from a single measurement. This project will evaluate whether six measurements of speed, pressure, and temperature can support a supervised classifier. Stage 1 establishes the data schema, checks split integrity, and produces a reproducible inspection report and exploratory plots.

## Tools and requirements

- MATLAB R2025b Update 3 on Windows. Stages 1 and 2 use base MATLAB for data preparation and graphics. Stages 3?6 need Statistics and Machine Learning Toolbox.
- Git for version control.
- The original CSVs in `data/raw/` for reproduction and full regression testing. The prediction tools use only the saved final artifact and source files.

## Dataset

The splits are published by `mukherjee78` in the [Predictive Maintenance Engine Data dataset](https://huggingface.co/datasets/mukherjee78/predictive-maintenance-engine-data). The dataset card lists MIT as the license. Download the original [train.csv](https://huggingface.co/datasets/mukherjee78/predictive-maintenance-engine-data/resolve/main/train.csv) and [test.csv](https://huggingface.co/datasets/mukherjee78/predictive-maintenance-engine-data/resolve/main/test.csv) into `data/raw/`. The files are 1,025,834 and 256,533 bytes, respectively, in the inspected download. Both are kept local so the project uses the publisher's files without redistributing them.

The documented target is `engine_condition`. The publisher's card does not define what the observed numeric codes mean.

## Run Stage 1

From the project directory in MATLAB:

```matlab
run_stage1
```

The script prints its findings and saves `results/reports/dataset_verification.txt`. It writes three PNGs under `results/figures/` when sufficient data are available. The class chart compares the splits. Histograms and Pearson correlations use training inputs only.

## Run Stage 2

From the project directory in MATLAB:

```matlab
run_stage2
results = [runtests('tests/testEnginePreprocessing.m'), ...
    runtests('tests/testEnginePreprocessingUnits.m')];
assertSuccess(results);
```

The loader validates the six numeric sensors and the binary `engine_condition`
target. It extracts sensors in the order defined by `engineSchema`. Missing or
nonfinite readings cause an error.

The development split reserves the nearest integer to 20% from each class using
a local MT19937 stream with seed 42. This specifies 12,502 development-training
and 3,126 validation records. For validation, the pipeline fits the feature means
and sample standard deviations on development-training only and applies those
parameters to validation. A zero sample standard deviation uses a divisor of one.
Future readings use `applyEnginePreprocessing(reading, parameters)` with six
ordered values per row.

For the final benchmark, after model choices are fixed and approved, refit
`fitEnginePreprocessing` on all 15,628 rows of `train.csv` and use that fit to
transform `test.csv` for final evaluation. Stage 2 checks that the test sensors
transform to finite values and excludes test records from the saved MAT file,
the split decisions, the fit, and the exploratory analysis.

Stage 2 writes `stage2_sensor_histograms.png`, `stage2_sensor_boxplots.png`,
`stage2_sensor_correlation.png`, and `stage2_class_distribution.png` under
`results/figures/`. It also writes the preprocessing and feature-analysis text
reports under `results/reports/` and a local `data/processed/stage2_preprocessing.mat`
with development and validation matrices, labels, source row indices, and fitted
parameters. The original CSVs reconstruct all generated outputs. The reports contain the
MATLAB results, including the fitted development-training statistics.

The publisher provides no confirmed code-to-condition mapping, acquisition or
simulation protocol, or publisher split procedure. Speed is identified as RPM
by the header. Pressure and temperature units are unverified. Engine IDs and
timestamps are absent from the two CSVs, so engine-level and temporal independence
cannot be verified. Figures use Class 0 and Class 1. See
[dataset provenance](docs/dataset_provenance.txt) for evidence.

## Run Stage 3

Stage 3 requires Statistics and Machine Learning Toolbox. From the project
directory in MATLAB:

```matlab
run_stage3
results = runtests('tests');
assertSuccess(results);
```

The benchmark reproduces the Stage 2 stratified split (seed 42) from
`train.csv`. It fits on 12,502 development rows and compares candidates on the
same 3,126 validation rows. All models use the same six features and
development-only standardization. Stage 3 reads only `train.csv`. Final
evaluation on the publisher test split is a separate stage.

| Algorithm | Candidate settings |
| --- | --- |
| KNN | 3, 5, 7, or 11 neighbors. Euclidean distance, equal weights, k-d tree search, class ties resolved toward the smaller code. |
| Decision Tree | Maximum splits of 10, 30, or 100. Gini impurity and minimum leaf size of one. |
| SVM | Linear and Gaussian (RBF) kernels. Box constraint 1, kernel scale 1, SMO solver. |

All fits use empirical class priors. KNN and SVM disable internal standardization.
Each algorithm's best configuration and the overall candidate are ranked by
unrounded macro F1, balanced accuracy, then accuracy. An exact tie goes to the
first listed candidate in the table order. Undefined class precision, recall,
and F1 are set to zero. Confusion matrices use actual rows and predicted columns,
both ordered Class 0 then Class 1.

The run writes `results/reports/model_training_report.txt` with every candidate's
metrics and setting. It generates `stage3_algorithm_comparison.png`,
`stage3_confusion_matrices.png`, and `stage3_class_performance.png` under
`results/figures/`. The local `data/processed/stage3_models.mat` stores all fitted
candidates, metadata, validation results, and the preprocessing fit. The
artifact and figures are regenerated locally.

Validation results guided the approved model and hyperparameter choice.

## Run Stage 4

Stage 4 uses Statistics and Machine Learning Toolbox. From the project
directory in MATLAB:

```matlab
run_stage4
results = runtests('tests');
assertSuccess(results);
```

Stage 3 selected a Decision Tree with `MaxNumSplits = 30`, `SplitCriterion =
'gdi'`, `MinLeafSize = 1`, and empirical priors. Its development-trained
validation accuracy was 0.664427, macro F1 was 0.616311, and balanced accuracy
was 0.613813. Class 0 recall was 0.419913 and Class 1 recall was 0.807712.

Stage 4 refits standardization and the locked tree on all 15,628 publisher
training rows. It then scores the 3,907 held-out test rows. The test split
contributes no fitted statistics or model choices. Stage 3 validation and
Stage 4 test evaluate different model fits and partitions.

The majority baseline predicts Class 1, the majority class in `train.csv`.
From the publisher test counts, its accuracy is 0.630407, macro F1 is 0.386656,
balanced accuracy is 0.500000, and Class 0 recall is zero. The final tree's
held-out accuracy was 0.659841, macro F1 was 0.596498, and balanced accuracy
was 0.597122. The confusion matrix was `[515 929; 400 2063]` in [0, 1] order.

Stage 4 writes `results/reports/final_model_evaluation.txt` and four PNGs
under `results/figures/`. They cover the held-out confusion matrix, class
metrics, validation versus test, and tree versus baseline. The local artifact
`data/processed/final_engine_model.mat` stores a `bundle` with the compact
tree (`bundle.model`), full-training standardization (`bundle.preprocessing`),
predictor order, class labels, locked settings, fit metadata, and final test
metrics. The run checks that the reloaded bundle produces identical predictions.

The test measures an academic benchmark on the publisher's data. Class meanings,
engine-level and chronological independence, and acquisition conditions remain
unverified.

## Run Stage 5

Manual inference requires MATLAB R2025b, Statistics and Machine Learning Toolbox,
the project source, and the local Stage 4 artifact
`data/processed/final_engine_model.mat`. Git excludes the MAT file. If it is
missing, run Stage 4 separately to generate it. Stage 5 uses the saved model and
preprocessing without opening either CSV or fitting anything.

From the project directory, run `run_stage5` to enter the sensors one by one.
Invalid entries can be retried. Type `q` at a sensor prompt to exit, or answer
the repeat prompt after a prediction. Run `run_stage5_demo` to print an
illustrative reading, its predicted class, and the model scores without prompts.
The example represents no verified engine condition.

Numeric input uses this order:

1. `engine_rpm`
2. `lub_oil_pressure`
3. `fuel_pressure`
4. `coolant_pressure`
5. `lub_oil_temp`
6. `coolant_temp`

The same functions can be called from a script or the dashboard:

```matlab
addpath(fullfile('src','inference'), fullfile('src','preprocessing'));
bundle = loadFinalEngineModel(fullfile('data','processed','final_engine_model.mat'));
reading = [800, 3.3, 6.6, 2.3, 77.6, 78.4];
result = predictEngineCondition(bundle, reading);
```

The prediction function accepts a numeric `1-by-6` row, a scalar sensor struct,
or a single-row sensor table. Named inputs can list the six sensors in any order.
Every value must be a real, finite numeric scalar. Missing and extra names,
text and cell values, and multiple readings are rejected. MATLAB table variable
names are unique by construction. Readings are neither clamped nor screened
against presumed physical limits.

The result contains `predictedClass`, `featureNames`, `rawReadings`,
`standardizedReadings`, `classLabels`, and `scores`. Score columns follow
`classLabels` (Class 0 then Class 1). It also records `algorithm`,
`hyperparameters`, `trainingRows`, `matlabVersion`, and `trainingTimestampUtc`.
Scores are uncalibrated model outputs. The publisher's labels have unverified
physical meanings, so the result uses Class 0 and Class 1.

The inference functions have no command-window or graphics dependencies.

## Run Stage 6

Open MATLAB R2025b Update 3 on Windows with Statistics and Machine Learning
Toolbox and the local `data/processed/final_engine_model.mat` artifact. From
the project directory:

```matlab
run_stage6
```

Enter the six readings in order (`engine_rpm`, `lub_oil_pressure`,
`fuel_pressure`, `coolant_pressure`, `lub_oil_temp`, `coolant_temp`) and
select **Predict**. The dashboard shows the saved Decision Tree's predicted
class and uncalibrated classification scores. Each sensor has a separate
raw-value tile because the magnitudes have different scales and several units
are unverified. Class 0 and Class 1 have unverified physical meanings.

Inputs accept decimal and scientific notation. A validation error identifies the
field and clears any previous prediction and charts. **Reset** also clears
the inputs and restores the initial status. The dashboard loads the model once
on launch and uses the Stage 5 inference API for each prediction. No raw data
files are needed to run the dashboard. If MATLAB reports a missing or invalid
model, run Stage 4 separately to generate the artifact.

Run the smoke test and full suite in a MATLAB session that supports native UI
figures:

```matlab
run_stage6_smoke
results = runtests('tests');
disp(results);
assertSuccess(results);
```

For programmatic verification, `app = run_stage6("off")` returns the figure,
six input handles, output handles, and `app.Predict()`, `app.Reset()`, and
`app.Close()` callbacks. Set `app.Inputs(k).Value` to a numeric text value.
The smoke test exercises the same callbacks as the visible controls.

This is an academic demonstration for manually entered readings. It has no
live sensor feed, physical fault interpretation, or calibrated probabilities.

## Run Stage 8

Stage 8 builds independent per-sensor statistical ranges from all rows in the
publisher training CSV. Run `run_stage8` to save the local reference artifact
and update the tracked report at `results/reports/sensor_reference_ranges.txt`.
Then run `run_stage8_demo` to inspect the two existing example readings,
synthetic software cases, and a default illustrative input. A six-value vector
in the canonical sensor order can be supplied as `run_stage8_demo([ ... ])`.
Inference reads the saved reference artifact and does not require either CSV.
These ranges indicate statistical unusualness only; sensor units and physical
safety limits remain unverified. See the [Stage 8 guide](docs/sensor_anomaly_detection.md).

Stage 8 checkpoint verification: **35 passed, 0 failed, 0 incomplete**.

## Run Stage 9 explainable prediction

Stage 9 traverses the existing saved Decision Tree for one reading and reports
the actual split comparisons on that selected path. It reuses the Stage 4
preprocessing fit, converts each standardized split to a raw equivalent for
display, and checks the terminal node, class, and scores against MATLAB
`predict`. It also runs Stage 8 statistical anomaly analysis as a separate
result; anomalies do not alter the model prediction.

```matlab
run_stage9
run_stage9([800,3.3,6.6,2.3,77.6,78.4])
run_stage9([1000,6.6,12,5,90,100])
run_stage9_demo
results = runtests('tests/testEngineExplainability.m'); disp(results); assertSuccess(results)
results = runtests('tests'); disp(results); assertSuccess(results)
```

The reusable interface is `explainEnginePrediction(reading)`. Its output keeps
`prediction`, `explainability`, and `anomalyAnalysis` separate for future
dashboard integration. `extractDecisionTreePath` reports ordered branches,
including repeated feature evaluations. Branch comparisons use standardized
values and the learned tree thresholds; raw threshold values are display
equivalents derived from the saved mean and effective scale.

Decision paths describe model behavior, not causal importance or mechanical
diagnosis. The 5th/95th percentile ranges are statistical references, and tree
cuts are learned decision boundaries; neither are manufacturer safety limits.
Classification scores are uncalibrated. Physical meanings of Class 0 and Class
1 remain unverified. See the [Stage 9 design guide](docs/decision_tree_explainability.md).

## Run Stage 10 advanced dashboard

Launch the separate advanced dashboard from MATLAB Command Window with
`app = run_stage10;` or from Windows CMD:

```cmd
cd /d "C:\Machine Learning-Based Engine Health Monitoring"
matlab -r "run_stage10"
```

It combines saved-model inference, Stage 8 statistical references and
explanations, Stage 9 path traversal, and optional Windows SAPI voice alerts.
Use **Load Case A** and **Load Case B** to populate and immediately analyze the
documented software examples. Close safely with `app.Close()` or the window
close button. Voice API acceptance does not establish that audio was audible.
See [Stage 10 dashboard guide](docs/advanced_dashboard_user_guide.md),
[voice architecture](docs/voice_alert_architecture.md), and the
[Stage 10 verification report](results/reports/stage10_dashboard_report.txt).
Independent Windows MATLAB verification passed: dashboard construction
succeeded, the Stage 10 tests were **12 passed, 0 failed, 0 incomplete**
(29.4818 seconds), and the full suite was **60 passed, 0 failed, 0 incomplete**
(64.1588 seconds). Code Analyzer reported zero warnings across all seven Stage
10 MATLAB files. Windows SAPI availability displayed successfully; audible
playback and batch-mode shutdown still need manual verification.

Final independent Windows MATLAB verification passed after the analyzer
cleanup: the default run and demonstration passed, Stage 9 tests were **13
passed, 0 failed, 0 incomplete** (14.5978 seconds), and the full suite was **48
passed, 0 failed, 0 incomplete** (50.2542 seconds), including all 35 earlier
tests. MATLAB Code Analyzer reported zero warnings across all seven Stage 9
MATLAB files; all five previously reported warnings are resolved. Stage 9
independent technical verification: **PASS**.

- Case A predicted Class 1 with scores 0.3990863787375495 and
  0.6009136212624505, followed path `1 → 3 → 7 → 12`, and had zero statistical
  anomalies.
- Case B predicted Class 0 with scores 0.5749405233941324 and
  0.4250594766058677, followed path `1 → 3 → 7 → 13 → 19`, and had four
  statistical anomalies. Its anomalous and visited-feature overlap was
  `lub_oil_temp`.

Both leaves matched MATLAB `predict`. Equality at the standardized root split
selected right child 3 and terminal leaf 12. `coolant_pressure` is absent from
learned tree splits but remains monitored independently by Stage 8. Full case
details and artifact hashes are recorded in
`results/reports/stage9_explainability_report.txt`.

The original model SHA-256 matched `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA`; the Stage 8 reference artifact SHA-256 matched `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB`. `git diff --check` reported no whitespace errors. Full test, case, and artifact details are in
`results/reports/stage9_explainability_report.txt`.

## Run Stage 7 verification

With the saved final artifact and both raw CSVs present, run from normal
Windows CMD in the checkout root:

```cmd
matlab -wait -batch "run_stage7;"
matlab -wait -batch "results = runtests('tests'); disp(results); assertSuccess(results)"
```

The runner verifies the saved model through the Stage 5 demo, runs the Stage 6
dashboard smoke test, and runs the full suite. Earlier-stage regression tests
exercise training and scoring without replacing the approved artifact or
publishing a fresh held-out evaluation. Stage 7 verification completed at the
approved checkpoint: 29 tests passed, with zero failed or incomplete.

## Project structure

```text
data/
  raw/             Original CSVs (local downloads)
  processed/       Local prepared data and model artifacts
src/
  preprocessing/   Schema, splitting, standardization, and EDA
  models/          KNN, Decision Tree, and SVM
  evaluation/      Validation and held-out evaluation
  inference/       Saved-model loading and single-reading prediction
  dashboard/       Native MATLAB dashboard and callbacks
results/
  figures/         Stage 1 through Stage 4 figures
  reports/         Dataset, training, and evaluation reports
docs/              Project documentation
tests/             MATLAB preprocessing, model, and dashboard tests
.gitignore
README.md
run_stage1.m
run_stage2.m
run_stage3.m
run_stage4.m
run_stage5.m
run_stage5_demo.m
run_stage6.m
run_stage6_smoke.m
run_stage7.m
```

## Development stages

1. **Complete** — Verify the dataset, summarize data quality, and visualize the inputs and labels.
2. **Complete** — Prepare data, explore the training split, and document provenance.
3. **Complete** — Compare classifiers on the frozen validation split and select the Decision Tree.
4. **Complete** — Refit the locked tree and evaluate it on the publisher test split.
5. **Complete** — Predict from manually entered sensor readings.
6. **Complete** — Run the interactive dashboard with the saved model.
7. **Complete** — Detect individual training-derived sensor anomalies and generate inspection-area explanations.

## Stage 13: automatic dashboard and live CAN monitoring — Complete and accepted

Launch the Stage 10 manual dashboard with its **Automatic CAN** tab using `app = run_stage13;`. Manual mode retains the six existing inputs and analysis flow. Automatic mode drives the seeded Stage 11 simulator through genuine MathWorks Virtual 1 CAN communication, reconstructs each seven-frame transaction, and only then updates prediction, statistical anomaly analysis, explanation, voice history, and six live graphs. This uses MATLAB's software virtual CAN channels and does not require physical CAN hardware. See [dashboard architecture](docs/stage13_dashboard_architecture.md) and the [automatic dashboard guide](docs/automatic_dashboard_user_guide.md). Run the 60-sample integration with `run_stage13_demo`; it requires Vehicle Network Toolbox and an available Virtual 1 channel. Run Stage 13 tests with `runtests('tests/testStage13AutomaticDashboard.m')` and all tests with `runtests('tests')`.

Stage 13 is **complete and accepted**. **27/27** targeted tests and **117/117** full regression tests passed; Code Analyzer reported zero issues. The accepted automatic CAN integration generated and reconstructed 60 samples, with 420 transmitted and received frames, 32 statistical sensor-anomaly samples, 28 within-reference samples, and zero transport errors, unexpected duplicates, incomplete samples, or ML inference errors. The corrected dashboard layout was visually verified, all six live graphs operated, automatic mode synchronization worked, and audible voice alerts were confirmed. Desktop lifecycle checks confirmed that Pause stops sample generation, Resume continues monitoring, Stop halts monitoring, and Reset clears graphs and counters. A fresh 60-second desktop simulation completed successfully with final TX and RX counters both at 420. Statistical sensor anomalies are reference-range results; ML classification is a separate model output and is not an anomaly count or physical diagnosis. See the [Stage 13 verification report](results/reports/stage13_verification_report.md).
