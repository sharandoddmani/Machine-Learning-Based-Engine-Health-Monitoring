function reference = buildSensorReferenceRanges(trainPath, artifactPath)
% Build Stage 8 sensor ranges from every row of the publisher training split.
if nargin < 1 || isempty(trainPath)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    trainPath = fullfile(root, 'data', 'raw', 'train.csv');
end
if nargin < 2 || isempty(artifactPath)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    artifactPath = fullfile(root, 'data', 'processed', 'sensor_reference_ranges.mat');
end
[X, ~] = loadEngineSplit(trainPath, 15628); % Labels are validated, never used for fitting.
if ~isequal(size(X), [15628 6]) || any(~isfinite(X), 'all')
    error('SensorAnomaly:TrainingData', 'Training data must contain 15,628 finite rows in canonical feature order.');
end
% R2025b prctile defaults to midpoint plotting positions with linear interpolation.
lower = prctile(X, 5, 1);
upper = prctile(X, 95, 1);
if any(~isfinite([lower upper])) || any(lower > upper)
    error('SensorAnomaly:BoundaryConsistency', 'Calculated percentile boundaries are invalid.');
end
features = engineSchema;
statistics = struct('minimum', min(X, [], 1), 'maximum', max(X, [], 1), ...
    'mean', mean(X, 1), 'standardDeviation', std(X, 0, 1), ...
    'median', median(X, 1), 'percentile5', lower, 'percentile95', upper);
reference = struct('schemaVersion', 1, 'featureNames', {features}, ...
    'trainingRowCount', size(X, 1), 'sourceDataset', 'Publisher training split: data/raw/train.csv', ...
    'percentileSettings', struct('lowerPercentile', 5, 'upperPercentile', 95, ...
        'matlabFunction', 'prctile', 'method', 'MATLAB prctile midpoint default; linear interpolation'), ...
    'lowerBoundary', lower, 'upperBoundary', upper, 'statistics', statistics, ...
    'matlabVersion', version, 'sourceTrainingCsvSha256', sha256File(trainPath));
folder = fileparts(char(artifactPath));
if ~isempty(folder) && ~isfolder(folder), mkdir(folder); end
save(char(artifactPath), 'reference', '-mat');
end

function hash = sha256File(filename)
fid = fopen(filename, 'rb');
if fid < 0, error('SensorAnomaly:TrainingFile', 'Cannot open training CSV: %s', filename); end
cleanup = onCleanup(@() fclose(fid));
bytes = fread(fid, Inf, '*uint8');
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(bytes, 'int8'));
digest = typecast(md.digest(), 'uint8');
hash = lower(reshape(dec2hex(digest, 2).', 1, []));
end
