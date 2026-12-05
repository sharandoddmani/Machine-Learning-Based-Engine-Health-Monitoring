function app=run_stage14(visibility,speechBackend)
%RUN_STAGE14 Launch Stage 13 dashboard with runtime scenarios and logging.
if nargin<1
    visibility='on';
end
if nargin<2
    speechBackend=[];
end
root=fileparts(mfilename('fullpath'));
addpath(root);
addpath(genpath(fullfile(root,'src')));
app=run_stage13(visibility,speechBackend);
end
