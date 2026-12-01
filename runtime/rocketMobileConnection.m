function [device, requested, processed, phoneStatus] = rocketMobileConnection(action, device)
% rocketMobileConnection Share one mobiledev owner and queue receiver restarts.
persistent registered restartRequest restartProcessed currentStatus
if isempty(restartRequest)
    restartRequest = 0;
    restartProcessed = 0;
    currentStatus = 'waiting';
end
switch action
    case 'set'
        registered = device;
    case 'clear'
        registered = [];
        currentStatus = 'waiting';
    case 'restart'
        restartRequest = restartRequest+1;
    case 'ack'
        restartProcessed = restartRequest;
    case 'status'
        currentStatus = char(device);
    otherwise
        % get returns the shared handle and restart status.
end
device = registered;
requested = restartRequest;
processed = restartProcessed;
phoneStatus = currentStatus;
end
