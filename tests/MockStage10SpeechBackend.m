classdef MockStage10SpeechBackend < handle
    properties
        Available = true
        Status = 'Mock speech backend available'
        Messages = {}
        StopCount = 0
        CloseCount = 0
        ShouldFail = false
    end
    methods
        function backend=interface(self)
            backend=struct('Available',self.Available,'Status',self.Status, ...
                'Speak',@self.speak,'Stop',@self.stop,'Close',@self.close);
        end
        function speak(self,message)
            if self.ShouldFail, error('Mock:Failure','Mock speech failure'); end
            self.Messages{end+1}=message;
        end
        function stop(self), self.StopCount=self.StopCount+1; end
        function close(self), self.CloseCount=self.CloseCount+1; end
    end
end
