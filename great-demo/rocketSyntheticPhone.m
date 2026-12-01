function [orientation, metadata] = rocketSyntheticPhone(t, scenario)
% rocketSyntheticPhone Deterministic 5 Hz sample-hold data with real timestamps.
% Scenarios: 0 normal, 1 connect at 10 s, 2 connect at 15 s,
% 3 stationary zero, 4 neutral 37 deg, 5 moving calibration,
% 6 calibration loss, 7 active loss, 8 +90, 9 -90, 10 return neutral,
% 11 temporary stale, 12 timestamp wrap calibration, 13 no phone,
% 14 right steer, level, brief left correction, then level.
% Synthetic clock is explicitly virtual; it does not measure phone latency.
start = 0;
if scenario == 1
    start = 10;
elseif scenario == 2
    start = 15;
end
sampleTime = floor((t+1e-9)*5)/5;
transport = t >= start;
if scenario == 13
    transport = false;
end
if scenario == 6 && t >= 1.8 && t < 4.4
    transport = false;
    sampleTime = 1.6;
elseif scenario == 7 && t >= 12 && t < 17
    transport = false;
    sampleTime = 11.8;
elseif scenario == 11 && t >= 10 && t < 11
    sampleTime = 9.8;
end
roll = 0;
if scenario == 4
    roll = 37;
elseif scenario == 5 && t < 4
    roll = 15*sind(360*sampleTime);
elseif scenario == 12
    roll = mod(179.5+0.8*sind(60*sampleTime)+180, 360)-180;
end
if t >= 9 && (scenario == 8 || scenario == 10 || scenario == 7)
    roll = 90;
elseif t >= 9 && scenario == 9
    roll = -90;
end
if scenario == 10 && t >= 20
    roll = 0;
end
if scenario == 14
    if t >= 9 && t < 15
        roll = 45;
    elseif t >= 25 && t < 26
        roll = -25;
    else
        roll = 0;
    end
end
orientation = [0 0 roll];
id = max(0, floor((sampleTime-start)*5+1e-6)+1);
if t < start || scenario == 13
    id = 0;
end
metadata = [sampleTime id t double(transport)];
end
