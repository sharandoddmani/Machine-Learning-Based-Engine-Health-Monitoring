# Stage 15 final verification report

## Executive summary

The project completed final integrated software verification on Windows 11 with MATLAB R2025b Update 3. The complete MATLAB regression suite passed 142/142 tests, and the full-project Code Analyzer scan reported zero issues across 81 MATLAB files. The deterministic mixed-scenario CAN integration reported 60 generated and reconstructed samples, 420 transmitted and received frames, 32 statistically anomalous samples, and 28 within-reference samples; duplicates, incomplete samples, transport errors, and ML inference errors were all zero. Both protected artifact hashes match their expected values.

This acceptance covers MATLAB software and MathWorks Virtual 1 simulation. It does not establish physical engine diagnosis, physical CAN operation, automotive cybersecurity detection, Simulink implementation, or automotive safety certification. No changes were made to the model, reference ranges, dataset, or executable MATLAB code. No commit or push was performed.

## Project scope and baseline

The project is a MATLAB academic simulation that applies a saved Decision Tree to six engine sensor features, performs separate statistical reference checks, and demonstrates monitoring over genuine Vehicle Network Toolbox MathWorks Virtual 1 software channels. Runtime scenario injection, dashboard visualization, optional Windows SAPI speech, and CSV session recording are included.

At verification start, branch `main`, local HEAD, and `origin/main` pointed to accepted Stage 14 commit `5483b51e1bd9c44c1503f183abaaf39b4e5d58f3`. The working tree was clean. After documentation changes, the GitHub live-head query could not connect to `github.com:443` in this environment. Therefore local HEAD versus `origin/main` was verified, but live remote state was not independently checked. No project files were modified by the regression run outside ignored runtime session outputs.

Required entry points, source, tests, reports, model artifact, reference-range artifact, and raw publisher CSV files were present. `results/sessions/` is ignored by `.gitignore`; `git ls-files results/sessions` returned no tracked session files. The current session directories are local generated outputs.

## Stage 1–14 evidence

Stages 1–14 are recorded as completed in the accepted Stage 14 baseline. The Stage 14 report retains earlier historical attempts and limitations; its final acceptance section supersedes the pending statements earlier in that chronological report. Accepted evidence includes:

- Stage 14 regression: 25/25 passed twice in one MATLAB process.
- Full project regression: 142/142 passed, 0 failed, 0 incomplete.
- Sequential CAN isolation reproducer: 5/5 repetitions passed.
- Code Analyzer: 81 MATLAB files scanned, 0 issues.
- User-confirmed desktop run: 60 samples, six graph histories, 60 recorded CSV samples, live injection, expiry/recovery/cancellation, lifecycle controls, audible voice alerts, and scrollable controls.

The accepted baseline user-confirmed visible and audible desktop checks are historical evidence. This batch verification did not claim a new visual UI or audible-playback review.

## Environment and dependencies

Newly observed in MATLAB during this run:

- MATLAB `25.2.0.3123386 (R2025b) Update 3`.
- Windows 11 Home Single Language, version 10.0, build 26300; MATLAB reports `PCWIN64`.
- Statistics and Machine Learning Toolbox 25.2.
- Vehicle Network Toolbox 25.2.
- Windows `SAPI.SpVoice` COM creation succeeded.

MATLAB batch startup without elevated execution first failed with `System Error: File system inconsistency`. Retrying with approved elevated execution started MATLAB and completed verification. The initial failure occurred before project code ran. The successful regression exercised the genuine Virtual 1 transmit/receive path. Standalone `canChannelList` was not completed because a later non-elevated MATLAB startup again hit that environment error.

Statistics and Machine Learning Toolbox is required for saved-model classification and training/evaluation workflows. Vehicle Network Toolbox and the MATLAB Virtual 1 channels are required for automatic CAN monitoring. Base MATLAB supports the surrounding project workflow subject to graphics availability for the desktop. Windows SAPI is optional; without it, voice output is unavailable while monitoring, inference, anomaly checks, and logging remain functional. The project does not use Simulink; its installation on this host is incidental.

Installation and launch steps for another Windows user are in [the demonstration guide](../../docs/final_demonstration_guide.md) and [the reproducibility guide](../../docs/reproducibility_guide.md). The Git checkout does not supply the ignored MAT artifacts or raw CSVs; follow the reproducibility guide to obtain/rebuild them when absent. The dataset card lists MIT; the publisher's label meanings, acquisition process, and split construction remain unverified.

## Newly executed integrated verification

The final command ran `runtests('tests')`, asserted success, then applied `checkcode(...,'-id')` to the project MATLAB files. The complete result was:

| Check | Result |
| --- | ---: |
| Regression tests passed | 142 |
| Regression tests failed | 0 |
| Regression tests incomplete | 0 |
| MATLAB source files analyzed | 81 |
| Code Analyzer issues | 0 |

The regression emitted deterministic CAN integration counters:

| Integrated pipeline counter | Result |
| --- | ---: |
| Generated samples | 60 |
| Reconstructed samples | 60 |
| Transmitted CAN frames | 420 |
| Received CAN frames | 420 |
| Statistical anomalous samples | 32 |
| Within-reference samples | 28 |
| Unexpected duplicates | 0 |
| Incomplete samples | 0 |
| Transport errors | 0 |
| ML inference errors | 0 |

The automated integration test verifies that sensor values are reconstructed from the seven-frame genuine Virtual 1 transaction before prediction. There is no direct inference bypass in the tested automatic path. Each of the six features has its own CAN payload frame.

## Final model evaluation

The saved Decision Tree evaluation evidence is in [`final_model_evaluation.txt`](final_model_evaluation.txt). The dataset is the publisher's Hugging Face Predictive Maintenance Engine Data dataset; its card lists MIT. Training contains 15,628 rows and test contains 3,907 rows. Inputs, in order, are engine RPM, lubricating-oil pressure, fuel pressure, coolant pressure, lubricating-oil temperature, and coolant temperature. The target is numeric `engine_condition` label 0 or 1, whose physical meanings are not confirmed.

Each feature is standardized with training means and sample standard deviations (N−1); zero scales use one. Development selection uses a seed-42 stratified validation split and compares KNN, Decision Tree, and SVM by macro F1, balanced accuracy, and accuracy, with deterministic candidate order for exact ties. The selected algorithm is Decision Tree with `MaxNumSplits=30`, Gini split criterion, `MinLeafSize=1`, and empirical class priors. Preprocessing and the locked model are fit on all 15,628 training rows; the supplied test split is used only for final scoring.

| Held-out metric | Decision Tree | Majority Class 1 baseline |
| --- | ---: | ---: |
| Accuracy | 0.659841 | 0.630407 |
| Macro F1 | 0.596498 | 0.386656 |
| Balanced accuracy | 0.597122 | 0.500000 |

Decision Tree held-out confusion matrix, actual rows and predicted columns in class order `[0, 1]`:

```text
             predicted 0   predicted 1
actual 0          515           929
actual 1          400          2063
```

The model's Class 0 recall is 0.356648, so many Class 0 records are missed. The data provide no verified mapping from either numeric label to healthy or faulty operation. The Decision Tree output is a learned classification; the percentile anomaly output is a separate per-sensor statistical comparison. Neither alone confirms physical engine condition.

## CAN, dashboard, and logging

The project's custom simulated protocol uses standard 8-byte frames: header ID `0x100`, followed by sensor IDs `0x101` through `0x106`. The receiver validates the seven-frame transaction and reconstructs all six readings before model inference. This is not a validated production automotive CAN protocol and has not been tested on a physical bus.

The Stage 14 user-confirmed desktop evidence covers manual and automatic monitoring, six graphs, anomaly display, model prediction and path explanation, inspection suggestions, voice alerts and history, start/pause/resume/stop/reset, runtime injection with severity and duration, automatic expiry and recovery, manual cancellation, CSV logging, session summaries, and resource cleanup. Those visible and audible observations were not repeated in batch. CSV double precision is preserved using `%.17g` by the existing logger. Session files are ignored by Git.

## Protected artifacts and reproducibility

New SHA-256 verification (files were read only):

| Artifact | Expected and observed SHA-256 | Result |
| --- | --- | --- |
| `data/processed/final_engine_model.mat` | `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA` | Match |
| `data/processed/sensor_reference_ranges.mat` | `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB` | Match |

The deterministic random seed, stored model, stored reference ranges, fixed frame sequence, and passing integration regression support repeatable local software results. Another user needs Windows MATLAB R2025b Update 3, the two required toolboxes, publisher CSV files to regenerate ignored artifacts, and access to MathWorks Virtual 1 for the CAN path. Installed toolbox licenses and virtual-channel availability are host-specific. The host's batch startup filesystem issue without elevation also limits direct reproduction here.

## Known limitations

- Dataset label semantics, full sensor units, acquisition method, and outer split independence are undocumented or unverified.
- Class 0 recall is limited; benchmark scores do not establish fleet generalization or physical engine diagnosis.
- Statistical ranges reflect a training distribution, not physical limits.
- Generated sensor values are synthetic and not safety-validated.
- Virtual 1 is software transport; physical CAN hardware and engine sensors were not validated.
- The protocol has no transaction-level checksum or cybersecurity design.
- SAPI request/availability is distinct from verified audible playback; the latter is supported only by prior user-confirmed desktop evidence.
- No Simulink plant, hardware-in-the-loop integration, automotive cybersecurity intrusion detection, or production safety certification is implemented.
- Live GitHub `main` could not be queried due network connection failure.

## Final acceptance verdict

All locally verifiable software release criteria passed: 142/142 tests, zero Code Analyzer issues, deterministic CAN counters, both protected hashes, ignored/untracked session outputs, and clean whitespace check. No release-blocking defect was observed. The result is **ready for final project acceptance as a MATLAB software simulation**, subject to the stated scope and limitations. The local change set consists only of final-stage documentation; it is not committed or pushed.
