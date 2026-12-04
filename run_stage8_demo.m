function outputs = run_stage8_demo(userReadings)
% Show Stage 8 anomaly analysis without opening raw CSV files.
root = fileparts(mfilename('fullpath'));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src','anomaly'), fullfile(root,'src','preprocessing'), fullfile(root,'src','inference'));
reference = loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
if nargin < 1 || isempty(userReadings), userReadings = (reference.lowerBoundary + reference.upperBoundary) ./ 2; end
if ~isnumeric(userReadings) || ~isreal(userReadings) || ~isequal(size(userReadings), [1 6]) || any(~isfinite(userReadings))
    error('SensorAnomaly:ReadingShape', 'Supply one finite real numeric 1-by-6 row in canonical feature order.');
end
modelPath = fullfile(root,'data','processed','final_engine_model.mat');
bundle = loadFinalEngineModel(modelPath);
caseReadings = {[800, 3.3, 6.6, 2.3, 77.6, 78.4], [1000, 6.6, 12, 5, 90, 100]};
caseNames = {'Case A','Case B'};
outputs = struct('user',[],'caseA',[],'caseB',[],'synthetic',[]);
fprintf('Stage 8 manual anomaly demonstration\n');
for k = 1:2
    ml = predictEngineCondition(bundle, caseReadings{k});
    fprintf('\n%s | existing ML prediction: Class %d\n', caseNames{k}, ml.predictedClass);
    outputs.(sprintf('case%c', char('A'+k-1))) = analyzeSensorAnomalies(caseReadings{k}, reference);
    printResult(caseReadings{k}, reference, outputs.(sprintf('case%c', char('A'+k-1))));
end
fprintf('\nUser supplied/default illustrative input\n');
outputs.user = analyzeSensorAnomalies(userReadings, reference);
printResult(userReadings, reference, outputs.user);
% Deterministic software examples are not physically validated operating conditions.
mid = (reference.lowerBoundary + reference.upperBoundary) ./ 2;
span = reference.upperBoundary - reference.lowerBoundary;
below = mid; below(1) = reference.lowerBoundary(1) - max(span(1), 1);
above = mid; above(2) = reference.upperBoundary(2) + max(span(2), 1);
multiple = mid; multiple(1) = reference.lowerBoundary(1) - max(span(1),1); multiple(6) = reference.upperBoundary(6) + max(span(6),1);
synthetic = {mid, below, above, multiple};
syntheticNames = {'All within range','One below range','One above range','Multiple outside range'};
outputs.synthetic = cell(1,4);
for k = 1:4
    fprintf('\nSoftware test case: %s (not a validated engine operating condition)\n', syntheticNames{k});
    outputs.synthetic{k} = analyzeSensorAnomalies(synthetic{k}, reference);
    printResult(synthetic{k}, reference, outputs.synthetic{k});
end
end

function printResult(readings, reference, result)
fprintf('Feature | Input | Lower | Upper | Status\n');
for k = 1:6
    p = result.parameters(k);
    fprintf('%s | %.8g | %.8g | %.8g | %s\n', p.featureName, readings(k), ...
        reference.lowerBoundary(k), reference.upperBoundary(k), p.statisticalStatus);
end
fprintf('Total detected anomalies: %d\n', result.totalAnomalies);
for k = 1:numel(result.explanations), fprintf('%s\n', result.explanations{k}); end
end
