function app=attachStage13Monitoring(app)
%ATTACHSTAGE13MONITORING Add CAN automatic controls to the Stage 10 dashboard.
ink=[0.95 0.97 0.98]; muted=[0.76 0.80 0.84]; panel=[0.15 0.16 0.18];
tab=uitab(app.Tabs,'Title','Automatic CAN');
grid=uigridlayout(tab,[1 2],'ColumnWidth',{310,'1x'},'Padding',[8 8 8 8], ...
    'ColumnSpacing',8);
controls=uigridlayout(grid,[14 2],'RowHeight',{24,30,24,30,24,30,24,30,32,32,32,32,28,'1x'}, ...
    'ColumnWidth',{'1x','1x'},'Padding',[8 8 8 8],'RowSpacing',4,'ColumnSpacing',6);
controls.Layout.Column=1;
modeLabel=uilabel(controls,'Text','Mode','FontColor',ink); modeLabel.Layout.Row=1;
mode=uidropdown(controls,'Items',{'Manual','Automatic'},'Value','Manual'); mode.Layout.Row=1; mode.Layout.Column=2;
scenarioLabel=uilabel(controls,'Text','Scenario','FontColor',ink); scenarioLabel.Layout.Row=2;
scenario=uidropdown(controls,'Items',{'mixed','within_reference','cooling','lubrication','fuel_low','fuel_high','engine_speed_low','engine_speed_high','multiple','recovery'},'Value','mixed'); scenario.Layout.Row=2; scenario.Layout.Column=2;
durationLabel=uilabel(controls,'Text','Duration (seconds)','FontColor',ink); durationLabel.Layout.Row=3;
duration=uieditfield(controls,'numeric','Value',60,'Limits',[1 65535],'RoundFractionalValues','on'); duration.Layout.Row=3; duration.Layout.Column=2;
intervalLabel=uilabel(controls,'Text','Sampling interval (seconds)','FontColor',ink,'WordWrap','on'); intervalLabel.Layout.Row=4; intervalLabel.Layout.Column=[1 2];
interval=uieditfield(controls,'numeric','Value',1,'Limits',[0.1 60]); interval.Layout.Row=5; interval.Layout.Column=[1 2];
startButton=uibutton(controls,'Text','Start'); startButton.Layout.Row=6; startButton.Layout.Column=1;
pauseButton=uibutton(controls,'Text','Pause'); pauseButton.Layout.Row=6; pauseButton.Layout.Column=2;
resumeButton=uibutton(controls,'Text','Resume'); resumeButton.Layout.Row=7; resumeButton.Layout.Column=1;
stopButton=uibutton(controls,'Text','Stop'); stopButton.Layout.Row=7; stopButton.Layout.Column=2;
resetButton=uibutton(controls,'Text','Reset'); resetButton.Layout.Row=8; resetButton.Layout.Column=[1 2];
stateLabel=uilabel(controls,'Text','State: ready','FontColor',ink); stateLabel.Layout.Row=9; stateLabel.Layout.Column=[1 2];
progressLabel=uilabel(controls,'Text','Elapsed: 0.0 s | Sample: 0 / 60','FontColor',muted); progressLabel.Layout.Row=10; progressLabel.Layout.Column=[1 2];
canLabel=uilabel(controls,'Text','CAN: disconnected | Virtual 1','FontColor',muted,'WordWrap','on'); canLabel.Layout.Row=11; canLabel.Layout.Column=[1 2];
stats=uilabel(controls,'Text',sprintf('TX 0 | RX 0\nReconstructed 0 | Sequence 0\nTransport errors 0 | Incomplete 0\nDuplicates 0 | ML errors 0'),'FontColor',ink,'WordWrap','on'); stats.Layout.Row=12; stats.Layout.Column=[1 2];
spacer=uilabel(controls,'Text',''); spacer.Layout.Row=[13 14]; spacer.Layout.Column=[1 2];
graphs=uigridlayout(grid,[3 2],'RowHeight',{'1x','1x','1x'},'ColumnWidth',{'1x','1x'},'Padding',[3 3 3 3],'RowSpacing',5,'ColumnSpacing',6); graphs.Layout.Column=2;
names={'Engine RPM','Lubrication oil pressure','Fuel pressure','Coolant pressure','Lubrication oil temperature','Coolant temperature'};
axes=gobjects(1,6); lines=gobjects(1,6); lowLines=gobjects(1,6); highLines=gobjects(1,6); latest=gobjects(1,6);
historyTime=cell(1,6); historyValue=cell(1,6); references=loadSensorReferenceRanges();
for k=1:6
    axes(k)=uiaxes(graphs); axes(k).Layout.Row=ceil(k/2); axes(k).Layout.Column=mod(k-1,2)+1;
    axes(k).Color=panel; axes(k).XColor=ink; axes(k).YColor=ink; axes(k).Toolbar.Visible='off';
    title(axes(k),names{k},'Color',ink); xlabel(axes(k),'Simulation time (seconds)');
    hold(axes(k),'on'); lines(k)=plot(axes(k),NaN,NaN,'Color',[0.2 0.8 0.9],'LineWidth',1.5);
    lowLines(k)=yline(axes(k),references.lowerBoundary(k),'--','Color',[1 0.75 0.25]);
    highLines(k)=yline(axes(k),references.upperBoundary(k),'--','Color',[1 0.35 0.4]);
    latest(k)=text(axes(k),0.02,0.96,'','Units','normalized','Color',ink, ...
        'VerticalAlignment','top','HorizontalAlignment','left','Clipping','on', ...
        'BackgroundColor',panel,'Margin',2);
    hold(axes(k),'off'); historyTime{k}=[]; historyValue{k}=[];
end
controller=[]; busy=false; closed=false;
app.AutomaticTab=tab; app.ModeSelector=mode; app.AutomaticController=@()controller;
app.StartAutomatic=@()startSession([],[]); app.PauseAutomatic=@()pauseSession([],[]);
app.ResumeAutomatic=@()resumeSession([],[]); app.StopAutomatic=@()stopSession([],[]);
startButton.ButtonPushedFcn=@startSession; pauseButton.ButtonPushedFcn=@pauseSession;
resumeButton.ButtonPushedFcn=@resumeSession; stopButton.ButtonPushedFcn=@stopSession;
resetButton.ButtonPushedFcn=@resetSession; mode.ValueChangedFcn=@modeChanged; app.Close=@close;
setSessionControls(false);
    function modeChanged(~,~)
        if busy
            mode.Value='Automatic';
            return;
        end
        setManualControls(strcmp(mode.Value,'Automatic'));
    end
    function setManualControls(automatic)
        for q=1:numel(app.Inputs)
            app.Inputs(q).Enable=onOff(~automatic);
        end
        app.AnalyzeButton.Enable=onOff(~automatic);
    end
    function setSessionControls(active)
        busy=active;
        mode.Enable=onOff(~active);
        scenario.Enable=onOff(~active);
        duration.Enable=onOff(~active);
        interval.Enable=onOff(~active);
        startButton.Enable=onOff(~active);
        pauseButton.Enable=onOff(active);
        resumeButton.Enable='off';
        stopButton.Enable=onOff(active);
        resetButton.Enable=onOff(~active);
        if active
            mode.Value='Automatic';
        end
        setManualControls(strcmp(mode.Value,'Automatic')||active);
    end
    function value=onOff(enabled)
        if enabled
            value='on';
        else
            value='off';
        end
    end
    function startSession(~,~)
        if busy||(~isempty(controller)&&~strcmp(controller.State(),'ready'))
            stateLabel.Text='State: invalid start transition';
            return;
        end
        setSessionControls(true);
        try
            cfg=struct('durationSeconds',duration.Value,'samplingInterval',interval.Value,'scenario',scenario.Value);
            cfg.executionMode='timer'; controller=createStage13AutomaticController(cfg,@onSample);
            controller.Start(); canLabel.Text='CAN: connected | Virtual 1'; refresh();
        catch problem
            setSessionControls(false); canLabel.Text=['CAN startup failed: ' problem.message];
            if ~isempty(controller)
                try
                    controller.Cleanup();
                catch
                end
            end
        end
    end
    function onSample(item)
        if closed||~isvalid(app.Figure)
            return;
        end
        for q=1:6
            historyTime{q}(end+1)=item.simulationTimeSeconds;
            historyValue{q}(end+1)=item.reconstructedReading(q);
            if numel(historyTime{q})>120
                historyTime{q}=historyTime{q}(end-119:end); historyValue{q}=historyValue{q}(end-119:end);
            end
            lines(q).XData=historyTime{q}; lines(q).YData=historyValue{q};
            abnormal=item.anomalyAnalysis.parameters(q).statisticalAnomalyDetected;
            if abnormal
                lines(q).Color=[1 0.25 0.25];
            else
                lines(q).Color=[0.2 0.8 0.9];
            end
            latest(q).String=sprintf('%.3f | %s',item.reconstructedReading(q),upper(item.individualAnomalyStatuses{q}));
        end
        % Keep the reconstructed doubles intact for manual dashboard analysis.
        for q=1:6
            app.Inputs(q).Value=sprintf('%.17g',item.reconstructedReading(q));
        end
        app.Analyze(); drawnow limitrate; refresh();
        if item.sequenceNumber==controller.Simulation.sampleCount
            stateLabel.Text='State: stopped'; canLabel.Text='CAN: disconnected | Virtual 1'; setSessionControls(false);
        end
    end
    function refresh()
        if isempty(controller)
            return;
        end
        c=controller.Counters(); state=controller.State();
        stateLabel.Text=['State: ' state];
        stats.Text=sprintf('TX %d | RX %d\nReconstructed %d | Sequence %d\nTransport errors %d | Incomplete %d\nDuplicates %d | ML errors %d', ...
            c.transmittedFrames,c.receivedFrames,c.reconstructedSamples,c.currentSequence, ...
            c.transportErrors,c.incompleteSamples,c.unexpectedDuplicates,c.mlInferenceErrors);
        progressLabel.Text=sprintf('Elapsed: %.1f s | Sample: %d / %d', ...
            c.currentSequence*controller.Configuration.samplingInterval,c.currentSequence,controller.Simulation.sampleCount);
        if any(strcmp(state,{'stopped','disposed'}))
            canLabel.Text='CAN: disconnected | Virtual 1'; setSessionControls(false);
        elseif strcmp(state,'paused')
            pauseButton.Enable='off'; resumeButton.Enable='on';
        else
            pauseButton.Enable='on'; resumeButton.Enable='off';
        end
    end
    function pauseSession(~,~)
        safeAction('Pause',@()controller.Pause());
    end
    function resumeSession(~,~)
        safeAction('Resume',@()controller.Resume());
    end
    function stopSession(~,~)
        safeAction('Stop',@()controller.Stop());
    end
    function safeAction(label,action)
        if isempty(controller)
            stateLabel.Text=['State: ' label ' requires active session'];
            return;
        end
        try
            action();
        catch problem
            stateLabel.Text=['State: ' problem.message];
        end
        refresh();
    end
    function resetSession(~,~)
        if ~isempty(controller)
            try
                controller.Cleanup();
            catch
            end
        end
        controller=[]; setSessionControls(false); mode.Value='Manual'; setManualControls(false);
        for q=1:6
            historyTime{q}=[]; historyValue{q}=[]; lines(q).XData=NaN; lines(q).YData=NaN; latest(q).String='';
        end
        app.Reset(); stateLabel.Text='State: ready'; progressLabel.Text='Elapsed: 0.0 s | Sample: 0 / 60';
        stats.Text=sprintf('TX 0 | RX 0\nReconstructed 0 | Sequence 0\nTransport errors 0 | Incomplete 0\nDuplicates 0 | ML errors 0');
        canLabel.Text='CAN: disconnected | Virtual 1';
    end
    function close()
        if closed
            return;
        end
        closed=true;
        if ~isempty(controller)
            try
                controller.Cleanup();
            catch
            end
        end
        try
            app.VoiceManager.Close();
        catch
        end
        if isvalid(app.Figure)
            delete(app.Figure);
        end
    end
end
