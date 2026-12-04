function backend = createWindowsSpeechBackend()
%CREATEWINDOWSSPEECHBACKEND Create async Windows SAPI adapter when available.
backend = struct('Available',false,'Status','Windows SAPI speech is unavailable.', ...
    'Speak',@unavailable,'Stop',@() [],'Close',@() []);
if ~ispc, return; end
try
    voice = actxserver('SAPI.SpVoice');
    backend.Available=true; backend.Status='Windows SAPI available';
    backend.Speak=@speak; backend.Stop=@stop; backend.Close=@close;
catch problem
    backend.Status=['Windows SAPI unavailable: ' problem.message];
end
    function speak(message), invoke(voice,'Speak',char(message),1); end % SVSFlagsAsync
    function stop()
        try
            invoke(voice,'Speak','',3);
        catch
        end
    end % purge and stop
    function close()
        stop();
        try
            delete(voice);
        catch
        end
    end
    function unavailable(~), error('EngineAlert:SpeechUnavailable','Windows SAPI is unavailable.'); end
end
