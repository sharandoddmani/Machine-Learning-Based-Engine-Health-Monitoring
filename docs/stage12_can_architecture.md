# Stage 12: virtual CAN acquisition

Stage 12 connects the Stage 11 seeded virtual sensor generator to the existing
prediction, statistical anomaly, decision explanation, and alert message APIs
through genuine Vehicle Network Toolbox channels. It uses MathWorks Virtual 1:
transmit channel 1 and receive channel 2. It uses no physical hardware and does
not retrain the model or alter sensor thresholds.

## Seven-frame protocol (version 1)

All frames are standard, non-remote CAN frames with DLC 8. Identifier `0x100`
is the transaction header. Its bytes are version (1), sequence low byte,
sequence high byte, scenario code, then four reserved zero bytes. Scenario codes
1..10 follow the Stage 11 scenario order: within_reference, cooling,
lubrication, fuel_low, fuel_high, engine_speed_low, engine_speed_high, multiple,
recovery, mixed. Identifiers `0x101` through `0x106` carry the six canonical
sensors in `engineSchema` order. Each payload is the exact eight-byte native
IEEE-754 binary64 representation of one finite value. MATLAB sender and receiver
are on the same host, so native byte order is shared.

A transaction is accepted only after exactly one header and each of the six
sensor identifiers have arrived, all payloads have the required size, version
and scenario are valid, all values are finite, and the header sequence is the
next expected sequence. The receiver rejects duplicate IDs, malformed frames,
sequence gaps, and timeouts. No incomplete or invalid transaction is passed to
inference. CAN's own frame CRC protects individual frames; this protocol does
not add a transaction checksum. Unexpected identifiers are ignored. The
sequence field supports 1..65535; a new session is required before wraparound.

## Run and verify

Run `run_stage12` for the default 60 generated samples or `run_stage12_demo` for
the same demonstration. `run_stage12(struct('durationSeconds',...))` accepts
Stage 11 simulator options; optionally supply `canTimeoutSeconds`.
`tests/testStage12VirtualCAN.m` covers exact encoding, invalid assembly,
integration with the virtual bus, and protected artifact hashes. `run_stage12`
returns frame counts, reconstruction results, and inference outputs.

## Runtime verification

Verification should be performed with MATLAB R2025b Update 3 and Vehicle
Network Toolbox. On the verified host, channel availability and a direct
Virtual 1 smoke test passed before this implementation. Run the targeted and
full suites from Windows CMD:

```cmd
cd /d "<project-root>"
matlab -wait -batch "results = runtests('tests/testStage12VirtualCAN.m'); assertSuccess(results)"
matlab -wait -batch "run_stage12"
matlab -wait -batch "results = runtests('tests'); assertSuccess(results)"
```

The expected default is 60 generated and reconstructed samples, 32 statistical
anomalies, 28 within-range samples, 420 frames in each direction, and zero
transport or inference errors. Record the actual output in
`results/reports/stage12_verification_report.md` after runtime execution.
