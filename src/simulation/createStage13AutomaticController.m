function controller=createStage13AutomaticController(configuration,callback,transportFactory)
%CREATESTAGE13AUTOMATICCONTROLLER Dashboard-owned timer and virtual CAN session.
if nargin<1
    configuration=struct();
end
if nargin<2
    callback=[];
end
if nargin<3||isempty(transportFactory)
    transportFactory=@()createVirtualCAN('Virtual 1',5);
end
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root,'src','anomaly'),fullfile(root,'src','simulation'),fullfile(root,'src','can'),fullfile(root,'src','preprocessing'));
reference=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
mode='timer';
if isfield(configuration,'executionMode')
    mode=char(configuration.executionMode);
    configuration=rmfield(configuration,'executionMode');
end
simulator=createVirtualSensorSimulator(reference,configuration);
if ~any(strcmp(mode,{'timer','manual'}))
    error('Stage13:ExecutionMode','executionMode must be timer or manual.');
end
state='ready'; index=0; completed=0; lock=false; ticker=[]; bus=[]; resultStore=cell(simulator.sampleCount,1);
inferCount=0;
lastCounters=struct('transmittedFrames',0,'receivedFrames',0,'transportErrors',0,'unexpectedDuplicates',0,'incompleteSamples',0);
controller=struct('Start',@startController,'Pause',@pauseController,'Resume',@resumeController,'Stop',@stopController,'Reset',@resetController, ...
    'Step',@step,'State',@getState,'Counters',@getCounters,'Results',@getResults,'Cleanup',@cleanupController, ...
    'Configuration',simulator.configuration,'Simulation',simulator);
    function startController()
        if ~strcmp(state,'ready')
            error('Stage13:InvalidTransition','Start requires ready state.');
        end
        try
            bus=transportFactory();
            state='running';
            if strcmp(mode,'timer')
                ticker=timer('ExecutionMode','fixedSpacing','Period',simulator.configuration.samplingInterval,'BusyMode','drop','TimerFcn',@tick,'ErrorFcn',@timerError);
                start(ticker);
            end
        catch problem
            state='stopped';
            releaseResources();
            rethrow(problem);
        end
    end
    function tick(~,~)
        if ~strcmp(state,'running')||lock
            return;
        end
        try
            processNext();
            if index>=simulator.sampleCount&&strcmp(state,'running')
                state='stopped';
                releaseResources();
            end
        catch problem
            if ~strcmp(state,'stopped')
                recordFailure(problem);
                state='stopped';
                releaseResources();
            end
        end
    end
    function item=step()
        if ~strcmp(mode,'manual')
            error('Stage13:InvalidTransition','Step is available only in manual execution mode.');
        end
        if ~strcmp(state,'running')||lock
            error('Stage13:InvalidTransition','Step requires an idle running session.');
        end
        if index>=simulator.sampleCount
            error('Stage13:Complete','Simulation is complete.');
        end
        item=processNext();
    end
    function item=processNext()
        if lock
            error('Stage13:Busy','A sample callback is active.');
        end
        lock=true;
        try
            index=index+1;
            sample=simulator.samples(index);
            frames=encodeSensorSample(sample,simulator.readings(index,:));
            bus.Transmit(frames);
            txn=bus.Receive(index);
            received=sample;
            received.sequenceNumber=txn.sequenceNumber;
            received.scenario=txn.scenario;
        catch problem
            lock=false;
            recordFailure(problem);
            state='stopped';
            releaseResources();
            rethrow(problem);
        end
        try
            item=processVirtualEngineSample(received,txn.reading);
            item.reconstructedReading=txn.reading;
            item.generatedReading=simulator.readings(index,:);
            item.simulationTimeSeconds=sample.simulationTimeSeconds;
            item.sequenceNumber=txn.sequenceNumber;
            completed=completed+1;
            resultStore{completed}=item;
        catch problem
            inferCount=inferCount+1;
            lock=false;
            state='stopped';
            releaseResources();
            rethrow(problem);
        end
        try
            if ~isempty(callback)
                callback(item);
            end
        catch problem
            lock=false;
            state='stopped';
            releaseResources();
            rethrow(problem);
        end
        lock=false;
    end
    function recordFailure(problem)
        if startsWith(problem.identifier,'Stage12:')
            if ~isempty(bus)
                try
                    lastCounters=bus.Counters();
                catch
                end
            end
            if lastCounters.transportErrors==0
                lastCounters.transportErrors=1;
            end
        end
    end
    function pauseController()
        if ~strcmp(state,'running')
            error('Stage13:InvalidTransition','Pause requires running state.');
        end
        stopTicker();
        state='paused';
    end
    function resumeController()
        if ~strcmp(state,'paused')
            error('Stage13:InvalidTransition','Resume requires paused state.');
        end
        state='running';
        if strcmp(mode,'timer')&&~isempty(ticker)&&isvalid(ticker)
            start(ticker);
        end
    end
    function stopController()
        if ~any(strcmp(state,{'running','paused'}))
            error('Stage13:InvalidTransition','Stop requires running or paused state.');
        end
        state='stopped';
        releaseResources();
    end
    function resetController()
        if any(strcmp(state,{'running','paused'}))
            state='stopped';
            releaseResources();
        end
        state='ready'; index=0; completed=0; inferCount=0; resultStore=cell(simulator.sampleCount,1);
        lastCounters=struct('transmittedFrames',0,'receivedFrames',0,'transportErrors',0,'unexpectedDuplicates',0,'incompleteSamples',0);
    end
    function cleanupController()
        if ~strcmp(state,'disposed')
            state='disposed';
        end
        releaseResources();
    end
    function stopTicker()
        if ~isempty(ticker)&&isvalid(ticker)&&strcmp(ticker.Running,'on')
            ticker.stop();
        end
    end
    function releaseResources()
        timerObject=ticker; ticker=[];
        if ~isempty(timerObject)
            try
                if isvalid(timerObject)
                    if strcmp(timerObject.Running,'on')
                        timerObject.stop();
                    end
                    delete(timerObject);
                end
            catch
            end
        end
        transport=bus; bus=[];
        if ~isempty(transport)
            try
                lastCounters=transport.Counters();
            catch
            end
            try
                transport.Cleanup();
            catch
            end
        end
    end
    function timerError(~,~)
        state='stopped';
        releaseResources();
    end
    function value=getState()
        value=state;
    end
    function value=getResults()
        value=resultStore(1:completed);
    end
    function value=getCounters()
        c=lastCounters;
        if ~isempty(bus)
            try
                c=bus.Counters();
            catch
            end
        end
        c.transportErrors=max(c.transportErrors,0);
        c.reconstructedSamples=completed;
        c.mlInferenceErrors=inferCount;
        c.currentSequence=index;
        value=c;
    end
end
