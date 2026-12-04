function reference = loadSensorReferenceRanges(artifactPath)
% Load and validate a Stage 8 artifact; inference never reads source CSVs.
if nargin < 1 || isempty(artifactPath)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    artifactPath = fullfile(root, 'data', 'processed', 'sensor_reference_ranges.mat');
end
if ~isfile(artifactPath)
    error('SensorAnomaly:MissingArtifact', 'Sensor reference artifact not found: %s. Run run_stage8 first.', char(artifactPath));
end
try
    contents = load(artifactPath, '-mat');
catch problem
    error('SensorAnomaly:UnreadableArtifact', 'Cannot read sensor reference artifact: %s', problem.message);
end
if ~isfield(contents, 'reference') || ~isstruct(contents.reference) || ~isscalar(contents.reference)
    error('SensorAnomaly:InvalidArtifact', 'Artifact must contain a scalar struct named reference.');
end
r = contents.reference;
required = {'schemaVersion','featureNames','trainingRowCount','sourceDataset','percentileSettings', ...
    'lowerBoundary','upperBoundary','statistics','matlabVersion','sourceTrainingCsvSha256'};
if ~all(isfield(r, required))
    error('SensorAnomaly:InvalidArtifact', 'Reference artifact is missing required metadata.');
end
features = engineSchema;
if ~isequal(r.schemaVersion, 1)
    error('SensorAnomaly:UnsupportedSchema', 'Unsupported sensor reference schema version.');
end
if ~isequal(r.featureNames, features)
    error('SensorAnomaly:FeatureOrder', 'Reference feature names or order do not match the approved schema.');
end
validRow = @(x) isnumeric(x) && isreal(x) && isequal(size(x), [1 6]) && all(isfinite(x));
if ~validRow(r.lowerBoundary) || ~validRow(r.upperBoundary) || any(r.lowerBoundary > r.upperBoundary)
    error('SensorAnomaly:InvalidBoundaries', 'Reference boundaries must be finite 1-by-6 rows with lower <= upper.');
end
if ~isequal(r.trainingRowCount, 15628) || ~ischar(r.sourceDataset) || isempty(r.sourceDataset) || ...
        ~isstruct(r.percentileSettings) || ~all(isfield(r.percentileSettings, {'lowerPercentile','upperPercentile'})) || ...
        r.percentileSettings.lowerPercentile ~= 5 || r.percentileSettings.upperPercentile ~= 95 || ...
        ~ischar(r.matlabVersion) || isempty(r.matlabVersion) || ...
        ~ischar(r.sourceTrainingCsvSha256) || isempty(regexp(r.sourceTrainingCsvSha256, '^[0-9a-fA-F]{64}$', 'once')) || ...
        ~isstruct(r.statistics) || ~all(isfield(r.statistics, ...
            {'minimum','maximum','mean','standardDeviation','median','percentile5','percentile95'}))
    error('SensorAnomaly:InvalidMetadata', 'Reference artifact metadata is missing or inconsistent.');
end
statNames = {'minimum','maximum','mean','standardDeviation','median','percentile5','percentile95'};
for k = 1:numel(statNames)
    values = r.statistics.(statNames{k});
    if ~validRow(values)
        error('SensorAnomaly:InvalidMetadata', 'Descriptive statistic %s must be a finite 1-by-6 row.', statNames{k});
    end
end
if ~isequal(r.statistics.percentile5, r.lowerBoundary) || ~isequal(r.statistics.percentile95, r.upperBoundary)
    error('SensorAnomaly:InvalidMetadata', 'Percentile statistics must match the stored reference boundaries.');
end
reference = r;
end
