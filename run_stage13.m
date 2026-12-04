function app=run_stage13(visibility,speechBackend)
%RUN_STAGE13 Launch the Stage 10 dashboard with automatic CAN monitoring.
if nargin<1||isempty(visibility), visibility="on"; end
if nargin<2, speechBackend=[]; end
root=fileparts(mfilename('fullpath')); addpath(fullfile(root,'src','dashboard'),fullfile(root,'src','simulation'), ...
    fullfile(root,'src','can'),fullfile(root,'src','inference'),fullfile(root,'src','preprocessing'), ...
    fullfile(root,'src','anomaly'),fullfile(root,'src','explainability'),fullfile(root,'src','alerts'));
app=run_stage10(visibility,speechBackend); app=attachStage13Monitoring(app);
end
