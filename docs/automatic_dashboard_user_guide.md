# Automatic dashboard user guide

## Launch

In MATLAB Desktop, set `C:\Machine Learning-Based Engine Health Monitoring`
as the Current Folder and run:

```matlab
app = run_stage13;
```

Manual mode is selected at launch. It retains the six sensor fields, Analyze,
classification, anomaly evaluation, decision path, inspection suggestions,
voice alerts, and alert history. Select Automatic to disable manual fields,
then open the **Automatic CAN** tab. Vehicle Network Toolbox and MathWorks
Virtual 1 must be available. This is genuine MATLAB virtual CAN communication;
it uses software channels and requires no physical CAN interface or hardware.

## Controls and operation

Choose one of the Stage 11 scenarios. The default is a 60-second mixed scenario
sampled every second. Duration must be a positive integer in seconds, and the
sampling interval can be configured from 0.1 to 60 seconds. Start opens the
owned Virtual 1 transmit/receive pair and starts one timer. Pause halts further
sample callbacks while retaining the session. Resume continues. Stop ends the
session and releases its resources. Reset clears monitoring output, plots, and
session statistics and returns to ready. Controls reject invalid transitions.

Each sample is transmitted through the Stage 12 seven-frame protocol. A sample
is displayed and analyzed only after a complete valid transaction has been
received and reconstructed. The graph reading is the reconstructed value.
Each graph shows simulation seconds, readings, existing lower and upper
statistical reference lines, the latest value, and its LOW, HIGH, or WITHIN
status. Latest values display three decimals, while reconstructed readings are
preserved at full internal precision for analysis. Statistical out-of-reference
traces use red highlighting. Plot history is bounded to 120 points per sensor.

The session panel shows Virtual 1 status, transmitted and received frames,
reconstructed samples, sequence, transport errors, incomplete transactions,
unexpected duplicates, and ML inference errors. Counts come from actual
transport/controller events. Statistical sensor flags indicate values outside
training-derived reference ranges; the ML classifier independently outputs a
class. These are different results. Scores are uncalibrated; statistical ranges
are not certified safety thresholds. No physical units or class meanings are
inferred.

## Voice, reset, and close

The existing Stage 10 voice checkbox enables automatic statistical anomaly
announcements. Audible voice alerts were confirmed by the user.
The shared voice manager suppresses repeat announcements for an unchanged
anomaly signature. Replay latest and Stop speech remain available. Reset clears the current session;
closing the dashboard stops and deletes its timer, releases its own CAN
channels, and closes its speech backend. Reopening creates a fresh dashboard.

## Verification

Headless controller and genuine CAN tests can be run from the project root:

```matlab
results = runtests('tests/testStage13AutomaticDashboard.m');
assertSuccess(results);
summary = run_stage13_demo;
```

Accepted results: **27/27** Stage 13 targeted tests passed, **117/117** full
regression tests passed, and Code Analyzer reported zero issues. The accepted
automatic integration generated and reconstructed 60 samples; transmitted and
received 420 frames; counted 32 statistical sensor-anomaly samples and 28
within-reference samples; and had zero transport errors, unexpected duplicates,
incomplete samples, or ML inference errors. The corrected layout was visually
verified, six live graphs operated, automatic mode synchronization worked, and
audible alerts were confirmed by the user. See the [verification report](../results/reports/stage13_verification_report.md).

Desktop lifecycle checks were confirmed by the user: Pause stops sample
generation, Resume continues monitoring, Stop halts monitoring, and Reset
clears graphs and counters. A fresh 60-second desktop simulation completed
successfully, with final TX and RX counters both reaching 420. Together with
the visually verified layout, six operating live graphs, working automatic
mode synchronization, and confirmed audible voice alerts, these desktop checks
complete Stage 13 acceptance. The separate headless integration results above
remain the source for its exact sample, anomaly, and error counts.
