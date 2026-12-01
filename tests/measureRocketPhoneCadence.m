function summary = measureRocketPhoneCadence(seconds)
% measureRocketPhoneCadence Observe fresh-sample arrival intervals without changing logging.
% Stop the model first. This measures MATLAB-observed cadence, not gesture-to-screen latency.
if nargin == 0
    seconds = 10;
end
validateattributes(seconds,{'numeric'},{'scalar','real','finite','positive','<=',60});
model = 'MATLABMobileRocketLander';
assert(~bdIsLoaded(model) || strcmp(get_param(model,'SimulationStatus'),'stopped'), ...
    'Stop the model before measuring phone cadence.');
phone = rocketMobileConnection('get',[]);
assert(~isempty(phone) && isvalid(phone), ...
    'Connect the phone in this MATLAB session before measuring cadence.');
assert(phone.Connected && phone.Logging && phone.OrientationSensorEnabled, ...
    'Enable the connected phone, orientation sensor, and streaming before measuring cadence.');
[~,timestamps] = orientlog(phone);
lastTimestamp = NaN;
if ~isempty(timestamps)
    lastTimestamp = timestamps(end);
end
arrivals = zeros(ceil(seconds/0.05)+1,1);
count = 0;
clockStart = tic;
while toc(clockStart) < seconds
    [~,timestamps] = orientlog(phone);
    if ~isempty(timestamps)
        currentTimestamp = timestamps(end);
        if ~isfinite(lastTimestamp)
            lastTimestamp = currentTimestamp;
        elseif currentTimestamp > lastTimestamp
            count = count+1;
            arrivals(count) = toc(clockStart);
            lastTimestamp = currentTimestamp;
        elseif currentTimestamp < lastTimestamp
            lastTimestamp = currentTimestamp;
        end
    end
    pause(0.05);
end
intervals = diff(arrivals(1:count));
if isempty(intervals)
    medianInterval = NaN;
    p95Interval = NaN;
else
    sorted = sort(intervals);
    medianInterval = median(sorted);
    p95Interval = sorted(max(1,ceil(0.95*numel(sorted))));
end
summary = struct('ObservedArrivals',count,'MedianIntervalSeconds',medianInterval, ...
    'P95IntervalSeconds',p95Interval);
fprintf('Observed %d fresh arrivals; median %.3f s, 95th percentile %.3f s.\n', ...
    count,medianInterval,p95Interval);
fprintf('These are MATLAB-observed intervals, not total phone-to-screen delay.\n');
end
