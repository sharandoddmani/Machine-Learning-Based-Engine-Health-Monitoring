function logger=createStage14SessionLogger(outputRoot)
%CREATESTAGE14SESSIONLOGGER Create a unique directory and CSV session logger.
if nargin<1||isempty(outputRoot)
    outputRoot=fullfile(pwd,'results','sessions');
end
if ~isfolder(outputRoot)
    try
        [ok,msg]=mkdir(outputRoot);
    catch problem
        error('Stage14:LoggingDirectory','Cannot create output directory: %s',problem.message);
    end
    if ~ok
        error('Stage14:LoggingDirectory','Cannot create output directory: %s',msg);
    end
end
id=['session_' char(datetime('now','TimeZone','UTC','Format','yyyyMMdd_HHmmss_SSS')) '_' char(java.util.UUID.randomUUID)];
folder=fullfile(outputRoot,id);
try
    [ok,msg]=mkdir(folder);
catch problem
    error('Stage14:LoggingDirectory','Cannot create session directory: %s',problem.message);
end
if ~ok
    error('Stage14:LoggingDirectory','Cannot create session directory: %s',msg);
end
rows=emptySampleTable(); eventTimes=datetime.empty(0,1); eventTimes.TimeZone='UTC';
events=table(eventTimes,strings(0,1),strings(0,1),strings(0,1),zeros(0,1),'VariableNames',{'timestamp_utc','event','scenario','severity','sample_sequence_number'}); closed=false; eventsMerged=false;
started=datetime('now','TimeZone','UTC');
alertRows=struct('timestamp_utc',{},'sample_sequence_number',{},'alert_category',{},'abnormal_sensor_names',{},'low_high_status',{},'alert_message',{},'speech_request_status',{}); errorRows=struct('timestamp_utc',{},'sample_sequence_number',{},'error_identifier',{},'error_message',{});
logger=struct('SessionId',id,'Folder',folder,'Append',@append,'AddEvent',@addEvent,'AddAlert',@addAlert,'AddTransportError',@addTransportError,'Close',@closeLogger,'Count',@countRows);
    function count=countRows()
        count=height(rows);
    end
    function append(item,c)
        if closed
            error('Stage14:LoggerClosed','Session logger is closed.');
        end
        if any(rows.sample_sequence_number==item.sequenceNumber)
            error('Stage14:DuplicateLoggedSample','A CAN sample sequence can be logged only once.');
        end
        names={'engine_rpm','lub_oil_pressure','fuel_pressure','coolant_pressure','lub_oil_temp','coolant_temp'};
        values=num2cell(item.reconstructedReading);
        r=table(string(id),item.timestamp,item.simulationTimeSeconds,item.sequenceNumber,string(item.scenario),string(item.injectionScenario),logical(item.injectionActive),string(item.injectionSeverity),values{:}, ...
            item.predictedClass,item.class0Score,item.class1Score,string(item.individualAnomalyStatuses{1}),string(item.individualAnomalyStatuses{2}),string(item.individualAnomalyStatuses{3}),string(item.individualAnomalyStatuses{4}),string(item.individualAnomalyStatuses{5}),string(item.individualAnomalyStatuses{6}), ...
            item.totalAnomalyCount,c.transmittedFrames,c.receivedFrames,c.reconstructedSamples,c.transportErrors,c.incompleteSamples,c.unexpectedDuplicates,c.mlInferenceErrors, ...
            'VariableNames',[{'session_id','timestamp_utc','simulation_elapsed_seconds','sample_sequence_number','active_scenario','injection_scenario','injection_active','injection_severity'},names,{'predicted_class','class_0_score','class_1_score','engine_rpm_reference_status','lub_oil_pressure_reference_status','fuel_pressure_reference_status','coolant_pressure_reference_status','lub_oil_temp_reference_status','coolant_temp_reference_status','total_anomaly_count','transmitted_can_frame_count','received_can_frame_count','reconstructed_sample_count','transport_error_count','incomplete_sample_count','unexpected_duplicate_count','ml_inference_error_count'}]);
        if isempty(rows)
            rows=r;
        else
            rows=[rows;r];
        end
    end
    function addEvent(e)
        events=[events;table(e.timestamp,string(e.event),string(e.scenario),string(e.severity),e.sequenceNumber,'VariableNames',{'timestamp_utc','event','scenario','severity','sample_sequence_number'})];
    end
    function addAlert(item)
        if isempty(item.voiceAlertMessage)
            return;
        end
        alertRows(end+1)=struct('timestamp_utc',item.timestamp,'sample_sequence_number',item.sequenceNumber,'alert_category','statistical_sensor_anomaly', ...
            'abnormal_sensor_names',strjoin(item.abnormalSensorNames,';'),'low_high_status',strjoin(item.anomalyDirections,';'), ...
            'alert_message',item.voiceAlertMessage,'speech_request_status',item.voiceOutcome);
    end
    function addTransportError(e)
        errorRows(end+1)=struct('timestamp_utc',e.timestamp,'sample_sequence_number',e.sequenceNumber,'error_identifier',e.identifier,'error_message',e.message);
    end
    function closeLogger(status,c,configuration,allEvents,errors)
        if closed
            return;
        end
        if ~eventsMerged
            for n=1:numel(allEvents)
                addEvent(allEvents(n));
            end
            eventsMerged=true;
        end
        writeRoundTripCSV(rows,fullfile(folder,'sensor_data.csv'));
        writeRoundTripCSV(events,fullfile(folder,'scenario_events.csv'));
        if isempty(errorRows)
            errorTable=table('Size',[0 4],'VariableTypes',{'datetime','double','string','string'}, ...
                'VariableNames',{'timestamp_utc','sample_sequence_number','error_identifier','error_message'});
        else
            errorTable=struct2table(errorRows);
        end
        for n=1:numel(errors), addTransportError(errors(n)); end
        if ~isempty(errorRows)
            errorTable=struct2table(errorRows);
        end
        writeRoundTripCSV(errorTable,fullfile(folder,'transport_errors.csv'));
        if isempty(alertRows)
            emptyAlerts=table('Size',[0 7],'VariableTypes', ...
                {'datetime','double','string','string','string','string','string'}, ...
                'VariableNames',{'timestamp_utc','sample_sequence_number','alert_category', ...
                'abnormal_sensor_names','low_high_status','alert_message','speech_request_status'});
            writeRoundTripCSV(emptyAlerts,fullfile(folder,'alert_history.csv'));
        else
            writeRoundTripCSV(struct2table(alertRows),fullfile(folder,'alert_history.csv'));
        end
        validateSummaryInputs(c,configuration,height(rows));
        f=fopen(fullfile(folder,'session_summary.txt'),'w');
        if f<0
            error('Stage14:LoggingWrite','Cannot write session summary.');
        end
        guard=onCleanup(@()fclose(f));
        ended=datetime('now','TimeZone','UTC'); duration=seconds(ended-started);
        fprintf(f,'Session ID: %s\nStarted UTC: %s\nEnded UTC: %s\nMonitoring duration seconds: %.6f\nPlanned samples: %d\nSampling interval seconds: %.6f\nGenerated samples: %d\nReconstructed samples: %d\nSuccessfully inferred samples: %d\nLogged samples: %d\nWithin-reference logged samples: %d\nAnomalous logged samples: %d\nClass 0 predictions: %d\nClass 1 predictions: %d\nTX frames: %d\nRX frames: %d\nTransport errors: %d\nIncomplete samples: %d\nUnexpected duplicates: %d\nML inference errors: %d\nScenario injection events: %d\nGenerated alerts: %d\nStatus: %s\n', ...
            id,char(started),char(ended),duration,configuration.plannedSampleCount,configuration.samplingInterval, ...
            c.generatedSamples,c.reconstructedSamples,c.successfullyInferredSamples,height(rows),withinCount(rows), ...
            height(rows)-withinCount(rows),classCount(rows,0),classCount(rows,1),c.transmittedFrames,c.receivedFrames, ...
            c.transportErrors,c.incompleteSamples,c.unexpectedDuplicates,c.mlInferenceErrors,numel(allEvents),numel(alertRows),status);
        sensorNames={'engine_rpm','lub_oil_pressure','fuel_pressure','coolant_pressure','lub_oil_temp','coolant_temp'};
        for q=1:6, statusColumn=rows{:,17+q}; fprintf(f,'%s LOW: %d HIGH: %d\n',sensorNames{q},sum(statusColumn=="LOW"),sum(statusColumn=="HIGH")); end
        fprintf(f,'Exported files:\n%s\n%s\n%s\n%s\n%s\n',fullfile(folder,'sensor_data.csv'),fullfile(folder,'alert_history.csv'),fullfile(folder,'scenario_events.csv'),fullfile(folder,'transport_errors.csv'),fullfile(folder,'session_summary.txt'));
        closed=true;
    end
end
function writeRoundTripCSV(data,filename)
% Serialize floating-point columns with enough digits for IEEE-754 round trips.
variables=data.Properties.VariableNames;
for k=1:numel(variables)
    values=data.(variables{k});
    if isfloat(values)
        data.(variables{k})=compose('%.17g',values);
    elseif isinteger(values)
        data.(variables{k})=string(values);
    end
end
writetable(data,filename);
end
function validateSummaryInputs(c,configuration,loggedSamples)
configurationFields={'plannedSampleCount','samplingInterval'};
counterFields={'generatedSamples','reconstructedSamples','successfullyInferredSamples', ...
    'transmittedFrames','receivedFrames','transportErrors','incompleteSamples', ...
    'unexpectedDuplicates','mlInferenceErrors'};
if ~isstruct(configuration)||~isscalar(configuration)||~all(isfield(configuration,configurationFields))
    error('Stage14:LoggerContract','Configuration must include plannedSampleCount and samplingInterval.');
end
if ~isstruct(c)||~isscalar(c)||~all(isfield(c,counterFields))
    error('Stage14:LoggerContract','Counters must include generated, reconstructed, inferred, and transport totals.');
end
for n=1:numel(counterFields)
    countValue=c.(counterFields{n});
    if ~isnumeric(countValue)||~isreal(countValue)||~isscalar(countValue)||~isfinite(countValue)||countValue<0||countValue~=fix(countValue)
        error('Stage14:LoggerCounts','Counter fields must be finite nonnegative integer scalars.');
    end
end
if ~isnumeric(configuration.plannedSampleCount)||~isreal(configuration.plannedSampleCount)|| ...
        ~isscalar(configuration.plannedSampleCount)||~isfinite(configuration.plannedSampleCount)|| ...
        configuration.plannedSampleCount<0||configuration.plannedSampleCount~=fix(configuration.plannedSampleCount)|| ...
        ~isnumeric(configuration.samplingInterval)||~isreal(configuration.samplingInterval)|| ...
        ~isscalar(configuration.samplingInterval)||~isfinite(configuration.samplingInterval)||configuration.samplingInterval<=0
    error('Stage14:LoggerCounts','Planned sample count and sampling interval must be valid numeric scalars.');
end
if c.generatedSamples>configuration.plannedSampleCount|| ...
        c.generatedSamples<c.reconstructedSamples|| ...
        c.reconstructedSamples<c.successfullyInferredSamples|| ...
        c.successfullyInferredSamples<loggedSamples
    error('Stage14:LoggerCounts','Session sample counters are inconsistent.');
end
end
function value=withinCount(rows)
if isempty(rows)
    value=0;
    return;
end
statuses=rows{:,18:23}; value=sum(all(statuses=="WITHIN_RANGE",2));
end
function t=emptySampleTable()
names={'session_id','timestamp_utc','simulation_elapsed_seconds','sample_sequence_number','active_scenario','injection_scenario','injection_active','injection_severity', ...
    'engine_rpm','lub_oil_pressure','fuel_pressure','coolant_pressure','lub_oil_temp','coolant_temp','predicted_class','class_0_score','class_1_score', ...
    'engine_rpm_reference_status','lub_oil_pressure_reference_status','fuel_pressure_reference_status','coolant_pressure_reference_status','lub_oil_temp_reference_status','coolant_temp_reference_status', ...
    'total_anomaly_count','transmitted_can_frame_count','received_can_frame_count','reconstructed_sample_count','transport_error_count','incomplete_sample_count','unexpected_duplicate_count','ml_inference_error_count'};
types=[{'string','datetime','double','double','string','string','logical','string'},repmat({'double'},1,6),repmat({'double'},1,3),repmat({'string'},1,6),repmat({'double'},1,8)];
t=table('Size',[0 numel(names)],'VariableTypes',types,'VariableNames',names);
t.timestamp_utc.TimeZone='UTC';
end
function value=classCount(rows,label)
if isempty(rows)
    value=0;
else
    value=sum(rows.predicted_class==label);
end
end
