function summary=run_stage12(configuration)
%RUN_STAGE12 Generate, transport, reconstruct, and monitor virtual CAN samples.
if nargin<1, configuration=struct(); end
root=fileparts(mfilename('fullpath')); addpath(genpath(fullfile(root,'src')));
channel='Virtual 1'; timeout=5;
if isfield(configuration,'canTimeoutSeconds'), timeout=configuration.canTimeoutSeconds; configuration=rmfield(configuration,'canTimeoutSeconds'); end
reference=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
simulation=createVirtualSensorSimulator(reference,configuration);
transport=createVirtualCAN(channel,timeout); guard=onCleanup(@()transport.Cleanup());
results=cell(simulation.sampleCount,1); reconstructed=zeros(simulation.sampleCount,6);
for k=1:simulation.sampleCount
    frames=encodeSensorSample(simulation.samples(k),simulation.readings(k,:)); transport.Transmit(frames);
    transaction=transport.Receive(k); reconstructed(k,:)=transaction.reading;
    receivedSample=simulation.samples(k); receivedSample.sequenceNumber=transaction.sequenceNumber; receivedSample.scenario=transaction.scenario;
    results{k}=processVirtualEngineSample(receivedSample,transaction.reading);
    fprintf('%6.1fs | CAN seq %d | Class %g | %d anomalies | %s\n',receivedSample.simulationTimeSeconds,k,results{k}.predictedClass,results{k}.totalAnomalyCount,receivedSample.scenario);
end
c=transport.Counters(); anomalous=sum(cellfun(@(r)r.totalAnomalyCount>0,results));
summary=struct('totalSamples',numel(results),'reconstructedSamples',size(reconstructed,1), ...
    'samplesWithAnomalies',anomalous,'samplesWithinReferenceRanges',numel(results)-anomalous, ...
    'transmittedFrames',c.transmittedFrames,'receivedFrames',c.receivedFrames, ...
    'transportErrors',c.transportErrors,'unexpectedDuplicates',c.unexpectedDuplicates, ...
    'incompleteSamples',c.incompleteSamples,'mlInferenceErrors',0,'results',{results}, ...
    'reconstructedReadings',reconstructed,'channel',channel,'protocolFramesPerSample',7);
fprintf('\nStage 12: %d generated, %d reconstructed; %d anomalous, %d within range; %d/%d CAN frames; %d transport errors.\n', ...
    summary.totalSamples,summary.reconstructedSamples,summary.samplesWithAnomalies,summary.samplesWithinReferenceRanges,summary.receivedFrames,summary.transmittedFrames,summary.transportErrors);
end
