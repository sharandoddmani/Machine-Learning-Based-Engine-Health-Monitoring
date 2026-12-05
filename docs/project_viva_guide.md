# Project viva guide

## Project introduction

This fifth-semester ECE project demonstrates machine-learning-based engine
sensor monitoring in MATLAB. It uses six numeric engine sensor features, a
saved Decision Tree classifier, independent statistical reference checks, a
dashboard, scenario simulation, and genuine MATLAB Virtual 1 CAN software
channels. It is an academic software simulation; it does not diagnose a real
engine or validate physical CAN hardware.

## Problem statement

Engine condition monitoring involves several sensors whose readings must be
considered together. This project studies whether a supervised classifier can
assign the dataset's numeric engine-condition labels from six sensor values,
and demonstrates how readings can be monitored and transported through a
CAN-like software workflow.

## Objectives and motivation

- Verify and preprocess the publisher-provided train and test data.
- Compare supervised candidate models and evaluate the selected model on the
  supplied held-out test split.
- Reuse saved model parameters for manual and automatic monitoring.
- Detect individual measurements outside training-derived percentile ranges.
- Explain Decision Tree predictions and show inspection suggestions.
- Demonstrate a custom sensor protocol over Virtual 1 CAN with runtime
  scenario injection and reproducible CSV session records.

The motivation is to connect a basic ML workflow with embedded-systems ideas:
sensor inputs, message encoding, receiver validation, monitoring, and data
logging. This integration is illustrative and is not a deployed ECU.

## Dataset and model

The source is the `mukherjee78` Predictive Maintenance Engine Data dataset on
Hugging Face; its dataset card lists the MIT license. The project uses the
publisher's 15,628-row training split and 3,907-row test split, each with six
features plus `engine_condition`. The publisher does not establish the
numeric class meanings, physical units for all sensors, acquisition protocol,
or how the outer split was formed. The files lack engine IDs and timestamps,
so engine-level and chronological independence cannot be checked.

The feature order is `engine_rpm`, `lub_oil_pressure`, `fuel_pressure`,
`coolant_pressure`, `lub_oil_temp`, and `coolant_temp`. Features are
standardized using training means and sample standard deviations (N−1); a
zero standard deviation uses a divisor of one. Development validation uses a
seed-42 stratified split within the publisher training set. KNN, Decision
Tree, and SVM candidates are compared with macro F1, balanced accuracy, and
accuracy in that order, with fixed candidate order for exact ties. The final
selected tree has `MaxNumSplits=30`, Gini split criterion, minimum leaf size
1, and empirical class priors. It is refit on all 15,628 training rows and
scored on the publisher's 3,907-row test set. The test set does not determine
preprocessing or model selection.

Held-out results: accuracy 0.659841, macro F1 0.596498, balanced accuracy
0.597122. In actual-row/predicted-column order [0, 1], the confusion matrix is
`[515 929; 400 2063]`. A baseline always predicting the training majority
(Class 1) has accuracy 0.630407, macro F1 0.386656, and balanced accuracy
0.500000. The model improves these benchmark metrics but still misses 929 of
1,444 actual Class 0 examples. Do not assign a physical healthy/faulty meaning
to either class.

## Why Decision Tree?

The project compared KNN, tree, and SVM using the same six features and
training-only preprocessing. Candidate ranking prioritized validation macro
F1, then balanced accuracy, then accuracy. The locked Decision Tree was the
selected candidate under that process. A tree also supports a readable path
of feature tests for each prediction. This does not make the scores calibrated
or the predictions causal explanations. The tree is modestly better than the
majority baseline on the held-out metrics, but its Class 0 recall is limited.

## CAN communication

CAN demonstrates a common embedded communication pattern in a software
environment. The MATLAB sender and receiver use Vehicle Network Toolbox
MathWorks Virtual 1 channels, with seven frames per sample: one header at
`0x100` and six sensor payload frames at `0x101`–`0x106`. The receiver checks
the transaction and reconstructs all six finite values before inference.
This is the project's custom simulated sensor-message protocol, not a
validated production automotive protocol, and no physical bus was tested.

## Classification versus anomaly detection

Classification uses all six features together and the saved supervised model
to produce Class 0 or Class 1. Statistical anomaly detection separately tests
each feature against its training-data 5th and 95th percentile boundaries.
It marks a reading LOW, WITHIN_RANGE, or HIGH. Either output may occur
independently of the other. The class is not a confirmed fault state, and an
out-of-range value is not proof of a fault. These two outputs answer different
questions and are shown separately in the application.

## Reference ranges, simulation, and automatic monitoring

For every feature, the project uses all 15,628 publisher training rows without
selecting by target class. MATLAB `prctile` computes the 5th and 95th
percentiles with its midpoint plotting-position method and linear
interpolation. Bounds are inclusive; only values strictly outside are
flagged. These empirical intervals are not engineering limits or calibrated
fault thresholds.

The automatic generator uses a fixed random seed and smooth correlated noise.
Its 60-second mixed demonstration moves through six 10-second phases:
within-reference, cooling, lubrication, fuel high, multiple, and recovery.
Runtime injection applies a selected scenario and severity for a configured
duration; it expires automatically or can be cancelled. Values are synthetic,
and a scenario's name does not guarantee a particular prediction or anomaly.

Automatic monitoring advances one sample at a time, sends its seven CAN
frames, validates and reconstructs the sample, then runs inference and
statistical checks. The dashboard shows six graphs, prediction, decision path,
anomaly information, alert history, session controls, and optional CSV output.

## Results, advantages, and applications

The final automated regression passed 142 tests with zero failures and zero
incomplete results. Code Analyzer scanned 81 MATLAB files and reported zero
issues. The deterministic 60-sample CAN regression generated and reconstructed
60 samples, delivered 420 frames in each direction, and reported 32 anomalous
and 28 within-reference samples with no duplicate, incomplete, transport, or
inference errors. Stage 14 desktop acceptance also confirmed graphs, CSV
recording, injection and recovery, lifecycle controls, and audible alerts.

The project offers a reproducible benchmark, interpretable tree paths, a
separate per-sensor statistical view, a working virtual communication path,
and a student-friendly dashboard. Similar concepts may be useful in
educational demonstrations, predictive-maintenance prototypes, and sensor
pipeline studies, but this model and these thresholds are not validated for
operational decisions.

## Limitations and future scope

The labels' physical meanings, sensor units, data provenance, and split
independence are uncertain. The data do not identify engine or time, and
Class 0 recall is only 0.356648. Synthetic signals are not physical
measurements; percentile flags are not safety thresholds. Virtual 1 does not
validate a transceiver or physical bus. The custom protocol has no
transaction-level checksum or cybersecurity protection. The system is not an
automotive intrusion detector, certified safety system, or confirmed engine
fault diagnosis tool. It has no Simulink implementation.

Future work could obtain documented multi-engine time-series data, validate
operating units and label meanings with domain experts, evaluate temporal and
engine-level generalization, calibrate models, define engineering-approved
thresholds, test bench hardware-in-the-loop CAN with appropriate safety
controls, improve security and fault handling, and build a Simulink model.

## Viva questions and concise answers

1. **What is the project about?** It demonstrates engine sensor classification
   and statistical monitoring in MATLAB, with virtual CAN transport.
2. **What problem does it address?** It explores combining six sensor values
   to predict dataset labels and monitor individual readings.
3. **Which six inputs are used?** RPM, oil pressure, fuel pressure, coolant
   pressure, oil temperature, and coolant temperature.
4. **What is the target?** The dataset column `engine_condition`, encoded as
   numeric 0 and 1; physical meanings are not verified.
5. **Where did the data come from?** The `mukherjee78` Predictive Maintenance
   Engine Data dataset on Hugging Face, whose card lists MIT licensing.
6. **How many training and test rows are used?** 15,628 training rows and
   3,907 held-out test rows.
7. **How are features preprocessed?** Standardized using training means and
   sample standard deviations; a zero scale uses one.
8. **Why scale features?** It gives features a consistent numeric scale for
   candidate training and inference while avoiding test-data leakage.
9. **Which algorithms were compared?** K-nearest neighbors, Decision Tree,
   and support vector machine candidates.
10. **Why was the Decision Tree selected?** It ranked best under the locked
    validation criteria and supports readable decision paths.
11. **What are its hyperparameters?** At most 30 splits, Gini criterion,
    minimum leaf size one, and empirical class priors.
12. **What is held-out accuracy?** 0.659841, or about 65.98 percent on this
    publisher test split.
13. **What is macro F1?** The unweighted mean of the class-wise F1 scores;
    here it is 0.596498.
14. **What does the confusion matrix show?** With rows actual and columns
    predicted in [0,1] order: `[515 929; 400 2063]`.
15. **What is the baseline?** Always predict the majority training class,
    Class 1; its test accuracy is 0.630407.
16. **Is Class 1 healthy?** The publisher does not define the code mapping, so
    the project uses only numeric class names.
17. **What is anomaly detection here?** A separate LOW/WITHIN_RANGE/HIGH check
    for each sensor against training percentiles.
18. **How are reference ranges calculated?** The 5th and 95th percentiles of
    all training rows per feature, without using class labels.
19. **Are the ranges safe operating limits?** No. They describe this dataset's
    distribution and are not engineering or safety limits.
20. **How is classification different from anomaly detection?** Classification
    predicts a joint dataset label; anomaly detection flags individual sensor
    values outside empirical ranges.
21. **Why is CAN included?** It demonstrates framing, transmission, reception,
    validation, and reconstruction in an embedded-style pipeline.
22. **What are the CAN IDs?** `0x100` is the header and `0x101`–`0x106` carry
    the six sensor values.
23. **Why seven frames per sample?** One frame carries transaction metadata;
    one frame per sensor carries six 64-bit readings.
24. **Is this a production CAN protocol?** No. It is a custom simulated
    protocol over MathWorks Virtual 1 software channels.
25. **Does it use real CAN hardware?** No physical adapter or bus validation
    was performed.
26. **What is scenario injection?** A timed change to selected synthetic
    sensor values, which can also be cancelled manually.
27. **What do severity settings mean?** Fractions of reference interval width,
    not physical damage or safe-limit severity.
28. **Why use a fixed random seed?** It makes generated scenarios repeatable.
29. **What happens before inference?** The receiver validates and reconstructs
    all six values from the full CAN transaction.
30. **What does the decision path explain?** It lists the tree's feature tests
    leading to a leaf; it does not establish causation.
31. **What does the voice alert say?** It can speak generated statistical
    anomaly messages through optional Windows SAPI.
32. **What does the CSV contain?** Reconstructed readings, predictions,
    statistical statuses, transport counts, alerts, events, and summary data.
33. **Why write floats with `%.17g`?** Seventeen significant digits allow a
    binary64 value to round-trip through decimal text.
34. **What does 142/142 tests mean?** All current automated regression tests
    passed in the verified MATLAB environment; it does not prove physical
    engine performance.
35. **What are key future improvements?** Better documented temporal data,
    physical validation, calibrated thresholds, hardware testing, security,
    and a future Simulink model.
