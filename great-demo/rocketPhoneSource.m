function [orientation, metadata] = rocketPhoneSource(simTime, mode, scenario, reset)
% rocketPhoneSource Live logged orientation or deterministic synthetic source.
% mode: 0 live, 1 no phone, 2 synthetic. metadata: [sensorTime id wallTime transport].
% Live wallTime uses monotonic tic/toc. Sensor time is relative to InitialTimestamp.
% Logs existing at attachment/reset are skipped. Only new latest timestamps count.
% Multiple samples in a network batch yield one observed fresh arrival, preventing
% buffered historical samples from completing calibration immediately.
% Non-live modes never inspect, stop or reconfigure an existing live receiver.
if mode == 1
    orientation = zeros(1,3);
    metadata = [NaN 0 simTime 0];
    return
elseif mode == 2
    [orientation, metadata] = rocketSyntheticPhone(simTime, scenario);
    return
end
persistent device origin lastRetry lastStamp epoch lastCount id orientationHeld stampHeld configured lastPoll transportHeld lastRestart restartPending
if isempty(origin) || reset > 0.5
    if ~isempty(device)
        try
            device.Logging = false;
        catch
            % A disconnected device may already have released the transport.
        end
    end
    [device,~,lastRestart] = rocketMobileConnection('get',[]);
    restartPending = false;
    rocketMobileConnection('status','waiting');
    origin = tic;
    lastRetry = -Inf;
    lastStamp = -Inf;
    epoch = '';
    lastCount = 0;
    id = 0;
    orientationHeld = zeros(1, 3);
    stampHeld = NaN;
    configured = false;
    lastPoll = -Inf;
    transportHeld = 0;
end
orientation = orientationHeld;
wallTime = toc(origin);
metadata = [stampHeld id wallTime transportHeld];
% A GUI restart preserves monotonic host time and sample ID, so the phone
% manager can reacquire without resetting the vehicle or locked flight neutral.
[shared,requested,~] = rocketMobileConnection('get',[]);
if requested ~= lastRestart
    if isempty(device)
        device = shared;
    end
    if ~isempty(device)
        try
            device.Logging = false;
        catch
            device = [];
        end
    end
    lastRestart = requested;
    restartPending = true;
    configured = false;
    lastStamp = -Inf;
    lastCount = 0;
    epoch = '';
    stampHeld = NaN;
    transportHeld = 0;
    lastPoll = -Inf;
    lastRetry = -Inf;
    rocketMobileConnection('status','checking');
    metadata = [NaN id toc(origin) 0];
    return
end
% Discover before constructing: blind mobiledev startup can block on network
% initialization and cannot create a second owner of a workspace connection.
if isempty(device)
    registered = rocketMobileConnection('get',[]);
    if ~isempty(registered) && isvalid(registered)
        device = registered; % Reuse the visible owner after a transient read error.
    end
end
if isempty(device) && wallTime-lastRetry >= 1
    lastRetry = wallTime;
    try
        devices = discoverMobileDevices();
        readyRows = find(strcmpi(string(devices.Status), "Ready To Connect"));
        connectedRows = find(strcmpi(string(devices.Status), "Connected"),1);
        if isscalar(readyRows)
            device = mobiledev(string(devices.Device(readyRows)));
            rocketMobileConnection('set',device);
            rocketMobileConnection('status','waiting_data');
        elseif numel(readyRows)>1
            rocketMobileConnection('status','multiple');
        elseif ~isempty(connectedRows)
            rocketMobileConnection('status','in_use');
        else
            rocketMobileConnection('status','waiting');
        end
    catch problem
        if contains(problem.identifier,'DeviceAlreadyConnected') || ...
                contains(problem.identifier,'MultipleInstancesNotAllowed')
            rocketMobileConnection('status','in_use');
        elseif contains(problem.identifier,'NoDeviceFound')
            rocketMobileConnection('status','waiting');
        else
            rocketMobileConnection('status','error');
        end
        device = [];
    end
    lastRetry = toc(origin); % Back off after completion, including a slow failed call.
end
if isempty(device)
    metadata(3) = toc(origin);
    if restartPending
        rocketMobileConnection('ack',[]);
        restartPending = false;
    end
    return
end
% Poll logged data at up to 10 Hz wall time. Repeated 50 Hz model calls
% retain the last timestamp/id; this avoids expensive log reads on every tick.
if wallTime-lastPoll < 0.1
    return
end
lastPoll = wallTime;
try
    transport = double(device.Connected);
    transportHeld = transport;
    if transport > 0.5 && ~configured
        device.OrientationSensorEnabled = true;
        device.SampleRate = 10;
        [~, stamps] = orientlog(device);
        if ~isempty(stamps)
            lastStamp = stamps(end);
            lastCount = numel(stamps);
            epoch = char(device.InitialTimestamp);
        end
        device.Logging = true;
        configured = true;
    end
    if transport <= 0.5
        configured = false;
        rocketMobileConnection('status','waiting');
    elseif configured
        rocketMobileConnection('status','waiting_data');
    end
    [samples, stamps] = orientlog(device);
    newEpoch = char(device.InitialTimestamp);
    if ~strcmp(epoch, newEpoch) || numel(stamps) < lastCount
        lastStamp = -Inf;
        epoch = newEpoch;
    end
    if transport > 0.5 && ~isempty(stamps) && numel(stamps) > 0 && ...
            stamps(end) > lastStamp && all(isfinite(samples(end, :)))
        orientationHeld = double(samples(end, :));
        stampHeld = double(stamps(end));
        id = id + 1;
        lastStamp = stamps(end);
        rocketMobileConnection('status','receiving');
    end
    lastCount = numel(stamps);
    orientation = orientationHeld;
    metadata = [stampHeld id toc(origin) transport];
catch problem
    device = [];
    configured = false;
    lastStamp = -Inf;
    epoch = '';
    lastCount = 0;
    transportHeld = 0;
    if contains(problem.identifier,'DeviceAlreadyConnected') || ...
            contains(problem.identifier,'MultipleInstancesNotAllowed')
        rocketMobileConnection('status','in_use');
    else
        rocketMobileConnection('status','error');
    end
    metadata = [stampHeld id toc(origin) 0];
end
lastPoll = toc(origin); % Never immediately repeat a slow blocking log read.
if restartPending
    rocketMobileConnection('ack',[]);
    restartPending = false;
end
end

function devices = discoverMobileDevices()
% No-device discovery is an expected waiting state already shown on dashboard.
previous = warning('off','MATLAB:mobilesensor:mobiledev:NoDeviceFound');
cleanup = onCleanup(@() warning(previous));
devices = mobiledevlist;
clear cleanup
end
