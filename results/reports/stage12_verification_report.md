# Stage 12 verification report

## Implementation status

Implementation is complete. The target host independently verified MATLAB
R2025b Update 3, Vehicle Network Toolbox licensing, `canChannel` and
`canMessage`, and a successful MathWorks Virtual 1 channel 1-to-2 smoke test
before this code was implemented. That prior smoke test validates the runtime
and virtual bus, not this Stage 12 protocol or its integration.

## Final independent verification and acceptance

Stage 12 is independently verified and accepted. Final independent Windows MATLAB results:

- Targeted Stage 12 tests: 22 passed, 0 failed, 0 incomplete (6.5983 seconds).
- Full regression: 90 passed, 0 failed, 0 incomplete (89.1672 seconds).
- Code Analyzer: 0 issues across all six Stage 12 MATLAB files.
- Default simulation and demonstration: both passed.
- Generated and reconstructed samples: 60 each; transmitted and received CAN frames: 420 each (7 per sample; 100% delivery).
- Anomalous samples: 32; within-reference samples: 28.
- Transport errors, unexpected duplicates, incomplete samples, and ML inference errors: 0 each.

Historical baseline evidence, collected before the coverage expansion, recorded 4 targeted tests and 72 full regression tests passing, with the same Code Analyzer and default-run results. Those values describe the earlier revision; the final expanded suite results above supersede them.
## Requirement-to-test coverage matrix

The original four test functions remain present. Eighteen independently named
test functions have been added (22 Stage 12 tests total), and all 22 passed in
the final targeted run. “Expected” describes the assertion in the test source;
“Actual” records the final independent result.

| # | Requirement | Test and assertion | Expected | Actual |
|---:|---|---|---|---|
| 1 | Encode a seven-frame sample | `testExactSevenFrameRoundTrip`: frame count equals 7 | Pass | Pass |
| 2 | Preserve sequence and scenario | `testExactSevenFrameRoundTrip`: exact sequence and scenario equality | Pass | Pass |
| 3 | Reconstruct sensor values exactly as doubles | `testExactSevenFrameRoundTrip` and `testVirtualCANIntegration`: `AbsTol=0` | Pass | Pass: exact equality |
| 4 | Generate 60 default samples | `run_stage12` summary | 60 | Pass: 60 |
| 5 | Transmit the expected frame count | `run_stage12`: counter | 420 | Pass: 420 |
| 6 | Receive the expected frame count | `run_stage12`: counter | 420 | Pass: 420 |
| 7 | Reconstruct all default samples | `run_stage12`: count | 60 | Pass: 60 |
| 8 | Detect expected anomalous samples | `run_stage12`: count | 32 | Pass: 32 |
| 9 | Count within-reference samples | `run_stage12`: count | 28 | Pass: 28 |
| 10 | No unexpected duplicate frames | `testRejectMalformedTransactions`; default simulation counters | Decoder rejects; runtime zero | Pass: 0 |
| 11 | No incomplete samples in normal run | `testReceiveTimeoutAfterPartialTransaction`; default simulation counter | Timeout and incomplete count; runtime zero | Pass |
| 12 | No transport errors in normal run | Default simulation counter | 0 | Pass: 0 |
| 13 | No ML inference errors in normal run | Default simulation summary | 0 | Pass: 0 |
| 14 | Stage 12 prediction agrees with direct inference | `testVirtualCANIntegration`: predicted class equality | Pass | Pass |
| 15 | Reject a transaction with missing frames | `testRejectMalformedTransactions`: six frames raise `Stage12:Incomplete` | Error ID matches | Pass |
| 16 | Reject duplicate/missing frame IDs | `testRejectMalformedTransactions`: duplicate ID raises `Stage12:DuplicateOrMissing` | Error ID matches | Pass |
| 17 | Timeout with no arriving frames | `testReceiveTimeoutWithoutFrames`: error ID, bounded duration, counters | `Stage12:ReceiveTimeout` under 2 seconds | Pass |
| 18 | Timeout with a partial transaction | `testReceiveTimeoutAfterPartialTransaction`: genuine Virtual 1, error ID, bounded duration, received/incomplete counters | `Stage12:ReceiveTimeout` under 2 seconds | Pass |
| 19 | Release channels after successful transaction | `testCleanupAfterSuccessfulCANCommunication`: cleanup then recreate same channels | Reinitialization succeeds | Pass |
| 20 | Release channels after receive error | `testCleanupAfterCANReceiveError`: error, cleanup, recreate and communicate | Recovery succeeds | Pass |
| 21 | Reject invalid protocol version | `testRejectInvalidProtocolVersion` | `Stage12:MalformedHeader` | Pass |
| 22 | Reject invalid scenario code | `testRejectInvalidScenarioIdentifier` | `Stage12:MalformedHeader` | Pass |
| 23 | Reject short sensor payload | `testRejectShortSensorPayload` | `Stage12:MalformedSensorFrame` | Pass |
| 24 | Reject NaN sensor value | `testRejectNaNSensorValue` | `Stage12:MalformedSensorFrame` | Pass |
| 25 | Reject positive infinity | `testRejectPositiveInfinitySensorValue` | `Stage12:MalformedSensorFrame` | Pass |
| 26 | Reject negative infinity | `testRejectNegativeInfinitySensorValue` | `Stage12:MalformedSensorFrame` | Pass |
| 27 | Reject unexpected sequence gap | `testRejectUnexpectedSequenceGap`: genuine Virtual 1 | `Stage12:Sequence` and error count | Pass |
| 28 | Reject unexpected CAN identifier | `testRejectUnexpectedCANIdentifier`: genuine Virtual 1 | `Stage12:UnexpectedIdentifier` and counters | Pass |
| 29 | Reject extended identifier | `testRejectExtendedIdentifierOverVirtualCAN`: extended message sent through Virtual 1 | `Stage12:InvalidCANFrame` | Pass |
| 30 | Reject remote frame | `testRejectRemoteFrameOverVirtualCAN`: remote message sent through Virtual 1 | `Stage12:InvalidCANFrame` | Pass |
| 31 | Reject CAN error frame where supported | `testRejectErrorFrameAtDecoderBoundary`: controlled `Error` flag | Decoder rejects flagged struct; Virtual 1 cannot emit error frames | Decoder boundary pass; Virtual 1 cannot emit CAN error frames |
| 32 | Recover following rejected transaction | `testRecoveryAfterRejectedCANTransaction`: malformed then valid sample over Virtual 1 | Valid sequence 1 accepted after rejection | Pass |
| 33 | Repeated channel initialization/shutdown | `testRepeatedCANChannelInitializationAndShutdown`: three cycles | All cycles succeed | Pass |
| 34 | Never dispatch invalid transaction to processing | `testInvalidCANTransactionRejectedBeforeDispatch`: genuine CAN receive throws before caller can invoke processing | Receive rejects; no transaction returned | Pass |
| 35 | Preserve protected model artifact | `testProtectedArtifacts` and SHA-256 check below | Expected digest | Hash verified below; test pass |
| 36 | Preserve protected reference artifact | `testProtectedArtifacts` and SHA-256 check below | Expected digest | Hash verified below; test pass |

The matrix extends the prior 18-row verification summary with the additional
requested malformed-frame, transport, recovery, and lifecycle cases. Code
Analyzer and complete regression are separate final checks, not counted as
functional requirements here.

## Defect and correction record

Review identified that the receive path discarded CAN `Extended`, `Remote`,
and `Error` metadata, allowing frame type to be lost before decoder validation.
It also ignored unexpected identifiers until a later timeout. The receiver
now carries those flags into decoding and rejects invalid frame types and
unexpected identifiers immediately. The receive buffer is preallocated for
seven frames. Startup failure cleanup now attempts to delete both channel
objects after stopping them. These are minimal production changes to support
the requested assertions; protocol identifiers and payload layout are
unchanged. Final independent Windows MATLAB verification passed as summarized above.

MathWorks documents the [`Extended`, `Remote`, and read-only `Error` message
properties](https://uk.mathworks.com/help/vnt/ug/can.message-properties.html).
The [MathWorks Virtual 1 device limitations](https://www.mathworks.com/help/vnt/ug/mathworks-virtual-channels.html)
state that the virtual interface does not implement low-level CAN error
frames. Therefore extended/remote cases use genuine Virtual 1 transport,
while the error-frame flag is tested only at the decoder boundary. Physical
hardware is not used.

Additional deterministic malformed cases cover version, scenario, short
payload, NaN, positive/negative Inf, unexpected sequence, and transaction
recovery. `testInvalidCANTransactionRejectedBeforeDispatch` verifies rejection
at the transport receive boundary; it does not instrument the downstream ML
function itself.

## Independent Windows CMD verification commands

These commands document the independent Windows MATLAB verification procedure.
The final post-expansion checks passed as recorded above; an earlier local
MATLAB startup failure occurred before the independent run.

```cmd
matlab -wait -batch "r=runtests('tests/testStage12VirtualCAN.m'); disp(r); assertSuccess(r)"
matlab -wait -batch "r=runtests('tests'); disp(r); assertSuccess(r)"
matlab -wait -batch "f={'run_stage12.m','run_stage12_demo.m','tests/testStage12VirtualCAN.m','src/can/createVirtualCAN.m','src/can/decodeSensorFrames.m','src/can/encodeSensorSample.m'}; for k=1:numel(f), m=checkcode(f{k},'-id'); fprintf('%s: %d issues\n',f{k},numel(m)); assert(isempty(m)); end"
matlab -wait -batch "s=run_stage12(); disp(s); assert(s.totalSamples==60 && s.transmittedFrames==420 && s.receivedFrames==420 && s.reconstructedSamples==60 && s.samplesWithAnomalies==32 && s.samplesWithinReferenceRanges==28 && s.transportErrors==0 && s.unexpectedDuplicates==0 && s.incompleteSamples==0 && s.mlInferenceErrors==0)"
matlab -wait -batch "s=run_stage12_demo(); disp(s); assert(s.totalSamples==60 && s.transmittedFrames==420 && s.receivedFrames==420 && s.reconstructedSamples==60)"
certutil -hashfile data\processed\final_engine_model.mat SHA256
certutil -hashfile data\processed\sensor_reference_ranges.mat SHA256
git diff --check
git status -sb
```

## Protected artifact verification

PowerShell `Get-FileHash -Algorithm SHA256` on this host returned:

- `data/processed/final_engine_model.mat`: `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA`
- `data/processed/sensor_reference_ranges.mat`: `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB`

## Protocol review

Version 1 uses one header plus six IEEE-754 binary64 payload frames per sample.
The implementation validates version, scenario, identifiers, payload lengths,
finite values, expected sequence, duplicates, missing frames, and receive
timeout before dispatching a reconstructed row to inference. See the protocol
document for frame identifiers and limitations.
