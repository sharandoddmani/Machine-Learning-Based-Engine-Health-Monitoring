# Final demonstration guide

This walkthrough demonstrates the MATLAB software simulation using the saved
model, saved reference ranges, and genuine MathWorks Virtual 1 software CAN.
It does not require physical CAN hardware. Use MATLAB R2025b Update 3 on
Windows, with Statistics and Machine Learning Toolbox and Vehicle Network
Toolbox installed and licensed. Windows SAPI is optional; without it the
monitoring and logging functions still work, but audible alerts do not.

## Startup

Open Windows CMD and run:

```cmd
cd /d "C:\Machine Learning-Based Engine Health Monitoring"
matlab
```

If the checkout is elsewhere, substitute its folder. In MATLAB, start the
integrated desktop application:

```matlab
app = run_stage14;
```

The project root must contain `data/processed/final_engine_model.mat` and
`data/processed/sensor_reference_ranges.mat`. These generated artifacts are
not distributed by Git. Obtain the approved files separately, or reproduce
them from the publisher CSVs by following `docs/reproducibility_guide.md`.

## 5–10 minute demonstration

1. **Manual monitoring (about 1 minute).** Select Manual mode and enter a
   six-value reading in this order: engine RPM, lubricating oil pressure, fuel
   pressure, coolant pressure, lubricating oil temperature, coolant
   temperature. Show the predicted numeric class, per-sensor statistical
   statuses, inspection suggestions, and decision path. Numeric classes are
   dataset labels; do not call either label healthy or faulty.
2. **Automatic mixed run (about 1 minute).** Select Automatic mode, choose
   the 60-second `mixed` profile, one-second interval, and seed 11. Enable
   logging and choose a writable output folder if desired. Start the session.
   The mixed profile progresses through within-reference, cooling,
   lubrication, fuel-high, multiple, and recovery phases. The timer-paced
   dashboard updates at one sample per second.
3. **Inspect the live dashboard.** Point out all six sensor graphs, the
   classification and score display, statistical anomaly indicators, decision
   explanation, and inspection suggestions. Observe transmitted and received
   frame counters. Each completed sample traverses CAN before inference.
4. **Inject a cooling scenario.** During an active automatic session, select
   Cooling in the injection controls, choose Moderate severity and a duration
   such as 5 seconds, then select **Inject Scenario**. Show the event in the
   dashboard and how the changed readings appear on the coolant pressure and
   coolant temperature graphs. Use **Clear Injection** to cancel manually, or
   let the duration expire to demonstrate automatic recovery. Severity levels
   Mild, Moderate, and Severe apply 0.25, 0.50, and 1.00 times the saved
   reference interval width to affected sensors. They do not represent damage
   severity or safe operating limits.
5. **Voice and explanation (about 1 minute).** When SAPI is available, enable
   voice alerts and trigger or wait for an out-of-range reading. Show the
   alert history and decision path. Speech is asynchronous; alert history
   records a speech request outcome, which is distinct from proving playback.
6. **Logging and export (about 1 minute).** At completion, show the session
   summary and open its output directory. Inspect `sensor_data.csv`,
   `alert_history.csv`, `scenario_events.csv`, and `session_summary.txt`.
   Sensor and score doubles are written with `%.17g` for exact round trips.
   The session directory is ignored by Git.
7. **Lifecycle controls (about 1 minute).** For an active session, show Pause
   and Resume, then Stop or Reset. Closing the dashboard stops its timer,
   closes the logger, and releases CAN channels and speech resources.

The 60-second default mixed run and live UI workflows were confirmed during
Stage 14 desktop acceptance. The 142-test batch regression separately
exercises deterministic CAN, injection, logging, dashboard lifecycle, and
resource cleanup. A MATLAB batch run does not itself verify visible layout or
audible playback.

## Safe shutdown

Use the dashboard's Stop or Reset control, then close the dashboard normally.
Wait for the session summary/export to complete before closing MATLAB. Do not
terminate MATLAB while a session is recording. The controller owns and cleans
up its timer and Virtual 1 transmit/receive channels when the session ends.

## Troubleshooting

- **Missing model or reference artifact:** ensure the two MAT files listed
  above are present. Follow the reproducibility guide to create them from the
  publisher train/test CSV files. Routine monitoring does not retrain the
  model.
- **Toolbox/license error:** check `ver` in MATLAB. Install/license Statistics
  and Machine Learning Toolbox for inference and Vehicle Network Toolbox for
  automatic CAN monitoring.
- **Virtual 1 unavailable or CAN timeout:** close other sessions using the
  MathWorks Virtual 1 channels, restart MATLAB if channels were left open, and
  run `results = runtests('tests/testStage12VirtualCAN.m'); assertSuccess(results)`.
  This project has no physical CAN adapter fallback.
- **No audible alert:** Windows SAPI requires a supported Windows desktop and
  available speech voice. Check that Windows audio is enabled and that the
  dashboard speech option is on. Monitoring remains available without speech.
- **Dashboard not visible in batch mode:** use an interactive MATLAB Desktop
  session with graphics support; batch tests are not a visual presentation.
- **CSV export error:** choose a writable local directory and check that the
  output folder is not locked by another application.
