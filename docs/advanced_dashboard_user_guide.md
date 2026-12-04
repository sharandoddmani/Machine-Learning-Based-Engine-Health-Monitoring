# Stage 10 Advanced Dashboard User Guide

## Launch and close

Use MATLAB R2025b on Windows with Statistics and Machine Learning Toolbox and
the local saved model and Stage 8 reference MAT files. From normal Windows CMD:

```cmd
cd /d "C:\Machine Learning-Based Engine Health Monitoring"
matlab -r "run_stage10"
```

From MATLAB Command Window, with the project as Current Folder:

```matlab
app = run_stage10;
```

MATLAB desktop launch is an available method: open the project folder as the
Current Folder and run `app = run_stage10;` in the Command Window. Independent
Windows verification confirmed that dashboard construction succeeds. The
batch-mode launch/construction command returned exit status `0x00000001` during
shutdown even though construction succeeded; batch shutdown behavior remains
unresolved.

Close safely with `app.Close()` from MATLAB or the dashboard window close
button. Both cancel active speech, release the SAPI COM object when owned, and
close the figure. `app = run_stage10("off")` creates a hidden figure for
automation; a test backend can be injected as the second argument.

## Use the dashboard

Enter one finite real value in canonical order: engine speed
(`engine_rpm`), lubricating oil pressure (`lub_oil_pressure`), fuel pressure
(`fuel_pressure`), coolant pressure (`coolant_pressure`), lubricating oil
temperature (`lub_oil_temp`), and coolant temperature (`coolant_temp`). The
dashboard does not assign physical units to unverified data attributes and
does not apply presumed mechanical safety limits.

Select **Analyze Engine** to run saved Stage 5 inference, Stage 8 anomaly
analysis, and Stage 9 decision-path explanation. Editing a committed field
clears the prior result. Invalid inputs also clear results and show a field
specific message. **Load Case A** and **Load Case B** populate the inputs and
immediately analyze them. **Reset** clears readings and results and cancels
speech.

Case A is `[800,3.3,6.6,2.3,77.6,78.4]`: expected Class 1, scores
0.3990863787375495 and 0.6009136212624505, path `1 â†’ 3 â†’ 7 â†’ 12`, and no
statistical anomalies. No automatic abnormal-sensor announcement is made.

Case B is `[1000,6.6,12,5,90,100]`: expected Class 0, scores
0.5749405233941324 and 0.4250594766058677, path `1 â†’ 3 â†’ 7 â†’ 13 â†’ 19`, and
four HIGH statistical readings (lubricating oil pressure, coolant pressure,
lubricating oil temperature, and coolant temperature). The dashboard suggests
lubrication and cooling system inspection. These example readings are software
demonstrations, not validated physical engine conditions.

The Monitoring tab shows raw readings, inclusive Stage 8 reference bounds,
status, and inspection mapping. The Decision path tab displays the selected
path and standardized comparisons; standardized comparisons govern traversal,
while raw thresholds are equivalents for display. It distinguishes features
not evaluated on this path from features unused in the whole tree. Anomaly and
visited-feature overlap is not causal evidence. Class labels retain numeric
names, and scores are uncalibrated model outputs.

## Voice alerts

Automatic voice alerts are enabled by default only when Windows SAPI is
available. Opening the dashboard does not speak. Analyzed anomalous results
generate speech independently of predicted class. Zero anomalies do not
generate an abnormal-reading announcement. The checkbox disables automatic
speech and cancels current playback. Re-enabling preserves duplicate
suppression state; the same unchanged anomaly signature is not spoken again,
while a changed signature will be announced on the next successful analysis.
Use **Replay current announcement** to bypass duplicate suppression and **Stop
speech** to cancel playback.

The dashboard stores up to 100 analyses in session-only history. It records
analysis time, class, anomaly count and directions, generated announcement,
and observable request outcome. â€œSpeech requestedâ€ means SAPI accepted an
asynchronous request; it does not verify that sound was audible. Started audio
is not reported because the adapter does not observe a playback-start event.

For independent audible verification, use a Windows computer with an
available SAPI voice and output device, enable voice, enter Case B, and verify
that the announcement is heard. Repeat with **Stop speech**. Do not treat
acceptance by the API as audible playback confirmation.

If voice is unavailable, the status label reports that condition and all
analysis remains available. Check that Windows speech components and an audio
output device are available, then restart MATLAB. No network, paid service,
additional toolbox, or installed package is required. Statistical anomalies
are unusual relative to training-derived ranges; they do not establish damage,
failure, cause, or safety.

## Verification state

Independent Windows MATLAB verification completed: dashboard construction
passed; the targeted Stage 10 suite had **12 passed, 0 failed, 0 incomplete**
in 29.4818 seconds; the full regression had **60 passed, 0 failed, 0
incomplete** in 64.1588 seconds; and Code Analyzer reported zero warnings
across all seven Stage 10 MATLAB files. Initial visual inspection found the
dark-mode layout, headings, reference thresholds, sensor instructions, and
voice controls readable. Windows SAPI availability displayed successfully.
Automated tests and SAPI availability do not confirm audible playback. Actual
audio and batch-mode shutdown still require manual verification.

The dashboard reports statistical anomalies relative to training-derived
reference ranges. They do not confirm physical engine damage, a fault cause,
or a safety condition. Class meanings remain unverified and scores are
uncalibrated.

The R2025b dashboard launch exposed an unsupported `FontColor` property on the sensor input `uipanel`; it was corrected to `ForegroundColor`, preserving the title contrast and dark panel. The subsequent smoke attempt exited before startup code with “System Error: File system inconsistency”. The Stage 10 targeted MATLAB tests and Code Analyzer remain pending independent verification:
MATLAB exited before running startup code with â€œSystem Error: File system
inconsistency.â€ Do not treat those checks or audible speech as verified. The
expected Stage 9 baseline at commit `fabe24c28c37c30228b03902555e37b0524a8d33`
was 48 passed, 0 failed, 0 incomplete with zero analyzer warnings. The Stage
10 source changes must be independently verified using the commands in the
Stage 10 report.

The final model and reference artifact hashes were verified before
implementation as `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA`
and `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB`,
respectively. Stage 10 does not implement CAN communication or Simulink.
