# Stage 10 Voice Alert Architecture

`buildVoiceAlertMessage` deterministically converts Stage 8 anomaly entries to
speech text. It uses sensor names, HIGH/LOW direction, and the existing
sensor-to-inspection-area map. Areas are deduplicated and the lubrication and
cooling mappings are combined when both apply. An empty anomaly set returns
an empty message.

`createVoiceAlertManager` owns enabled state, active message, ordered anomaly
signature, duplicate suppression, replay, stop, and cleanup. The signature is
the ordered set of anomalous feature identifiers and their HIGH/LOW statuses.
An unchanged signature is suppressed. A changed signature is spoken after a
successful analysis. A successful zero-anomaly analysis clears the prior
signature so a later recurrence can be announced. Manual replay bypasses
signature suppression. Disable stops speech and prevents automatic requests.
Re-enabling preserves the last signature; the same anomaly will remain
suppressed until it changes or clears.

The Windows adapter uses `SAPI.SpVoice` through MATLAB COM automation and
invokes `Speak` with `SVSFlagsAsync` so speech playback does not hold the GUI
while the message is being spoken. `Stop` purges queued speech. COM creation is
attempted at dashboard construction and can fail harmlessly; status reports
unavailability and normal dashboard functions continue. Cleanup stops speech
and deletes the owned COM object. The adapter does not execute shell commands,
contact a network service, or claim audible playback. API acceptance is
recorded as “requested”; playback start and audibility are not observable.

The dashboard accepts an injected backend structure with `Available`,
`Status`, `Speak`, `Stop`, and `Close` members. Tests use
`MockStage10SpeechBackend`, avoiding audible output. The manager requests a
stop before each new speech request, preventing overlapping playback. There is
no unbounded announcement queue.

History is held in memory for the current dashboard session and trimmed to 100
analyses. Speech outcomes distinguish requested, cancelled, unavailable,
failed, and suppressed requests where those states can be observed. A
requested outcome is not evidence of audible speech.

## Verification status

Independent Windows MATLAB verification completed with 12 targeted Stage 10
tests passing (0 failed, 0 incomplete; 29.4818 seconds), and 60 full regression
tests passing (0 failed, 0 incomplete; 64.1588 seconds). Code Analyzer reported
zero warnings across all seven Stage 10 MATLAB files. Windows SAPI availability
displayed successfully. These automated results do not verify that speech was
audible. Actual audio verification and batch-mode dashboard shutdown remain
pending manual checks; batch-mode construction succeeded but returned exit
status `0x00000001` at shutdown.

Alerts describe statistical deviations from training-derived references.
They do not confirm physical engine damage, failure, cause, or safety.
