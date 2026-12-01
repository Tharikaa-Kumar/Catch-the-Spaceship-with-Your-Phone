function [force, diagnostic] = rocketExternalForce(time, altitude, state, reset, enabled, peakForce)
% rocketExternalForce One smooth lateral force pulse during student guidance.
% Applied at center of mass: translation through F/m, no artificial position jump.
% This is an external push, not lunar atmospheric wind or an aerodynamic model.
% diagnostic [active remainingSeconds triggered]. Time is simulation time.
%#codegen
persistent started startTime
if isempty(started) || reset > 0.5
    started = false;
    startTime = 0;
end
duration = 3;
force = 0;
active = false;
remaining = 0;
if enabled > 0.5 && state == 4 && altitude > 14
    if ~started && altitude <= 23
        started = true;
        startTime = time;
    end
    if started
        elapsed = time-startTime;
        if elapsed >= 0 && elapsed < duration
            force = peakForce*0.5*(1-cos(2*pi*elapsed/duration));
            active = true;
            remaining = duration-elapsed;
        end
    end
end
diagnostic = [double(active) remaining double(started)];
end
