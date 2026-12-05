# Stage 14 CSV logging schema

Each opt-in recording creates `results/sessions/session_<UTC timestamp>_<UUID>/`. Floating-point fields are serialized with `%.17g` before CSV writing, providing enough significant digits to round-trip IEEE-754 double values. Integer telemetry is emitted as exact decimal text; timestamps, column names, and string escaping remain handled by MATLAB table CSV writing. Graph formatting does not affect recorded values.

## sensor_data.csv

One row per successfully reconstructed and inferred sample. `session_id`; `timestamp_utc`; `simulation_elapsed_seconds`; `sample_sequence_number`; `active_scenario` (the base scenario encoded in the unchanged CAN protocol); `injection_scenario`; `injection_active`; `injection_severity`; six canonical sensor columns (`engine_rpm`, `lub_oil_pressure`, `fuel_pressure`, `coolant_pressure`, `lub_oil_temp`, `coolant_temp`); `predicted_class`; `class_0_score`; `class_1_score`; one `<sensor>_reference_status` column per sensor (`LOW`, `WITHIN_RANGE`, or `HIGH`); `total_anomaly_count`; `transmitted_can_frame_count`; `received_can_frame_count`; `reconstructed_sample_count`; `transport_error_count`; `incomplete_sample_count`; `unexpected_duplicate_count`; `ml_inference_error_count`.

## Other files

- `alert_history.csv`: UTC timestamp, sample sequence, statistical alert category, abnormal sensor names, LOW/HIGH statuses, generated message, and speech request outcome. A speech request outcome does not prove audible playback.
- `scenario_events.csv`: timestamp, event (`injection_start`, `automatic_recovery`, `manual_cancellation`, or replacement), scenario, severity, and sample sequence.
- `transport_errors.csv`: reserved schema for invalid transactions. Invalid or incomplete transactions are never fabricated into sensor records.
- `session_summary.txt`: session identifier, sampling interval, sample and transport counts, injection/alert totals, and completion status.

Class 0 and Class 1 are numeric model outputs. Statistical anomalies are readings outside learned reference ranges and are distinct from ML predictions. Dataset label meanings have not been independently established.
