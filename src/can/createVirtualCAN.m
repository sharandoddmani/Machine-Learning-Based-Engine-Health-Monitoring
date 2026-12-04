function transport=createVirtualCAN(channelName,timeoutSeconds)
%CREATEVIRTUALCAN Open MathWorks Virtual 1 transmitter/receiver channels.
if nargin<1
    channelName='Virtual 1';
end
if nargin<2
    timeoutSeconds=3;
end
if exist('canChannel','file')~=2
    error('Stage12:CANUnavailable','Vehicle Network Toolbox canChannel is unavailable.');
end
tx=canChannel('MathWorks',channelName,1); rx=canChannel('MathWorks',channelName,2);
try
    start(rx);
    start(tx);
catch problem
    try
        stop(tx);
    catch
    end
    try
        stop(rx);
    catch
    end
    try
        delete(tx);
    catch
    end
    try
        delete(rx);
    catch
    end
    rethrow(problem);
end
transport=struct('Transmit',@transmitFrames,'Receive',@receiveTransaction,'Cleanup',@cleanup,'Counters',@counters);
sent=0; received=0; errors=0; incomplete=0; duplicates=0; unexpected=0; lastSequence=0;
    function transmitFrames(frames)
        for j=1:numel(frames)
            isExtended=false;
            isRemote=false;
            if isfield(frames,'Extended')&&~isempty(frames(j).Extended)
                isExtended=logical(frames(j).Extended);
            end
            if isfield(frames,'Remote')&&~isempty(frames(j).Remote)
                isRemote=logical(frames(j).Remote);
            end
            if isfield(frames,'Error')&&~isempty(frames(j).Error)&&frames(j).Error
                error('Stage12:InvalidCANFrame', ...
                    'CAN error frames cannot be transmitted by this transport.');
            end
            m=canMessage(frames(j).ID,isExtended,8);
            m.Remote=isRemote;
            m.Data=frames(j).Data;
            transmit(tx,m);
            sent=sent+1;
        end
    end
    function out=receiveTransaction(expectedSequence)
        buffer=repmat(struct('ID',0,'Data',uint8([]), ...
            'Extended',false,'Remote',false,'Error',false),7,1);
        frameCount=0;
        started=tic;
        while frameCount<7
            remaining=timeoutSeconds-toc(started);
            if remaining<=0
                errors=errors+1;
                incomplete=incomplete+1;
                error('Stage12:ReceiveTimeout','Timed out waiting for a complete CAN sample.');
            end
            batch=receive(rx,Inf);
            if isempty(batch)
                pause(min(0.01,remaining));
                continue;
            end
            for j=1:numel(batch)
                id=batch(j).ID;
                data=uint8(batch(j).Data);
                if id<hex2dec('100')||id>hex2dec('106')
                    unexpected=unexpected+1;
                    errors=errors+1;
                    error('Stage12:UnexpectedIdentifier', ...
                        'Unexpected CAN frame identifier %03X.',id);
                end
                if any([buffer(1:frameCount).ID]==id)
                    errors=errors+1;
                    duplicates=duplicates+1;
                    error('Stage12:DuplicateFrame','Duplicate CAN frame identifier %03X.',id);
                end
                frameCount=frameCount+1;
                buffer(frameCount)=struct('ID',id,'Data',data, ...
                    'Extended',logical(batch(j).Extended), ...
                    'Remote',logical(batch(j).Remote), ...
                    'Error',logical(batch(j).Error));
                received=received+1;
            end
        end
        try
            out=decodeSensorFrames(buffer,engineSchema());
        catch problem
            errors=errors+1;
            rethrow(problem);
        end
        if out.sequenceNumber~=expectedSequence||out.sequenceNumber~=lastSequence+1
            errors=errors+1;
            error('Stage12:Sequence','Unexpected CAN sample sequence.');
        end
        lastSequence=out.sequenceNumber;
    end
    function c=counters()
        c=struct('transmittedFrames',sent,'receivedFrames',received, ...
            'transportErrors',errors,'unexpectedDuplicates',duplicates, ...
            'unexpectedFrames',unexpected,'incompleteSamples',incomplete);
    end
    function cleanup()
        try
            stop(tx);
        catch
        end
        try
            stop(rx);
        catch
        end
        try
            delete(tx);
        catch
        end
        try
            delete(rx);
        catch
        end
    end
end
