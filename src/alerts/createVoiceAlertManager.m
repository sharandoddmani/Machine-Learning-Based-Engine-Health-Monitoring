function manager = createVoiceAlertManager(backend)
%CREATEVOICEALERTMANAGER Apply anomaly-signature suppression and speech controls.
if isempty(backend)
    backend=createWindowsSpeechBackend();
end
if ~all(isfield(backend,{'Available','Speak','Stop','Close'}))
    error('EngineAlert:InvalidBackend','Backend must expose Available, Speak, Stop, and Close.');
end
enabled=logical(backend.Available); lastSignature=''; activeMessage=''; state=backend.Status; lastOutcome='not_requested';
manager=struct('SetEnabled',@setEnabled,'AnnounceAutomatic',@automatic, ...
    'Replay',@replay,'Stop',@stop,'ClearCurrent',@clearCurrent,'Close',@close,'Status',@getStatus, ...
    'Enabled',@getEnabled,'Signature',@getSignature,'LastOutcome',@getLastOutcome);
    function setEnabled(value)
        enabled=logical(value);
        if ~enabled
            safeStop();
            state='Voice disabled';
        elseif backend.Available
            state='Voice enabled';
        else
            state=backend.Status;
        end
        % Re-enable preserves lastSignature; only a changed signature or replay speaks.
    end
    function outcome=automatic(result)
        abnormal=result.parameters([result.parameters.statisticalAnomalyDetected]);
        if isempty(abnormal)
            lastSignature='';
            activeMessage='';
            outcome='suppressed';
            lastOutcome=outcome;
            return;
        end
        signature=strjoin(arrayfun(@(e)[e.featureName ':' e.statisticalStatus],abnormal,'UniformOutput',false),'|');
        activeMessage=buildVoiceAlertMessage(result);
        if ~enabled
            outcome='unavailable';
            lastOutcome=outcome;
            return;
        end
        if strcmp(signature,lastSignature)
            outcome='suppressed';
            lastOutcome=outcome;
            return;
        end
        lastSignature=signature; outcome=speak(activeMessage); lastOutcome=outcome;
    end
    function outcome=replay()
        if isempty(activeMessage)
            outcome='suppressed';
            return;
        end
        if ~enabled
            outcome='unavailable';
            return;
        end
        outcome=speak(activeMessage);
    end
    function outcome=speak(message)
        safeStop();
        if ~backend.Available
            state=backend.Status;
            outcome='unavailable';
            return;
        end
        try
            backend.Speak(message);
            state='Speech requested (audible playback not verified)';
            outcome='requested';
        catch problem
            state=['Speech failed: ' problem.message];
            outcome='failed';
        end
    end
    function stop()
        safeStop();
        state='Speech cancelled';
    end
    function clearCurrent()
        activeMessage='';
    end
    function safeStop()
        try
            backend.Stop();
        catch
        end
    end
    function close()
        safeStop();
        try
            backend.Close();
        catch
        end
    end
    function value=getStatus()
        value=state;
    end
    function value=getLastOutcome()
        value=lastOutcome;
    end
    function value=getEnabled()
        value=enabled;
    end
    function value=getSignature()
        value=lastSignature;
    end
end
