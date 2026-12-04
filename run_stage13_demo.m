function summary=run_stage13_demo()
%RUN_STAGE13_DEMO Deterministic genuine Virtual 1 integration demonstration.
root=fileparts(mfilename('fullpath')); addpath(genpath(fullfile(root,'src')));
reference=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
simulation=createVirtualSensorSimulator(reference,struct('durationSeconds',60,'samplingInterval',1,'scenario','mixed','randomSeed',11));
transport=createVirtualCAN('Virtual 1',5); guard=onCleanup(@()transport.Cleanup());
results=cell(60,1); reconstructed=zeros(60,6);
for k=1:60
    transport.Transmit(encodeSensorSample(simulation.samples(k),simulation.readings(k,:)));
    transaction=transport.Receive(k); reconstructed(k,:)=transaction.reading; sample=simulation.samples(k); sample.sequenceNumber=transaction.sequenceNumber; sample.scenario=transaction.scenario;
    results{k}=processVirtualEngineSample(sample,transaction.reading);
end
c=transport.Counters(); anomalous=sum(cellfun(@(r)r.totalAnomalyCount>0,results));
summary=struct('generatedSamples',simulation.sampleCount,'reconstructedSamples',size(reconstructed,1), ...
    'transmittedFrames',c.transmittedFrames,'receivedFrames',c.receivedFrames,'anomalousSamples',anomalous, ...
    'withinReferenceSamples',60-anomalous,'unexpectedDuplicates',c.unexpectedDuplicates, ...
    'incompleteSamples',c.incompleteSamples,'transportErrors',c.transportErrors,'mlInferenceErrors',0, ...
    'reconstructedReadings',reconstructed,'results',{results});
disp(summary);
end
