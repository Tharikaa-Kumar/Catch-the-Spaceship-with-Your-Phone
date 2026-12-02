function [state, result, score, stopCommand, countdown, catchX, catchVx] = ...
    rocketMissionLogic(x, y, vx, vy, theta, omega, missionBudget, connected, calibrationReady, wallTime, reset, challengeMode, phone)
% rocketMissionLogic 0 WAITING, 1 CALIBRATING, 2 HANDOFF, 3 COUNTDOWN,
% 4 STUDENT_GUIDANCE, 5 PRECISION_CAPTURE, 6 CAUGHT, 7 MISSED.
%#codegen
p = rocketParameters();
if nargin < 12
    challengeMode = 1;
end
if nargin < 13
    phone = zeros(1,13);
end
persistent missionState entered finalResult finalScore catchElapsed
if isempty(missionState) || reset > 0.5
    missionState = 0;
    entered = wallTime;
    finalResult = 0;
    finalScore = 0;
    catchElapsed = 0;
end
if missionState <= 3 && connected <= 0.5
    missionState = 0;
    entered = wallTime;
end
countdown = 0;
catchX = 0;
catchVx = 0;
if challengeMode == 3
    moving = missionState >= 4 && missionState <= 5 && phone(10) <= 0.5 && missionBudget > 0;
    if moving && reset <= 0.5
        catchElapsed = catchElapsed + p.dt;
    end
    phase = 2*pi*catchElapsed/p.movingCatchPeriod;
    catchX = p.movingCatchAmplitude*sin(phase);
    if moving
        catchVx = p.movingCatchAmplitude*(2*pi/p.movingCatchPeriod)*cos(phase);
    end
end
switch missionState
    case 0
        if connected > 0.5
            missionState = 1;
            entered = wallTime;
        end
    case 1
        if calibrationReady > 0.5
            missionState = 2;
            entered = wallTime;
        end
    case 2
        if wallTime-entered >= 0.8
            missionState = 3;
            entered = wallTime;
        end
    case 3
        countdown = max(1, 3-floor(wallTime-entered));
        if wallTime-entered >= 3
            missionState = 4;
            countdown = 0;
        end
    case 4
        if y <= p.captureAltitude
            missionState = 5;
        end
    otherwise
        % Precision capture and final result remain latched.
end
relativeX = x-catchX;
relativeVx = vx-catchVx;
liveScore = max(0, min(100, 100-7*abs(relativeX)-18*abs(relativeVx)-15*abs(vy)-2.2*abs(theta)-1.7*abs(omega)));
if missionState >= 4 && missionState <= 5 && (y <= p.catchAltitude || missionBudget <= 0 || y <= 0)
    success = abs(relativeX) <= 1 && abs(relativeVx) <= 0.35 && abs(vy) <= 0.35 && ...
        abs(theta) <= 3 && abs(omega) <= 2 && missionBudget > 0;
    missionState = 7-double(success);
    finalResult = 2*double(success)-1;
    finalScore = liveScore;
end
state = missionState;
result = finalResult;
score = liveScore;
stopCommand = double(state >= 6);
if state >= 6
    score = finalScore;
end
end
