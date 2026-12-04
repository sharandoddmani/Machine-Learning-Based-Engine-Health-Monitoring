function pathResult = extractDecisionTreePath(reading, bundle)
% Traverse the saved compact classification tree for one raw sensor reading.
prediction = predictEngineCondition(bundle, reading);
tree = bundle.model;
required = {'Children','IsBranchNode','CutPredictor','CutPoint','CutType','NodeClass'};
if ~all(cellfun(@(name) isprop(tree, name), required))
    error('EngineExplainability:UnsupportedTree', 'The loaded tree lacks one or more supported traversal properties.');
end
children = tree.Children;
branch = logical(tree.IsBranchNode(:));
n = numel(branch);
if ~isequal(size(children), [n 2]) || numel(tree.CutPoint) ~= n || ...
        numel(tree.CutPredictor) ~= n || numel(tree.CutType) ~= n || numel(tree.NodeClass) ~= n || n < 1
    error('EngineExplainability:MalformedTree', 'Tree node properties have inconsistent dimensions.');
end
root = 1;
steps = repmat(emptyStep(), 1, 0);
visited = root;
if ~branch(root)
    if any(children(root,:) ~= 0)
        error('EngineExplainability:MalformedTree', 'A terminal root node cannot have children.');
    end
    leaf = root;
else
    node = root;
    for count = 1:n
        if node < 1 || node > n || node ~= fix(node)
            error('EngineExplainability:MalformedTree', 'A child index is outside the tree node range.');
        end
        if ~branch(node)
            if any(children(node,:) ~= 0)
                error('EngineExplainability:MalformedTree', 'Terminal node %d unexpectedly has children.', node);
            end
            leaf = node;
            break
        end
        child = children(node,:);
        if any(child < 1) || any(child > n) || any(child ~= fix(child)) || child(1) == child(2)
            error('EngineExplainability:MalformedTree', 'Branch node %d has invalid child indices.', node);
        end
        predictor = tree.CutPredictor(node);
        if iscell(predictor), predictor = predictor{1}; end
        if isstring(predictor), predictor = char(predictor); end
        if ~ischar(predictor) || ~isrow(predictor)
            error('EngineExplainability:UnsupportedSplit', 'Branch node %d has a non-name predictor.', node);
        end
        featureIndex = find(strcmp(predictor, bundle.featureNames), 1);
        if isempty(featureIndex)
            error('EngineExplainability:UnsupportedSplit', 'Branch node %d uses unknown predictor %s.', node, predictor);
        end
        cutType = tree.CutType(node);
        if iscell(cutType), cutType = cutType{1}; end
        if isstring(cutType), cutType = char(cutType); end
        if ~ischar(cutType) || ~any(strcmpi(cutType, {'continuous','continuous-variable'}))
            error('EngineExplainability:UnsupportedSplit', ...
                'Branch node %d uses unsupported split type %s.', node, char(cutType));
        end
        cut = tree.CutPoint(node);
        if ~isnumeric(cut) || ~isscalar(cut) || ~isreal(cut) || ~isfinite(cut)
            error('EngineExplainability:MalformedTree', 'Branch node %d has an invalid numeric cut point.', node);
        end
        standardized = prediction.standardizedReadings(featureIndex);
        % MATLAB continuous classification-tree semantics route < cut left.
        goesLeft = standardized < cut;
        next = child(1 + ~goesLeft);
        featureLabel = humanName(predictor);
        raw = prediction.rawReadings(featureIndex);
        rawCut = convertDecisionThresholdToRaw(cut, {predictor}, bundle.preprocessing);
        direction = 'left';
        operator = '<';
        if ~goesLeft, direction = 'right'; operator = '>='; end
        step = emptyStep();
        step.stepNumber = count;
        step.nodeIndex = node;
        step.featureName = predictor;
        step.humanReadableFeatureName = featureLabel;
        step.featureIndex = featureIndex;
        step.originalSensorReading = raw;
        step.standardizedSensorReading = standardized;
        step.standardizedThreshold = cut;
        step.rawEquivalentThreshold = rawCut;
        step.comparisonOperator = operator;
        step.comparisonResult = goesLeft;
        step.selectedBranchDirection = direction;
        step.nextNodeIndex = next;
        steps(end+1) = step; %#ok<AGROW>
        node = next;
        visited(end+1) = node; %#ok<AGROW>
        if ~branch(node)
            if any(children(node,:) ~= 0)
                error('EngineExplainability:MalformedTree', 'Terminal node %d unexpectedly has children.', node);
            end
            leaf = node;
            break
        end
    end
    if ~exist('leaf', 'var')
        error('EngineExplainability:MalformedTree', 'Traversal failed to reach a terminal leaf.');
    end
end
try
    [modelLabel, modelScores, modelNode] = predict(tree, prediction.standardizedReadings);
catch problem
    error('EngineExplainability:PredictVerification', 'Tree node-output verification failed: %s', problem.message);
end
if ~isscalar(modelNode) || modelNode ~= leaf || ~isequal(modelLabel, prediction.predictedClass) || ...
        ~isequal(modelScores, prediction.scores)
    error('EngineExplainability:PathMismatch', 'Manual path disagrees with MATLAB prediction label, scores, or terminal node.');
end
used = {steps.featureName};
uniqueUsed = unique(used, 'stable');
allTreeFeatures = cell(1,0);
for k = 1:n
    if branch(k)
        predictor = tree.CutPredictor(k);
        if iscell(predictor), predictor = predictor{1}; end
        if isstring(predictor), predictor = char(predictor); end
        if ~ischar(predictor) || ~any(strcmp(predictor, bundle.featureNames))
            error('EngineExplainability:UnsupportedSplit', 'Tree contains an unsupported predictor at node %d.', k);
        end
        allTreeFeatures{end+1} = predictor; %#ok<AGROW>
    end
end
allTreeFeatures = unique(allTreeFeatures, 'stable');
pathResult = struct('rootNodeIndex',root,'visitedNodeIndices',visited, ...
    'decisionSteps',steps,'terminalLeafIndex',leaf, ...
    'leafPrediction',struct('predictedClass',prediction.predictedClass, ...
        'classLabels',prediction.classLabels,'scores',prediction.scores,'nodeIndex',leaf, ...
        'treeNodeClass',tree.NodeClass(leaf)), ...
    'featuresUsedAlongPath',{used},'uniqueFeaturesUsedAlongPath',{uniqueUsed}, ...
    'numberOfVisitedSplits',numel(steps),'featuresUsedByTree',{allTreeFeatures}, ...
    'featuresUnusedByTree',{bundle.featureNames(~ismember(bundle.featureNames,allTreeFeatures))}, ...
    'prediction',prediction,'verifiedByMatlabPredict',true);
end

function step = emptyStep()
step = struct('stepNumber',0,'nodeIndex',0,'featureName','','humanReadableFeatureName','', ...
    'featureIndex',0,'originalSensorReading',0,'standardizedSensorReading',0, ...
    'standardizedThreshold',0,'rawEquivalentThreshold',0,'comparisonOperator','', ...
    'comparisonResult',false,'selectedBranchDirection','','nextNodeIndex',0);
end

function label = humanName(name)
names = engineSchema;
labels = {'Engine speed','Lubricating oil pressure','Fuel pressure','Coolant pressure', ...
    'Lubricating oil temperature','Coolant temperature'};
idx = find(strcmp(name,names),1);
label = labels{idx};
end
