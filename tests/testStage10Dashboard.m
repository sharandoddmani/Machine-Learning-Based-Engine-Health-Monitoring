function tests=testStage10Dashboard
tests=functiontests(localfunctions);
end
function setupOnce(tc)
root=fileparts(fileparts(mfilename('fullpath'))); old=path;
addpath(root,fullfile(root,'src','dashboard'),fullfile(root,'src','inference'), ...
    fullfile(root,'src','preprocessing'),fullfile(root,'src','anomaly'), ...
    fullfile(root,'src','explainability'),fullfile(root,'src','alerts'));
tc.addTeardown(@()path(old)); tc.TestData.root=root;
end
function testConstructionCanonicalFieldsAndCleanup(tc)
m=MockStage10SpeechBackend(); app=run_stage10("off",m.interface()); tc.addTeardown(@()app.Close());
verifyTrue(tc,isvalid(app.Figure)); verifyEqual(tc,{app.Inputs.Tag},engineSchema);
app.Close(); verifyFalse(tc,isvalid(app.Figure)); verifyGreaterThanOrEqual(tc,m.CloseCount,1);
end
function testCaseA(tc)
m=MockStage10SpeechBackend(); app=run_stage10("off",m.interface()); tc.addTeardown(@()app.Close());
app.LoadCaseA(); r=app.Result(); verifyEqual(tc,r.prediction.predictedClass,1);
verifyEqual(tc,r.prediction.scores,[0.3990863787375495 0.6009136212624505],'AbsTol',1e-14);
verifyEqual(tc,r.explainability.path.visitedNodeIndices,[1 3 7 12]);
verifyEqual(tc,r.anomalyAnalysis.totalAnomalies,0); verifyEmpty(tc,app.VoiceManager.Signature());
end
function testCaseBAndDisplays(tc)
m=MockStage10SpeechBackend(); app=run_stage10("off",m.interface()); tc.addTeardown(@()app.Close());
app.VoiceToggle.Value=true; app.LoadCaseB(); r=app.Result();
verifyEqual(tc,r.prediction.predictedClass,0);
verifyEqual(tc,r.prediction.scores,[0.5749405233941324 0.4250594766058677],'AbsTol',1e-14);
verifyEqual(tc,r.explainability.path.visitedNodeIndices,[1 3 7 13 19]);
verifyEqual(tc,r.anomalyAnalysis.totalAnomalies,4); verifySize(tc,app.SensorTable.Data,[6 6]);
verifyEqual(tc,size(app.PathTable.Data,1),4); verifyEqual(tc,r.anomalousFeaturesAlsoVisited,{'lub_oil_temp'});
verifyEqual(tc,numel(m.Messages),1);
expectedAnnouncement='Four abnormal sensor readings detected';
actualAnnouncement=buildVoiceAlertMessage(r.anomalyAnalysis);
backendAnnouncement=m.Messages{1};
announcementDiagnostic=sprintf(['Expected substring: <%s>\nGenerated announcement: <%s> ' ...
    '[class=%s, size=%s]\nMock backend message: <%s> [class=%s, size=%s]'], ...
    expectedAnnouncement,actualAnnouncement,class(actualAnnouncement),mat2str(size(actualAnnouncement)), ...
    backendAnnouncement,class(backendAnnouncement),mat2str(size(backendAnnouncement)));
verifyTrue(tc,contains(m.Messages{1},expectedAnnouncement),announcementDiagnostic);
verifyTrue(tc,contains(m.Messages{1},'Coolant pressure')); verifyTrue(tc,contains(m.Messages{1},'lubrication'));
end
function testBoundariesLowAndMixedStatus(tc)
root=tc.TestData.root; ref=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
exact=ref.lowerBoundary; result=analyzeSensorAnomalies(exact,ref);
verifyEqual(tc,result.totalAnomalies,0);
reading=exact; reading(2)=ref.lowerBoundary(2)-1; reading(6)=ref.upperBoundary(6)+1;
result=analyzeSensorAnomalies(reading,ref); verifyEqual(tc,{result.parameters(2).statisticalStatus,result.parameters(6).statisticalStatus},{'LOW','HIGH'});
end
function testLowAndHighStatusRendering(tc)
m=MockStage10SpeechBackend(); app=run_stage10("off",m.interface()); tc.addTeardown(@()app.Close());
root=tc.TestData.root; ref=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
reading=ref.lowerBoundary; reading(2)=ref.lowerBoundary(2)-1; reading(4)=ref.upperBoundary(4)+1;
for k=1:6, app.Inputs(k).Value=sprintf('%.17g',reading(k)); end
app.Analyze(); data=app.SensorTable.Data;
verifyEqual(tc,data{2,5},'LOW'); verifyEqual(tc,data{4,5},'HIGH');
r=app.Result(); verifyEqual(tc,r.anomalyAnalysis.totalAnomalies,2);
end
function testUnusedTreeFeature(tc)
root=tc.TestData.root; ref=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
reading=[800 3.3 6.6 ref.upperBoundary(4)+1 77.6 78.4];
r=explainEnginePrediction(reading,fullfile(root,'data','processed','final_engine_model.mat'), ...
    fullfile(root,'data','processed','sensor_reference_ranges.mat'));
verifyTrue(tc,any(strcmp('coolant_pressure',r.anomalyAnalysis.parameters([r.anomalyAnalysis.parameters.statisticalAnomalyDetected]).featureName)));
verifyFalse(tc,any(strcmp('coolant_pressure',r.explainability.path.featuresUsedByTree)));
end
function testInvalidAndStaleResult(tc)
m=MockStage10SpeechBackend(); app=run_stage10("off",m.interface()); tc.addTeardown(@()app.Close());
app.LoadCaseA(); app.Inputs(1).Value='NaN'; app.Analyze(); verifyEmpty(tc,app.Result());
verifyEqual(tc,app.PredictionLabel.Text,'No prediction'); verifyTrue(tc,contains(strjoin(app.ExplanationArea.Value), 'Engine speed'));
app.Reset(); verifyTrue(tc,all(cellfun(@isempty,{app.Inputs.Value}))); verifyEmpty(tc,app.Result());
end
function testVoiceSignaturesReplayAndSuppression(tc)
m=MockStage10SpeechBackend(); manager=createVoiceAlertManager(m.interface());
root=tc.TestData.root; reference=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
anomaly=analyzeSensorAnomalies([1000 6.6 12 5 90 100],reference);
manager.SetEnabled(true); verifyEqual(tc,manager.AnnounceAutomatic(anomaly),'requested');
verifyEqual(tc,manager.AnnounceAutomatic(anomaly),'suppressed'); verifyEqual(tc,numel(m.Messages),1);
manager.Replay(); verifyEqual(tc,numel(m.Messages),2);
changed=reference.lowerBoundary; changed(2)=reference.lowerBoundary(2)-1;
changedAnomaly=analyzeSensorAnomalies(changed,reference);
verifyEqual(tc,manager.AnnounceAutomatic(changedAnomaly),'requested');
manager.SetEnabled(false); verifyEqual(tc,manager.AnnounceAutomatic(changedAnomaly),'unavailable');
manager.SetEnabled(true); verifyEqual(tc,manager.AnnounceAutomatic(changedAnomaly),'suppressed');
manager.AnnounceAutomatic(analyzeSensorAnomalies(reference.lowerBoundary,reference));
manager.AnnounceAutomatic(anomaly); verifyEqual(tc,numel(m.Messages),4);
end
function testVoiceMessageLowAndMixed(tc)
root=tc.TestData.root; ref=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
verifyEmpty(tc,buildVoiceAlertMessage(analyzeSensorAnomalies(ref.lowerBoundary,ref)));
numberWords={'Zero','One','Two','Three','Four','Five','Six'};
for count=1:6
    reading=ref.lowerBoundary;
    reading(1:count)=ref.upperBoundary(1:count)+1;
    result=analyzeSensorAnomalies(reading,ref);
    verifyEqual(tc,result.totalAnomalies,count);
    message=buildVoiceAlertMessage(result);
    if count==1, expectedCount=[numberWords{count+1} ' abnormal sensor reading detected'];
    else, expectedCount=[numberWords{count+1} ' abnormal sensor readings detected']; end
    verifyTrue(tc,contains(message,['Attention. ' expectedCount '.']));
    bad=result.parameters([result.parameters.statisticalAnomalyDetected]);
    for k=1:numel(bad), verifyTrue(tc,contains(message,bad(k).sensorName)); end
    verifyTrue(tc,contains(message,'are above their statistical reference ranges'));
end
lowReading=ref.lowerBoundary; lowReading(1)=ref.lowerBoundary(1)-1;
lowMessage=buildVoiceAlertMessage(analyzeSensorAnomalies(lowReading,ref));
verifyTrue(tc,contains(lowMessage,'One abnormal sensor reading detected.'));
verifyTrue(tc,contains(lowMessage,'are below their statistical reference ranges'));
r=analyzeSensorAnomalies([ref.lowerBoundary(1)-1 ref.upperBoundary(2)+1 ref.lowerBoundary(3)-1 ...
    ref.lowerBoundary(4) ref.upperBoundary(5)+1 ref.lowerBoundary(6)],ref);
message=buildVoiceAlertMessage(r); verifyTrue(tc,contains(message,'below')); verifyTrue(tc,contains(message,'above'));
verifyTrue(tc,contains(message,'Four abnormal sensor readings detected.'));
end
function testUnavailableAndBackendFailure(tc)
m=MockStage10SpeechBackend(); m.Available=false; m.Status='No audio device'; manager=createVoiceAlertManager(m.interface());
verifyFalse(tc,manager.Enabled()); verifyEqual(tc,manager.Status(),'No audio device');
m.Available=true; m.ShouldFail=true; manager=createVoiceAlertManager(m.interface()); manager.SetEnabled(true);
root=tc.TestData.root; ref=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
outcome=manager.AnnounceAutomatic(analyzeSensorAnomalies([1000 6.6 12 5 90 100],ref));
verifyEqual(tc,outcome,'failed'); verifyTrue(tc,contains(manager.Status(),'Speech failed'));
manager.Stop(); verifyGreaterThan(tc,m.StopCount,0);
end
function testHistoryBound(tc)
m=MockStage10SpeechBackend(); app=run_stage10("off",m.interface()); tc.addTeardown(@()app.Close());
for k=1:105, app.LoadCaseA(); end
verifyLessThanOrEqual(tc,size(app.History(),1),100);
end
function testArtifactHashes(tc)
root=tc.TestData.root;
model=string(systemHash(fullfile(root,'data','processed','final_engine_model.mat')));
reference=string(systemHash(fullfile(root,'data','processed','sensor_reference_ranges.mat')));
verifyEqual(tc,upper(model),upper("03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA"));
verifyEqual(tc,upper(reference),upper("2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB"));
end
function value=systemHash(file)
if ispc, [~,out]=system(['certutil -hashfile "' file '" SHA256']); lines=splitlines(string(out)); value=char(strtrim(lines(2)));
else, [~,out]=system(['sha256sum "' file '"']); value=char(extractBefore(string(out),' ')); end
end
