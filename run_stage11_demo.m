function outputs=run_stage11_demo()
%RUN_STAGE11_DEMO Run each supported profile followed by the mixed demonstration.
scenarios={'within_reference','cooling','lubrication','fuel_low','fuel_high', ...
    'engine_speed_low','engine_speed_high','multiple','mixed'}; outputs=cell(size(scenarios));
for k=1:numel(scenarios), fprintf('\n=== Stage 11 scenario: %s ===\n',scenarios{k});
    cfg=struct('scenario',scenarios{k},'durationSeconds',60,'samplingInterval',1,'randomSeed',11);
    outputs{k}=run_stage11(cfg,false);
end
end
