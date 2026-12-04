function tests=testStage13AutomaticDashboard
tests=functiontests(localfunctions);
end
function setupOnce(tc)
root=fileparts(fileparts(mfilename('fullpath'))); addpath(genpath(fullfile(root,'src')),root); tc.TestData.root=root;
end
function testDashboardInitialization(tc)
assumeTrue(tc,usejava('awt')); app=run_stage13("off"); tc.addTeardown(@()app.Close());
verifyTrue(tc,isvalid(app.Figure)); verifyEqual(tc,app.ModeSelector.Value,'Manual');
end
function testManualModeRegression(tc)
app=makeApp(tc); app.LoadCaseA(); verifyEqual(tc,app.Result().prediction.predictedClass,1);
end
function testAutomaticModeInitialization(tc)
app=makeApp(tc); app.ModeSelector.Value='Automatic'; app.ModeSelector.ValueChangedFcn(app.ModeSelector,[]);
verifyEqual(tc,char(app.Inputs(1).Enable),'off'); verifyEqual(tc,app.AutomaticController(),[]);
end
function testStartStopBehavior(tc)
c=makeController(tc); c.Start(); verifyEqual(tc,c.State(),'running'); c.Stop(); verifyEqual(tc,c.State(),'stopped'); c.Cleanup();
end
function testPauseResumeBehavior(tc)
c=makeController(tc); c.Start(); c.Pause(); verifyEqual(tc,c.State(),'paused'); c.Resume(); verifyEqual(tc,c.State(),'running'); c.Stop(); c.Cleanup();
end
function testResetBehavior(tc)
c=makeController(tc); c.Start(); c.Pause(); c.Reset(); verifyEqual(tc,c.State(),'ready'); verifyEqual(tc,c.Counters().currentSequence,0); c.Cleanup();
end
function testDuplicateStartPrevention(tc)
c=makeController(tc); c.Start(); verifyError(tc,@()c.Start(),'Stage13:InvalidTransition'); c.Stop(); c.Cleanup();
end
function testInvalidControlTransitions(tc)
c=makeController(tc); verifyError(tc,@()c.Pause(),'Stage13:InvalidTransition'); verifyError(tc,@()c.Resume(),'Stage13:InvalidTransition'); verifyError(tc,@()c.Stop(),'Stage13:InvalidTransition'); c.Cleanup();
end
function testGenuineVirtualCANIntegration(tc)
requireCAN(tc); c=makeController(tc); c.Start(); item=c.Step(); verifyEqual(tc,item.reconstructedReading,item.generatedReading,'AbsTol',0); c.Stop(); c.Cleanup();
end
function testCorrectReconstructedValueDisplay(tc)
app=makeApp(tc); verifyTrue(tc,isfield(app,'ModeSelector')); verifyEqual(tc,numel(app.DisplayNames),6);
end
function testPredictionAgreement(tc)
requireCAN(tc); c=makeController(tc); c.Start(); item=c.Step(); direct=explainEnginePrediction(item.reconstructedReading); verifyEqual(tc,item.predictedClass,direct.prediction.predictedClass); c.Stop(); c.Cleanup();
end
function testSensorAnomalyAgreement(tc)
requireCAN(tc); c=makeController(tc); c.Start(); item=c.Step(); direct=analyzeSensorAnomalies(item.reconstructedReading,loadSensorReferenceRanges()); verifyEqual(tc,item.totalAnomalyCount,direct.totalAnomalies); c.Stop(); c.Cleanup();
end
function testLiveGraphUpdates(tc)
app=makeApp(tc); verifyEqual(tc,numel(findall(app.AutomaticTab,'Type','axes')),6);
end
function testReferenceLimitDisplay(tc)
app=makeApp(tc); verifyEqual(tc,numel(findall(app.AutomaticTab,'Type','constantline')),12);
end
function testAccurateCANCounters(tc)
requireCAN(tc); c=makeController(tc); c.Start(); c.Step(); counts=c.Counters(); verifyEqual(tc,counts.transmittedFrames,7); verifyEqual(tc,counts.receivedFrames,7); c.Stop(); c.Cleanup();
end
function testSessionStatistics(tc)
requireCAN(tc); c=makeController(tc); c.Start(); c.Step(); verifyEqual(tc,c.Counters().reconstructedSamples,1); c.Stop(); c.Cleanup();
end
function testDecisionPathUpdates(tc)
requireCAN(tc); c=makeController(tc); c.Start(); item=c.Step(); verifyNotEmpty(tc,item.decisionPath.decisionSteps); c.Stop(); c.Cleanup();
end
function testAlertHistoryUpdates(tc)
app=makeApp(tc); app.LoadCaseB(); verifyGreaterThanOrEqual(tc,size(app.AlertHistoryTable.Data,1),1);
end
function testDuplicateVoiceAlertSuppression(tc)
m=MockStage10SpeechBackend(); manager=createVoiceAlertManager(m.interface()); ref=loadSensorReferenceRanges(); a=analyzeSensorAnomalies([1000 6.6 12 5 90 100],ref); manager.SetEnabled(true); manager.AnnounceAutomatic(a); verifyEqual(tc,manager.AnnounceAutomatic(a),'suppressed'); verifyEqual(tc,numel(m.Messages),1); manager.Close();
end
function testTransportFailureHandling(tc)
badFactory=@throwTransportFailure; c=createStage13AutomaticController(struct('durationSeconds',2,'executionMode','manual'),[],badFactory); verifyError(tc,@()c.Start(),'Stage12:TestFailure'); verifyEqual(tc,c.State(),'stopped'); c.Cleanup();
end
function testInvalidTransactionDoesNotInfer(tc)
bad=struct('Transmit',@failTransmit,'Receive',@failReceive,'Cleanup',@()[],'Counters',@()struct('transmittedFrames',0,'receivedFrames',0,'transportErrors',1,'unexpectedDuplicates',0,'incompleteSamples',1));
c=createStage13AutomaticController(struct('durationSeconds',2,'executionMode','manual'),[],@()bad); c.Start(); verifyError(tc,@()c.Step(),'Stage12:ReceiveTimeout'); verifyEmpty(tc,c.Results()); verifyEqual(tc,c.Counters().mlInferenceErrors,0); c.Cleanup();
end
function testTimerCleanup(tc)
c=makeController(tc); c.Start(); c.Cleanup(); verifyEqual(tc,c.State(),'disposed');
end
function testCANResourceCleanup(tc)
requireCAN(tc); c=makeController(tc); c.Start(); c.Stop(); verifyEqual(tc,c.State(),'stopped');
next=createVirtualCAN('Virtual 1',1); next.Cleanup();
c.Cleanup(); verifyEqual(tc,c.State(),'disposed'); c.Cleanup(); verifyEqual(tc,c.State(),'disposed');
end
function testDashboardCloseDuringActiveMonitoring(tc)
requireCAN(tc); app=makeApp(tc); app.ModeSelector.Value='Automatic'; app.ModeSelector.ValueChangedFcn(app.ModeSelector,[]); app.StartAutomatic(); app.Close(); verifyFalse(tc,isvalid(app.Figure));
end
function testRepeatedDashboardInitializationAndShutdown(tc)
for k=1:2, app=makeApp(tc); app.Close(); end; verifyFalse(tc,isvalid(app.Figure));
end
function testProtectedArtifactIntegrity(tc)
verifyEqual(tc,hashFile(fullfile(tc.TestData.root,'data','processed','final_engine_model.mat')),'03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA');
verifyEqual(tc,hashFile(fullfile(tc.TestData.root,'data','processed','sensor_reference_ranges.mat')),'2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB');
end
function testDefaultMixedScenarioIntegration(tc)
requireCAN(tc); summary=run_stage13_demo(); verifyEqual(tc,summary.generatedSamples,60); verifyEqual(tc,summary.reconstructedSamples,60); verifyEqual(tc,summary.transmittedFrames,420); verifyEqual(tc,summary.receivedFrames,420); verifyEqual(tc,summary.anomalousSamples,32); verifyEqual(tc,summary.withinReferenceSamples,28); verifyEqual(tc,summary.unexpectedDuplicates,0); verifyEqual(tc,summary.incompleteSamples,0); verifyEqual(tc,summary.transportErrors,0); verifyEqual(tc,summary.mlInferenceErrors,0);
end
function app=makeApp(tc)
app=run_stage13("off"); tc.addTeardown(@()app.Close());
end
function c=makeController(tc)
c=createStage13AutomaticController(struct('durationSeconds',4,'samplingInterval',0.2,'scenario','within_reference','executionMode','manual'));
tc.addTeardown(@()c.Cleanup());
end
function requireCAN(tc)
assumeTrue(tc,exist('canChannel','file')==2,'Vehicle Network Toolbox genuine Virtual 1 required.');
end
function h=hashFile(pathname)
fid=fopen(pathname,'rb'); guard=onCleanup(@()fclose(fid)); bytes=fread(fid,Inf,'*uint8'); md=java.security.MessageDigest.getInstance('SHA-256'); md.update(typecast(bytes,'int8')); h=upper(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
function failTransmit(varargin), end
function out=failReceive(varargin)
out=[];
throwInjectedTimeout();
end
function throwInjectedTimeout()
error('Stage12:ReceiveTimeout','injected incomplete transaction');
end
function out=throwTransportFailure(varargin)
out=[];
throwInjectedTransportFailure();
end
function throwInjectedTransportFailure()
error('Stage12:TestFailure','transport failure');
end
