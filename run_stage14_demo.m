function summary=run_stage14_demo()
%RUN_STAGE14_DEMO Deterministic CAN scenario injection and CSV logging example.
root=fileparts(mfilename('fullpath'));
addpath(root);
addpath(genpath(fullfile(root,'src')));
cfg=struct('durationSeconds',10,'samplingInterval',1,'scenario','within_reference','executionMode','manual');
controller=createStage13AutomaticController(cfg,[],@()createVirtualCAN('Virtual 1',5));
guard=onCleanup(@()controller.Cleanup());
logger=createStage14SessionLogger(fullfile(root,'results','sessions'));
controller.Start();
controller.Inject('cooling','Moderate',3);
for k=1:10
    item=controller.Step();
    logger.Append(item,controller.Counters());
    if ~isempty(item.voiceAlertMessage)
        logger.AddAlert(item);
    end
end
c=controller.Counters();
events=controller.Events();
logger.Close('completed',c,controller.Configuration,events,struct([]));
summary=struct('sessionId',logger.SessionId,'outputDirectory',logger.Folder,'generatedSamples',10,'reconstructedSamples',c.reconstructedSamples, ...
    'transmittedFrames',c.transmittedFrames,'receivedFrames',c.receivedFrames,'events',events,'injectedReadings',cellfun(@(x)x.reconstructedReading,controller.Results(),'UniformOutput',false));
disp(summary);
end
