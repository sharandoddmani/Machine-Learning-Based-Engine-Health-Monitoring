function results = run_stage9_demo
% Run the two specified examples and deterministic software-only edge cases.
root = fileparts(mfilename('fullpath'));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src','inference'), fullfile(root,'src','preprocessing'), ...
    fullfile(root,'src','anomaly'), fullfile(root,'src','explainability'));
cases = {[800,3.3,6.6,2.3,77.6,78.4], [1000,6.6,12,5,90,100]};
results = cell(1,2);
for k = 1:2
    fprintf('\nCASE %s\n', char('A'+k-1));
    results{k} = run_stage9(cases{k});
end

reference = loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
bundle = loadFinalEngineModel(fullfile(root,'data','processed','final_engine_model.mat'));
center = (reference.lowerBoundary + reference.upperBoundary) ./ 2;
below = center; below(1) = reference.lowerBoundary(1) - max(1,abs(reference.lowerBoundary(1))*0.01);
above = center; above(6) = reference.upperBoundary(6) + max(1,abs(reference.upperBoundary(6))*0.01);
fprintf('\nSOFTWARE DEMONSTRATION ONLY: statistical boundary excursions\n');
run_stage9(below);
run_stage9(above);

% Search reproducibly for a path that repeats a feature and an anomaly that
% lies outside the selected model path. These are software cases, not engine states.
stream = RandStream('mt19937ar','Seed',90210);
repeated = [];
unvisitedAnomaly = [];
for k = 1:5000
    candidate = reference.lowerBoundary + rand(stream,1,6) .* ...
        (reference.upperBoundary-reference.lowerBoundary);
    candidate(1) = reference.lowerBoundary(1) - rand(stream)*100;
    pathResult = extractDecisionTreePath(candidate,bundle);
    if isempty(repeated) && numel(unique(pathResult.featuresUsedAlongPath)) < numel(pathResult.featuresUsedAlongPath)
        repeated = candidate;
    end
    if isempty(unvisitedAnomaly)
        unvisitedIndex = find(~ismember(bundle.featureNames,pathResult.uniqueFeaturesUsedAlongPath),1);
        if ~isempty(unvisitedIndex)
            perturbed = candidate;
            perturbed(unvisitedIndex) = reference.upperBoundary(unvisitedIndex) + ...
                max(1,abs(reference.upperBoundary(unvisitedIndex))*0.01);
            combined = explainEnginePrediction(perturbed, ...
                fullfile(root,'data','processed','final_engine_model.mat'), ...
                fullfile(root,'data','processed','sensor_reference_ranges.mat'));
            bad = {combined.anomalyAnalysis.parameters([combined.anomalyAnalysis.parameters.statisticalAnomalyDetected]).featureName};
            if any(~ismember(bad,combined.explainability.path.uniqueFeaturesUsedAlongPath))
                unvisitedAnomaly = perturbed;
            end
        end
    end
    if ~isempty(repeated) && ~isempty(unvisitedAnomaly), break; end
end
if ~isempty(repeated)
    fprintf('\nSOFTWARE DEMONSTRATION ONLY: repeated feature evaluation\n');
    run_stage9(repeated);
else
    fprintf('\nNo repeated-feature path found in the fixed-seed search.\n');
end
if ~isempty(unvisitedAnomaly)
    fprintf('\nSOFTWARE DEMONSTRATION ONLY: anomaly feature outside the selected model path\n');
    run_stage9(unvisitedAnomaly);
else
    fprintf('\nNo anomaly outside the path found in the fixed-seed search.\n');
end

% Probe exact standardized equality directly against MATLAB's tree API.
tree = bundle.model;
node = 1;
if ~isempty(node)
    predictor = tree.CutPredictor(node);
    if iscell(predictor), predictor = predictor{1}; end
    feature = find(strcmp(predictor,bundle.featureNames),1);
    z = zeros(1,6);
    z(feature) = tree.CutPoint(node);
    [~,~,selectedNode] = predict(tree,z);
    children = tree.Children(node,:);
    expected = traverseStandardized(tree,z,children(2));
    fprintf('\nBoundary comparison software check: equality at node %d routes through right child %d to leaf %d; MATLAB predict selected leaf %d.\n', ...
        node,children(2),expected,selectedNode);
    assert(expected == selectedNode,'EngineExplainability:BoundaryMismatch', ...
        'Equality comparison did not follow the expected right-branch behavior.');
end
fprintf('\nAll synthetic readings above are software demonstrations, not validated physical engine conditions.\n');
end

function leaf = traverseStandardized(tree,z,node)
while tree.IsBranchNode(node)
    predictor = tree.CutPredictor(node);
    if iscell(predictor), predictor = predictor{1}; end
    index = find(strcmp(predictor,tree.PredictorNames),1);
    children = tree.Children(node,:);
    if z(index) < tree.CutPoint(node), node = children(1); else, node = children(2); end
end
leaf = node;
end
