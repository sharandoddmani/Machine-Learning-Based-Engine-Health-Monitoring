# Stage 9: Decision Tree explainability

## Architecture

Stage 9 connects the validated Stage 5 inference functions to the Stage 8
statistical anomaly functions. `explainEnginePrediction` loads the existing
model bundle and reference artifact, then returns three separate parts:

- `prediction`: the Stage 5 class, scores, class order, and standardized input.
- `explainability`: a verified tree route and a deterministic text explanation.
- `anomalyAnalysis`: per-sensor Stage 8 statuses, percentile boundaries,
  explanations, and suggested inspection areas.

An overlap between anomalous features and features tested on the model path is
reported separately. That overlap is descriptive only. Neither output changes
the other.

## Tree traversal and preprocessing

`extractDecisionTreePath` starts at node 1 and reads `Children`,
`IsBranchNode`, `CutPredictor`, `CutPoint`, `CutType`, and `NodeClass` from the
loaded compact classification tree. It follows the saved child indices until a
leaf is reached. Repeated tests of a feature remain in `decisionSteps`; the
unique feature list preserves first-appearance order.

The raw reading is transformed through `predictEngineCondition`, which calls
the existing `applyEnginePreprocessing` with the saved
`bundle.preprocessing.mean` and effective `bundle.preprocessing.scale`.
Preprocessing statistics are not refit. For every visited branch, a separate
raw equivalent is computed as:

```text
rawThreshold = standardizedThreshold * effectiveScale(feature) + trainingMean(feature)
```

The standardized comparison controls the branch. For supported continuous
splits, values strictly less than the learned cut follow child 1; equal or
greater values follow child 2. The extractor requests MATLAB `predict`'s selected-node
output and verifies that the manually reached leaf, predicted label, and score
row match it. Unsupported split types, inconsistent tree dimensions, invalid
children, or a mismatch raise specific errors.

The raw value is a full precision equivalent for display. Floating-point
rounding can make it look equal to an input even when the standardized
comparison selected the other side. The saved standardized value and branch
decision remain authoritative. Tree split thresholds are model boundaries,
not Stage 8 percentile ranges, physical fault thresholds, or manufacturer
safety limits.

## Explanation and combined interface

`generateDecisionExplanation` includes the predicted class, uncalibrated
scores in the model's verified class order, visited comparisons, raw equivalent
thresholds, selected child directions, terminal leaf, and features evaluated
or not evaluated on this reading. It separately lists features used elsewhere
in the complete tree and features absent from all learned splits.

Features tested along one route are not proven causes or quantified
contributions. Features not tested on one route, or unused by the full tree,
are not thereby mechanically irrelevant. Class 0 and Class 1 are kept as
numeric labels because their physical meanings remain unverified.

The combined API can be used without CSV files:

```matlab
result = explainEnginePrediction([800,3.3,6.6,2.3,77.6,78.4]);
result.prediction.predictedClass
result.explainability.path.decisionSteps
result.explainability.humanReadableExplanation.text
result.anomalyAnalysis.parameters
```

Missing or invalid MAT artifacts produce loader errors; the interface does not
rebuild artifacts or train a model. `run_stage9` prints one result and returns
the same structure. `run_stage9_demo` runs the two example readings and
software-only edge demonstrations.

## Limitations and future dashboard use

Scores are uncalibrated outputs. The data publisher does not establish the
physical meaning of the class labels; sensor units and operating context are
also unverified. Statistical outliers and tree splits do not confirm damage.
This project has no live sensor feed or causal validation.

A future dashboard can consume the structured result without coupling its
visual components: display `prediction`, render `decisionSteps`, and show
`anomalyAnalysis.parameters` with their lower and upper statistical boundaries.
Stage 9 does not implement that dashboard integration.

## Verification status

Final independent Windows MATLAB verification passed after Code Analyzer
cleanup. The Stage 9 suite passed 13 tests in 14.5978 seconds; the full suite
passed 48 tests in 50.2542 seconds, including all 35 previous-stage tests. The
default run and demonstration passed. Code Analyzer reported zero warnings
across all seven Stage 9 MATLAB files, resolving all five previously reported
warnings. Stage 9 independent technical verification: **PASS**. Verified case
paths and outputs are recorded in `results/reports/stage9_explainability_report.txt`.
The model SHA-256 matched `03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA`; the Stage 8 reference artifact SHA-256 matched `2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB`. `git diff --check` reported no whitespace errors.
