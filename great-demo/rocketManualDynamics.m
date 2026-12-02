function [x,y,vx,vy,theta,omega,budget,gimbal,level,direction] = ...
    rocketManualDynamics(thrust,lateral,reset,state,initial,phone)
% rocketManualDynamics Integrate direct thrust with gravity for an upright vehicle.
% The game pauses before flight or on phone loss; it applies no feedback control.
%#codegen
p = rocketParameters();
persistent px py velocityX velocityY remaining
if isempty(px) || reset > 0.5
    px = initial(1);
    py = initial(2);
    velocityX = initial(3);
    velocityY = initial(4);
    remaining = initial(7);
end
thrust = min(p.maxThrust,max(0,thrust));
active = state >= 4 && state <= 5 && phone(10) <= 0.5 && remaining > 0 && py > 0;
if reset <= 0.5 && state == 6
    % An ideal clamp arrests motion only after the catch criteria pass.
    py = p.catchAltitude;
    velocityX = 0;
    velocityY = 0;
elseif reset <= 0.5 && active
    lateral = min(1,max(-1,lateral));
    velocityX = velocityX + p.dt*p.manualLateralAcceleration*lateral;
    velocityY = velocityY + p.dt*(thrust/p.mass-p.gravity);
    px = px + p.dt*velocityX;
    py = max(0,py+p.dt*velocityY);
    remaining = max(0,remaining-p.budgetSpendRate*(thrust/p.maxThrust)*p.dt);
end
if ~active
    thrust = 0;
end
x = px;
y = py;
vx = velocityX;
vy = velocityY;
theta = 0;
omega = 0;
budget = remaining;
gimbal = 0;
level = thrust/p.maxThrust;
direction = 0;
end
