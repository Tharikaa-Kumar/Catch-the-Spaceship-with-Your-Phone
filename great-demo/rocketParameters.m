function p = rocketParameters()
% rocketParameters Shared physical constants and mission geometry (SI/deg).
%#codegen
mass = 900;
bodyLength = 3.0;
bodyRadius = 0.5;
noseHeight = 0.7;
bodyMass = 720;
noseMass = mass-bodyMass;
bodyCenter = bodyLength/2;
noseCenter = bodyLength+noseHeight/4;
centerOfMass = (bodyMass*bodyCenter+noseMass*noseCenter)/mass;
bodyInertia = bodyMass*(3*bodyRadius^2+bodyLength^2)/12;
noseInertia = noseMass*(3*bodyRadius^2/20+3*noseHeight^2/80);
inertia = bodyInertia+bodyMass*(bodyCenter-centerOfMass)^2 ...
    +noseInertia+noseMass*(noseCenter-centerOfMass)^2;
p.dt = 0.02;
p.mass = mass;
p.gravity = 1.62;
p.maxThrust = 2200;
p.maxGimbal = 8;
p.manualLateralAcceleration = 0.5; % m/s^2 at full manual phone tilt.
p.movingCatchAmplitude = 2.0; % metres from the center.
p.movingCatchPeriod = 24.0; % seconds per complete sweep.
% Uniform cylinder + solid nose cone, with a derived COM and transverse inertia.
p.bodyLength = bodyLength;
p.bodyRadius = bodyRadius;
p.noseHeight = noseHeight;
p.bodyMass = bodyMass;
p.noseMass = noseMass;
p.centerOfMass = centerOfMass; % Measured upward from the engine-pivot/body base.
p.lever = centerOfMass;
p.inertia = inertia;
p.nozzleLength = 0.25;
p.bellLength = 0.20;
p.gimbalTimeConstant = 0.052;
p.budgetSpendRate = 0.48; % Percent/s at full thrust, game accounting only.
p.catchAltitude = 3;
p.captureAltitude = 4;
p.blendAltitude = 5;
p.staleWarning = 0.75;
p.disconnectTimeout = 2;
p.requiredFresh = 5;
p.calibrationSeconds = 2;
p.calibrationSamples = 8;
p.calibrationSpread = 4;
p.maxSidewaysSpeed = 1.0; % m/s marker movement at full steering tilt.
p.fullSteeringRoll = 45; % Degrees relative to the calibrated neutral.
p.steeringDeadband = 5; % Degrees around neutral.
p.steeringLimit = 10; % Soft horizontal boundary in metres.
p.steeringBuffer = 2; % Taper outward commands near that boundary.
p.rollSign = 1; % Positive logged roll -> right; verify physically per device.
end
