function controller=createSimulationController(configuration,callback,mode)
%CREATESIMULATIONCONTROLLER Synchronous or bounded timer-driven controller.
% callback(result) is invoked once per processed sample; timer BusyMode=drop.
if nargin < 1
    configuration = struct();
end
if nargin < 2
    callback = [];
end
if nargin < 3
    mode = 'sync';
end
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root,'src','anomaly'),fullfile(root,'src','preprocessing'));
reference=loadSensorReferenceRanges(fullfile(root,'data','processed','sensor_reference_ranges.mat'));
simulation=createVirtualSensorSimulator(reference,configuration);
index=0; state='ready'; timerObject=[];
results=cell(simulation.sampleCount,1);
errors=cell(2*simulation.sampleCount+1,1);
resultCount=0; errorCount=0; busy=false;
controller=struct('Start',@startController,'Pause',@pauseController,'Resume',@resumeController,'Stop',@stopController,'Reset',@resetController,'State',@getState,'RunSynchronously',@runSync,'Results',@getResults,'Errors',@getErrors,'Cleanup',@cleanupController);
    function startController()
        if ~strcmp(state,'ready')&&~strcmp(state,'paused')
            error('VirtualSimulation:State','Start requires ready or paused state; use Resume for paused simulations.');
        end
        if strcmp(mode,'sync')
            runSync();
            return;
        end
        if isempty(timerObject)||~isvalid(timerObject)
            timerObject=timer('ExecutionMode','fixedSpacing','Period',simulation.configuration.samplingInterval,'BusyMode','drop','TimerFcn',@tick,'ErrorFcn',@timerError);
        end
        previousState=state;
        try
            timerObject.start();
            state='running';
        catch problem
            state=previousState;
            if isvalid(timerObject)&&strcmp(timerObject.Running,'on')
                try
                    timerObject.stop();
                catch
                    if isvalid(timerObject)&&strcmp(timerObject.Running,'on')
                        state='running';
                    end
                end
            end
            rethrow(problem);
        end
    end
    function runSync()
        if busy
            error('VirtualSimulation:Busy','Sample processing is already active.');
        end
        state = 'running';
        busy = true;
        try
            while index < simulation.sampleCount && strcmp(state,'running')
                processNext();
            end
            if strcmp(state,'running')
                state = 'stopped';
            end
        catch problem
            busy = false;
            rethrow(problem);
        end
        busy = false;
    end
    function tick(~,~)
        if ~strcmp(state,'running') || busy
            return;
        end
        busy = true;
        try
            processNext();
            if index >= simulation.sampleCount
                stopController();
            end
        catch problem
            busy = false;
            rethrow(problem);
        end
        busy = false;
    end
    function processNext()
        index=index+1;
        sample=simulation.samples(index);
        reading=simulation.readings(index,:);
        try
            result=processVirtualEngineSample(sample,reading);
            resultCount=resultCount+1;
            results{resultCount}=result;
            if ~isempty(callback)
                try
                    callback(result);
                catch problem
                    errorCount=errorCount+1;
                    errors{errorCount}=sprintf('Callback sample %d: %s',index,problem.message);
                end
            end
        catch problem
            errorCount=errorCount+1;
            errors{errorCount}=sprintf('Sample %d: %s',index,problem.message);
        end
    end
    function pauseController()
        if strcmp(state,'running')
            if ~isempty(timerObject)&&isvalid(timerObject)&&strcmp(timerObject.Running,'on')
                timerObject.stop();
            end
            state='paused';
        end
    end
    function resumeController()
        if ~strcmp(state,'paused')
            error('VirtualSimulation:State','Resume requires paused state.');
        end
        startController();
    end
    function stopController()
        if ~isempty(timerObject)&&isvalid(timerObject)&&strcmp(timerObject.Running,'on')
            timerObject.stop();
        end
        if ~strcmp(state,'disposed')
            state='stopped';
        end
    end
    function resetController()
        stopController();
        index=0; resultCount=0; errorCount=0;
        results=cell(simulation.sampleCount,1);
        errors=cell(2*simulation.sampleCount+1,1);
        state='ready';
    end
    function cleanupController()
        stopController();
        if ~isempty(timerObject)&&isvalid(timerObject)
            timerObject.delete();
        end
        timerObject=[];
        state='disposed';
    end
    function value=getState()
        value=state;
    end
    function value=getResults()
        value=results(1:resultCount);
    end
    function value=getErrors()
        value=errors(1:errorCount);
    end
    function timerError(~,event)
        errorCount=errorCount+1;
        errors{errorCount}=event.Data.Message;
        stopController();
    end
end
