function [x, y, vx, vy, theta, omega, missionBudget, actualGimbal, thrustLevel, thrustDirection] = ...
    rocketLanderDynamics(thrustCommand, gimbalCommand, reset, state, initialCondition, externalForce)
% rocketLanderDynamics Clockwise-positive 2-D rigid body and TVC actuator.
% initialCondition [x y vx vy theta omega missionBudget]. X/Y is COM, coincident with capture collar.
% Constant mass, cylinder/cone inertia; no propellant or passive vacuum damping.
% Positive gimbal creates clockwise torque and initially LEFT lateral thrust.
% externalForce (N) acts horizontally at the center of mass, without a torque.
% Physical direction = theta-gimbal. No collision with unmodeled tower walls.
%#codegen
if nargin < 6
    externalForce = 0;
end
p = rocketParameters();
persistent positionX positionY velocityX velocityY attitude angularVelocity engineGimbal budgetRemaining
if isempty(positionX) || reset > 0.5
    positionX = initialCondition(1);
    positionY = initialCondition(2);
    velocityX = initialCondition(3);
    velocityY = initialCondition(4);
    attitude = initialCondition(5);
    angularVelocity = initialCondition(6);
    budgetRemaining = initialCondition(7);
    engineGimbal = 0;
end
thrustCommand = min(p.maxThrust, max(0, thrustCommand));
gimbalCommand = min(p.maxGimbal, max(-p.maxGimbal, gimbalCommand));
if budgetRemaining <= 0 || state >= 6
    thrustCommand = 0;
end
if reset <= 0.5 && state == 6
    % Ideal capture constraint, not a resolved impact/arm contact simulation.
    positionY = p.catchAltitude;
    velocityX = 0;
    velocityY = 0;
    angularVelocity = 0;
    thrustCommand = 0;
    engineGimbal = 0;
elseif reset <= 0.5 && state < 6 && positionY > 0
    engineGimbal = engineGimbal + (1-exp(-p.dt/p.gimbalTimeConstant))*(gimbalCommand-engineGimbal);
    torque = thrustCommand*p.lever*sind(engineGimbal);
    acceleration = rad2deg(torque/p.inertia);
    angularVelocity = angularVelocity + p.dt*acceleration;
    attitude = mod(attitude+p.dt*angularVelocity+180, 360)-180;
    physicalDirection = attitude-engineGimbal;
    velocityX = velocityX + p.dt*(thrustCommand*sind(physicalDirection)+externalForce)/p.mass;
    velocityY = velocityY + p.dt*(thrustCommand*cosd(physicalDirection)/p.mass-p.gravity);
    positionX = positionX + p.dt*velocityX;
    positionY = max(0, positionY+p.dt*velocityY);
    if state >= 4
        budgetRemaining = max(0, budgetRemaining-p.budgetSpendRate*(thrustCommand/p.maxThrust)*p.dt);
    end
end
x = positionX;
y = positionY;
vx = velocityX;
vy = velocityY;
theta = attitude;
omega = angularVelocity;
missionBudget = budgetRemaining;
actualGimbal = engineGimbal;
thrustLevel = thrustCommand/p.maxThrust;
thrustDirection = attitude-engineGimbal;
end
