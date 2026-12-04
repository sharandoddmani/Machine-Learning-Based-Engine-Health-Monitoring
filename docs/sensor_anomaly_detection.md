# Stage 8: Statistical sensor anomaly detection

Stage 8 compares each sensor reading independently with percentile ranges calculated from all 15,628 rows in the publisher's `data/raw/train.csv`. The numeric `engine_condition` labels are validated by the shared CSV loader but are not used to select rows, fit ranges, or decide anomaly status. No held-out test rows are read.

This complements the Stage 4 Decision Tree classification. The tree returns a binary class for the six-feature vector as a whole. This module reports which individual measurements fall outside their own training-derived ranges. Its result does not depend on the tree prediction and does not confirm a physical fault.

## Method and statuses

For each feature, the module records minimum, maximum, mean, sample standard deviation, median, 5th percentile, and 95th percentile. It calls MATLAB `prctile(X, 5, 1)` and `prctile(X, 95, 1)`. MATLAB R2025b's default is the midpoint method: sorted values are assigned plotting positions `100*(k-0.5)/n`, then values between plotting positions are linearly interpolated. The 5th percentile is the inclusive lower boundary; the 95th percentile is the inclusive upper boundary.

- `LOW`: reading is strictly below the lower boundary.
- `WITHIN_RANGE`: reading is at either boundary or between them.
- `HIGH`: reading is strictly above the upper boundary.

Approximately 10 percent of each feature's training distribution lies outside its central 90 percent interval, subject to ties and percentile calculation details. This is not a calibrated fault detector. Because six sensors are monitored independently, multiple-feature monitoring may produce frequent alerts. The training set's classes have no assumed healthy/faulty meaning.

## Explanation and inspection areas

Every out-of-range reading receives a deterministic message describing that it is below or above the training-derived range and suggesting an inspection area:

| Feature | Display name | Suggested inspection area |
| --- | --- | --- |
| `engine_rpm` | Engine speed | engine speed control |
| `lub_oil_pressure` | Lubricating oil pressure | lubrication system |
| `fuel_pressure` | Fuel pressure | fuel supply system |
| `coolant_pressure` | Coolant pressure | cooling system |
| `lub_oil_temp` | Lubricating oil temperature | lubrication and cooling systems |
| `coolant_temp` | Coolant temperature | cooling system |

Messages explicitly describe statistical anomalies, not verified mechanical faults. When all values are within range, the module reports: “No individual sensor readings are outside the configured statistical reference ranges.” It does not claim that the engine is healthy.

Sensor units and physical safety limits remain unverified. Suggested areas are inspection pointers, not diagnoses.

## Generate and use the artifact

From MATLAB R2025b Update 3 with the publisher training CSV available at `data/raw/train.csv`, run:

```matlab
run_stage8
```

This validates and reads only the training CSV, saves `data/processed/sensor_reference_ranges.mat` (ignored by Git), and writes the reproducible numerical report `results/reports/sensor_reference_ranges.txt` (tracked by Git). The report includes descriptive statistics, boundaries, source CSV SHA-256, the percentile method, and the unit/safety-limit caveat. It does not train or modify the Decision Tree.

Inference loads and validates the saved artifact without opening raw CSV files or regenerating thresholds:

```matlab
run_stage8_demo
% Or pass a numeric 1-by-6 row in this exact order:
run_stage8_demo([800, 3.3, 6.6, 2.3, 77.6, 78.4])
```

Reusable API:

```matlab
addpath(fullfile('src','anomaly'), fullfile('src','preprocessing'));
reference = loadSensorReferenceRanges(fullfile('data','processed','sensor_reference_ranges.mat'));
result = analyzeSensorAnomalies([800, 3.3, 6.6, 2.3, 77.6, 78.4], reference);
```

`result.parameters` contains each feature name, display name, reading, boundaries, status, distance outside the range, anomaly flag, explanation, and suggested inspection area. `result.explanations` contains all messages, and `totalAnomalies` counts out-of-range features.

Run the complete tests from the project root:

```matlab
results = runtests('tests');
disp(results);
assertSuccess(results);
```

Synthetic examples printed by the demo are software test cases, not validated engine operating conditions.
