function frames=encodeSensorSample(sample,reading)
%ENCODESENSORSAMPLE Encode one six-sensor sample as seven classic CAN frames.
% 100 is header; 101..106 carry IEEE-754 doubles in schema order.
if ~isstruct(sample)||~isscalar(sample)||~all(isfield(sample,{'sequenceNumber','scenario'}))
    error('Stage12:MalformedSample','Sample requires sequenceNumber and scenario.');
end
if ~isnumeric(reading)||~isreal(reading)||~isequal(size(reading),[1 6])||any(~isfinite(reading))
    error('Stage12:MalformedReading','Reading must be a finite real 1-by-6 row.');
end
seq=sample.sequenceNumber;
if ~isscalar(seq)||seq<1||seq>65535||seq~=fix(seq), error('Stage12:Sequence','Sequence must be 1..65535.'); end
scenarios={'within_reference','cooling','lubrication','fuel_low','fuel_high','engine_speed_low','engine_speed_high','multiple','recovery','mixed'};
scenario=find(strcmp(char(sample.scenario),scenarios),1);
if isempty(scenario), error('Stage12:Scenario','Unsupported scenario.'); end
header=uint8([1 bitand(seq,255) bitshift(seq,-8) scenario 0 0 0 0]);
frames=repmat(struct('ID',0,'Data',uint8([])),7,1);
frames(1)=struct('ID',hex2dec('100'),'Data',header);
for k=1:6, frames(k+1)=struct('ID',hex2dec('100')+k,'Data',typecast(double(reading(k)),'uint8')); end
end
