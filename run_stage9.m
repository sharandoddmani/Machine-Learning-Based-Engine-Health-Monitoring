function result = run_stage9(reading)
% Run a deterministic Stage 9 explainable prediction without opening graphics.
root = fileparts(mfilename('fullpath'));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src','inference'), fullfile(root,'src','preprocessing'), ...
    fullfile(root,'src','anomaly'), fullfile(root,'src','explainability'));
if nargin == 0
    reading = [800,3.3,6.6,2.3,77.6,78.4];
end
result = explainEnginePrediction(reading, ...
    fullfile(root,'data','processed','final_engine_model.mat'), ...
    fullfile(root,'data','processed','sensor_reference_ranges.mat'));
p = result.prediction;
fprintf('Stage 9 explainable engine monitoring\n');
fprintf('Raw sensor readings (canonical feature order)\n');
for k = 1:numel(p.featureNames)
    fprintf('  %-24s %.16g\n', p.featureNames{k}, p.rawReadings(k));
end
fprintf('Standardized readings\n');
for k = 1:numel(p.featureNames)
    fprintf('  %-24s %.16g\n', p.featureNames{k}, p.standardizedReadings(k));
end
fprintf('Predicted class: Class %g\n', p.predictedClass);
fprintf('Classification scores (uncalibrated; class order: ');
fprintf('Class %g ', p.classLabels); fprintf(')\n');
for k = 1:numel(p.classLabels)
    fprintf('  Class %g: %.16g\n', p.classLabels(k), p.scores(k));
end
steps = result.explainability.path.decisionSteps;
if isempty(steps)
    fprintf('Decision path: root-only tree; no split comparisons.\n');
else
    rows = cell(numel(steps), 9);
    for k = 1:numel(steps)
        s = steps(k);
        rows(k,:) = {s.stepNumber,s.nodeIndex,s.featureName, ...
            s.originalSensorReading,s.standardizedSensorReading,s.comparisonOperator, ...
            s.standardizedThreshold,s.rawEquivalentThreshold,s.selectedBranchDirection};
    end
    fprintf('Decision path (thresholds are learned model splits, not safety limits)\n');
    disp(cell2table(rows,'VariableNames',{'Step','Node','Feature','RawReading', ...
        'StandardizedReading','Operator','StandardizedThreshold','RawThreshold','Branch'}));
end
fprintf('Terminal leaf: %d (verified against MATLAB predict)\n', result.explainability.path.terminalLeafIndex);
fprintf('\nModel explanation\n%s\n', result.explainability.humanReadableExplanation.text);
fprintf('\nStage 8 statistical anomaly analysis (separate from model prediction)\n');
for k = 1:numel(result.anomalyAnalysis.parameters)
    a = result.anomalyAnalysis.parameters(k);
    fprintf('  %-30s %-13s [%.10g, %.10g]\n', a.sensorName, a.statisticalStatus, ...
        a.lowerReferenceBoundary, a.upperReferenceBoundary);
end
fprintf('Detected anomaly count: %d\n', result.anomalyAnalysis.totalAnomalies);
if result.anomalyAnalysis.totalAnomalies == 0
    fprintf('Suggested inspection areas: none from statistical range analysis.\n');
else
    areas = {result.anomalyAnalysis.parameters.suggestedInspectionArea};
    fprintf('Suggested inspection areas: %s\n', strjoin(unique(areas(~cellfun('isempty',areas)),'stable'),', '));
end
fprintf('Limitations: Scores are not calibrated probabilities. Class meanings are unverified. ');
fprintf('Statistical ranges and learned splits are not mechanical diagnoses or safety limits.\n');
end
