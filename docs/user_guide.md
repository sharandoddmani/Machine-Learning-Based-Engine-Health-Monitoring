# User guide

## Set up and open the project

Install MATLAB R2025b Update 3 on Windows with Statistics and Machine Learning
Toolbox. Open the project checkout as MATLAB's Current Folder. For command-line
use, change to that same folder in Windows CMD before starting MATLAB.

The prediction tools need a local `data/processed/final_engine_model.mat`.
If it is missing, obtain the two publisher CSVs as described in the
[reproducibility guide](reproducibility_guide.md) and run `run_stage4` separately
in MATLAB. Dashboard and command-window predictions then use the saved
artifact without needing the CSVs.

## Command-window prediction

Run `run_stage5`. Enter each of the six values when prompted. Re-enter an
invalid value or type `q` to exit. After a successful prediction, answer the
repeat prompt to continue or exit.

Run `run_stage5_demo` for the following illustrative reading:

```matlab
[800, 3.3, 6.6, 2.3, 77.6, 78.4]
```

| Field | Illustrative value |
| --- | ---: |
| `engine_rpm` | 800 |
| `lub_oil_pressure` | 3.3 |
| `fuel_pressure` | 6.6 |
| `coolant_pressure` | 2.3 |
| `lub_oil_temp` | 77.6 |
| `coolant_temp` | 78.4 |

With the approved artifact, the expected result is **Class 1**. The
approximate scores are **0.39908638** for Class 0 and **0.60091362** for Class 1.
The values are illustrative and represent no verified physical engine state.
The classes identify the dataset's numeric labels. The scores are model
outputs in class order and have no established probability calibration.

## Stage 12 virtual CAN demonstration

Install Vehicle Network Toolbox and confirm its license is available. Stage 12
uses MathWorks Virtual 1, channel 1 for transmission and channel 2 for
reception; no physical CAN interface is required. From the project folder run
`run_stage12` for 60 seeded samples, or `run_stage12_demo` for the same default
run. Every row is reconstructed from seven CAN frames before it is passed to
the model and anomaly analysis. The function returns transport counts, exact
reconstructed readings, and normal Stage 11 explanations and alert messages.
See the [CAN architecture and frame protocol](stage12_can_architecture.md) for
the protocol details and [verification report](../results/reports/stage12_verification_report.md)
for the independent results and test-coverage review. Stage 12 is independently
verified and accepted. Final independent Windows MATLAB verification passed
22 targeted tests (0 failed, 0 incomplete; 6.5983 seconds) and 90 full
regression tests (0 failed, 0 incomplete; 89.1672 seconds), with zero Code
Analyzer issues across all six Stage 12 MATLAB files. The default simulation
and demonstration each produced 60 generated and reconstructed samples and
420 transmitted and received frames (seven per sample; 100% delivery), with 32
anomalous samples, 28 within-reference samples, and zero transport errors,
unexpected duplicates, incomplete samples, or ML inference errors. Virtual 1
cannot emit CAN error frames; the decoder's error-flag rejection is tested at
the decoder boundary as documented in the report.

## Dashboard

1. Run `run_stage6` from MATLAB.
2. Enter the six values in the order shown above. The dashboard labels are
   human-readable, and each field's tooltip gives the exact feature name.
3. Select **Predict**. The predicted class, score chart, and six separate
   raw-value tiles update after successful inference.
4. If a field is rejected, use the status message to find it and correct it.
   Enter a single finite real number, such as `3.3` or `2e-3`. The dashboard
   clears previous output when the new reading is invalid.
5. Select **Reset** to clear the fields, outputs, and messages. Use the window
   close control to exit.

## Troubleshooting

| Symptom | Action |
| --- | --- |
| Final MAT file is missing | Generate it separately with Stage 4 or obtain the approved artifact and place it under `data/processed/`. |
| Bundle is unreadable or incompatible | Check that it is the Stage 4 final artifact and that the Statistics and Machine Learning Toolbox is installed. Recover the approved copy or regenerate it with Stage 4. |
| MATLAB cannot find the entry point | Set the checkout root as the Current Folder. |
| Invalid reading | Check that all six fields contain exactly one finite real number. Remove units, separators, or other text. |
| MATLAB fails at startup in the automated environment | Use normal Windows CMD with the installed MATLAB. Run the verification commands in the reproducibility guide. |
| Invisible UI smoke test fails to initialize figures | Run it in a Windows session that supports native MATLAB figures and check the visible dashboard manually. |

## Stage 13 automatic dashboard — Complete and accepted

From MATLAB Desktop, set the project folder as Current Folder and run `app = run_stage13;`. Select Manual to use the existing six-field workflow or Automatic to enable the **Automatic CAN** tab. Automatic monitoring requires Vehicle Network Toolbox and MathWorks Virtual 1. It uses MATLAB's genuine software virtual CAN communication and requires no physical CAN hardware. See the [automatic dashboard user guide](automatic_dashboard_user_guide.md) for controls, graphs, counters, and lifecycle steps. `run_stage13_demo` runs the seeded 60-sample CAN demonstration without opening a UI.

Stage 13 is complete and accepted. **27/27** targeted tests and **117/117** full regression tests passed, and Code Analyzer found zero issues. The automatic CAN integration generated and reconstructed 60 samples, transmitted and received 420 frames, counted 32 statistical sensor-anomaly samples and 28 within-reference samples, and recorded zero transport errors, unexpected duplicates, incomplete samples, or ML inference errors. The corrected layout was visually verified, six live graphs operated, automatic mode synchronization worked, and audible voice alerts were confirmed. Desktop lifecycle checks confirmed that Pause stops sample generation, Resume continues monitoring, Stop halts monitoring, and Reset clears graphs and counters. A fresh 60-second desktop simulation completed successfully with final TX and RX counters both at 420. Statistical anomaly flags report readings outside learned statistical reference ranges; ML classification produces a separate class prediction. Neither result establishes a mechanical diagnosis. See the [Stage 13 verification report](../results/reports/stage13_verification_report.md).

## Stage 14 scenario injection and logging

Run `app = run_stage14;` to use the existing dashboard with injection and opt-in CSV logging. Select Automatic mode, start monitoring, and use the Scenario Injection controls while CAN sampling is active. Severity means 0.25, 0.50, or 1.00 reference interval widths and is not a physical damage or safety scale. The logger creates a unique `results/sessions/session_*` directory and exports on Stop, completion, Reset, or close. See the [scenario guide](scenario_injection_user_guide.md), [architecture](stage14_architecture.md), and [CSV schema](csv_logging_schema.md). The demo `run_stage14_demo` uses genuine Virtual 1 channels.

Stage 14 is **complete and accepted**.

**Automated verification:** all 25 Stage 14 tests passed twice in one MATLAB process; all 142 project regression tests passed; the sequential CAN isolation test passed five consecutive repetitions; and Code Analyzer reported zero issues across 81 MATLAB files. The deterministic Virtual 1 regression reconstructed 60 samples from 420 transmitted and 420 received frames, with zero transport errors, unexpected duplicates, incomplete samples, or ML inference errors. Protected artifact hashes and `git diff --check` passed. Full details are in the [Stage 14 verification report](../results/reports/stage14_verification_report.md).

**User-confirmed desktop verification:** a 60-second mixed-scenario run completed with 60 generated and reconstructed samples. The user confirmed complete history on all six graphs, correct fuel-pressure variation, 60 displayed recorded samples and 60 CSV rows, working live injection, expiry/recovery and Clear Injection, audible voice alerts, working Pause/Resume/Stop/Reset, and the scrollable control panel.

The scope is software simulation through MathWorks Virtual 1 channels. Acceptance does not validate physical CAN hardware, Simulink, physical engine fault diagnosis, or safety thresholds. Session CSV output under `results/sessions/` is excluded from Git.
