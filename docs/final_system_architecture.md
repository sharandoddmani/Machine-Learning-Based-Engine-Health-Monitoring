# Final system architecture

The project combines an offline supervised-learning workflow with a live
MATLAB simulation. During monitoring, six generated or manually entered
sensor values pass through the project's custom simulated sensor-message
protocol over genuine MathWorks Virtual 1 software channels. The receiver
reconstructs all six values before the existing model and statistical checks
run. The protocol is an academic software simulation, not a validated
production automotive CAN protocol.

```mermaid
flowchart LR
    A[Seeded virtual sensor generator] --> B[Runtime scenario injection]
    M[Manual sensor entry] --> C[Sample selection]
    B --> C
    C --> D[CAN encoder: 7 frames]
    D --> E[MathWorks Virtual 1 TX channel]
    E --> F[MathWorks Virtual 1 RX channel]
    F --> G[Frame validation and sensor reconstruction]
    G --> H[Saved Decision Tree inference]
    G --> I[Independent percentile reference checks]
    H --> J[Decision path explanation]
    H --> K[Dashboard and numeric scores]
    I --> K
    J --> K
    I --> L[Inspection suggestions and alert history]
    L --> N[Optional Windows SAPI voice]
    K --> O[Six sensor graphs and controls]
    K --> P[Optional CSV session logger]
    L --> P
    B --> Q[Scenario event history]
    Q --> P
```

## Offline model workflow

The publisher's `train.csv` contains 15,628 rows and six predictors; its
`test.csv` contains 3,907 rows. Training-only standardization feeds candidate
comparison and a locked Decision Tree. The final tree and standardization are
fit on all publisher training rows and evaluated once on the supplied test
split. The compact model is stored in `final_engine_model.mat`. A separate
artifact stores per-sensor 5th and 95th percentile reference boundaries
computed from all training rows without using target labels.

## Major modules

| Concern | Main implementation |
| --- | --- |
| Sensor schema and preprocessing | `src/preprocessing/engineSchema.m`, `applyEnginePreprocessing.m` |
| Saved model inference | `src/inference/loadFinalEngineModel.m`, `predictEngineCondition.m` |
| Virtual sensors and base scenarios | `src/simulation/createVirtualSensorSimulator.m` |
| Runtime injection and monitoring controller | `src/simulation/createStage13AutomaticController.m`, dashboard attachment |
| CAN channel lifecycle | `src/can/createVirtualCAN.m` |
| CAN encoding and reconstruction | `src/can/encodeSensorSample.m`, `decodeSensorFrames.m` |
| Independent statistical flags | `src/anomaly/loadSensorReferenceRanges.m`, `analyzeSensorAnomalies.m` |
| Prediction explanations | `src/explainability/` |
| Dashboard and six graphs | `src/dashboard/` |
| Voice message and optional SAPI | `src/alerts/` |
| Session exports and summary | `src/logging/createStage14SessionLogger.m` |
| Integrated launch | `run_stage14.m` |

## Inputs and transaction protocol

Sensor order is fixed: `engine_rpm`, `lub_oil_pressure`, `fuel_pressure`,
`coolant_pressure`, `lub_oil_temp`, `coolant_temp`. Automatic mode generates
seeded synthetic readings; runtime injection modifies the selected values for
a configured interval. Manual mode accepts six user readings. Both routes
enter the same encoder and receiver path before inference.

Each sample uses seven standard, non-remote CAN frames with eight data bytes:

| Identifier | Payload |
| --- | --- |
| `0x100` | Protocol version, 16-bit sequence, scenario code, four reserved zero bytes |
| `0x101` | IEEE-754 binary64 engine RPM |
| `0x102` | IEEE-754 binary64 lubricating oil pressure |
| `0x103` | IEEE-754 binary64 fuel pressure |
| `0x104` | IEEE-754 binary64 coolant pressure |
| `0x105` | IEEE-754 binary64 lubricating oil temperature |
| `0x106` | IEEE-754 binary64 coolant temperature |

The receiver requires exactly one header and each sensor frame, finite values,
the expected sequence, valid frame format and supported scenario. Duplicate,
malformed, incomplete, unexpected-sequence and timed-out transactions are
rejected and never passed to inference. The header sequence supports 1 through
65,535; sessions restart before wraparound. The transaction protocol relies
on CAN's per-frame CRC and adds no transaction checksum.

## Inference, monitoring, and presentation

After reconstruction, the saved Decision Tree receives the six features in
the fixed order after applying its saved training mean and sample standard
deviation. It returns numeric Class 0 or Class 1 and uncalibrated model
scores. The system extracts the selected tree's decision path for a readable
explanation. Numeric classes have no verified healthy/faulty interpretation.

Independently, each sensor is compared with its saved inclusive 5th–95th
percentile interval. Values strictly below or above are flagged LOW or HIGH.
These statistical flags can suggest an inspection area; they neither depend
on the model class nor diagnose physical engine faults. The dashboard renders
all six sensor histories, model output, statistical status, explanations,
inspection suggestions, alert history, transport counts, and session controls.
Windows SAPI speech is optional.

## Logging and resource lifecycle

When enabled, the logger records successfully reconstructed and inferred
samples. `sensor_data.csv` contains all six readings, model output, per-sensor
statuses, and CAN counters. Floating point values use `%.17g`. Alert and
scenario event histories and a session summary are exported at completion,
stop, reset, or dashboard closure. Runtime directories live under
`results/sessions/` and are Git-ignored.

The dashboard-owned controller starts and stops its MATLAB timer and creates
the Virtual 1 transmit and receive channels for a session. Pause freezes the
simulation timeline; Resume continues it. Stop, Reset, natural completion,
callback failure, and dashboard closure release the timer and CAN resources.
Speech and logger handles are closed with the session. The actual integration
is software-only: there is no physical CAN hardware or Simulink plant model.
