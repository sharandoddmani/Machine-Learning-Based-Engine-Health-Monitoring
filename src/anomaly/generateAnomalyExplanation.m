function explanations = generateAnomalyExplanation(featureNames, statuses)
% Create deterministic explanations for statistical outliers; these are not fault diagnoses.
if isstruct(featureNames)
    entries = featureNames;
    featureNames = {entries.featureName};
    statuses = {entries.statisticalStatus};
end
if isstring(statuses), statuses = cellstr(statuses); end
if isstring(featureNames), featureNames = cellstr(featureNames); end
if ~iscell(featureNames) || ~iscell(statuses) || numel(featureNames) ~= numel(statuses)
    error('SensorAnomaly:ExplanationInput', 'Feature names and statuses must be equally sized cell arrays or result entries.');
end
names = {'engine_rpm','lub_oil_pressure','fuel_pressure','coolant_pressure','lub_oil_temp','coolant_temp'};
labels = {'Engine speed','Lubricating oil pressure','Fuel pressure','Coolant pressure', ...
    'Lubricating oil temperature','Coolant temperature'};
areas = {'engine speed control','lubrication system','fuel supply system','cooling system', ...
    'lubrication and cooling systems','cooling system'};
explanations = {};
for k = 1:numel(featureNames)
    idx = find(strcmp(featureNames{k}, names), 1);
    status = char(statuses{k});
    if isempty(idx), error('SensorAnomaly:ExplanationFeature', 'Unknown feature name: %s.', char(featureNames{k})); end
    if strcmp(status, 'LOW') || strcmp(status, 'HIGH')
        direction = 'below';
        if strcmp(status, 'HIGH'), direction = 'above'; end
        explanations{end+1} = sprintf('%s is %s the training-derived reference range. Inspection area: %s. This is a statistical anomaly, not a verified mechanical fault.', ...
            labels{idx}, direction, areas{idx}); %#ok<AGROW>
    elseif ~strcmp(status, 'WITHIN_RANGE')
        error('SensorAnomaly:ExplanationStatus', 'Unknown statistical status: %s.', status);
    end
end
if isempty(explanations)
    explanations = {'No individual sensor readings are outside the configured statistical reference ranges.'};
end
end
