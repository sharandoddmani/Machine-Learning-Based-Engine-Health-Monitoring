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
state='ready'; index=0; generatedCount=0; reconstructedCount=0; completed=0; lock=false; ticker=[]; bus=[]; resultStore=cell(simulator.sampleCount,1);
timerStatusValue='not started'; lastCallbackError=struct('identifier','','message','');
injection=struct('active',false,'scenario','','severity','','endTime',0,'startedAt',NaT,'count',0); events=struct('timestamp',{},'event',{},'scenario',{},'severity',{},'sequenceNumber',{}); transportErrorLog=struct('timestamp',{},'sequenceNumber',{},'identifier',{},'message',{});
inferCount=0;
lastCounters=struct('transmittedFrames',0,'receivedFrames',0,'transportErrors',0,'unexpectedDuplicates',0,'incompleteSamples',0);
sessionConfiguration=simulator.configuration;
sessionConfiguration.plannedSampleCount=simulator.sampleCount;
controller=struct('Start',@startController,'Pause',@pauseController,'Resume',@resumeController,'Stop',@stopController,'Reset',@resetController, ...
    'Step',@step,'State',@getState,'Counters',@getCounters,'Results',@getResults,'Cleanup',@cleanupController, ...
    'Configuration',sessionConfiguration,'Simulation',simulator,'Inject',@injectScenario,'ClearInjection',@clearInjection, ...
    'InjectionStatus',@getInjectionStatus,'Events',@getEvents,'TransportErrors',@getTransportErrors, ...
    'TimerStatus',@getTimerStatus,'LastCallbackError',@getLastCallbackError);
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
                timerStatusValue='on';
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
                endInjectionAtSessionEnd();
                state='stopped';
                releaseResources();
            end
        catch problem
            lastCallbackError=struct('identifier',problem.identifier,'message',problem.message);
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
            sample=simulator.samples(index); reading=simulator.readings(index,:);
            generatedCount=generatedCount+1;
            if injection.active
                if sample.simulationTimeSeconds>=injection.endTime
                    closeInjection('automatic_recovery',sample);
                else
                    reading=applyInjection(reading,injection.scenario,injection.severity,simulator.reference);
                end
            end
            frames=encodeSensorSample(sample,reading);
            bus.Transmit(frames);
            txn=bus.Receive(index);
            reconstructedCount=reconstructedCount+1;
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
            item.generatedReading=reading;
            item.injectionActive=injection.active;
            if injection.active
                item.injectionScenario=injection.scenario;
                item.injectionSeverity=injection.severity;
            else
                item.injectionScenario='';
                item.injectionSeverity='';
            end
            item.simulationTimeSeconds=sample.simulationTimeSeconds;
            item.sequenceNumber=txn.sequenceNumber;
            completed=completed+1;
            resultStore{completed}=item;
            if index>=simulator.sampleCount
                endInjectionAtSessionEnd();
            end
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
            if isempty(transportErrorLog)||transportErrorLog(end).sequenceNumber~=index||~strcmp(transportErrorLog(end).identifier,problem.identifier)||~strcmp(transportErrorLog(end).message,problem.message)
                transportErrorLog(end+1)=struct('timestamp',datetime('now','TimeZone','UTC'),'sequenceNumber',index,'identifier',problem.identifier,'message',problem.message);
            end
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
        endInjectionAtSessionEnd();
        state='stopped';
        releaseResources();
    end
    function resetController()
        if any(strcmp(state,{'running','paused'}))
            endInjectionAtSessionEnd();
            state='stopped';
            releaseResources();
        end
        state='ready'; index=0; generatedCount=0; reconstructedCount=0; completed=0; inferCount=0; resultStore=cell(simulator.sampleCount,1);
        timerStatusValue='not started'; lastCallbackError=struct('identifier','','message','');
        events=struct('timestamp',{},'event',{},'scenario',{},'severity',{},'sequenceNumber',{});
        transportErrorLog=struct('timestamp',{},'sequenceNumber',{},'identifier',{},'message',{});
        lastCounters=struct('transmittedFrames',0,'receivedFrames',0,'transportErrors',0,'unexpectedDuplicates',0,'incompleteSamples',0);
    end
    function injectScenario(scenario,severity,durationSeconds)
        if ~any(strcmp(state,{'running','paused'}))
            error('Stage14:InjectionState','Injection requires an active session.');
        end
        scenario=char(scenario); severity=char(severity);
        scenarios={'cooling','lubrication','fuel_low','fuel_high','engine_speed_low','engine_speed_high','multiple'};
        if ~any(strcmp(scenario,scenarios))
            error('Stage14:Scenario','Unsupported injection scenario.');
        end
        if ~any(strcmp(severity,{'Mild','Moderate','Severe'}))
            error('Stage14:Severity','Unsupported severity.');
        end
        if ~isscalar(durationSeconds)||~isfinite(durationSeconds)||durationSeconds<=0
            error('Stage14:Duration','Duration must be positive.');
        end
        if injection.active
            closeInjection('replaced_by_new_injection',simulator.samples(max(1,index)));
        end
        injection.active=true; injection.scenario=scenario; injection.severity=severity;
        injection.endTime=index*simulator.configuration.samplingInterval+durationSeconds;
        injection.startedAt=datetime('now','TimeZone','UTC'); injection.count=injection.count+1;
        addEvent('injection_start',scenario,severity,index);
    end
    function clearInjection()
        if injection.active
            closeInjection('manual_cancellation',simulator.samples(max(1,index)));
        end
    end
    function closeInjection(kind,sample)
        addEvent(kind,injection.scenario,injection.severity,sample.sequenceNumber);
        injection.active=false; injection.scenario=''; injection.severity='';
    end
    function endInjectionAtSessionEnd()
        if injection.active
            sample=simulator.samples(max(1,min(index,simulator.sampleCount)));
            closeInjection('session_ended',sample);
        end
    end
    function addEvent(kind,sc,se,seq)
        events(end+1)=struct('timestamp',datetime('now','TimeZone','UTC'),'event',kind,'scenario',sc,'severity',se,'sequenceNumber',seq);
    end
    function x=applyInjection(x,sc,se,ref)
        % Deviations are multiples of full saved reference-range width.
        scale=struct('Mild',0.25,'Moderate',0.5,'Severe',1.0); d=(ref.upperBoundary-ref.lowerBoundary)*scale.(se);
        switch sc
            case 'cooling', x([4 6])=ref.upperBoundary([4 6])+d([4 6]);
            case 'lubrication', x(2)=ref.lowerBoundary(2)-d(2); x(5)=ref.upperBoundary(5)+d(5);
            case 'fuel_low', x(3)=ref.lowerBoundary(3)-d(3);
            case 'fuel_high', x(3)=ref.upperBoundary(3)+d(3);
            case 'engine_speed_low', x(1)=ref.lowerBoundary(1)-d(1);
            case 'engine_speed_high', x(1)=ref.upperBoundary(1)+d(1);
            case 'multiple', x([1 3])=ref.lowerBoundary([1 3])-d([1 3]); x([2 5])=ref.upperBoundary([2 5])+d([2 5]);
        end
    end
    function value=getInjectionStatus()
        value=injection;
        value.remainingSeconds=0;
        if injection.active&&index<simulator.sampleCount
            value.remainingSeconds=max(0,injection.endTime-simulator.samples(index+1).simulationTimeSeconds);
        end
    end
    function value=getEvents(), value=events; end
    function value=getTransportErrors(), value=transportErrorLog; end
    function cleanupController()
        endInjectionAtSessionEnd();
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
            timerStatusValue='off';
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
        if isempty(lastCallbackError.message)
            lastCallbackError=struct('identifier','MATLAB:TimerCallbackError', ...
                'message','MATLAB reported an asynchronous timer callback error.');
        end
        state='stopped';
        releaseResources();
    end
    function value=getState()
        value=state;
    end
    function value=getTimerStatus()
        if any(strcmp(state,{'stopped','disposed','ready'}))
            value='off';
            return;
        end
        value=timerStatusValue;
        if ~isempty(ticker)
            try
                if isvalid(ticker)
                    value=char(ticker.Running);
                end
            catch
            end
        end
    end
    function value=getLastCallbackError()
        value=lastCallbackError;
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
        c.generatedSamples=generatedCount;
        c.reconstructedSamples=reconstructedCount;
        c.successfullyInferredSamples=completed;
        c.mlInferenceErrors=inferCount;
        c.currentSequence=index;
        value=c;
    end
end
