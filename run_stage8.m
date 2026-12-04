function reference = run_stage8
% Generate Stage 8 training-derived sensor ranges and a reproducible report.
root = fileparts(mfilename('fullpath'));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src','anomaly'), fullfile(root,'src','preprocessing'));
trainPath = fullfile(root,'data','raw','train.csv');
artifactPath = fullfile(root,'data','processed','sensor_reference_ranges.mat');
reportPath = fullfile(root,'results','reports','sensor_reference_ranges.txt');
fprintf('Stage 8: training-derived statistical sensor reference ranges\n');
buildSensorReferenceRanges(trainPath, artifactPath);
reference = loadSensorReferenceRanges(artifactPath);
fprintf('Training rows: %d | Source: %s\n', reference.trainingRowCount, reference.sourceDataset);
fprintf('%-25s %16s %16s\n','Feature','5th percentile','95th percentile');
for k = 1:6
    fprintf('%-25s %16.8g %16.8g\n', reference.featureNames{k}, ...
        reference.lowerBoundary(k), reference.upperBoundary(k));
    fprintf('  min %.8g | max %.8g | mean %.8g | std %.8g | median %.8g\n', ...
        reference.statistics.minimum(k), reference.statistics.maximum(k), ...
        reference.statistics.mean(k), reference.statistics.standardDeviation(k), reference.statistics.median(k));
end
folder = fileparts(reportPath);
if ~isfolder(folder), mkdir(folder); end
fid = fopen(reportPath, 'wt');
if fid < 0, error('SensorAnomaly:ReportWrite', 'Cannot write report: %s', reportPath); end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, 'Stage 8: Training-derived sensor reference ranges\n');
fprintf(fid, 'Rows: %d\nSource: %s\nSource SHA-256: %s\n', reference.trainingRowCount, ...
    reference.sourceDataset, reference.sourceTrainingCsvSha256);
fprintf(fid, 'Method: MATLAB prctile default method (linear interpolation), boundaries at percentiles 5 and 95. All training rows used regardless of class label.\n');
fprintf(fid, 'Sensor units and physical safety limits remain unverified. These are statistical ranges, not fault thresholds.\n\n');
fprintf(fid, '%-25s %16s %16s %16s %16s %16s %16s %16s\n', ...
    'Feature','Minimum','Maximum','Mean','StdDev','Median','Lower (5%)','Upper (95%)');
for k = 1:6
    fprintf(fid, '%-25s %.10g %.10g %.10g %.10g %.10g %.10g %.10g\n', reference.featureNames{k}, ...
        reference.statistics.minimum(k), reference.statistics.maximum(k), reference.statistics.mean(k), ...
        reference.statistics.standardDeviation(k), reference.statistics.median(k), ...
        reference.lowerBoundary(k), reference.upperBoundary(k));
end
fprintf('Report written: %s\n', reportPath);
fprintf('\nDeterministic demonstration (software example only):\n');
example = (reference.lowerBoundary + reference.upperBoundary) ./ 2;
printAnomalyResult(analyzeSensorAnomalies(example, reference));
end

function printAnomalyResult(result)
for k = 1:numel(result.parameters)
    p = result.parameters(k);
    fprintf('%s: %.8g [%s; %.8g, %.8g]\n', p.sensorName, p.rawInputReading, ...
        p.statisticalStatus, p.lowerReferenceBoundary, p.upperReferenceBoundary);
end
fprintf('Detected anomalies: %d\n', result.totalAnomalies);
for k = 1:numel(result.explanations), fprintf('%s\n', result.explanations{k}); end
end
