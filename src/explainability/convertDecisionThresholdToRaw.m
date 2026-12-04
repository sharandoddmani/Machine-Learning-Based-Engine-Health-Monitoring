function rawThreshold = convertDecisionThresholdToRaw(standardizedThreshold, featureNames, preprocessing)
% Convert standardized tree cuts to raw units using the saved Stage 4 fit.
if ~isnumeric(standardizedThreshold) || ~isreal(standardizedThreshold) || ...
        any(~isfinite(standardizedThreshold(:)))
    error('EngineExplainability:ThresholdValue', 'Thresholds must be finite real numeric values.');
end
if ischar(featureNames), featureNames = {featureNames}; end
if isstring(featureNames), featureNames = cellstr(featureNames); end
if ~iscell(featureNames) || isempty(featureNames) || ...
        ~all(cellfun(@(x) ischar(x) && isrow(x) && ~isempty(x), featureNames))
    error('EngineExplainability:FeatureNames', 'Provide known feature names as a cell array of character rows.');
end
if ~isstruct(preprocessing) || ~isscalar(preprocessing) || ...
        ~all(isfield(preprocessing, {'featureNames','mean','scale'}))
    error('EngineExplainability:Preprocessing', 'Saved preprocessing must contain featureNames, mean, and scale.');
end
names = preprocessing.featureNames;
if ~iscell(names) || ~isequal(names, engineSchema) || ...
        ~isnumeric(preprocessing.mean) || ~isreal(preprocessing.mean) || ...
        ~isequal(size(preprocessing.mean), [1 numel(names)]) || any(~isfinite(preprocessing.mean)) || ...
        ~isnumeric(preprocessing.scale) || ~isreal(preprocessing.scale) || ...
        ~isequal(size(preprocessing.scale), [1 numel(names)]) || ...
        any(~isfinite(preprocessing.scale)) || any(preprocessing.scale <= 0)
    error('EngineExplainability:Preprocessing', 'Saved means and effective scales must be finite 1-by-6 rows; scales must be positive.');
end
indices = zeros(1, numel(featureNames));
for k = 1:numel(featureNames)
    match = find(strcmp(featureNames{k}, names), 1);
    if isempty(match)
        error('EngineExplainability:UnknownFeature', 'Unknown feature name: %s.', featureNames{k});
    end
    indices(k) = match;
end
if isscalar(standardizedThreshold)
    if numel(indices) ~= 1
        error('EngineExplainability:ThresholdShape', 'A scalar threshold requires exactly one feature name.');
    end
    rawThreshold = standardizedThreshold .* preprocessing.scale(indices) + preprocessing.mean(indices);
elseif isvector(standardizedThreshold) && numel(standardizedThreshold) == numel(indices)
    rawThreshold = reshape(standardizedThreshold, size(standardizedThreshold)) .* ...
        reshape(preprocessing.scale(indices), size(standardizedThreshold)) + ...
        reshape(preprocessing.mean(indices), size(standardizedThreshold));
elseif ismatrix(standardizedThreshold) && size(standardizedThreshold, 2) == numel(indices)
    rawThreshold = standardizedThreshold .* preprocessing.scale(indices) + preprocessing.mean(indices);
else
    error('EngineExplainability:ThresholdShape', ...
        'Threshold columns must correspond one-to-one with the supplied feature names.');
end
if any(~isfinite(rawThreshold(:)))
    error('EngineExplainability:ThresholdOverflow', 'Raw threshold conversion produced a nonfinite value.');
end
end
