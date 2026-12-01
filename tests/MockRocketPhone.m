classdef MockRocketPhone < handle
    % MockRocketPhone Timestamped stationary stream for receiver restart tests.
    properties
        Connected = true
        Logging = false
        OrientationSensorEnabled = false
        SampleRate = 10
        InitialTimestamp = 'synthetic session'
        RawRoll = 0
        StopCount = 0
    end
    properties (Access=private)
        Samples = zeros(0,3)
        Times = zeros(0,1)
        PreviousLogging = false
    end
    methods
        function [samples,times] = orientlog(obj)
            if obj.PreviousLogging && ~obj.Logging
                obj.StopCount = obj.StopCount+1;
            end
            obj.PreviousLogging = obj.Logging;
            if obj.Logging && obj.Connected
                count = size(obj.Samples,1)+1;
                obj.Samples(count,:) = [0 0 obj.RawRoll];
                obj.Times(count,1) = 0.2*count;
            end
            samples = obj.Samples;
            times = obj.Times;
        end
    end
end
