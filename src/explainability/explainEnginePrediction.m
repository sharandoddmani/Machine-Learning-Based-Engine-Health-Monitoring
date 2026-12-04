function result = explainEnginePrediction(reading, modelPath, referencePath)
% Combine saved-model prediction, path explanation, and Stage 8 anomaly analysis.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src','inference'), fullfile(root,'src','preprocessing'), ...
    fullfile(root,'src','anomaly'), fullfile(root,'src','explainability'));
if nargin < 2 || isempty(modelPath)
    modelPath = fullfile(root,'data','processed','final_engine_model.mat');
end
if nargin < 3 || isempty(referencePath)
    referencePath = fullfile(root,'data','processed','sensor_reference_ranges.mat');
end
bundle = loadFinalEngineModel(modelPath);
prediction = predictEngineCondition(bundle, reading);
pathResult = extractDecisionTreePath(reading, bundle);
modelExplanation = generateDecisionExplanation(pathResult);
reference = loadSensorReferenceRanges(referencePath);
anomalyResult = analyzeSensorAnomalies(prediction.rawReadings, reference);
pathFeatures = pathResult.uniqueFeaturesUsedAlongPath;
anomalyFeatures = {anomalyResult.parameters([anomalyResult.parameters.statisticalAnomalyDetected]).featureName};
overlap = pathFeatures(ismember(pathFeatures, anomalyFeatures));
result = struct('prediction',prediction, 'explainability',struct( ...
    'path',pathResult,'humanReadableExplanation',modelExplanation), ...
    'anomalyAnalysis',anomalyResult, 'anomalousFeaturesAlsoVisited', {overlap}, ...
    'overlapInterpretation','Feature overlap between the model path and statistical anomalies only; not a confirmed cause.');
end
