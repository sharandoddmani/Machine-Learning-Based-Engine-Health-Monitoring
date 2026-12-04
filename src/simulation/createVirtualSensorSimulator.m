function simulator = createVirtualSensorSimulator(reference, configuration)
%CREATEVIRTUALSENSORSIMULATOR Generate smooth, seeded synthetic sensor samples.
% Values are academic scenarios, not validated physical engine measurements.
if nargin < 1 || isempty(reference)
    reference = loadSensorReferenceRanges();
end
if nargin < 2
    configuration = struct();
end
defaults = struct('durationSeconds',60,'samplingInterval',1,'randomSeed',11,'scenario','mixed','transitionsSeconds',2);
configuration = merge(defaults,configuration);
if ~isscalar(configuration.durationSeconds)||~isfinite(configuration.durationSeconds)||configuration.durationSeconds<=0|| ...
        ~isscalar(configuration.samplingInterval)||~isfinite(configuration.samplingInterval)||configuration.samplingInterval<=0|| ...
        ~isscalar(configuration.randomSeed)||~isfinite(configuration.randomSeed)||configuration.randomSeed<0||configuration.randomSeed~=fix(configuration.randomSeed)|| ...
        ~isscalar(configuration.transitionsSeconds)||~isfinite(configuration.transitionsSeconds)||configuration.transitionsSeconds<0
    error('VirtualSimulation:Configuration','Duration, interval, seed, and transition settings are invalid.');
end
names={'within_reference','cooling','lubrication','fuel_low','fuel_high','engine_speed_low','engine_speed_high','multiple','recovery','mixed'};
scenario=lower(char(configuration.scenario));
if ~any(strcmp(scenario,names))
    error('VirtualSimulation:Scenario','Unsupported scenario: %s',scenario);
end
count=ceil(configuration.durationSeconds/configuration.samplingInterval);
times=(0:count-1)'*configuration.samplingInterval;
rng(configuration.randomSeed,'twister');
center=(reference.lowerBoundary+reference.upperBoundary)/2;
span=reference.upperBoundary-reference.lowerBoundary;
noiseScale=max(span*0.012,eps(max(1,abs(center))));
noise=zeros(count,6);
state=zeros(1,6);
for n=1:count
    state=0.72*state+0.28*randn(1,6).*noiseScale;
    noise(n,:)=state;
end
readings=repmat(center,count,1)+noise; labels=repmat({scenario},count,1);
for n=1:count
    t=times(n);
    [target,label]=profile(scenario,t,center,span,reference);
    if strcmp(scenario,'mixed')
        labels{n}=label;
    end
    ramp=1;
    if configuration.transitionsSeconds>0
        if strcmp(scenario,'mixed')
            edge=mod(t,10);
            ramp=min(1,edge/configuration.transitionsSeconds);
            if strcmp(label,'recovery')
                ramp=min(ramp,min(1,max(0,(60-t)/configuration.transitionsSeconds)));
            end
        else
            ramp=min(1,t/configuration.transitionsSeconds);
        end
    end
    readings(n,:)=readings(n,:)+(target-center)*ramp;
end
if any(~isfinite(readings(:)))||~isreal(readings)
    error('VirtualSimulation:Nonfinite','Generated readings must be finite and real.');
end
origin=datetime('now','TimeZone','UTC');
samples=repmat(struct('timestamp',origin,'sequenceNumber',0,'simulationTimeSeconds',0,'scenario',''),count,1);
for n=1:count
    samples(n)=struct('timestamp',origin+seconds(times(n)),'sequenceNumber',n,'simulationTimeSeconds',times(n),'scenario',labels{n});
end
simulator=struct('featureNames',{reference.featureNames},'readings',readings,'samples',samples,'configuration',configuration,'sampleCount',count,'reference',reference);
end
function [target,label]=profile(s,t,c,span,ref)
label=s;
if strcmp(s,'mixed')
    schedule={'within_reference','cooling','lubrication','fuel_high','multiple','recovery'};
    label=schedule{min(6,floor(t/10)+1)};
end
target=c;
margin=max(span*0.1,1e-9);
switch label
    case 'cooling', target([4 6])=ref.upperBoundary([4 6])+margin([4 6]);
    case 'lubrication', target(2)=ref.lowerBoundary(2)-margin(2); target(5)=ref.upperBoundary(5)+margin(5);
    case 'fuel_low', target(3)=ref.lowerBoundary(3)-margin(3);
    case 'fuel_high', target(3)=ref.upperBoundary(3)+margin(3);
    case 'engine_speed_low', target(1)=ref.lowerBoundary(1)-margin(1);
    case 'engine_speed_high', target(1)=ref.upperBoundary(1)+margin(1);
    case 'multiple', target([1 3])=ref.lowerBoundary([1 3])-margin([1 3]); target([2 5])=ref.upperBoundary([2 5])+margin([2 5]);
end
if t<0
    target=c;
end
end
function out=merge(a,b)
if ~isstruct(b)||~isscalar(b)
    error('VirtualSimulation:Configuration','Configuration must be a scalar struct.');
end
out=a;
f=fieldnames(b);
for k=1:numel(f)
    if ~isfield(a,f{k})
        error('VirtualSimulation:Configuration','Unknown option: %s',f{k});
    end
    out.(f{k})=b.(f{k});
end
end
