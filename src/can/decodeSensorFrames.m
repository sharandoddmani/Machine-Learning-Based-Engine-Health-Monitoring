function transaction=decodeSensorFrames(frames,featureNames)
%DECODESENSORFRAMES Validate and reconstruct one complete seven-frame sample.
if nargin<2
    featureNames=engineSchema();
end
if ~isstruct(frames)||numel(frames)~=7, error('Stage12:Incomplete','A transaction must contain exactly seven frames.'); end
flagNames={'Extended','Remote','Error'};
for k=1:numel(flagNames)
    if isfield(frames,flagNames{k})&&any([frames.(flagNames{k})])
        error('Stage12:InvalidCANFrame', ...
            'Protocol frames must be standard data frames without error flags.');
    end
end
ids=[frames.ID];
if numel(unique(ids))~=7||~isequal(sort(ids),hex2dec('100'):hex2dec('106'))
    error('Stage12:DuplicateOrMissing','Transaction has duplicate, missing, or unexpected identifiers.');
end
h=frames(ids==hex2dec('100')).Data;
if ~isa(h,'uint8')||numel(h)~=8||h(1)~=1, error('Stage12:MalformedHeader','Invalid header or protocol version.'); end
seq=double(h(2))+256*double(h(3)); if seq<1, error('Stage12:Sequence','Invalid sequence number.'); end
scenarios={'within_reference','cooling','lubrication','fuel_low','fuel_high','engine_speed_low','engine_speed_high','multiple','recovery','mixed'};
sc=double(h(4)); if sc<1||sc>numel(scenarios), error('Stage12:MalformedHeader','Unknown scenario code.'); end
values=zeros(1,6);
for k=1:6
    d=frames(ids==hex2dec('100')+k).Data;
    if ~isa(d,'uint8')||numel(d)~=8, error('Stage12:MalformedSensorFrame','Sensor payload must be exactly eight bytes.'); end
    values(k)=typecast(reshape(d,1,[]),'double');
end
if any(~isfinite(values)), error('Stage12:MalformedSensorFrame','Decoded values must be finite.'); end
transaction=struct('sequenceNumber',seq,'scenario',scenarios{sc},'reading',values,'featureNames',{featureNames});
end
