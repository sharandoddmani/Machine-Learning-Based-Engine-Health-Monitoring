function app = run_stage10(visibility, speechBackend)
%RUN_STAGE10 Launch the advanced statistical and explainable dashboard.
% app = run_stage10("off", mockBackend) supports automated checks.
if nargin < 1 || isempty(visibility), visibility = "on"; end
if nargin < 2, speechBackend = []; end
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'src','dashboard'),fullfile(root,'src','inference'), ...
    fullfile(root,'src','preprocessing'),fullfile(root,'src','anomaly'), ...
    fullfile(root,'src','explainability'),fullfile(root,'src','alerts'));
app = createAdvancedEngineDashboard(fullfile(root,'data','processed','final_engine_model.mat'), ...
    fullfile(root,'data','processed','sensor_reference_ranges.mat'),visibility,speechBackend);
end
