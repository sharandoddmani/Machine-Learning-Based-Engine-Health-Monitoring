function app=createAdvancedEngineDashboard(modelPath,referencePath,visibility,speechBackend)
%CREATEADVANCEDENGINEDASHBOARD Stage 10 dashboard built on Stages 5, 8, and 9.
arguments
    modelPath (1,1) string
    referencePath (1,1) string
    visibility (1,1) string {mustBeMember(visibility,["on","off"])}="on"
    speechBackend=[]
end
bundle=loadFinalEngineModel(modelPath); reference=loadSensorReferenceRanges(referencePath);
names=bundle.featureNames;
labels={'Engine speed','Lubricating oil pressure','Fuel pressure','Coolant pressure', ...
    'Lubricating oil temperature','Coolant temperature'};
ink=[0.95 0.97 0.98]; muted=[0.76 0.80 0.84]; canvas=[0.105 0.115 0.13]; panelColor=[0.15 0.16 0.18];
fig=uifigure('Name','Advanced Engine Health Monitoring','Position',[50 50 1320 740], ...
    'Color',canvas,'Visible','off');
root=uigridlayout(fig,[2 2],'RowHeight',{48,'1x'},'ColumnWidth',{360,'1x'}, ...
    'Padding',[12 10 12 10],'RowSpacing',8,'ColumnSpacing',10);
heading=uilabel(root,'Text','Engine Monitoring | Statistical references and model explanation', ...
    'FontSize',21,'FontWeight','bold','FontColor',ink); heading.Layout.Row=1; heading.Layout.Column=[1 2];
inputPanel=uipanel(root,'Title','Sensor inputs (canonical order)','FontWeight','bold','ForegroundColor',ink,'BackgroundColor',panelColor);
inputPanel.Layout.Row=2; inputPanel.Layout.Column=1;
form=uigridlayout(inputPanel,[12 2],'RowHeight',{42,31,31,31,31,31,31,35,35,35,34,'1x'}, ...
    'ColumnWidth',{'1.4x','1x'},'Padding',[10 8 10 8],'RowSpacing',5,'ColumnSpacing',6);
hint=uilabel(form,'Text','Enter one finite real reading per sensor. Units are not specified.','WordWrap','on', ...
    'FontColor',muted); hint.Layout.Row=1; hint.Layout.Column=[1 2];
inputs=gobjects(1,6);
for k=1:6
    lab=uilabel(form,'Text',labels{k},'Tooltip',names{k},'FontColor',ink); lab.Layout.Row=k+1; lab.Layout.Column=1;
    inputs(k)=uieditfield(form,'text','Tag',names{k},'Tooltip',names{k},'Value','', ...
        'ValueChangedFcn',@onEdited); inputs(k).Layout.Row=k+1; inputs(k).Layout.Column=2;
end
analyzeButton=uibutton(form,'Text','Analyze Engine','FontWeight','bold','ButtonPushedFcn',@(~,~)analyze());
analyzeButton.Layout.Row=8; analyzeButton.Layout.Column=[1 2];
caseA=uibutton(form,'Text','Load Case A','ButtonPushedFcn',@(~,~)loadCase([800,3.3,6.6,2.3,77.6,78.4]));
caseA.Layout.Row=9; caseA.Layout.Column=1;
caseB=uibutton(form,'Text','Load Case B','ButtonPushedFcn',@(~,~)loadCase([1000,6.6,12,5,90,100]));
caseB.Layout.Row=9; caseB.Layout.Column=2;
resetButton=uibutton(form,'Text','Reset','ButtonPushedFcn',@(~,~)reset());
resetButton.Layout.Row=10; resetButton.Layout.Column=1;
voiceToggle=uicheckbox(form,'Text','Automatic voice alerts','Value',false,'FontColor',ink,'ValueChangedFcn',@voiceChanged);
voiceToggle.Layout.Row=10; voiceToggle.Layout.Column=2;
replayButton=uibutton(form,'Text','Replay current announcement','ButtonPushedFcn',@(~,~)replay());
replayButton.Layout.Row=11; replayButton.Layout.Column=1;
stopButton=uibutton(form,'Text','Stop speech','ButtonPushedFcn',@(~,~)stopSpeech());
stopButton.Layout.Row=11; stopButton.Layout.Column=2;
voiceStatus=uilabel(form,'Text','','WordWrap','on','FontColor',muted); voiceStatus.Layout.Row=12; voiceStatus.Layout.Column=[1 2];
tabs=uitabgroup(root); tabs.Layout.Row=2; tabs.Layout.Column=2;
overview=uitab(tabs,'Title','Monitoring'); explainTab=uitab(tabs,'Title','Decision path'); historyTab=uitab(tabs,'Title','Alert history');
og=uigridlayout(overview,[3 1],'RowHeight',{180,'1x',125},'Padding',[6 6 6 6],'RowSpacing',7);
summary=uigridlayout(og,[2 3],'RowHeight',{64,94},'ColumnWidth',{'1x','1x','1x'},'Padding',[3 3 3 3]); summary.Layout.Row=1;
predictionLabel=uilabel(summary,'Text','No prediction','FontSize',20,'FontWeight','bold','FontColor',ink); predictionLabel.Layout.Row=1; predictionLabel.Layout.Column=1;
scoreLabel=uilabel(summary,'Text','Scores unavailable','WordWrap','on','FontColor',ink); scoreLabel.Layout.Row=1; scoreLabel.Layout.Column=2;
anomalyCount=uilabel(summary,'Text','Anomalies: unavailable','FontWeight','bold','FontColor',ink); anomalyCount.Layout.Row=1; anomalyCount.Layout.Column=3;
scoreAxes=uiaxes(summary); scoreAxes.Layout.Row=2; scoreAxes.Layout.Column=[1 2];
barHandle=bar(scoreAxes,1:2,[NaN NaN]); xticks(scoreAxes,1:2); xticklabels(scoreAxes,{'Class 0','Class 1'});
title(scoreAxes,'Uncalibrated model outputs','Color',ink); scoreAxes.Color=panelColor; scoreAxes.XColor=ink; scoreAxes.YColor=ink; scoreAxes.GridColor=muted; grid(scoreAxes,'on');
modelLabel=uilabel(summary,'Text','Model: Decision Tree','WordWrap','on','FontColor',ink); modelLabel.Layout.Row=2; modelLabel.Layout.Column=3;
sensorTable=uitable(og,'ColumnName',{'Sensor','Raw reading','Lower ref.','Upper ref.','Status','Suggested inspection area'}, ...
    'ColumnWidth',{180,100,100,100,115,190},'BackgroundColor',[0.12 0.13 0.15],'ForegroundColor',ink); sensorTable.Layout.Row=2;
explanation=uitextarea(og,'Editable','off','WordWrap','on','Value',{'No analysis yet.'},'BackgroundColor',panelColor,'FontColor',ink); explanation.Layout.Row=3;
eg=uigridlayout(explainTab,[2 1],'RowHeight',{'1x',130},'Padding',[6 6 6 6],'RowSpacing',6);
pathTable=uitable(eg,'ColumnName',{'Step','Node','Feature','Raw reading','Standardized reading','Operator','Std. threshold','Raw threshold','Branch','Next node'}, ...
    'ColumnWidth',{45,50,150,100,130,70,115,115,90,65},'BackgroundColor',[0.12 0.13 0.15],'ForegroundColor',ink); pathTable.Layout.Row=1;
detail=uitextarea(eg,'Editable','off','WordWrap','on','Value',{'Decision explanation appears after analysis.'},'BackgroundColor',panelColor,'FontColor',ink); detail.Layout.Row=2;
hg=uigridlayout(historyTab,[1 1],'Padding',[6 6 6 6]);
historyTable=uitable(hg,'ColumnName',{'Timestamp','Class','Anomalies','Abnormal sensors and directions','Announcement','Speech outcome'}, ...
    'ColumnWidth',{150,65,80,280,420,210},'BackgroundColor',[0.12 0.13 0.15],'ForegroundColor',ink);
manager=createVoiceAlertManager(speechBackend); voiceToggle.Value=manager.Enabled();
voiceStatus.Text=manager.Status(); result=[]; history=cell(0,6); closed=false;
fig.CloseRequestFcn=@closeDashboard;
app=struct('Figure',fig,'FeatureNames',{names},'DisplayNames',{labels},'Inputs',inputs, ...
    'Analyze',@analyze,'LoadCaseA',@()loadCase([800,3.3,6.6,2.3,77.6,78.4]), ...
    'LoadCaseB',@()loadCase([1000,6.6,12,5,90,100]),'Reset',@reset,'Close',@closeDashboard, ...
    'Result',@getResult,'SensorTable',sensorTable,'PathTable',pathTable,'PredictionLabel',predictionLabel, ...
    'ScoreLabel',scoreLabel,'AnomalyCountLabel',anomalyCount,'ExplanationArea',explanation, ...
    'DecisionExplanationArea',detail,'VoiceStatusLabel',voiceStatus,'VoiceToggle',voiceToggle, ...
    'ReplayButton',replayButton,'StopButton',stopButton,'AlertHistoryTable',historyTable, ...
    'History',@getHistory,'VoiceManager',manager,'Tabs',tabs,'AnalyzeButton',analyzeButton);
clearDisplay('Enter readings, then select Analyze Engine.');
fig.Visible=visibility;
    function onEdited(~,~)
        if ~isempty(result)
            manager.ClearCurrent(); clearDisplay('Inputs changed. Analyze again to refresh results.');
        end
    end
    function loadCase(reading)
        for q=1:6, inputs(q).Value=sprintf('%.17g',reading(q)); end
        analyze();
    end
    function analyze()
        clearDisplay('');
        try
            reading=readInputs();
            combined=explainEnginePrediction(reading,modelPath,referencePath);
        catch problem
            result=[];
            manager.ClearCurrent();
            setNeutralRows();
            if strcmp(problem.identifier,'EngineDashboard:InvalidInput'), explanation.Value={problem.message};
            else, explanation.Value={['Analysis failed: ' problem.message]}; end
            predictionLabel.Text='No prediction'; scoreLabel.Text='Scores unavailable'; anomalyCount.Text='Anomalies: unavailable';
            voiceStatus.Text=manager.Status(); return
        end
        result=combined; p=combined.prediction; a=combined.anomalyAnalysis; pathResult=combined.explainability.path;
        predictionLabel.Text=sprintf('Class %d',p.predictedClass);
        scoreLabel.Text=sprintf('Class 0: %.6f\nClass 1: %.6f\nUncalibrated model outputs',p.scores(1),p.scores(2));
        barHandle.YData=p.scores; title(scoreAxes,'Uncalibrated model outputs');
        anomalyCount.Text=sprintf('Statistical anomalies: %d / 6',a.totalAnomalies);
        rows=cell(6,6); abnormal={}; areas={};
        for q=1:6
            e=a.parameters(q); status=e.statisticalStatus;
            rows(q,:)={e.sensorName,sprintf('%.10g',e.rawInputReading),sprintf('%.10g',e.lowerReferenceBoundary), ...
                sprintf('%.10g',e.upperReferenceBoundary),status,e.suggestedInspectionArea};
            if e.statisticalAnomalyDetected
                abnormal{end+1}=sprintf('%s: %s, reading %.10g, threshold %.10g',e.sensorName,status,e.rawInputReading, ...
                    e.lowerReferenceBoundary+(strcmp(status,'HIGH')*(e.upperReferenceBoundary-e.lowerReferenceBoundary))); %#ok<AGROW>
                areas{end+1}=e.suggestedInspectionArea; %#ok<AGROW>
            end
        end
        sensorTable.Data=rows; rowColors=zeros(6,3); textColors=zeros(6,3);
        for q=1:6
            status=a.parameters(q).statisticalStatus;
            switch status
                case 'WITHIN_RANGE', rowColors(q,:)=[0.086 0.239 0.169]; textColors(q,:)=[0.95 0.97 0.98];
                case 'HIGH', rowColors(q,:)=[0.298 0.114 0.141]; textColors(q,:)=[1.0 0.80 0.80];
                case 'LOW', rowColors(q,:)=[0.286 0.208 0.067]; textColors(q,:)=[1.0 0.89 0.65];
                otherwise, rowColors(q,:)=[0.188 0.188 0.188]; textColors(q,:)=[0.82 0.84 0.86];
            end
        end
        sensorTable.BackgroundColor=rowColors;
        for q=1:6
            addStyle(sensorTable,uistyle('BackgroundColor',rowColors(q,:),'FontColor',textColors(q,:)),'row',q);
        end
        if isempty(abnormal)
            explanation.Value={'All six readings are within their statistical reference ranges.', ...
                'No inspection areas were flagged by the statistical analysis.',a.interpretation};
        else
            uniqueAreas=unique(areas,'stable');
            if any(strcmp(uniqueAreas,'lubrication system')) && any(strcmp(uniqueAreas,'cooling system'))
                uniqueAreas(strcmp(uniqueAreas,'lubrication system') | strcmp(uniqueAreas,'cooling system'))=[];
                uniqueAreas=[{'lubrication and cooling systems'} uniqueAreas];
            end
            uniqueAreas=unique(uniqueAreas,'stable');
            explanation.Value=[{sprintf('%d abnormal sensor reading(s):',a.totalAnomalies)};abnormal(:); ...
                {['Suggested inspection areas: ' strjoin(uniqueAreas,', ') '.'];a.interpretation}];
        end
        steps=pathResult.decisionSteps; pathRows=cell(numel(steps),10);
        for q=1:numel(steps)
            s=steps(q); pathRows(q,:)={s.stepNumber,s.nodeIndex,s.humanReadableFeatureName, ...
                s.originalSensorReading,s.standardizedSensorReading,s.comparisonOperator, ...
                s.standardizedThreshold,s.rawEquivalentThreshold,s.selectedBranchDirection,s.nextNodeIndex};
        end
        pathTable.Data=pathRows;
        detailLines=cellstr(splitlines(string(combined.explainability.humanReadableExplanation.text)));
        detail.Value=detailLines(:);
        detail.Value=[detail.Value;{sprintf('Selected leaf: %d | Predicted Class: %d',pathResult.terminalLeafIndex,p.predictedClass)}; ...
            {['Anomalous and visited feature overlap: ' nameOrNone(combined.anomalousFeaturesAlsoVisited)]}; ...
            {'Overlap describes co-occurrence only and is not causal evidence.'}; ...
            {['Standardized comparisons are authoritative. ' strjoin(pathResult.uniqueFeaturesUsedAlongPath,', ')]}];
        outcome=manager.AnnounceAutomatic(a);
        recordHistory(p,a,outcome);
        voiceStatus.Text=manager.Status();
    end
    function reading=readInputs()
        reading=zeros(1,6);
        for q=1:6
            value=strtrim(inputs(q).Value); parsed=str2double(value);
            if isempty(regexp(value,'^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$','once')) || ...
                    ~isreal(parsed) || ~isfinite(parsed)
                error('EngineDashboard:InvalidInput','%s: enter one finite real number.',labels{q});
            end
            reading(q)=parsed;
        end
    end
    function clearDisplay(message)
        result=[]; predictionLabel.Text='No prediction'; scoreLabel.Text='Scores unavailable';
        anomalyCount.Text='Anomalies: unavailable'; barHandle.YData=[NaN NaN]; sensorTable.Data=cell(0,6);
        pathTable.Data=cell(0,10); detail.Value={'No current decision path.'}; explanation.Value={message}; setNeutralRows();
    end
    function setNeutralRows()
        if isempty(sensorTable.Data)
            rows=cell(6,6); for q=1:6, rows(q,:)={labels{q},'—',sprintf('%.10g',reference.lowerBoundary(q)), ...
                sprintf('%.10g',reference.upperBoundary(q)),'UNANALYZED',''}; end
            sensorTable.Data=rows; sensorTable.BackgroundColor=repmat([0.188 0.188 0.188],6,1);
            neutralStyle=uistyle('BackgroundColor',[0.188 0.188 0.188],'FontColor',[0.82 0.84 0.86]);
            for q=1:6, addStyle(sensorTable,neutralStyle,'row',q); end
        end
    end
    function reset()
        manager.Stop(); manager.ClearCurrent(); for q=1:6, inputs(q).Value=''; end
        clearDisplay('Enter readings, then select Analyze Engine.'); voiceStatus.Text=manager.Status();
    end
    function voiceChanged(src,~), manager.SetEnabled(src.Value); voiceStatus.Text=manager.Status(); end
    function replay(), outcome=manager.Replay(); recordSpeechOutcome(outcome); voiceStatus.Text=manager.Status(); end
    function stopSpeech(), manager.Stop(); recordSpeechOutcome('cancelled'); voiceStatus.Text=manager.Status(); end
    function recordHistory(p,a,outcome)
        bad=a.parameters([a.parameters.statisticalAnomalyDetected]);
        descriptions=arrayfun(@(e)[e.sensorName ' ' e.statisticalStatus],bad,'UniformOutput',false);
        msg=buildVoiceAlertMessage(a); if isempty(msg), msg=''; end
        stamp=char(datetime('now','Format','yyyy-MM-dd HH:mm:ss'));
        history(end+1,:)={stamp,p.predictedClass,a.totalAnomalies,strjoin(descriptions,', '),msg,outcome};
        if size(history,1)>100, history=history(end-99:end,:); end
        historyTable.Data=history;
    end
    function recordSpeechOutcome(outcome)
        if ~isempty(history) && size(history,1)>0, history{end,6}=outcome; historyTable.Data=history; end
    end
    function value=getResult(), value=result; end
    function value=getHistory(), value=history; end
    function closeDashboard()
        if closed, return; end; closed=true; manager.Close();
        if isvalid(fig), delete(fig); end
    end
end
function value=nameOrNone(names)
if isempty(names), value='(none)'; else, value=strjoin(names,', '); end
end
