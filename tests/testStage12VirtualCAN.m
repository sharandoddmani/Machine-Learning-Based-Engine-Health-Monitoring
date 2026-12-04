function tests=testStage12VirtualCAN
tests=functiontests(localfunctions);
end
function setupOnce(tc)
root=fileparts(fileparts(mfilename('fullpath'))); addpath(genpath(fullfile(root,'src'))); tc.TestData.root=root;
end
function testExactSevenFrameRoundTrip(tc)
x=[900.125 2.3 4.5 6.7 8.9 10.11]; s=struct('sequenceNumber',513,'scenario','mixed'); f=encodeSensorSample(s,x);
verifyNumElements(tc,f,7); d=decodeSensorFrames(f); verifyEqual(tc,d.sequenceNumber,513); verifyEqual(tc,d.scenario,'mixed'); verifyEqual(tc,d.reading,x,'AbsTol',0);
end
function testRejectMalformedTransactions(tc)
s=struct('sequenceNumber',1,'scenario','cooling'); f=encodeSensorSample(s,ones(1,6)); verifyError(tc,@()decodeSensorFrames(f(1:6)),'Stage12:Incomplete');
f(3)=f(2); verifyError(tc,@()decodeSensorFrames(f),'Stage12:DuplicateOrMissing');
end
function testVirtualCANIntegration(tc)
assumeTrue(tc,exist('canChannel','file')==2,'Vehicle Network Toolbox required.');
c=createVirtualCAN('Virtual 1',5); guard=onCleanup(@()c.Cleanup()); x=[1200.25 3.125 4.25 5.5 6.75 7.875]; s=struct('sequenceNumber',1,'scenario','within_reference');
c.Transmit(encodeSensorSample(s,x)); d=c.Receive(1); verifyEqual(tc,d.reading,x,'AbsTol',0); verifyEqual(tc,c.Counters().transmittedFrames,7);
metadata=struct('timestamp',datetime('now'),'sequenceNumber',d.sequenceNumber,'simulationTimeSeconds',0,'scenario',d.scenario);
result=processVirtualEngineSample(metadata,d.reading); direct=explainEnginePrediction(d.reading, ...
    fullfile(tc.TestData.root,'data','processed','final_engine_model.mat'), ...
    fullfile(tc.TestData.root,'data','processed','sensor_reference_ranges.mat'));
verifyEqual(tc,result.rawSensorReadings,d.reading,'AbsTol',0); verifyEqual(tc,result.predictedClass,direct.prediction.predictedClass);
verifyEqual(tc,result.anomalyAnalysis,direct.anomalyAnalysis);
end
function testReceiveTimeoutWithoutFrames(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',0.15); guard=onCleanup(@()c.Cleanup());
timer=tic;
verifyError(tc,@()c.Receive(1),'Stage12:ReceiveTimeout');
verifyLessThan(tc,toc(timer),2);
counts=c.Counters(); verifyEqual(tc,counts.transportErrors,1); verifyEqual(tc,counts.incompleteSamples,1);
end
function testReceiveTimeoutAfterPartialTransaction(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',0.2); guard=onCleanup(@()c.Cleanup());
frames=encodeSensorSample(struct('sequenceNumber',1,'scenario','mixed'),ones(1,6));
c.Transmit(frames(1:3)); timer=tic;
verifyError(tc,@()c.Receive(1),'Stage12:ReceiveTimeout');
verifyLessThan(tc,toc(timer),2);
counts=c.Counters(); verifyEqual(tc,counts.receivedFrames,3); verifyEqual(tc,counts.incompleteSamples,1);
end
function testCleanupAfterSuccessfulCANCommunication(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
frames=encodeSensorSample(struct('sequenceNumber',1,'scenario','mixed'),ones(1,6));
c.Transmit(frames); c.Receive(1); clear guard;
next=createVirtualCAN('Virtual 1',1); nextGuard=onCleanup(@()next.Cleanup());
verifyTrue(tc,true);
end
function testCleanupAfterCANReceiveError(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
frames=encodeSensorSample(struct('sequenceNumber',1,'scenario','mixed'),ones(1,6));
frames(1).Data(1)=2; c.Transmit(frames);
verifyError(tc,@()c.Receive(1),'Stage12:MalformedHeader'); clear guard;
next=createVirtualCAN('Virtual 1',1); nextGuard=onCleanup(@()next.Cleanup());
good=encodeSensorSample(struct('sequenceNumber',1,'scenario','mixed'),ones(1,6));
next.Transmit(good); out=next.Receive(1); verifyEqual(tc,out.sequenceNumber,1);
end
function testRejectInvalidProtocolVersion(tc)
frames=validFrames(); frames(1).Data(1)=2;
verifyError(tc,@()decodeSensorFrames(frames),'Stage12:MalformedHeader');
end
function testRejectInvalidScenarioIdentifier(tc)
frames=validFrames(); frames(1).Data(4)=11;
verifyError(tc,@()decodeSensorFrames(frames),'Stage12:MalformedHeader');
end
function testRejectShortSensorPayload(tc)
frames=validFrames(); frames(2).Data=frames(2).Data(1:7);
verifyError(tc,@()decodeSensorFrames(frames),'Stage12:MalformedSensorFrame');
end
function testRejectNaNSensorValue(tc)
frames=validFrames(); frames(2).Data=typecast(NaN,'uint8');
verifyError(tc,@()decodeSensorFrames(frames),'Stage12:MalformedSensorFrame');
end
function testRejectPositiveInfinitySensorValue(tc)
frames=validFrames(); frames(2).Data=typecast(Inf,'uint8');
verifyError(tc,@()decodeSensorFrames(frames),'Stage12:MalformedSensorFrame');
end
function testRejectNegativeInfinitySensorValue(tc)
frames=validFrames(); frames(2).Data=typecast(-Inf,'uint8');
verifyError(tc,@()decodeSensorFrames(frames),'Stage12:MalformedSensorFrame');
end
function testRejectUnexpectedSequenceGap(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
c.Transmit(encodeSensorSample(struct('sequenceNumber',2,'scenario','mixed'),ones(1,6)));
verifyError(tc,@()c.Receive(1),'Stage12:Sequence');
verifyEqual(tc,c.Counters().transportErrors,1);
end
function testRejectUnexpectedCANIdentifier(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
unexpected=struct('ID',hex2dec('107'),'Data',uint8(zeros(1,8)));
c.Transmit(unexpected);
verifyError(tc,@()c.Receive(1),'Stage12:UnexpectedIdentifier');
counts=c.Counters(); verifyEqual(tc,counts.unexpectedFrames,1); verifyEqual(tc,counts.transportErrors,1);
end
function testRejectExtendedIdentifierOverVirtualCAN(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
frames=validFrames(); frames(1).Extended=true; c.Transmit(frames);
verifyError(tc,@()c.Receive(1),'Stage12:InvalidCANFrame');
end
function testRejectRemoteFrameOverVirtualCAN(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
frames=validFrames(); frames(2).Remote=true; c.Transmit(frames);
verifyError(tc,@()c.Receive(1),'Stage12:InvalidCANFrame');
end
function testRejectErrorFrameAtDecoderBoundary(tc)
frames=validFrames(); [frames.Error]=deal(false); frames(1).Error=true;
verifyError(tc,@()decodeSensorFrames(frames),'Stage12:InvalidCANFrame');
end
function testRecoveryAfterRejectedCANTransaction(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
bad=encodeSensorSample(struct('sequenceNumber',1,'scenario','mixed'),ones(1,6));
bad(1).Data(1)=2; c.Transmit(bad);
verifyError(tc,@()c.Receive(1),'Stage12:MalformedHeader');
good=encodeSensorSample(struct('sequenceNumber',1,'scenario','mixed'),[1 2 3 4 5 6]);
c.Transmit(good); out=c.Receive(1); verifyEqual(tc,out.reading,[1 2 3 4 5 6],'AbsTol',0);
verifyEqual(tc,c.Counters().transportErrors,1);
end
function testRepeatedCANChannelInitializationAndShutdown(tc)
requireVirtualCAN(tc);
for k=1:3
    c=createVirtualCAN('Virtual 1',1); c.Cleanup();
end
verifyTrue(tc,true);
end
function testInvalidCANTransactionRejectedBeforeDispatch(tc)
requireVirtualCAN(tc);
c=createVirtualCAN('Virtual 1',1); guard=onCleanup(@()c.Cleanup());
frames=validFrames(); frames(1).Data(4)=0; c.Transmit(frames);
verifyError(tc,@()c.Receive(1),'Stage12:MalformedHeader');
verifyEqual(tc,c.Counters().transportErrors,1);
clear guard;
end
function testProtectedArtifacts(tc)
root=tc.TestData.root; verifyEqual(tc,hashFile(fullfile(root,'data','processed','final_engine_model.mat')),'03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA');
verifyEqual(tc,hashFile(fullfile(root,'data','processed','sensor_reference_ranges.mat')),'2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB');
end
function frames=validFrames()
frames=encodeSensorSample(struct('sequenceNumber',1,'scenario','mixed'),[1 2 3 4 5 6]);
end
function requireVirtualCAN(tc)
assumeTrue(tc,exist('canChannel','file')==2,'Vehicle Network Toolbox required.');
end
function h=hashFile(f)
fid=fopen(f,'rb'); g=onCleanup(@()fclose(fid)); b=fread(fid,Inf,'*uint8'); md=java.security.MessageDigest.getInstance('SHA-256'); md.update(typecast(b,'int8')); h=upper(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
