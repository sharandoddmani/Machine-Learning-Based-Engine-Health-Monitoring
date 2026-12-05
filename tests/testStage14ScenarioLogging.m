function tests=testStage14ScenarioLogging
tests=functiontests(localfunctions);
end
function setupOnce(tc)
root=fileparts(fileparts(mfilename('fullpath')));
originalPath=path;
addpath(root);
addpath(genpath(fullfile(root,'src')));
tc.TestData.root=root;
tc.addTeardown(@()path(originalPath));
end
function testStage14Initialization(tc)
ref=loadSensorReferenceRanges(fullfile(tc.TestData.root,'data','processed','sensor_reference_ranges.mat'));
sim=createVirtualSensorSimulator(ref,struct('durationSeconds',4,'samplingInterval',1,'scenario','within_reference'));
verifyEqual(tc,sim.sampleCount,4); verifyTrue(tc,all(isfinite(sim.readings(:))));
end
function testAllInjectionChoicesAndSeverityScales(tc)
ref=loadSensorReferenceRanges(fullfile(tc.TestData.root,'data','processed','sensor_reference_ranges.mat'));
base=(ref.lowerBoundary+ref.upperBoundary)/2;
for scenario={'cooling','lubrication','fuel_low','fuel_high','engine_speed_low','engine_speed_high','multiple'}
 for severity={'Mild','Moderate','Severe'}
  x=applyScenarioInjection(base,scenario{1},severity{1},ref);
  verifyTrue(tc,all(isfinite(x))); verifyNotEqual(tc,x,base);
 end
end
end
function testSeverityNumericalDefinitions(tc)
ref=loadSensorReferenceRanges(fullfile(tc.TestData.root,'data','processed','sensor_reference_ranges.mat'));
base=(ref.lowerBoundary+ref.upperBoundary)/2; x1=applyScenarioInjection(base,'fuel_high','Mild',ref); x2=applyScenarioInjection(base,'fuel_high','Moderate',ref); x3=applyScenarioInjection(base,'fuel_high','Severe',ref);
verifyEqual(tc,x1(3)-ref.upperBoundary(3),.25*(ref.upperBoundary(3)-ref.lowerBoundary(3)),'AbsTol',1e-12);
verifyEqual(tc,x2(3)-ref.upperBoundary(3),.5*(ref.upperBoundary(3)-ref.lowerBoundary(3)),'AbsTol',1e-12);
verifyEqual(tc,x3(3)-ref.upperBoundary(3),ref.upperBoundary(3)-ref.lowerBoundary(3),'AbsTol',1e-12);
end
function testCSVPrecisionAndUniqueSessions(tc)
folder=tempname; g=onCleanup(@()rmdir(folder,'s'));
a=createStage14SessionLogger(folder); b=createStage14SessionLogger(folder); verifyNotEqual(tc,a.SessionId,b.SessionId); verifyNotEqual(tc,a.Folder,b.Folder);
end
function testRepeatedRecordedSessionsUseUniqueDirectories(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); folders=cell(1,2);
for n=1:2
    c=makeCan(tc,1); c.Start(); logger=createStage14SessionLogger(out); item=c.Step();
    logger.Append(item,c.Counters());
    logger.Close('completed',c.Counters(),c.Configuration,c.Events(),c.TransportErrors());
    folders{n}=logger.Folder;
    verifyEqual(tc,height(readtable(fullfile(folders{n},'sensor_data.csv'))),1);
    c.Cleanup();
end
verifyNotEqual(tc,folders{1},folders{2});
end
function testInjectionDurationRecoveryAndEvents(tc)
c=makeCan(tc); c.Start(); c.Inject('cooling','Moderate',2); a=c.Step(); b=c.Step(); d=c.Step();
verifyTrue(tc,a.injectionActive); verifyTrue(tc,b.injectionActive); verifyFalse(tc,d.injectionActive);
events=c.Events(); verifyEqual(tc,{events.event},{'injection_start','automatic_recovery'});
end
function testManualInjectionCancellation(tc)
c=makeCan(tc); c.Start(); c.Inject('fuel_high','Mild',8); c.Step(); c.ClearInjection();
status=c.InjectionStatus(); events=c.Events(); verifyFalse(tc,status.active); verifyEqual(tc,events(end).event,'manual_cancellation');
end
function testOverlappingInjectionReplacement(tc)
c=makeCan(tc); c.Start(); c.Inject('cooling','Mild',8); c.Step(); c.Inject('lubrication','Severe',2);
events=c.Events(); verifyEqual(tc,events(2).event,'replaced_by_new_injection'); verifyEqual(tc,events(3).scenario,'lubrication');
end
function testPauseResumeInjectionTimeline(tc)
c=makeCan(tc); c.Start(); c.Inject('engine_speed_low','Moderate',2); c.Pause(); verifyEqual(tc,c.State(),'paused'); c.Resume();
a=c.Step(); b=c.Step(); d=c.Step(); verifyTrue(tc,a.injectionActive); verifyTrue(tc,b.injectionActive); verifyFalse(tc,d.injectionActive);
end
function testSessionCSVSchemaAndExactRows(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); c=makeCan(tc); c.Start(); logger=createStage14SessionLogger(out); item=c.Step(); logger.Append(item,c.Counters());
verifyError(tc,@()logger.Append(item,c.Counters()),'Stage14:DuplicateLoggedSample');
logger.Close('interrupted',c.Counters(),c.Configuration,c.Events(),c.TransportErrors()); t=readtable(fullfile(logger.Folder,'sensor_data.csv'));
expectedNames={'session_id','timestamp_utc','simulation_elapsed_seconds','sample_sequence_number','active_scenario','injection_scenario','injection_active','injection_severity', ...
    'engine_rpm','lub_oil_pressure','fuel_pressure','coolant_pressure','lub_oil_temp','coolant_temp','predicted_class','class_0_score','class_1_score', ...
    'engine_rpm_reference_status','lub_oil_pressure_reference_status','fuel_pressure_reference_status','coolant_pressure_reference_status','lub_oil_temp_reference_status','coolant_temp_reference_status', ...
    'total_anomaly_count','transmitted_can_frame_count','received_can_frame_count','reconstructed_sample_count','transport_error_count','incomplete_sample_count','unexpected_duplicate_count','ml_inference_error_count'};
verifyEqual(tc,height(t),1); verifyEqual(tc,t.Properties.VariableNames,expectedNames);
roundTrip=[t.engine_rpm(1),t.lub_oil_pressure(1),t.fuel_pressure(1),t.coolant_pressure(1),t.lub_oil_temp(1),t.coolant_temp(1)];
verifyEqual(tc,roundTrip,item.reconstructedReading,'AbsTol',0);
verifyEqual(tc,t.class_0_score(1),item.class0Score,'AbsTol',0);
verifyEqual(tc,t.class_1_score(1),item.class1Score,'AbsTol',0);
verifyTrue(tc,isfile(fullfile(logger.Folder,'alert_history.csv'))); verifyTrue(tc,isfile(fullfile(logger.Folder,'scenario_events.csv'))); verifyTrue(tc,isfile(fullfile(logger.Folder,'session_summary.txt')));
precisionLogger=createStage14SessionLogger(out);
precisionValues=[eps(1),realmin,-pi,realmax,-realmax/2,1e-200];
precisionItem=struct('timestamp',datetime('now','TimeZone','UTC'),'simulationTimeSeconds',1/3, ...
    'sequenceNumber',1,'scenario','within_reference','injectionScenario','','injectionActive',false, ...
    'injectionSeverity','','reconstructedReading',precisionValues,'predictedClass',1, ...
    'class0Score',0.12345678901234567,'class1Score',0.87654321098765432, ...
    'individualAnomalyStatuses',{repmat({'WITHIN_RANGE'},1,6)},'totalAnomalyCount',0);
precisionCounters=struct('generatedSamples',1,'reconstructedSamples',1,'successfullyInferredSamples',1, ...
    'transmittedFrames',7,'receivedFrames',7,'transportErrors',0,'incompleteSamples',0, ...
    'unexpectedDuplicates',0,'mlInferenceErrors',0);
precisionConfiguration=struct('plannedSampleCount',1,'samplingInterval',1);
precisionLogger.Append(precisionItem,precisionCounters);
precisionLogger.Close('completed',precisionCounters,precisionConfiguration,struct([]),struct([]));
precisionTable=readtable(fullfile(precisionLogger.Folder,'sensor_data.csv'));
precisionRoundTrip=[precisionTable.engine_rpm(1),precisionTable.lub_oil_pressure(1), ...
    precisionTable.fuel_pressure(1),precisionTable.coolant_pressure(1), ...
    precisionTable.lub_oil_temp(1),precisionTable.coolant_temp(1)];
verifyEqual(tc,precisionRoundTrip,precisionValues,'AbsTol',0);
verifyEqual(tc,precisionTable.class_0_score(1),precisionItem.class0Score,'AbsTol',0);
verifyEqual(tc,precisionTable.class_1_score(1),precisionItem.class1Score,'AbsTol',0);
rawCSV=fileread(fullfile(precisionLogger.Folder,'sensor_data.csv'));
for value=[precisionValues,precisionItem.class0Score,precisionItem.class1Score]
    verifyTrue(tc,contains(rawCSV,sprintf('%.17g',value)));
end
end
function testAlertAndScenarioEventExports(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); c=makeCan(tc,3); c.Start(); logger=createStage14SessionLogger(out);
c.Inject('fuel_high','Severe',2); item=c.Step(); logger.Append(item,c.Counters()); logger.AddAlert(item); c.ClearInjection();
logger.Close('interrupted',c.Counters(),c.Configuration,c.Events(),c.TransportErrors());
alerts=readtable(fullfile(logger.Folder,'alert_history.csv')); events=readtable(fullfile(logger.Folder,'scenario_events.csv'));
verifyEqual(tc,height(alerts),1); verifyEqual(tc,string(alerts.alert_category(1)),"statistical_sensor_anomaly");
verifyEqual(tc,height(events),2); verifyEqual(tc,string(events.event(1)),"injection_start"); verifyEqual(tc,string(events.event(2)),"manual_cancellation");
end
function testInterruptedSummaryUsesActualCounts(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); c=makeCan(tc,6); c.Start(); logger=createStage14SessionLogger(out);
item=c.Step(); logger.Append(item,c.Counters()); counters=c.Counters(); configuration=c.Configuration;
logger.Close('interrupted',counters,configuration,c.Events(),c.TransportErrors());
summary=fileread(fullfile(logger.Folder,'session_summary.txt'));
verifyTrue(tc,contains(summary,'Planned samples: 6'));
verifyTrue(tc,contains(summary,'Generated samples: 1'));
verifyTrue(tc,contains(summary,'Reconstructed samples: 1'));
verifyTrue(tc,contains(summary,'Successfully inferred samples: 1'));
verifyTrue(tc,contains(summary,'Logged samples: 1'));
end
function testCompletedSummaryCounts(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); c=makeCan(tc,3); c.Start(); logger=createStage14SessionLogger(out);
for n=1:3
    item=c.Step(); logger.Append(item,c.Counters());
end
logger.Close('completed',c.Counters(),c.Configuration,c.Events(),c.TransportErrors());
summary=fileread(fullfile(logger.Folder,'session_summary.txt'));
records=readtable(fullfile(logger.Folder,'sensor_data.csv'));
verifyEqual(tc,height(records),3);
verifyTrue(tc,contains(summary,'Generated samples: 3'));
verifyTrue(tc,contains(summary,'Successfully inferred samples: 3'));
verifyTrue(tc,contains(summary,'Logged samples: 3'));
end
function testEmptySessionSummary(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); logger=createStage14SessionLogger(out);
counters=struct('generatedSamples',0,'reconstructedSamples',0,'successfullyInferredSamples',0, ...
    'transmittedFrames',0,'receivedFrames',0,'transportErrors',0,'incompleteSamples',0, ...
    'unexpectedDuplicates',0,'mlInferenceErrors',0);
configuration=struct('plannedSampleCount',0,'samplingInterval',1);
logger.Close('stopped',counters,configuration,struct([]),struct([]));
summary=fileread(fullfile(logger.Folder,'session_summary.txt'));
verifyTrue(tc,contains(summary,'Generated samples: 0'));
verifyTrue(tc,contains(summary,'Reconstructed samples: 0'));
verifyTrue(tc,contains(summary,'Logged samples: 0'));
failedLogger=createStage14SessionLogger(out);
failedLogger.Close('failed',counters,configuration,struct([]),struct([]));
failedSummary=fileread(fullfile(failedLogger.Folder,'session_summary.txt'));
verifyTrue(tc,contains(failedSummary,'Status: failed'));
end
function testResetSessionSummaryPreservesCounts(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); c=makeCan(tc,6); c.Start(); logger=createStage14SessionLogger(out);
item=c.Step(); logger.Append(item,c.Counters()); c.Cleanup();
logger.Close('reset',c.Counters(),c.Configuration,c.Events(),c.TransportErrors());
summary=fileread(fullfile(logger.Folder,'session_summary.txt'));
verifyTrue(tc,contains(summary,'Generated samples: 1'));
verifyTrue(tc,contains(summary,'Reconstructed samples: 1'));
verifyTrue(tc,contains(summary,'Successfully inferred samples: 1'));
verifyTrue(tc,contains(summary,'Status: reset'));
end
function testFailedSummaryPreservesCSVAndCanRetry(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); c=makeCan(tc); c.Start(); logger=createStage14SessionLogger(out);
item=c.Step(); logger.Append(item,c.Counters());
verifyError(tc,@()logger.Close('interrupted',struct(),c.Configuration,c.Events(),c.TransportErrors()),'Stage14:LoggerContract');
sensorFile=fullfile(logger.Folder,'sensor_data.csv');
verifyTrue(tc,isfile(sensorFile)); verifyEqual(tc,height(readtable(sensorFile)),1);
logger.Close('interrupted',c.Counters(),c.Configuration,c.Events(),c.TransportErrors());
verifyEqual(tc,height(readtable(sensorFile)),1);
end
function testSummaryWriteFailurePreservesRecords(tc)
out=tempname; g=onCleanup(@()rmdir(out,'s')); c=makeCan(tc); c.Start(); logger=createStage14SessionLogger(out);
item=c.Step(); logger.Append(item,c.Counters()); summaryPath=fullfile(logger.Folder,'session_summary.txt'); mkdir(summaryPath);
verifyError(tc,@()logger.Close('interrupted',c.Counters(),c.Configuration,c.Events(),c.TransportErrors()),'Stage14:LoggingWrite');
verifyEqual(tc,height(readtable(fullfile(logger.Folder,'sensor_data.csv'))),1);
rmdir(summaryPath,'s');
logger.Close('interrupted',c.Counters(),c.Configuration,c.Events(),c.TransportErrors());
verifyEqual(tc,height(readtable(fullfile(logger.Folder,'sensor_data.csv'))),1);
end
function testUnwritableSessionRootFailsExplicitly(tc)
blocker=tempname; fid=fopen(blocker,'w'); fclose(fid); cleanup=onCleanup(@()delete(blocker));
verifyError(tc,@()createStage14SessionLogger(fullfile(blocker,'sessions')),'Stage14:LoggingDirectory');
end
function testDefaultMixedScenarioRegression(tc)
assumeTrue(tc,exist('canChannel','file')==2,'Genuine Virtual 1 requires Vehicle Network Toolbox.');
s=run_stage13_demo(); verifyEqual(tc,s.generatedSamples,60); verifyEqual(tc,s.reconstructedSamples,60); verifyEqual(tc,s.transmittedFrames,420); verifyEqual(tc,s.receivedFrames,420); verifyEqual(tc,s.anomalousSamples,32); verifyEqual(tc,s.withinReferenceSamples,28);
end
function testGenuineVirtualCANInjectionRoundTrip(tc)
assumeTrue(tc,exist('canChannel','file')==2,'Genuine Virtual 1 requires Vehicle Network Toolbox.');
root=tc.TestData.root; cfg=struct('durationSeconds',5,'samplingInterval',1,'scenario','within_reference','executionMode','manual');
c=createStage13AutomaticController(cfg); guard=onCleanup(@()c.Cleanup()); c.Start(); c.Inject('fuel_high','Severe',2);
first=c.Step(); second=c.Step(); verifyEqual(tc,first.reconstructedReading,first.generatedReading,'AbsTol',0); verifyEqual(tc,second.reconstructedReading,second.generatedReading,'AbsTol',0);
verifyEqual(tc,c.Counters().transmittedFrames,14); verifyEqual(tc,c.Counters().receivedFrames,14);
direct=explainEnginePrediction(first.reconstructedReading,fullfile(root,'data','processed','final_engine_model.mat'),fullfile(root,'data','processed','sensor_reference_ranges.mat'));
verifyEqual(tc,first.predictedClass,direct.prediction.predictedClass); verifyEqual(tc,first.totalAnomalyCount,direct.anomalyAnalysis.totalAnomalies);
end
function testEveryScenarioAndSeverityOverGenuineCAN(tc)
assumeTrue(tc,exist('canChannel','file')==2,'Genuine Virtual 1 requires Vehicle Network Toolbox.');
ref=loadSensorReferenceRanges(fullfile(tc.TestData.root,'data','processed','sensor_reference_ranges.mat'));
out=tempname; g=onCleanup(@()rmdir(out,'s')); logger=createStage14SessionLogger(out);
c=makeCan(tc,21);
scenarios={'cooling','lubrication','fuel_low','fuel_high','engine_speed_low','engine_speed_high','multiple'};
severities={'Mild','Moderate','Severe'}; c.Start(); loggedItems=cell(21,1); row=0;
for a=1:numel(scenarios)
 for b=1:numel(severities)
  c.Inject(scenarios{a},severities{b},1); item=c.Step();
  row=row+1; loggedItems{row}=item; logger.Append(item,c.Counters());
  expected=applyScenarioInjection(item.generatedReading,scenarios{a},severities{b},ref);
  verifyTrue(tc,item.injectionActive); verifyEqual(tc,item.injectionScenario,scenarios{a});
  verifyEqual(tc,item.generatedReading,expected,'AbsTol',0); verifyEqual(tc,item.reconstructedReading,expected,'AbsTol',0);
  direct=explainEnginePrediction(expected,fullfile(tc.TestData.root,'data','processed','final_engine_model.mat'),fullfile(tc.TestData.root,'data','processed','sensor_reference_ranges.mat'));
  verifyEqual(tc,item.predictedClass,direct.prediction.predictedClass); verifyEqual(tc,item.totalAnomalyCount,direct.anomalyAnalysis.totalAnomalies);
 end
end
verifyEqual(tc,c.Counters().transmittedFrames,147); verifyEqual(tc,c.Counters().receivedFrames,147);
c.Stop(); logger.Close('completed',c.Counters(),c.Configuration,c.Events(),c.TransportErrors());
% Release the controller's captured transport handles before the next test
% opens Virtual 1. The registered teardown remains a fallback on failures.
c.Cleanup();
records=readtable(fullfile(logger.Folder,'sensor_data.csv')); verifyEqual(tc,height(records),21);
for k=1:21
    item=loggedItems{k};
    actual=[records.engine_rpm(k),records.lub_oil_pressure(k),records.fuel_pressure(k), ...
        records.coolant_pressure(k),records.lub_oil_temp(k),records.coolant_temp(k)];
    verifyEqual(tc,actual,item.reconstructedReading,'AbsTol',0);
    verifyEqual(tc,records.class_0_score(k),item.class0Score,'AbsTol',0);
    verifyEqual(tc,records.class_1_score(k),item.class1Score,'AbsTol',0);
end
end
function testDashboardGraphHistoryAndLoggedCountAfterCompletion(tc)
assumeTrue(tc,usejava('awt')&&exist('canChannel','file')==2,'Desktop and genuine Virtual 1 CAN are required.');
out=tempname; app=run_stage13('off'); drawnow; tc.addTeardown(@()closeDashboardAndFolder(app,out));
app.AutomaticDuration.Value=2; app.AutomaticSamplingInterval.Value=0.25;
app.LoggingCheckbox.Value=true; app.OutputDirectory.Value=out;
app.StartAutomaticManual();
dashboardController=app.AutomaticController();
verifyEqual(tc,dashboardController.Configuration.durationSeconds,2);
verifyEqual(tc,dashboardController.Configuration.samplingInterval,0.25);
verifyEqual(tc,dashboardController.Configuration.plannedSampleCount,8);
stepDashboardToCompletion(dashboardController);
history=app.AutomaticHistory(); expectedTime=(0:7)*0.25;
for q=1:6
    verifyEqual(tc,history.time{q},expectedTime,'AbsTol',1e-12);
    verifyEqual(tc,numel(history.reading{q}),8);
    verifyEqual(tc,app.AutomaticGraphLines(q).XData,expectedTime,'AbsTol',1e-12);
    verifyEqual(tc,app.AutomaticGraphLines(q).YData,history.reading{q},'AbsTol',0);
    xLimits=app.AutomaticGraphAxes(q).XLim;
    verifyTrue(tc,all(isfinite(xLimits))); verifyGreaterThan(tc,diff(xLimits),0);
    verifyEqual(tc,xLimits,[expectedTime(1) expectedTime(end)],'AbsTol',1e-12);
end
verifyGreaterThan(tc,max(history.reading{3})-min(history.reading{3}),0);
verifyEqual(tc,app.RecordedSamplesLabel.Text,'Recorded samples: 8');
verifyEqual(tc,char(app.InjectButton.Enable),'off');
verifyEqual(tc,char(app.ClearInjectionButton.Enable),'off');
files=dir(fullfile(out,'session_*')); verifyNumElements(tc,files,1);
sessionFolder=fullfile(out,files(1).name); sensorFile=fullfile(sessionFolder,'sensor_data.csv');
sensorData=readtable(sensorFile); verifyEqual(tc,height(sensorData),8);
summary=fileread(fullfile(sessionFolder,'session_summary.txt')); verifyTrue(tc,contains(summary,'Logged samples: 8'));
app.ExportAction(); verifyEqual(tc,app.RecordedSamplesLabel.Text,'Recorded samples: 8');
verifyEqual(tc,height(readtable(sensorFile)),8);
app.StopAutomatic();
dashboardController.Cleanup();
app.Close();
end
function testDashboardDisabledLoggingReportsZero(tc)
assumeTrue(tc,usejava('awt')&&exist('canChannel','file')==2,'Desktop and genuine Virtual 1 CAN are required.');
out=tempname; app=run_stage13('off'); drawnow; tc.addTeardown(@()closeDashboardAndFolder(app,out));
app.AutomaticDuration.Value=2; app.AutomaticSamplingInterval.Value=1;
app.LoggingCheckbox.Value=false; app.OutputDirectory.Value=out; app.StartAutomaticManual();
dashboardController=app.AutomaticController();
verifyEqual(tc,dashboardController.Configuration.plannedSampleCount,2);
stepDashboardToCompletion(dashboardController);
verifyEqual(tc,app.RecordedSamplesLabel.Text,'Recorded samples: 0');
verifyEqual(tc,app.LoggingStatusLabel.Text,'Logging disabled');
verifyFalse(tc,isfolder(out));
app.StopAutomatic();
end
function testDashboardInjectionControlsFollowLifecycle(tc)
assumeTrue(tc,usejava('awt')&&exist('canChannel','file')==2,'Desktop and genuine Virtual 1 CAN are required.');
app=run_stage13('off'); drawnow; tc.addTeardown(@()app.Close());
verifyEqual(tc,char(app.InjectButton.Enable),'off'); verifyEqual(tc,char(app.ClearInjectionButton.Enable),'off');
app.AutomaticDuration.Value=5; app.AutomaticSamplingInterval.Value=0.2; app.StartAutomaticManual();
verifyEqual(tc,char(app.InjectButton.Enable),'on'); verifyEqual(tc,char(app.ClearInjectionButton.Enable),'off');
app.PauseAutomatic(); verifyEqual(tc,char(app.InjectButton.Enable),'on');
dashboardController=app.AutomaticController(); verifyTrue(tc,isstruct(dashboardController));
app.InjectAction(); injectionStatus=dashboardController.InjectionStatus();
verifyTrue(tc,isstruct(injectionStatus)); verifyTrue(tc,injectionStatus.active);
verifyEqual(tc,char(app.ClearInjectionButton.Enable),'on');
app.ClearInjectionAction(); injectionStatus=dashboardController.InjectionStatus();
verifyFalse(tc,injectionStatus.active);
verifyEqual(tc,char(app.ClearInjectionButton.Enable),'off');
verifyError(tc,@()dashboardController.Inject('unsupported','Mild',1),'Stage14:Scenario');
app.ResumeAutomatic(); verifyEqual(tc,char(app.InjectButton.Enable),'on');
dashboardController.Step(); app.StopAutomatic();
verifyEqual(tc,char(app.InjectButton.Enable),'off'); verifyEqual(tc,char(app.ClearInjectionButton.Enable),'off');
app.InjectAction(); injectionStatus=dashboardController.InjectionStatus(); verifyFalse(tc,injectionStatus.active);
app.ResetAutomatic(); verifyEqual(tc,char(app.InjectButton.Enable),'off'); verifyEqual(tc,char(app.ClearInjectionButton.Enable),'off');
end
function testDashboardTimerCompletesNaturally(tc)
assumeTrue(tc,usejava('awt')&&exist('canChannel','file')==2,'Desktop and genuine Virtual 1 CAN are required.');
app=run_stage13('off'); drawnow; tc.addTeardown(@()app.Close());
app.AutomaticDuration.Value=1; app.AutomaticSamplingInterval.Value=1;
app.StartAutomatic(); waitForDashboardStop(app,8);
dashboardController=app.AutomaticController(); counters=dashboardController.Counters();
verifyEqual(tc,dashboardController.State(),'stopped'); verifyEqual(tc,dashboardController.TimerStatus(),'off');
verifyEqual(tc,counters.generatedSamples,1); verifyEqual(tc,counters.reconstructedSamples,1);
verifyEqual(tc,counters.transmittedFrames,7); verifyEqual(tc,counters.receivedFrames,7);
lastError=dashboardController.LastCallbackError();
verifyEqual(tc,lastError.identifier,''); verifyEqual(tc,lastError.message,'');
verifyEqual(tc,char(app.InjectButton.Enable),'off'); verifyEqual(tc,char(app.ClearInjectionButton.Enable),'off');
end
function stepDashboardToCompletion(controller)
while controller.Counters().currentSequence<controller.Configuration.plannedSampleCount
    try
        controller.Step();
    catch problem
        counters=controller.Counters();
        wrapped=MException('Stage14:DashboardStep', ...
            'Manual dashboard CAN step failed at sequence %d: generated=%d, reconstructed=%d, TX=%d, RX=%d, transportErrors=%d.', ...
            counters.currentSequence,counters.generatedSamples,counters.reconstructedSamples, ...
            counters.transmittedFrames,counters.receivedFrames,counters.transportErrors);
        wrapped=addCause(wrapped,problem);
        throw(wrapped);
    end
end
end
function waitForDashboardStop(app,timeoutSeconds)
started=tic;
while toc(started)<timeoutSeconds
    drawnow;
    controller=app.AutomaticController();
    if ~isempty(controller)&&strcmp(controller.State(),'stopped')
        return;
    end
    pause(0.02);
end
controller=app.AutomaticController();
if isempty(controller)
    error('Stage14:DashboardTimeout', ...
        'Dashboard timed out before controller creation; displayed=%s, CAN=%s.', ...
        app.DisplayedStateLabel.Text,app.CANStatusLabel.Text);
end
counters=controller.Counters(); configuration=controller.Configuration;
lastError=controller.LastCallbackError(); transportErrors=controller.TransportErrors();
error('Stage14:DashboardTimeout', ...
    ['Dashboard timed out: controller=%s, displayed=%s, generated=%d, reconstructed=%d, ' ...
    'planned=%d, timer=%s, transportErrors=%d (records=%d), inferenceErrors=%d, callbackError=%s: %s, ' ...
    'CAN=%s, stats=%s'],controller.State(),app.DisplayedStateLabel.Text, ...
    counters.generatedSamples,counters.reconstructedSamples,configuration.plannedSampleCount, ...
    controller.TimerStatus(),counters.transportErrors,numel(transportErrors),counters.mlInferenceErrors, ...
    lastError.identifier,lastError.message,app.CANStatusLabel.Text,app.StatisticsLabel.Text);
end
function closeDashboardAndFolder(app,folder)
app.Close();
if isfolder(folder)
    rmdir(folder,'s');
end
end
function x=applyScenarioInjection(x,s,se,r)
f=struct('Mild',.25,'Moderate',.5,'Severe',1); d=(r.upperBoundary-r.lowerBoundary)*f.(se);
switch s
 case 'cooling', x([4 6])=r.upperBoundary([4 6])+d([4 6]);
 case 'lubrication', x(2)=r.lowerBoundary(2)-d(2); x(5)=r.upperBoundary(5)+d(5);
 case 'fuel_low', x(3)=r.lowerBoundary(3)-d(3);
 case 'fuel_high', x(3)=r.upperBoundary(3)+d(3);
 case 'engine_speed_low', x(1)=r.lowerBoundary(1)-d(1);
 case 'engine_speed_high', x(1)=r.upperBoundary(1)+d(1);
 case 'multiple', x([1 3])=r.lowerBoundary([1 3])-d([1 3]); x([2 5])=r.upperBoundary([2 5])+d([2 5]);
end
end
function c=makeCan(tc,duration)
assumeTrue(tc,exist('canChannel','file')==2,'Genuine Virtual 1 requires Vehicle Network Toolbox.');
if nargin<2
    duration=6;
end
cfg=struct('durationSeconds',duration,'samplingInterval',1,'scenario','within_reference','executionMode','manual');
c=createStage13AutomaticController(cfg); tc.addTeardown(@()c.Cleanup());
end
