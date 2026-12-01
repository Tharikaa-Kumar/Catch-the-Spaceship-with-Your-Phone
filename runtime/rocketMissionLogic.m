function [state, result, score, stopCommand, countdown] = ...
    rocketMissionLogic(x, y, vx, vy, theta, omega, missionBudget, connected, calibrationReady, wallTime, reset)
% rocketMissionLogic 0 WAITING, 1 CALIBRATING, 2 HANDOFF, 3 COUNTDOWN,
% 4 STUDENT_GUIDANCE, 5 PRECISION_CAPTURE, 6 CAUGHT, 7 MISSED.
%#codegen
p = rocketParameters();
persistent missionState entered finalResult finalScore
if isempty(missionState) || reset > 0.5
    missionState = 0;
    entered = wallTime;
    finalResult = 0;
    finalScore = 0;
end
if missionState <= 3 && connected <= 0.5
    missionState = 0;
    entered = wallTime;
end
countdown = 0;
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
liveScore = max(0, min(100, 100-7*abs(x)-18*abs(vx)-15*abs(vy)-2.2*abs(theta)-1.7*abs(omega)));
if missionState >= 4 && missionState <= 5 && (y <= p.catchAltitude || missionBudget <= 0 || y <= 0)
    success = abs(x) <= 1 && abs(vx) <= 0.35 && abs(vy) <= 0.35 && ...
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
