function explanation = generateDecisionExplanation(pathResult)
% Describe the model's actual selected route; this is not a causal diagnosis.
if ~isstruct(pathResult) || ~isscalar(pathResult) || ...
        ~all(isfield(pathResult, {'prediction','decisionSteps','terminalLeafIndex', ...
            'numberOfVisitedSplits','featuresUsedAlongPath','uniqueFeaturesUsedAlongPath', ...
            'featuresUsedByTree','featuresUnusedByTree'}))
    error('EngineExplainability:ExplanationInput', 'Input must be an extracted Decision Tree path result.');
end
p = pathResult.prediction;
if ~isstruct(p) || ~all(isfield(p, {'predictedClass','classLabels','scores'})) || ...
        numel(p.classLabels) ~= numel(p.scores)
    error('EngineExplainability:ExplanationInput', 'Path result has invalid class ordering or scores.');
end
lines = {sprintf('The Decision Tree predicted Class %s using %d learned comparison(s).', ...
    labelText(p.predictedClass), pathResult.numberOfVisitedSplits)};
lines{end+1} = 'Classification scores are uncalibrated model outputs, in the verified class order:';
for k = 1:numel(p.classLabels)
    lines{end+1} = sprintf('  Class %s: %.16g', labelText(p.classLabels(k)), p.scores(k)); %#ok<AGROW>
end
if isempty(pathResult.decisionSteps)
    lines{end+1} = 'The tree contains only a root node and evaluated no sensor split.';
else
    for k = 1:numel(pathResult.decisionSteps)
        s = pathResult.decisionSteps(k);
        lines{end+1} = sprintf(['Step %d (node %d): %s had raw reading %.16g and standardized reading %.16g; ' ...
            'the standardized reading %s the standardized learned threshold %.16g ' ...
            '(raw equivalent threshold %.16g), selecting the %s branch to node %d.'], ...
            s.stepNumber, s.nodeIndex, s.humanReadableFeatureName, s.originalSensorReading, ...
            s.standardizedSensorReading, s.comparisonOperator, s.standardizedThreshold, ...
            s.rawEquivalentThreshold, s.selectedBranchDirection, s.nextNodeIndex); %#ok<AGROW>
    end
end
lines{end+1} = sprintf('The model reached terminal leaf node %d, which produced Class %s.', ...
    pathResult.terminalLeafIndex, labelText(p.predictedClass));
allNames = p.featureNames;
notVisited = allNames(~ismember(allNames, pathResult.uniqueFeaturesUsedAlongPath));
lines{end+1} = sprintf('Features evaluated on this path: %s.', nameList(pathResult.uniqueFeaturesUsedAlongPath));
lines{end+1} = sprintf('Features not evaluated on this path: %s.', nameList(notVisited));
lines{end+1} = sprintf('Features used somewhere in the complete tree: %s.', nameList(pathResult.featuresUsedByTree));
lines{end+1} = sprintf('Features not used in any learned split: %s.', nameList(pathResult.featuresUnusedByTree));
lines{end+1} = ['This describes the model''s decision route only. It does not establish a cause, ' ...
    'mechanical relevance, or confirmed mechanical damage.'];
explanation = struct('text',strjoin(lines,newline),'lines',{lines}, ...
    'limitations',lines{end},'visitedFeatures',{pathResult.uniqueFeaturesUsedAlongPath}, ...
    'notVisitedFeatures',{notVisited});
end

function value = labelText(label)
if isnumeric(label) && isscalar(label)
    value = sprintf('%g', label);
elseif ischar(label) && isrow(label)
    value = label;
elseif isstring(label) && isscalar(label)
    value = char(label);
else
    error('EngineExplainability:UnsupportedClassLabel', 'Cannot render this model class label as text.');
end
end

function value = nameList(names)
if isempty(names), value = '(none)'; else, value = strjoin(names, ', '); end
end
