# Stage 14 verification report

## Status

Implementation files and documentation are present, but Stage 14 acceptance verification is **not complete**. MATLAB R2025b failed before executing project code in this environment with:

```text
Fatal Startup Error:
Dynamic exception type: class std::runtime_error
std::exception::what: System Error: File system inconsistency
```

Independent Windows MATLAB verification of the 21-test suite reported **20 passed, 1 failed, 0 incomplete** in **56.1795 seconds** (95.24%). The only failure was `testSessionCSVSchemaAndExactRows`, where imported readings differed from reconstructed doubles by up to approximately `1.28e-15` relative error. The earlier controller/configuration, test-path, and helper-name failures had been resolved in that run.

The precision correction keeps the suite at **21 test methods** and expands existing assertions. This Codex run attempted the focused suite, but MATLAB exited before discovery with `System Error: File system inconsistency`. No post-correction test execution time, independent mixed-scenario rerun, or Code Analyzer result is available here. The previously confirmed mixed-scenario totals were 60 generated/reconstructed/logged samples, 420 TX/RX frames, 32 anomalous and 28 within-reference samples, and zero transport, duplicate, incomplete, or ML inference errors; these are user-provided pre-precision-correction results, not a new run by this agent.

## Independent Code Analyzer findings and corrections

Independent Windows MATLAB analysis reported eight issues: one `ISCL` issue in `run_stage1.m`, one `NASGU` in `run_stage14_demo.m`, and six in `attachStage13Monitoring.m` (`SETNU`, four `NOCOMMA`, and one `ALIGN`). The four compact conditional/exception statements reported in the dashboard were expanded to multiline MATLAB syntax and indentation was aligned. The unused `loggedAlerts` and demo `reference` assignments were removed without removing their initialization or cleanup side effects.

The Stage 1 warning existed in the accepted baseline: `git show HEAD:run_stage1.m` contains `numel(unique(observed)) == 1` at the corresponding constant-column check, and `run_stage1.m` was not otherwise modified before this correction. The check is guarded by `~isempty(observed)`. For a nonempty array, `numel(unique(observed)) == 1` is equivalent to `isscalar(unique(observed))`; the latter now expresses the intended single-unique-value condition directly.

The additional new and modified Stage 14 MATLAB files were inspected for compact conditional and exception statements, and those statements were expanded. A post-correction MATLAB Code Analyzer run could not be completed in this environment because MATLAB startup still fails with the filesystem inconsistency above. The independent report establishes the pre-correction findings only; it does not establish post-correction zero issues.

## MATLAB test discovery correction

Independent Windows MATLAB execution failed during `functiontests(localfunctions)` discovery because the helper `injectForTest` ended with the reserved test-discovery suffix `Test` but accepted four ordinary helper inputs instead of one test-case input. Renamed it to `applyScenarioInjection`, updated every call site, and corrected the function boundary so `applyScenarioInjection` and `makeCan` are separate local helpers. The original suite had 12 test methods at that correction; subsequent regression additions bring the revised expected count to **21**. Each actual `test...` method accepts `tc`; helpers are named `setupOnce`, `applyScenarioInjection`, and `makeCan`, with no test discovery prefix or suffix. The revised suite has not been rerun, so successful discovery and test results are not claimed.

## Targeted Windows test failures and corrections

The independent Windows run took 7.7531 seconds. Its three failures were `testSessionCSVSchemaAndExactRows`, `testDefaultMixedScenarioRegression`, and `testEveryScenarioAndSeverityOverGenuineCAN`; the three incomplete entries referred to those same failures.

1. **Logger contract:** the controller exposed `Configuration=simulator.configuration`, which has no `sampleCount`, while `closeLogger` read `configuration.sampleCount`. The controller now exposes `Configuration.plannedSampleCount`; its live counters distinguish `generatedSamples`, `reconstructedSamples`, and `successfullyInferredSamples`. The logger validates required fields instead of defaulting missing fields, and reports planned, generated, reconstructed, successfully inferred, and logged totals separately. Generated totals are actual rows reached by the running controller, not the plan. Summary input validation occurs after CSV export, so a summary-contract failure preserves recorded CSV data. Event merging is idempotent across retry, and the summary file uses `onCleanup` for handle closure. All `logger.Close` call sites were reviewed.
2. **Test path setup:** `setupOnce` added only `src`, leaving root entry points such as `run_stage13_demo` unresolved when the test file was run alone. It now derives the repository root from the test file, adds root and source paths, and restores the original MATLAB path with test teardown. Stage 14 entry points add their own root and source paths.
3. **Stale helper call:** one call still used `injectForTest` after the helper definition and other calls had been renamed. Search found and corrected that final call to `applyScenarioInjection`. Expected sensor values remain independently calculated in the test helper; they are not obtained from the production injection implementation.

The suite now has **21 expected test methods**. With the preserved 117-test pre-Stage-14 regression set, the combined discovery expectation is **138**. Additional coverage verifies interrupted/completed/empty/stopped/failed/reset summaries, required-field failure and retry without losing CSV rows, summary-file write failure and retry, explicit failure for an unusable output root, all six sensor-value round trips, complete column names, duplicate sequence rejection, repeated recorded sessions, and alert/event exports. These additions have not yet been executed.

## CSV numerical precision failure and correction

The precision failure came from exporting numeric table variables with bare `writetable` calls and relying on MATLAB's default numeric text formatting. The logger did not specify a round-trip-safe format. No generated `sensor_data.csv` from the failed independent run is present in this checkout, so the exact pre-correction numeric token is unavailable; the available evidence cannot conclusively distinguish writer rounding from reader conversion for that old file. The observed difference is consistent with insufficient decimal digits somewhere in that default write/read path.

All four logger CSV exports now pass through `writeRoundTripCSV`. It converts floating-point table variables to decimal strings using `compose('%.17g',value)` before calling `writetable`; integer-typed variables use exact integer-to-string conversion. Thus datetimes, text, column ordering, and CSV string escaping remain handled by the existing table writer, while sensor readings, prediction scores, simulation elapsed values, and floating-point counters receive a round-trip-safe decimal representation. Numeric strings remain ordinary numeric CSV fields for `readtable` and other CSV consumers to infer.

`testSessionCSVSchemaAndExactRows` now checks exact `readtable` equality for all six sensors, both prediction scores, and representative small/large finite values. It also checks the raw CSV text contains the corresponding `%.17g` tokens. `testEveryScenarioAndSeverityOverGenuineCAN` now exports and exactly rechecks all sensor readings and prediction scores for genuine CAN samples spanning all supported injection types and Mild, Moderate, and Severe levels. These assertions are implemented but remain unexecuted in this environment. The prior Windows failure’s raw CSV text could not be inspected because that session output was not available locally; the revised tests inspect the actual exported text when run independently.

## Stage 14 requirement coverage matrix

`Automated target` identifies the regression intended to cover the requirement; it is not a post-correction pass claim. `Pending` means a separate desktop check or a wider failure injection remains needed.

| # | Requirement | Automated target or pending check |
|---:|---|---|
| 1 | Stage 14 initialization | `testStage14Initialization` |
| 2 | Manual mode compatibility | Stage 13 `testManualModeRegression`; desktop manual workflow pending |
| 3 | Automatic CAN compatibility | Stage 13 `testAutomaticModeInitialization`; `testDefaultMixedScenarioRegression` |
| 4 | Each injection scenario | `testEveryScenarioAndSeverityOverGenuineCAN` |
| 5 | All three severity levels | `testEveryScenarioAndSeverityOverGenuineCAN`; `testSeverityNumericalDefinitions` |
| 6 | Injection duration | `testInjectionDurationRecoveryAndEvents` |
| 7 | Automatic recovery | `testInjectionDurationRecoveryAndEvents` |
| 8 | Manual cancellation | `testManualInjectionCancellation`; event export in `testAlertAndScenarioEventExports` |
| 9 | Overlapping requests | `testOverlappingInjectionReplacement` |
| 10 | Pause/resume during injection | `testPauseResumeInjectionTimeline` |
| 11 | Injected readings use genuine Virtual 1 CAN | `testEveryScenarioAndSeverityOverGenuineCAN`; `testGenuineVirtualCANInjectionRoundTrip` |
| 12 | Exact CAN reconstruction | `testSessionCSVSchemaAndExactRows`; genuine CAN round-trip tests |
| 13 | ML prediction parity | `testEveryScenarioAndSeverityOverGenuineCAN`; `testGenuineVirtualCANInjectionRoundTrip` |
| 14 | Statistical anomaly parity | Same genuine CAN parity tests |
| 15 | CSV file creation | `testSessionCSVSchemaAndExactRows`; `testAlertAndScenarioEventExports` |
| 16 | CSV column schema | `testSessionCSVSchemaAndExactRows` checks the full ordered schema |
| 17 | Exact row counts | `testSessionCSVSchemaAndExactRows`; completed and interrupted summary tests |
| 18 | CSV numerical precision round trip | `testSessionCSVSchemaAndExactRows` compares all six readings exactly |
| 19 | Unique session directories | `testCSVPrecisionAndUniqueSessions` |
| 20 | Duplicate-row prevention | `testSessionCSVSchemaAndExactRows` expects a duplicate sequence rejection |
| 21 | Alert history export | `testAlertAndScenarioEventExports` |
| 22 | Scenario event export | `testAlertAndScenarioEventExports` |
| 23 | Session summary correctness | Interrupted, completed, empty, reset, and failed-summary/retry tests |
| 24 | Invalid CAN transaction handling | Stage 12 `testRejectMalformedTransactions`; Stage 13 `testInvalidTransactionDoesNotInfer` |
| 25 | Logging failure handling | `testUnwritableSessionRootFailsExplicitly`; `testFailedSummaryPreservesCSVAndCanRetry`; `testSummaryWriteFailurePreservesRecords`; failure during an individual CSV write remains pending |
| 26 | Stop and Reset behavior | Stage 13 `testStartStopBehavior` and `testResetBehavior`; Stage 14 interrupted/reset summary tests |
| 27 | Dashboard closure and resource cleanup | Stage 13 `testDashboardCloseDuringActiveMonitoring` and `testCANResourceCleanup`; visible desktop check pending |
| 28 | Repeated sessions | `testRepeatedRecordedSessionsUseUniqueDirectories`; Stage 13 `testRepeatedDashboardInitializationAndShutdown` |
| 29 | Protected artifact integrity | Stage 13 `testProtectedArtifactIntegrity`; Stage 12 `testProtectedArtifacts`; hashes rechecked for this correction |
| 30 | Default mixed-scenario regression | `testDefaultMixedScenarioRegression` |

Dashboard appearance, button interaction, six graph presentation, audible playback, and visible close behavior require the manual desktop checklist below. A deterministic filesystem failure during CSV or summary writing (after session creation) is not covered by the current automated suite.

## Baseline and protected files

- Working tree was clean before implementation.
- HEAD and `origin/main`: `59753521e636b57db811d94b04deb14ff91e15fd`.
- Live `origin` lookup failed because GitHub could not be reached; the remote branch head could not be independently checked.
- `final_engine_model.mat` SHA-256: `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA` (matches).
- `sensor_reference_ranges.mat` SHA-256: `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB` (matches).
- No model, dataset, preprocessing statistics, reference ranges, CAN protocol, or tracked verification report was modified.

## Implemented behavior

Runtime injection is applied to the generated row before Stage 12 encoding and remains on the existing seven-frame Virtual 1 path. Mild, Moderate, Severe use 0.25, 0.50, and 1.00 times the saved full reference interval width. A new injection replaces the active request; clear and expiry produce separate events. Session logging is opt-in and uses a timestamp/UUID directory under `results/sessions/`.

## Verification still required

The independent Windows run supplied for this correction exercised the pre-correction 21-test suite and confirmed the mixed-scenario totals listed above. The precision-corrected 21-test suite and Code Analyzer still require a fresh Windows MATLAB run. No desktop visual or audible playback check was performed.

## Independent Windows CMD commands

From a fresh Windows CMD after MATLAB startup is operational:

```cmd
cd /d "C:\Machine Learning-Based Engine Health Monitoring"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "results=runtests('tests'); disp(results); assertSuccess(results); assert(numel(results)==138);"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "results=runtests('tests/testStage14ScenarioLogging.m'); disp(results); assertSuccess(results); assert(numel(results)==21);"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "summary=run_stage13_demo; assert(summary.generatedSamples==60 && summary.reconstructedSamples==60 && summary.transmittedFrames==420 && summary.receivedFrames==420 && summary.anomalousSamples==32 && summary.withinReferenceSamples==28 && summary.unexpectedDuplicates==0 && summary.incompleteSamples==0 && summary.transportErrors==0 && summary.mlInferenceErrors==0);"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "summary=run_stage14_demo; assert(summary.generatedSamples==10 && summary.reconstructedSamples==10 && summary.transmittedFrames==70 && summary.receivedFrames==70);"
"C:\Program Files\MATLAB\R2025b\bin\matlab.exe" -wait -batch "files={'run_stage1.m','run_stage14.m','run_stage14_demo.m','src/logging/createStage14SessionLogger.m','src/simulation/createStage13AutomaticController.m','src/dashboard/attachStage13Monitoring.m','src/alerts/createVoiceAlertManager.m','tests/testStage14ScenarioLogging.m'}; for k=1:numel(files), issues=checkcode(files{k},'-id'); disp(issues); assert(isempty(issues),['Code Analyzer issues in ' files{k}]); end"
certutil -hashfile data\processed\final_engine_model.mat SHA256
certutil -hashfile data\processed\sensor_reference_ranges.mat SHA256
git diff --check
```

The Code Analyzer command asserts zero issues for every new or modified MATLAB file. Capture per-suite elapsed times from MATLAB's test results for the final acceptance record.

For this correction, both protected hashes were rechecked and matched the values above. `git diff --check` completed without whitespace errors; Git emitted only its LF-to-CRLF working-copy notices. Trailing whitespace and trailing blank lines were inspected in the modified and untracked MATLAB files and found none. These static checks do not replace the pending MATLAB test and analyzer runs.

## Desktop checklist

Launch from MATLAB Desktop with the project as Current Folder using `app = run_stage14;`. Verify Manual mode, then Automatic CAN Start/Pause/Resume/Stop/Reset; six graphs, reference bounds, three-decimal display and unchanged precision in exported values; injection types and severities, duration, replacement, cancellation, pause/resume, and recovery; opt-in logger directory browse, session ID/count, export, and folder open; alert history and speech request status; dashboard closure and Virtual 1 resource release. Desktop checks remain pending.

### Final Code Analyzer correction

Independent Windows MATLAB Code Analyzer reported one remaining `NASGU` issue at `createStage14SessionLogger.m:151`. The assignment constructed a local `counts` vector in `validateSummaryInputs`, but no later statement read that vector. Each required counter is already iterated and validated individually immediately above, and the consistency checks below read the counter fields directly. The unused vector assignment was removed; validation behavior is unchanged. The nearby `guard=onCleanup(@()fclose(f))` assignment in summary writing remains necessary to keep the cleanup object alive through file writes and is preserved. Independent post-correction Code Analyzer has not been run, so zero warnings are not claimed.

## Final dashboard UI polish

Independent Windows verification before this UI-only change reported Stage 14 tests **21/21**, full regression **138/138**, Code Analyzer **0 issues**, and desktop automatic monitoring **60/60 samples**, with **420 TX frames**, **420 RX frames**, **60 reconstructed samples**, and CAN disconnecting after completion. The same desktop inspection found that the Automatic CAN control panel was not vertically scrollable, lower logging controls could be clipped, injection controls lacked explicit severity and duration labels, and long output paths/status text risked overflowing the narrow panel.

The control grid is now scrollable and remains in the left column; all six axes remain in the separate right-hand grid. Injection scenario, severity, and duration labels occupy their own full-width rows. Data logging has an explicit output-directory label, wrapped logging/status text, a path tooltip, and browse/export/open actions retained in the scrollable region. Injection is enabled only while the controller is running or paused; Clear Injection is enabled only when an injection is active. These are layout and UI enable-state updates; simulation, CAN, inference, and logger behavior were not changed.

The supplied test, Code Analyzer, and desktop monitoring results are independent pre-polish results. A post-polish launch attempt in this environment failed before MATLAB executed project code with `System Error: File system inconsistency`; MATLAB Desktop could not be opened. The corrected appearance at 1366×768 and 1920×1080 remains pending visual verification. No post-polish test or Code Analyzer result is claimed.

## Final desktop consistency correction

Independent verification after the UI polish reported 21/21 Stage 14 tests and 138/138 total tests passed, zero failed/incomplete, plus 60/60 dashboard samples and 420/420 TX/RX frames. The desktop review then found three post-session inconsistencies.

1. **Fuel graph history:** the six graph handles and `q` indexing were aligned in the callback, and each line received matching history XData/YData. The display relied on implicit X-axis autoscaling after updates. A narrow 0–1 second axis is the initial empty-axis range. The callback now sets each graph's X limits directly from its own retained history, keeps Y limits automatic, and restores the initial X range when Reset clears history. The change applies to all six graphs and does not depend on the scrollable controls or resizing. A focused test checks each line's X/Y history and limits, including nonconstant fuel pressure.
2. **Recorded sample count:** `logger.Append` and `logger.AddAlert` were inside one `try`, and the count was updated only after both returned. If alert export failed after a sensor row had been appended, the UI count could remain stale. The catch showed a logging error, but completion could overwrite it with an exported-session message. The UI now updates from `logger.Count()` immediately after append, synchronizes once more before close, preserves logging errors through completion, and leaves disabled sessions at zero. Export after completion retains the recorded count and reports the existing session rather than suggesting export is pending. A focused genuine-CAN dashboard test checks counter, CSV row count, summary count, and post-export count.
3. **Injection enabled state:** on natural completion, `onSample` runs before the controller timer marks its state `stopped`. Calling the idle UI updater inside that callback therefore still saw `running` and could enable Inject Scenario. Completion now explicitly disables both injection buttons, and both action callbacks independently guard on controller state; Clear Injection additionally requires an active injection. A focused dashboard regression checks running, paused, clear, stopped, and reset states.

Three focused dashboard tests were added, making the expected Stage 14 suite **24 tests** and expected combined regression **141 tests** (the 117 baseline tests remain unchanged). The supplied 21/21 and 138/138 results predate these three additions and the consistency corrections. MATLAB startup in this environment again fails with `System Error: File system inconsistency`, so the 24/141 suites and post-correction Code Analyzer were not run here. The new dashboard tests require desktop support and genuine MATLAB Virtual 1 CAN; they do not use CAN mocks.

For this correction, the model and reference-range hashes were rechecked and match the protected values listed above. `git diff --check` passed, and the modified MATLAB and report files have no trailing whitespace or final blank line. These static checks do not replace the pending Windows MATLAB test, analyzer, and desktop verification.

## Dashboard regression test correction

Independent Windows MATLAB execution of the then-current 24-test Stage 14 suite reported **21 passed, 3 failed, 3 incomplete** in **74.5677 seconds**. All 21 previously accepted tests passed. The three failures were the two timer-driven dashboard tests timing out and a chained accessor assertion failing with `MATLAB:structRefFromNonStruct`.

The dashboard tests assigned duration and interval directly to the UI fields, and `startSession` reads those values directly when constructing the controller configuration; no ValueChanged callback is required. The configurations were valid. The timeout helper previously reported only a generic timeout, so the independent result did not establish whether the controller was still running, had stopped after a callback error, or whether MATLAB batch event processing delayed the timer. The verified test-design defect was relying on asynchronous timer progress for graph, logging, and lifecycle assertions even though the controller provides deterministic manual stepping. Those assertions now use the supported manual `Step` API, still transmitting and reconstructing each sample through genuine Virtual 1 CAN. A separate real-timer dashboard test covers natural timer completion. The controller now exposes its actual timer running status and last caught callback error for that diagnostic; timeout output also includes controller/displayed states, generated/reconstructed/planned counts, transport and inference errors, CAN state, and current counters. UI field values are asserted against the resulting planned sample count. No underlying production timer failure is claimed based on the prior generic timeout alone.

The chained expression `app.AutomaticController().InjectionStatus().active` combined a function-handle accessor, returned controller struct, returned method handle, and returned status struct in one expression. MATLAB failed while resolving that chain. The test now stores and type-checks the controller struct and injection status struct in intermediate variables before asserting that injection becomes active and is cleared. It also checks invalid scenario rejection and injection-button state through pause, resume, stop, and reset.

The original 24 test methods are retained; one additional real-timer completion test was added. The expected Stage 14 count is now **25**, and the expected combined count is **142** (117 baseline plus 25 Stage 14). The supplied 21/24 result predates these corrections. MATLAB in this environment again failed at startup with `System Error: File system inconsistency`, before the revised tests could be discovered or run. Runtime status, the new timer diagnostics, and the corrected test suite remain pending independent Windows MATLAB verification.

## Stage 14 sequential Virtual 1 isolation: final verification

The two-test reproducer is `testEveryScenarioAndSeverityOverGenuineCAN` followed by `testDashboardGraphHistoryAndLoggedCountAfterCompletion`. Each test passed independently. Before correction, that order failed in the dashboard's first manual step with `Stage12:ReceiveTimeout`; diagnostics showed `generated=1`, `reconstructed=0`, `TX=7`, `RX=0`, and one transport error. The preceding CAN test had completed and accounted for all 147 transmitted and received frames, with no incomplete samples, duplicate frames, unexpected frames, or transport errors.

The failure was in the test's synchronous UI setup. It created a hidden dashboard with `run_stage13('off')` and immediately invoked the programmatic Start callback without returning to MATLAB's graphics event loop. In a reproducing MATLAB process, constructing the dashboard before a fresh manual controller also produced the zero-RX timeout; processing pending graphics events with `drawnow` before opening the controller allowed the same genuine Virtual 1 transaction to complete. This identifies the cause as unprocessed graphics events in the direct-call test path, rather than a stale CAN frame or a channel that could not be reopened. The test setup now calls `drawnow` immediately after constructing each hidden Stage 14 dashboard. No transport timeout or CAN protocol behavior was changed.

The high-volume predecessor explicitly calls `c.Cleanup()` after stopping and closing its logger. The graph test explicitly stops and cleans up its controller and closes the dashboard; registered MATLAB test teardowns remain as failure-path cleanup. The other dashboard tests close their app/controller through registered teardown. The real-timer natural-completion test verifies the timer status is `off`. After the predecessor test, `timerfindall` was empty and the CAN diagnostic inventory showed the two expected MathWorks Virtual 1 channel descriptors. Exact TX/RX frame accounting on the predecessor and repeated successful follow-up transactions showed no stale or duplicate frames. The transport implementation and seven-frame protocol were left unchanged.

### Runtime results

- Graph-history test alone: **1 passed, 0 failed, 0 incomplete**.
- Predecessor CAN test alone: **1 passed, 0 failed, 0 incomplete**.
- Original order after correction: **5 of 5 repetitions passed** in one MATLAB process.
- Reverse order after correction: both tests passed.
- Stage 14 suite, first run: **25 passed, 0 failed, 0 incomplete**, 80.3864 seconds test time (82.176 seconds elapsed).
- Stage 14 suite, second run in that same MATLAB process: **25 passed, 0 failed, 0 incomplete**, 57.0493 seconds test time (57.770 seconds elapsed).
- Full project regression: **142 passed, 0 failed, 0 incomplete**, 207.8137 seconds test time (212.063 seconds elapsed).
- Deterministic CAN regression in both Stage 14 runs and full regression: generated 60, reconstructed 60, TX 420, RX 420, anomalous 32, within-reference 28, unexpected duplicates 0, incomplete samples 0, transport errors 0, and ML inference errors 0.
- Full-project Code Analyzer: **81 MATLAB files scanned, 0 issues**.
- Protected SHA-256 values: `final_engine_model.mat` = `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA`; `sensor_reference_ranges.mat` = `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB`.
- `git diff --check`: passed; Git emitted only its existing LF-to-CRLF working-copy notices.

The event-queue flush is the only behavioral change for this isolation correction and is confined to Stage 14 test setup. Existing graph history, exact CSV precision, natural timer completion, injection lifecycle, voice alert, automatic logging, protected-artifact, and seven-frame protocol assertions all passed. A visible desktop appearance and audible speech playback review was not part of this batch runtime verification; there are no remaining automated test, analyzer, hash, or whitespace failures.

## Final acceptance — Stage 14 complete

This final acceptance record supersedes earlier pending-verification statements in this historical report. Stage 14 is **complete and accepted**. Automated results and desktop observations below are kept distinct.

### Automated verification

- Stage 14 suite: **25/25 passed**, twice in the same MATLAB process; 0 failed and 0 incomplete in either run.
- Full regression: **142/142 passed**; 0 failed and 0 incomplete.
- Sequential CAN isolation reproducer: original failing order passed **5/5** repetitions; reversed order passed.
- Full-project Code Analyzer: 81 MATLAB files scanned, **0 issues**.
- Both protected artifact SHA-256 hashes matched: model `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA`; reference ranges `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB`.
- `git diff --check` passed.
- Deterministic Virtual 1 regression: 60 generated and reconstructed samples, 420 transmitted and 420 received frames, 32 anomalous and 28 within-reference samples, 0 unexpected duplicates, 0 incomplete samples, 0 transport errors, and 0 ML inference errors.

### User-confirmed desktop verification

The user confirmed a 60-second automatic mixed-scenario session with 60 generated and reconstructed samples, 420 transmitted and 420 received frames, complete history on all six graphs, correct fuel-pressure variation, a recorded-sample count of 60, and a CSV containing all 60 sensor samples. The user also confirmed that live injection, automatic expiry and recovery, Clear Injection, audible voice alerts, Pause, Resume, Stop, Reset, and the scrollable control panel worked. Injection buttons were disabled after completion.

### Scope and limits

Stage 14 remains a software-only simulation using MathWorks Virtual 1 CAN. These results do not validate physical CAN hardware, a Simulink implementation, physical engine fault diagnosis, or real-world safety thresholds. Runtime session CSVs under `results/sessions/` are excluded by `.gitignore`.
