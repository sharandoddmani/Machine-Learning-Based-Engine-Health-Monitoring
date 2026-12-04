function result = analyzeSensorAnomalies(readings, reference)
% Compare six raw sensor values with training-derived percentile boundaries.
features = engineSchema;
if ~isnumeric(readings) || ~isreal(readings) || ~isequal(size(readings), [1 6])
    error('SensorAnomaly:ReadingShape', 'Readings must be one numeric 1-by-6 row in canonical feature order.');
end
if any(~isfinite(readings))
    error('SensorAnomaly:SensorValue', 'All six sensor readings must be real and finite.');
end
if ~isstruct(reference) || ~isscalar(reference) || ~all(isfield(reference, {'featureNames','lowerBoundary','upperBoundary'})) || ...
        ~isequal(reference.featureNames, features) || ~isnumeric(reference.lowerBoundary) || ...
        ~isnumeric(reference.upperBoundary) || ~isequal(size(reference.lowerBoundary), [1 6]) || ...
        ~isequal(size(reference.upperBoundary), [1 6]) || ~isreal(reference.lowerBoundary) || ...
        ~isreal(reference.upperBoundary) || any(~isfinite([reference.lowerBoundary reference.upperBoundary])) || ...
        any(reference.lowerBoundary > reference.upperBoundary)
    error('SensorAnomaly:InvalidReference', 'Reference must contain valid finite boundaries and the exact six-feature order.');
end
labels = {'Engine speed','Lubricating oil pressure','Fuel pressure','Coolant pressure', ...
    'Lubricating oil temperature','Coolant temperature'};
areas = {'engine speed control','lubrication system','fuel supply system','cooling system', ...
    'lubrication and cooling systems','cooling system'};
status = repmat({'WITHIN_RANGE'}, 1, 6);
distance = zeros(1, 6);
for k = 1:6
    if readings(k) < reference.lowerBoundary(k)
        status{k} = 'LOW'; distance(k) = reference.lowerBoundary(k) - readings(k);
    elseif readings(k) > reference.upperBoundary(k)
        status{k} = 'HIGH'; distance(k) = readings(k) - reference.upperBoundary(k);
    end
end
messages = generateAnomalyExplanation(features, status);
entries = repmat(struct('featureName','','sensorName','','rawInputReading',0, ...
    'lowerReferenceBoundary',0,'upperReferenceBoundary',0,'statisticalStatus','', ...
    'distanceOutsideReferenceRange',0,'statisticalAnomalyDetected',false, ...
    'automaticExplanation','','suggestedInspectionArea',''), 1, 6);
messageIndex = 0;
for k = 1:6
    anomalous = ~strcmp(status{k}, 'WITHIN_RANGE');
    explanation = '';
    area = '';
    if anomalous
        messageIndex = messageIndex + 1;
        explanation = messages{messageIndex};
        area = areas{k};
    end
    entries(k) = struct('featureName',features{k},'sensorName',labels{k}, ...
        'rawInputReading',double(readings(k)),'lowerReferenceBoundary',reference.lowerBoundary(k), ...
        'upperReferenceBoundary',reference.upperBoundary(k),'statisticalStatus',status{k}, ...
        'distanceOutsideReferenceRange',distance(k),'statisticalAnomalyDetected',anomalous, ...
        'automaticExplanation',explanation,'suggestedInspectionArea',area);
end
if all(strcmp(status, 'WITHIN_RANGE'))
    messages = {'No individual sensor readings are outside the configured statistical reference ranges.'};
end
result = struct('featureNames',{features},'readings',double(readings),'parameters',entries, ...
    'totalAnomalies',sum([entries.statisticalAnomalyDetected]),'explanations',{messages}, ...
    'interpretation','Statistical anomalies do not confirm physical damage or a mechanical fault.');
end
