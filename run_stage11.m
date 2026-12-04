function summary=run_stage11(configuration,realTime)
%RUN_STAGE11 Automatic virtual sensor monitoring; readings are synthetic.
if nargin<1, configuration=struct(); end, if nargin<2, realTime=false; end
root=fileparts(mfilename('fullpath')); addpath(fullfile(root,'src','simulation'),fullfile(root,'src','inference'), ...
    fullfile(root,'src','preprocessing'),fullfile(root,'src','anomaly'),fullfile(root,'src','explainability'),fullfile(root,'src','alerts'));
if realTime, mode='timer'; else, mode='sync'; end
printCallback=@(r) printSample(r); controller=createSimulationController(configuration,printCallback,mode); cleanup=onCleanup(@() controller.Cleanup());
if realTime, controller.Start(); while strcmp(controller.State(),'running')||strcmp(controller.State(),'paused'), pause(0.1); end
else, controller.RunSynchronously(); end
results=controller.Results(); errors=controller.Errors(); summary=summarize(results,errors);
fprintf('\nStage 11 summary\nSamples processed: %d\nSamples with anomalies: %d\nSamples within reference ranges: %d\n', ...
    summary.totalSamples,summary.samplesWithAnomalies,summary.samplesWithinReferenceRanges);
disp(summary.highCounts); disp(summary.lowCounts); disp(summary.predictionClassDistribution);
fprintf('Scenario coverage: %s\nSimulation errors: %d\n',strjoin(summary.scenarios,', '),numel(errors));
end
function printSample(r)
fprintf('%6.1fs | %-17s | Class %g | %d anomalies | %s | areas: %s\n',r.simulationTimeSeconds,r.scenario,r.predictedClass, ...
    r.totalAnomalyCount,formatNames(r),strjoin(r.suggestedInspectionAreas,', '));
end
function s=formatNames(r)
parts=cell(1,numel(r.abnormalSensorNames)); for k=1:numel(parts), parts{k}=[r.abnormalSensorNames{k} ' ' r.anomalyDirections{k}]; end
if isempty(parts), s='none'; else, s=strjoin(parts,', '); end
end
function summary=summarize(results,errors)
n=numel(results); high=zeros(1,6); low=zeros(1,6); features={'engine_rpm','lub_oil_pressure','fuel_pressure','coolant_pressure','lub_oil_temp','coolant_temp'}; classes=[]; scenarios={}; anomalous=0;
for k=1:n, r=results{k}; anomalous=anomalous+(r.totalAnomalyCount>0); classes(end+1)=r.predictedClass; scenarios{end+1}=r.scenario; %#ok<AGROW>
    for j=1:6, high(j)=high(j)+strcmp(r.individualAnomalyStatuses{j},'HIGH'); low(j)=low(j)+strcmp(r.individualAnomalyStatuses{j},'LOW'); end
end
summary=struct('totalSamples',n,'samplesWithAnomalies',anomalous,'samplesWithinReferenceRanges',n-anomalous, ...
    'highCounts',array2table(high,'VariableNames',features),'lowCounts',array2table(low,'VariableNames',features), ...
    'scenarios',{unique(scenarios,'stable')},'predictionClassDistribution',tabulate(classes),'errors',{errors});
end
