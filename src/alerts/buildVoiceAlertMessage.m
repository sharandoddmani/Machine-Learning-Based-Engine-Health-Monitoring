function message = buildVoiceAlertMessage(anomalyResult)
%BUILDVOICEALERTMESSAGE Build deterministic speech text from Stage 8 output.
if ~isstruct(anomalyResult) || ~isfield(anomalyResult,'parameters')
    error('EngineAlert:InvalidAnomalyResult','Input must be a Stage 8 anomaly result.');
end
entries = anomalyResult.parameters;
abnormal = entries([entries.statisticalAnomalyDetected]);
if isempty(abnormal), message = ''; return; end
labels = {abnormal.sensorName};
directions = {abnormal.statisticalStatus};
distinct = unique(directions,'stable');
if isscalar(distinct)
    clause = sprintf('%s are %s their statistical reference ranges',joinNatural(labels),directionWord(distinct{1}));
else
    parts = cell(1,numel(distinct));
    for j = 1:numel(distinct)
        parts{j} = sprintf('%s are %s their statistical reference ranges', ...
            joinNatural(labels(strcmp(directions,distinct{j}))),directionWord(distinct{j}));
    end
    clause = joinNatural(parts);
end
areas = unique({abnormal.suggestedInspectionArea},'stable');
if any(strcmp(areas,'lubrication system')) && any(strcmp(areas,'cooling system'))
    areas(strcmp(areas,'lubrication system') | strcmp(areas,'cooling system'))=[];
    areas=[{'lubrication and cooling systems'} areas];
end
areas=unique(areas,'stable');
count=numel(abnormal);
if count==1
    countClause='abnormal sensor reading detected';
else
    countClause='abnormal sensor readings detected';
end
message = sprintf('Attention. %s %s. %s. Please inspect %s.', ...
    numberWord(count),countClause,capitalize(clause),joinNatural(areas));
end
function value=directionWord(status)
if strcmp(status,'HIGH'), value='above'; else, value='below'; end
end
function value=numberWord(n)
words={'zero','one','two','three','four','five','six'};
if n<=numel(words)
    value=words{n+1}; value(1)=upper(value(1));
else
    value=sprintf('%d',n);
end
end
function out=joinNatural(items)
if isscalar(items), out=items{1}; elseif numel(items)==2, out=[items{1} ' and ' items{2}];
else, out=[strjoin(items(1:end-1),', ') ', and ' items{end}]; end
end
function out=capitalize(in), out=in; out(1)=upper(out(1)); end
