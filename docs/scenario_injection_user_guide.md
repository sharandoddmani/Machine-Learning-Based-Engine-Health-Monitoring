# Stage 14 scenario injection guide

Launch `app = run_stage14;` in MATLAB Desktop. Choose Automatic mode and configure the base duration, sampling interval, and underlying scenario. Optionally enable logging and select an output directory before Start.

While monitoring, select an injection and severity, set its duration in seconds, and choose **Inject Scenario**. Injection values pass through the existing seven-frame Virtual 1 transaction and are inferred only after reconstruction. **Clear Injection** restores the base scenario at the next sample boundary. A new request replaces an active request and both events are recorded. Pause freezes the simulation timeline; Resume continues the remaining injection duration. Stop, Reset, and closing the dashboard end the session and export enabled logging.

Severity amounts are 0.25, 0.50, and 1.00 times each affected sensor's complete saved reference interval width. The affected sensor directions are: cooling HIGH coolant pressure and temperature; lubrication LOW oil pressure and HIGH oil temperature; fuel LOW or HIGH fuel pressure; engine speed LOW or HIGH RPM; multiple LOW RPM and fuel pressure, HIGH oil pressure and oil temperature. These are simulated deviations, not validated physical damage severity or automotive safety limits. Class predictions remain numeric dataset labels; statistical reference-range flags are reported separately.

The dashboard displays logging status, session ID, and row count. Export ends and writes the current session. Open output folder opens the session directory after export, or the selected root while the session is active. An unwritable location reports an error in the dashboard.

## Stage 14 acceptance — complete

Automated verification passed all 25 Stage 14 tests twice in the same MATLAB process and all 142 project regression tests. The sequential Virtual 1 isolation sequence passed five consecutive repetitions. Code Analyzer reported zero issues across 81 MATLAB files. See the [final verification report](../results/reports/stage14_verification_report.md) for exact runtimes and protected artifact hashes.

User-confirmed desktop acceptance covered a 60-second automatic mixed-scenario session, six complete graph histories, correct fuel-pressure variation, all 60 CSV rows and recorded samples, live scenario injection, automatic expiry and recovery, manual cancellation, audible voice alerts, Pause/Resume/Stop/Reset, and the scrollable controls.

The verified transport uses MATLAB's MathWorks Virtual 1 software channels and the existing seven-frame protocol. Acceptance does not claim physical CAN hardware validation, Simulink implementation, physical engine fault diagnosis, or certified safety thresholds. Runtime session CSVs are written under `results/sessions/` and are excluded from Git.
