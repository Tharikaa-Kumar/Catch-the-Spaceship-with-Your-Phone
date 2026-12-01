function [thrustCommand, gimbalCommand, diagnostic] = ...
    rocketFlightController(desiredVx, x, y, vx, vy, theta, omega, state, initialX, phoneDiagnostic)
% rocketFlightController Position guidance, capture alignment, and attitude TVC.
% diagnostic [effectivePosition acceleration desiredAttitude lock desiredVy limit].
%#codegen
if nargin < 9
    initialX = 0;
end
if nargin < 10
    phoneDiagnostic = zeros(1,13);
end
p = rocketParameters();
persistent selectedPosition previousState
if isempty(selectedPosition)
    selectedPosition = x;
    previousState = state;
end
precision = state >= 5 || (state >= 4 && y <= p.captureAltitude);
kp = 0.12;
kd = 0.80;
maxAcceleration = 0.35;
limit = 11;
if precision
    kp = 0.18;
    kd = 1.2;
    maxAcceleration = 0.25;
    if y > 7
        limit = 7;
    elseif y > 5
        limit = 4.5;
    elseif y > 3.7
        if abs(x) > 1 || abs(vx) > 0.25
            limit = 8;
        else
            limit = 3;
        end
    else
        if abs(x) > 1 || abs(vx) > 0.25
            limit = 5;
        else
            limit = 1.8;
        end
    end
end
if state <= 3
    selectedPosition = x;
    effectivePosition = initialX;
    requestedAcceleration = kp*(initialX-x)-kd*vx;
elseif precision
    effectivePosition = 0;
    requestedAcceleration = -kp*x-kd*vx;
else
    if previousState ~= 4
        selectedPosition = x;
    end
    markerSpeed = 0;
    if phoneDiagnostic(10) > 0.5
        % A lost phone must not leave the vehicle pursuing an old position.
        selectedPosition = x;
    elseif phoneDiagnostic(9) <= 0.5
        % A level phone holds the selected horizontal position.
        steering = min(p.maxSidewaysSpeed, max(-p.maxSidewaysSpeed, desiredVx));
        limitX = max(p.steeringLimit, abs(initialX));
        previousPosition = selectedPosition;
        selectedPosition = min(limitX, max(-limitX, selectedPosition+p.dt*steering));
        markerSpeed = (selectedPosition-previousPosition)/p.dt;
    end
    blend = min(1, max(0, (y-p.captureAltitude)/(p.blendAltitude-p.captureAltitude)));
    effectivePosition = blend*selectedPosition;
    requestedAcceleration = kp*(effectivePosition-x)+kd*(0.6*blend*markerSpeed-vx);
end
previousState = state;
acceleration = min(maxAcceleration, max(-maxAcceleration, requestedAcceleration));
desiredAttitude = min(limit, max(-limit, atan2d(acceleration, p.gravity)));
% Engine authority varies with thrust. These gains include the finite actuator
% response and the physical initial lateral reaction opposite body rotation.
attitudeGain = 1.5;
rateGain = 2.0;
if precision
    attitudeGain = 1.2;
    rateGain = 2.0;
end
gimbalCommand = min(p.maxGimbal, max(-p.maxGimbal, attitudeGain*(desiredAttitude-theta)-rateGain*omega));
lock = abs(x) <= 1 && abs(vx) <= 0.25 && abs(theta) <= 3 && abs(omega) <= 2;
if state <= 3
    desiredVy = 0; % Hold altitude while waiting, calibrating and handing off.
elseif precision && ~lock
    % Permit a slow approach only while near the center and moving toward it.
    if y > p.catchAltitude+0.65 && abs(x) <= 2 && x*vx <= 0 && ...
            abs(vx) <= 0.5 && abs(theta) <= 6 && abs(omega) <= 3
        desiredVy = -0.18;
    else
        desiredVy = 0;
    end
elseif y > 24
    desiredVy = -0.8;
elseif y > 18
    desiredVy = -0.65;
elseif y > 15
    desiredVy = -0.5;
elseif y > 7
    desiredVy = -1.25;
elseif y > p.blendAltitude
    desiredVy = -0.75;
elseif ~lock
    desiredVy = -0.08;
elseif y > p.captureAltitude
    desiredVy = -0.4;
else
    desiredVy = -0.28;
end
% Approximate physical thrust angle with commanded gimbal (plant logs actual).
verticalFactor = max(0.7, cosd(theta-gimbalCommand));
thrustCommand = p.mass*(p.gravity+0.9*(desiredVy-vy))/verticalFactor;
thrustCommand = min(p.maxThrust, max(0, thrustCommand));
if state >= 6
    thrustCommand = 0;
    gimbalCommand = 0;
end
diagnostic = [effectivePosition acceleration desiredAttitude double(lock) desiredVy limit];
end
