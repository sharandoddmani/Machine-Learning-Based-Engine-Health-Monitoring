# Stage 11: Automatic virtual sensor monitoring

Stage 11 generates six synthetic numeric inputs in the canonical order `engine_rpm`, `lub_oil_pressure`, `fuel_pressure`, `coolant_pressure`, `lub_oil_temp`, `coolant_temp`. It loads the saved Stage 8 statistical reference artifact and never rebuilds thresholds or reads a dataset. Generated values are academic scenarios and are not validated physical engine measurements; units are intentionally unspecified.

`createVirtualSensorSimulator(reference,configuration)` produces reproducible samples with seeded correlated variation, timestamps, sequence numbers, configurable duration and interval, and gradual profile transitions. The supported profiles are `within_reference`, `cooling`, `lubrication`, `fuel_low`, `fuel_high`, `engine_speed_low`, `engine_speed_high`, `multiple`, and `mixed`. The mixed profile schedules six 10-second phases: within-reference, cooling, lubrication, fuel HIGH, multiple HIGH/LOW, and recovery. Transitions occupy the first configured seconds of each phase.

`processVirtualEngineSample` calls the existing `explainEnginePrediction`, which delegates preprocessing and inference to Stage 5, ranges and anomalies to Stage 8, and decision paths and text to Stage 9. It returns the numeric model class/scores independently from per-sensor statistical statuses. Classes are not interpreted as verified engine states. The voice message is generated with the Stage 10 message builder; passing a voice manager uses its signature duplicate suppression. Audible speech is not required.

`createSimulationController(configuration,callback,mode)` exposes `Start`, `Pause`, `Resume`, `Stop`, `Reset`, `State`, `RunSynchronously`, `Results`, `Errors`, and `Cleanup`. The synchronous mode is deterministic and uses no wall-clock waits. Timer mode uses one owned fixed-spacing MATLAB timer and a dropped busy tick policy, so queued work does not grow. Callback exceptions are recorded and the run continues. Call `Cleanup` to dispose the owned timer.

From Windows CMD, change to the project directory and run:

```cmd
matlab -batch "run_stage11"
matlab -batch "run_stage11(struct('scenario','cooling','durationSeconds',30,'samplingInterval',1,'randomSeed',11),false)"
matlab -batch "run_stage11(struct(),true)"
matlab -batch "run_stage11_demo"
matlab -batch "results = runtests('tests/testStage11Simulation.m'); assertSuccess(results)"
matlab -batch "results = runtests('tests'); assertSuccess(results)"
```

The default and second commands execute all samples quickly; the third uses the timer at the configured interval (one second by default). The demo runs each individual supported anomaly profile and then the mixed sequence. Scenario intention does not guarantee a detected anomaly at transition samples; the returned Stage 8 status is the actual result. No expected model class is assigned by a scenario.

Known limitations: generated signals are synthetic, not physical or safety-validated; physical units and meanings of classes 0/1 remain unverified; speech playback is not confirmed. Virtual CAN, dashboard integration, and Simulink remain future work. Stage 10 was not changed.
