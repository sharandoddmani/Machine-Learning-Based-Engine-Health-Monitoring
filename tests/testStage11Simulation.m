function tests=testStage11Simulation
tests=functiontests(localfunctions);
end
function setupOnce(tc)
root=fileparts(fileparts(mfilename('fullpath'))); addpath(fullfile(root,'src','simulation'),fullfile(root,'src','anomaly'), ...
    fullfile(root,'src','preprocessing'),fullfile(root,'src','inference'),fullfile(root,'src','explainability'),fullfile(root,'src','alerts'));
tc.TestData.root=root; tc.TestData.reference=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
end
function testCanonicalFiniteSeedAndCount(tc)
r=tc.TestData.reference; cfg=struct('durationSeconds',8,'samplingInterval',2,'randomSeed',42,'scenario','within_reference');
a=createVirtualSensorSimulator(r,cfg); b=createVirtualSensorSimulator(r,cfg);
verifyEqual(tc,a.featureNames,engineSchema()); verifyEqual(tc,a.readings,b.readings); verifySize(tc,a.readings,[4 6]);
verifyTrue(tc,isreal(a.readings)&&all(isfinite(a.readings(:)))); verifyEqual(tc,[a.samples.sequenceNumber],[1 2 3 4]);
verifyEqual(tc,[a.samples.simulationTimeSeconds],[0 2 4 6]);
end
function testAllScenarioAnomalies(tc)
r=tc.TestData.reference; cases={'within_reference',0; 'cooling',2; 'lubrication',2; 'fuel_low',1; 'fuel_high',1; ...
    'engine_speed_low',1; 'engine_speed_high',1; 'multiple',4};
for k=1:size(cases,1)
    s=createVirtualSensorSimulator(r,struct('durationSeconds',10,'scenario',cases{k,1},'randomSeed',7));
    statuses=analyzeSensorAnomalies(s.readings(end,:),r); verifyEqual(tc,statuses.totalAnomalies,cases{k,2},cases{k,1});
end
end
function testMonitoringMatchesExistingPipeline(tc)
root=tc.TestData.root; s=struct('timestamp',datetime('now'),'sequenceNumber',1,'simulationTimeSeconds',0,'scenario','test');
x=mean([tc.TestData.reference.lowerBoundary;tc.TestData.reference.upperBoundary],1); r=processVirtualEngineSample(s,x);
independent=explainEnginePrediction(x,fullfile(root,'data','processed','final_engine_model.mat'),fullfile(root,'data','processed','sensor_reference_ranges.mat'));
verifyEqual(tc,r.predictedClass,independent.prediction.predictedClass); verifyEqual(tc,r.anomalyAnalysis,independent.anomalyAnalysis);
verifyEqual(tc,r.totalAnomalyCount,0); verifyEmpty(tc,r.voiceAlertMessage); verifyTrue(tc,isfield(r,'decisionPath'));
end
function testControllerSyncResetAndCallbackFailure(tc)
cfg=struct('durationSeconds',2,'samplingInterval',1,'scenario','within_reference'); c=createSimulationController(cfg,@failCallback,'sync');
c.RunSynchronously(); verifyEqual(tc,c.State(),'stopped'); verifyNumElements(tc,c.Results(),2); verifyNumElements(tc,c.Errors(),2);
c.Reset(); verifyEqual(tc,c.State(),'ready'); verifyEmpty(tc,c.Results());
c.RunSynchronously(); verifyEqual(tc,c.State(),'stopped'); verifyNumElements(tc,c.Results(),2);
c.Cleanup(); verifyEqual(tc,c.State(),'disposed');
end
function failCallback(~), error('Stage11:ExpectedCallback','callback test'); end
function testControllerRejectsReentrantProcessingAndReleasesBusy(tc)
cfg=struct('durationSeconds',2,'samplingInterval',1,'scenario','within_reference');
c=[]; observed={}; c=createSimulationController(cfg,@reenter,'sync');
c.RunSynchronously();
verifyEqual(tc,numel(observed),2); verifyEqual(tc,observed,{'VirtualSimulation:Busy','VirtualSimulation:Busy'});
verifyEqual(tc,c.State(),'stopped'); c.Reset(); c.RunSynchronously(); verifyNumElements(tc,c.Results(),2); c.Cleanup();
    function reenter(~)
        try
            c.RunSynchronously();
        catch problem
            observed{end+1}=problem.identifier;
        end
    end
end
function testControllerStopResetAndTimerCleanup(tc)
cfg=struct('durationSeconds',3,'samplingInterval',1,'scenario','within_reference');
c=[]; c=createSimulationController(cfg,@stopAfterFirst,'sync'); c.RunSynchronously();
verifyEqual(tc,c.State(),'stopped'); verifyNumElements(tc,c.Results(),1);
c.Reset(); verifyEqual(tc,c.State(),'ready'); verifyEmpty(tc,c.Results()); c.Cleanup();
timerCfg=struct('durationSeconds',2,'samplingInterval',0.1,'scenario','within_reference');
timerController=createSimulationController(timerCfg,[],'timer');
timerController.Start(); verifyEqual(tc,timerController.State(),'running'); pause(0.25);
verifyGreaterThan(tc,numel(timerController.Results()),0);
timerController.Pause(); verifyEqual(tc,timerController.State(),'paused'); pausedCount=numel(timerController.Results()); pause(0.25);
verifyEqual(tc,numel(timerController.Results()),pausedCount);
timerController.Resume(); verifyEqual(tc,timerController.State(),'running'); pause(0.25);
verifyGreaterThan(tc,numel(timerController.Results()),pausedCount);
timerController.Stop(); verifyEqual(tc,timerController.State(),'stopped');
timerController.Reset(); verifyEqual(tc,timerController.State(),'ready');
timerController.Start(); timerController.Cleanup(); verifyEqual(tc,timerController.State(),'disposed');
    function stopAfterFirst(~)
        c.Stop();
    end
end
function testInvalidConfiguration(tc)
verifyError(tc,@()createVirtualSensorSimulator(tc.TestData.reference,struct('samplingInterval',0)),'VirtualSimulation:Configuration');
verifyError(tc,@()createVirtualSensorSimulator(tc.TestData.reference,struct('scenario','unknown')),'VirtualSimulation:Scenario');
end
function testProtectedHashes(tc)
root=tc.TestData.root; verifyEqual(tc,hashFile(fullfile(root,'data','processed','final_engine_model.mat')),'03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA');
verifyEqual(tc,hashFile(fullfile(root,'data','processed','sensor_reference_ranges.mat')),'2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB');
end
function h=hashFile(f)
fid=fopen(f,'rb'); g=onCleanup(@()fclose(fid)); b=fread(fid,Inf,'*uint8'); md=java.security.MessageDigest.getInstance('SHA-256'); md.update(typecast(b,'int8')); h=upper(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
