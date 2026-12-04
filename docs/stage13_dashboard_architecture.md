# Stage 13 dashboard architecture

Stage 13 extends the Stage 10 advanced dashboard. `run_stage13` launches the
existing manual experience and attaches the Automatic CAN tab. Manual analysis
continues to use `explainEnginePrediction`, the saved model, statistical
references, the existing explanation UI, and the Stage 10 voice manager.

Automatic mode is driven by `createStage13AutomaticController`. It creates one
seeded Stage 11 simulator, opens one Stage 12 `createVirtualCAN` transport on
MathWorks Virtual 1, and owns one fixed-spacing MATLAB timer. A callback takes
the next generated sample, encodes the unchanged seven-frame protocol, sends
the frames, waits for validated reconstruction, and only then invokes
`processVirtualEngineSample`. The callback reports the reconstructed values
to the dashboard. No generated value is used as received sensor data.

The controller rejects invalid transitions and serializes callbacks with a
busy guard. Pause stops its timer while retaining the owned channel pair;
resume restarts that timer. Stop and close release only its timer and transport.
Reset disposes the session and clears transient plots, result display, and
counts. Bounded graph histories retain at most 120 readings per sensor. Plot
line objects are updated in place. Reference lines are loaded from the
protected Stage 8 artifact.

The seven displayed transport counters are driven by the transport event
counter API and controller reconstruction/inference events. An accepted
transaction requires all protocol validation in Stage 12. Model class output
and statistical anomaly status remain separate. Reference ranges are
statistical indicators, not certified limits; Class 0 and Class 1 have no
verified physical interpretation. Sensor units are not asserted.

`run_stage13_demo` is a headless, deterministic 60-sample genuine Virtual 1
integration. `tests/testStage13AutomaticDashboard.m` includes UI construction,
manual regression, controller lifecycle, transport integration, prediction
and anomaly consistency, counters, cleanup, and artifact integrity. Headless
tests do not verify desktop layout or audible speech. See the user guide for
desktop checks and the verification report for actual outcomes.
