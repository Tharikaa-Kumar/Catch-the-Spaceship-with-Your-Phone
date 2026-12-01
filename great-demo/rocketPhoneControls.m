function [desiredVx, connected, calibrationReady, diagnostic] = ...
    rocketPhoneControls(orientation, sensorTime, sampleId, wallTime, receiverStatus, missionState, reset)
% rocketPhoneControls Recognize fresh data, calibrate neutral, map roll to marker speed.
% diagnostic [fresh age freshCount progress spread neutral relative raw
%             delayed lost calibrationCount rejected arrivalInterval].
% sampleId advances only for a new logged sample; zero means none.
%#codegen
p = rocketParameters();
persistent lastId lastSensor lastArrival freshCount ready neutral
persistent sumSin sumCos count startSensor startArrival steering rejected interval previousState outage
if isempty(lastId) || reset > 0.5
    lastId = 0;
    lastSensor = -Inf;
    lastArrival = -Inf;
    freshCount = 0;
    ready = false;
    neutral = 0;
    sumSin = 0;
    sumCos = 0;
    count = 0;
    startSensor = 0;
    startArrival = 0;
    steering = 0;
    rejected = 0;
    interval = NaN;
    previousState = 0;
    outage = true;
end
valid = numel(orientation) == 3 && all(isfinite(orientation)) && isfinite(sensorTime);
if receiverStatus <= 0.5
    freshCount = 0;
end
fresh = valid && receiverStatus > 0.5 && sampleId > lastId;
age = max(0, wallTime-lastArrival);
gap = age > p.staleWarning;
if fresh
    interval = wallTime-lastArrival;
    if gap
        freshCount = 0;
    end
    lastId = sampleId;
    lastArrival = wallTime;
    freshCount = freshCount + 1;
    age = 0;
end
% A blocking vendor call can span a timeout and return a new sample in the
% same model tick. Preserve that outage evidence rather than clearing it
% merely because the timestamp advanced when the call finally returned.
arrivalGap = fresh && isfinite(interval) && interval >= p.staleWarning;
if age >= p.disconnectTimeout || (fresh && isfinite(interval) && interval >= p.disconnectTimeout)
    outage = true;
end
if freshCount >= p.requiredFresh && age < p.staleWarning && receiverStatus > 0.5
    outage = false;
end
lost = outage;
connected = double(~lost && freshCount >= p.requiredFresh && receiverStatus > 0.5);
delayed = (age >= p.staleWarning || arrivalGap) && ~lost;
if missionState == 0 || (missionState == 1 && previousState ~= 1)
    ready = false;
    count = 0;
    sumSin = 0;
    sumCos = 0;
end
if missionState <= 3 && (gap || receiverStatus <= 0.5)
    ready = false;
    count = 0;
    sumSin = 0;
    sumCos = 0;
end
spread = 0;
progress = 0;
rawRoll = 0;
if numel(orientation) >= 3
    rawRoll = orientation(3);
end
if missionState == 1 && fresh && ~ready
    if sensorTime <= lastSensor || sensorTime-lastSensor > p.staleWarning
        count = 0;
        sumSin = 0;
        sumCos = 0;
    end
    if count == 0
        startSensor = sensorTime;
        startArrival = wallTime;
    end
    sumSin = sumSin + sind(rawRoll);
    sumCos = sumCos + cosd(rawRoll);
    count = count + 1;
    r = min(1, max(eps, hypot(sumSin, sumCos)/count));
    spread = sqrt(max(0, -2*log(r)))*180/pi;
    if spread > p.calibrationSpread
        rejected = rejected + count;
        count = 0;
        sumSin = 0;
        sumCos = 0;
    else
        elapsed = min(sensorTime-startSensor, wallTime-startArrival);
        progress = min(1, min(elapsed/p.calibrationSeconds, count/p.calibrationSamples));
        if progress >= 1
            neutral = atan2d(sumSin, sumCos);
            ready = true;
        end
    end
end
if fresh
    lastSensor = sensorTime;
end
if count > 0
    r = min(1, max(eps, hypot(sumSin, sumCos)/count));
    spread = sqrt(max(0, -2*log(r)))*180/pi;
    progress = max(0, min(1, min(min(lastSensor-startSensor, wallTime-startArrival)/p.calibrationSeconds, ...
        count/p.calibrationSamples)));
end
if ready
    progress = 1;
end
relative = mod(rawRoll-neutral+180, 360)-180;
if missionState == 4 && ready
    if fresh && connected > 0.5
        commandRoll = sign(relative)*max(0, abs(relative)-p.steeringDeadband);
        steering = p.rollSign*p.maxSidewaysSpeed*commandRoll/(p.fullSteeringRoll-p.steeringDeadband);
        steering = min(p.maxSidewaysSpeed, max(-p.maxSidewaysSpeed, steering));
    elseif age >= p.staleWarning || receiverStatus <= 0.5 || connected <= 0.5
        steering = steering*exp(-p.dt/0.6);
    end
else
    steering = 0;
end
desiredVx = steering;
calibrationReady = double(ready);
diagnostic = [double(fresh) age freshCount progress spread neutral relative rawRoll ...
    double(delayed) double(lost) count rejected interval];
previousState = missionState;
end
