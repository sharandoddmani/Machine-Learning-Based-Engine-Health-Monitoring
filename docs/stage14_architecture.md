# Stage 14 architecture

Stage 14 extends the Stage 13 controller. Injection modifies a generated sensor row before `encodeSensorSample`; the unchanged Stage 12 Virtual 1 transport still transmits seven frames, validates sequence and frame structure, and reconstructs all six values before inference. Scenario IDs on CAN remain the Stage 12 IDs. Injection metadata is logged separately.

At a sample boundary the controller checks injection expiry. A request received while another injection is active deterministically closes the old request as `replaced_by_new_injection` and starts the new request. `ClearInjection` records `manual_cancellation`; expiry records `automatic_recovery`. Pause freezes simulation time and therefore the remaining sample-based duration. The last active reading expires before the first sample at or beyond the requested end time.

`createStage14SessionLogger` owns one unique session directory and accumulates valid reconstructed rows. Invalid CAN transactions never enter the sensor table. Logging is called only after successful reconstruction and inference; write errors are shown in dashboard status. Session CSVs are exported on Stop, completion, Reset, or window close. Automatic logging is opt-in before Start.

Severity is a simulated deviation from saved statistical reference intervals: Mild = 0.25, Moderate = 0.50, Severe = 1.00 times the full interval width. Cooling raises coolant pressure and temperature; lubrication lowers oil pressure and raises oil temperature; fuel and engine speed each support low and high excursions; multiple combines low RPM/fuel pressure with high oil pressure/temperature. Values represent synthetic sensor deviations, not physical damage grades or safety limits.

The output root is `results/sessions/`; each session uses a UTC timestamp plus UUID directory. Logs are runtime artifacts ignored by Git. In `run_stage14_demo`, a Moderate cooling injection starts before sample 1 and lasts three simulation seconds: samples at elapsed times 0, 1, and 2 carry injected values; the sample at time 3 has recovered to the deterministic within-reference base simulation. The requested duration ends at time 3, so the demo records one injection start, one automatic recovery, 10 reconstructed/logged samples, and 70 TX plus 70 RX frames. Those derived timeline values still require execution in Windows MATLAB. CSV columns and their meanings are specified in [CSV logging schema](csv_logging_schema.md).

## Acceptance status: complete

Automated acceptance passed the 25-test Stage 14 suite twice in one MATLAB process, the 142-test full regression, five sequential CAN isolation repetitions, and a full-project Code Analyzer scan with zero issues. User-confirmed desktop acceptance covered a 60-second mixed-scenario run, all six graph histories, all 60 CSV rows, scenario injection and recovery, voice alerts, session controls, and the scrollable panel. Detailed results are in the [Stage 14 verification report](../results/reports/stage14_verification_report.md).

The accepted CAN path is MATLAB's MathWorks Virtual 1 software transport with seven frames per sample. It does not validate physical CAN hardware, a Simulink implementation, physical engine fault diagnosis, or certified safety thresholds. Generated session CSV files under `results/sessions/` are ignored by Git.
