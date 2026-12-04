# Stage 13 verification report

## Initial independent MATLAB result

The independent Windows run reported 27 discovered tests: 9 passed, 18 failed,
and 14 incomplete in 66.9191 seconds; MATLAB exited with `0x00000001`. The
reported 28 was a counting mistake: the file has 27 executable local test
functions plus the `testStage13AutomaticDashboard` suite factory, which also
matches a broad `^function test` search.

The verified failures mapped to timer method shadowing, timer event extraction,
automatic timer/manual `Step` contention, `OnOffSwitchState` comparison, a
missing anomaly reference, UI axes discovery, an incompatible anonymous error
factory, failed transaction result/error accounting, cleanup isolation, and a
stale/overlapping session risk for duplicate CAN frames.

## Corrections made

- Renamed lifecycle functions with explicit `Controller` suffixes and used
  timer-object method dispatch. Shutdown stops then deletes only the owned timer;
  CAN cleanup still runs if timer cleanup fails.
- Added `executionMode='manual'` for deterministic `Start`/`Step` tests. The
  dashboard explicitly uses timer mode. Both modes call the same transport and
  inference pipeline, and the sample lock prevents overlap.
- Separated attempted sequence, completed results, transport failures, and ML
  inference failures. A failed CAN transaction cannot be inferred or returned
  in `Results`.
- Made timer error extraction tolerate `MException`, struct, text, and malformed
  event data without a secondary callback exception; fatal callback errors stop
  the controller and release owned resources.
- Corrected the on/off comparison, passed the saved reference ranges to direct
  anomaly analysis, used axes object discovery, fixed the injected error
  factory signature, and registered controller teardown immediately.
- Dashboard close attempts controller and voice cleanup independently.

No Stage 12 production code, CAN protocol, model, dataset, or thresholds were
changed. Duplicate frame detection was not weakened.

## Current verification status

### Final lifecycle correction

Independent Windows MATLAB verification reported 27 discovered tests: 26
passed, 1 failed, and 0 incomplete in 45.2056 seconds. The default mixed
scenario integration test passed with 60 generated and reconstructed samples,
420 transmitted and received CAN frames, 32 anomalous samples, 28 within
reference samples, and zero unexpected duplicates, incomplete samples,
transport errors, or ML inference errors.

The remaining failure was `testCANResourceCleanup` at line 77. Inspection of the
complete test and `createStage13AutomaticController.m` confirmed the production
lifecycle is correct: `Stop` sets `stopped` and releases timer/CAN resources;
`Cleanup` sets `disposed` and safely releases any remaining resources. The test
already reopened genuine `Virtual 1` after Stop (verifying release), but checked
for `stopped` only after Cleanup, when the correct state is `disposed`.

The minimum correction is in the test: assert `stopped` immediately after Stop,
keep the CAN reopen/release check, then assert `disposed` after Cleanup and
again after repeated Cleanup. This does not change controller code or weaken
resource checks. The corrected test has **not yet been re-run**; final Stage 13,
full regression, Code Analyzer, timer callback, and cleanup-warning status are
pending verification. The 26/27 result above is the actual pre-correction
result, not a claimed post-correction result.

Post-correction runtime verification is **blocked by MATLAB startup**, before
MATLAB executed any project code. The targeted Stage 13 suite was attempted
once after the correction and exited with
`0x00000001` and:

```text
Fatal Startup Error:
Dynamic exception type: class std::runtime_error
std::exception::what: System Error: File system inconsistency
```

Per the verification instruction, no further MATLAB startup attempts will be
made. Therefore post-correction targeted tests, Code Analyzer, independent
demonstration, and full project regression remain unverified. The original
observed test results above are not represented as corrected results.
`git diff --check` completed with no diff errors (Git printed only existing
LF/CRLF warnings).

The executable Stage 13 test file contains 27 test methods. It includes
transport integration, manual stepping, lifecycle, failure injection,
protected artifact checks, dashboard controls/graphs, and default mixed
scenario acceptance. Full individual test outcomes after corrections cannot
be claimed without MATLAB.

## Protected artifacts

SHA-256 was independently checked with `certutil` after edits:

- `final_engine_model.mat`: `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA`
- `sensor_reference_ranges.mat`: `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB`

Both match the authoritative values. No protected artifact was modified.

## Independent Windows CMD verification

Run these commands from a fresh Windows CMD after resolving the MATLAB startup
filesystem inconsistency. They stop on assertion/test failures and cover the
requested verification sequence:

```cmd
cd /d "C:\Machine Learning-Based Engine Health Monitoring"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "summary=run_stage13_demo; assert(summary.generatedSamples==60); assert(summary.reconstructedSamples==60); assert(summary.transmittedFrames==420); assert(summary.receivedFrames==420); assert(summary.anomalousSamples==32); assert(summary.withinReferenceSamples==28); assert(summary.unexpectedDuplicates==0); assert(summary.incompleteSamples==0); assert(summary.transportErrors==0); assert(summary.mlInferenceErrors==0)"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "results=runtests('tests/testStage13AutomaticDashboard.m'); disp(results); assertSuccess(results)"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "files=[dir('run_stage13.m');dir('run_stage13_demo.m');dir('src/dashboard/*.m');dir('src/simulation/createStage13AutomaticController.m');dir('tests/testStage13AutomaticDashboard.m')]; for k=1:numel(files), issues=checkcode(fullfile(files(k).folder,files(k).name),'-id'); if ~isempty(issues), disp(issues); error('Code Analyzer issues found'); end, end"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "results=runtests('tests'); disp(results); assertSuccess(results)"
certutil -hashfile data\processed\final_engine_model.mat SHA256
certutil -hashfile data\processed\sensor_reference_ranges.mat SHA256
git diff --check
git status -sb
```

## Code Analyzer cleanup follow-up

### Independent findings received

The independent Windows review reported 18 findings across three files:

- `src/dashboard/attachStage13Monitoring.m`: five NOCOMMA findings at reported lines 35, 63, 66, 71, and 72.
- `src/simulation/createStage13AutomaticController.m`: SETNU at line 13, NOCOMMA at lines 68, 102, 106, 107, and 127, MOCUP at line 74, ALIGN at line 115, and obsolete MSNU suppression at line 122.
- `tests/testStage13AutomaticDashboard.m`: STOUT and UNRCH at lines 108 and 109 in the injected failure helpers.

### Root causes and corrections

The dashboard findings came from several compact condition, exception, and cleanup statements. Those statements are expanded while retaining the same mode toggles, graph updates, control callbacks, and cleanup actions.

The controller SETNU finding applied to an internal `errors` cell array that was only appended to and never returned or read. It was removed after confirming no public controller API or dashboard uses it. MOCUP came from `onCleanup(@unlock)` closing over the nested controller's `lock` variable. The cleanup callback was removed and replaced with explicit lock release on the transport exception path, inference exception path, callback exception path, and successful completion. The busy lock and reentrancy check remain active throughout processing and callback dispatch. This follows the Stage 11 controller's explicit try/catch cleanup pattern. Transport failures remain separate from inference failures. Obsolete suppression was removed; the timer error callback uses ignored arguments and still stops and releases owned resources.

The test helper return values are initialized before calling separate no-output functions that throw the intended `Stage12:ReceiveTimeout` and `Stage12:TestFailure` identifiers. Assertions for transport failure, invalid transaction inference prevention, and CAN cleanup ordering remain in place.

### Current verification status

After the corrections, one MATLAB batch startup attempt was made. MATLAB exited before running project code with the known startup error:

```text
Fatal Startup Error:
Dynamic exception type: class std::runtime_error
std::exception::what: System Error: File system inconsistency
ERROR: MATLAB error Exit Status: 0x00000001
```

No further MATLAB attempts were made. Consequently the post-cleanup Code Analyzer result, 27-test Stage 13 result, 117-test full regression result, default integration counts, and timer/resource warning status are **unverified**. The earlier independent report's pre-cleanup Stage 13 results (26 passed, 1 failed) are historical and are not presented as results for this cleanup revision.

The independent Windows CMD verification commands are listed below and must be run after resolving the MATLAB startup filesystem issue.

## Final dashboard UI polish (Stage 13)

### Desktop defects observed

Manual Windows MATLAB desktop verification identified these issues while the
automatic pipeline was otherwise operating correctly at sample 35 (245 TX and
245 RX frames, 35 reconstructed samples, and zero transport, duplicate,
incomplete transaction, or ML errors):

- Reset and `State: running` shared an implicit grid placement and overlapped.
- The controller ran in timer/automatic execution mode while the selector still
  showed Manual. Changing the selector toggled input controls, but starting a
  session did not synchronize it, and active-session controls remained usable.
- Latest graph labels were positioned in sensor data coordinates and could extend
  outside an axes into neighboring plots. Values also lacked the requested
  consistent three-decimal presentation.
- The left panel used a fixed, short layout that clipped the sampling interval
  label and packed CAN counters into a long line.

### Corrections

- Rebuilt the Automatic CAN tab with responsive grid layouts and distinct rows
  for Reset, State, elapsed/sample progress, connection state, and multiline
  counters. Reduced padding and row spacing while keeping the dark palette.
- Starting a session now synchronizes the selector to Automatic and disables the
  selector, scenario/timing edits, Start/Reset, manual sensor inputs, and manual
  analysis while the controller is active. Pause/Resume availability follows the
  controller's running/paused state. Stopping or completion restores session
  controls; selecting Manual re-enables manual analysis. Reset returns to Manual.
- Graph value/status annotations now use normalized axes coordinates, clipping,
  a panel-colored background, and three decimals plus an uppercase anomaly status.
  Axes toolbars are hidden to keep controls from covering plotted content. All
  six traces and twelve reference lines remain, with anomaly trace highlighting.
- Automatic reconstructed readings continue to populate manual dashboard inputs
  using `%.17g` before the existing analysis call. Display formatting does not
  round pipeline values.

### Verification status for this polish

The previously observed MATLAB startup failure is documented above. Per the
instruction to stop repeated startup attempts, MATLAB was not restarted for this
UI-only revision. Consequently, Stage 13 tests, the 117-test regression, Code
Analyzer, timer integration, and desktop visual QA remain unverified for these
latest edits. The 27 Stage 13 test methods and 90 prior tests were not modified.
The existing Windows CMD commands above provide independent verification once
MATLAB starts successfully. `git diff --check` and protected-artifact hashes are
checked separately for this revision; no model, reference data, threshold, CAN
protocol, or test files were changed.

## NOCOMMA cleanup follow-up

The independently reported five NOCOMMA findings in
`src/dashboard/attachStage13Monitoring.m` were addressed by expanding compact
conditional and exception statements to multiline MATLAB syntax. The full file
was inspected for other compact conditional/exception statements, which were
expanded as well. The separate Reset and State rows, automatic mode
synchronization, graph labels, three-decimal graph display, and `%.17g` input
precision path remain intact. No controller, ML model, CAN protocol, or test
file was modified.

The requested Code Analyzer check could not run because MATLAB exited during
startup, before executing project code, with:

```text
Fatal Startup Error:
Dynamic exception type: class std::runtime_error
std::exception::what: System Error: File system inconsistency
ERROR: MATLAB error Exit Status: 0x00000001
```

Protected artifact hashes were rechecked and match the authoritative values
above. `git diff --check` completed without diff errors; Git emitted only the
existing LF/CRLF working-copy warnings.

## Final Stage 13 acceptance status

The user confirmed the following acceptance results for Stage 13, including
completion of the remaining desktop lifecycle checks:

- Targeted Stage 13 tests: **27/27 passed**.
- Full regression: **117/117 passed**.
- Code Analyzer: **zero issues**.
- Automatic CAN integration: **60 generated and reconstructed samples** and
  **420 transmitted and received frames**.
- Statistical sensor analysis: **32 anomalous samples** and **28
  within-reference samples**.
- Transport and inference counters: **zero** transport errors, unexpected
  duplicates, incomplete samples, and ML inference errors.
- The corrected dashboard layout was visually verified, all six live graphs
  operated, automatic mode synchronization worked, and audible voice alerts
  were confirmed.
- Pause stopped sample generation, Resume continued monitoring, Stop halted
  monitoring, and Reset cleared graphs and counters.
- A fresh 60-second desktop simulation completed successfully with final TX and
  RX counters both at **420**.

These are user-confirmed acceptance results. Statistical sensor anomalies are
reference-range findings and remain distinct from the ML classifier's class
prediction; neither is a confirmed physical diagnosis. The project communicates
through genuine MATLAB Virtual 1 software CAN channels and requires no physical
CAN hardware.

All requested automated acceptance results and desktop checks are confirmed.
Stage 13 is **complete and accepted**. The desktop simulation result records the
confirmed duration and final frame counters; the 60-sample and anomaly counts
listed above remain the accepted automatic integration results.

The earlier startup limitation in this report documents the Codex MATLAB
environment attempt. It does not override the user-confirmed Stage 13 acceptance
results above, which reflect the independent verification results reviewed for
acceptance. Protected model and reference artifact hashes remain unchanged; no
production code, tests, model, thresholds, or CAN protocol were changed as part
of this documentation update.
