function testRocketManualMode()
% testRocketManualMode Check manual inputs, inertia, gravity, pause and catch.
p = rocketParameters();
phone = zeros(1,13);
initial = [-6 30 0 0 0 0 100];
hover = p.mass*p.gravity/p.maxThrust;

phone(7) = p.fullSteeringRoll;
[thrust,lateral] = rocketManualCommand(phone,hover,4);
assert(abs(thrust-p.mass*p.gravity)<1e-9 && lateral == 1, ...
    'Full right tilt or hover throttle did not map directly to thrust.');
phone(7) = -p.fullSteeringRoll;
[~,lateral] = rocketManualCommand(phone,hover,5);
assert(lateral == -1,'Manual steering must remain active during final approach.');
phone(9) = 1;
[~,lateral] = rocketManualCommand(phone,hover,4);
assert(lateral == 0,'A delayed phone must not keep applying sideways thrust.');
phone(9) = 0;

clear rocketManualDynamics
rocketManualDynamics(p.mass*p.gravity,0,1,0,initial,phone);
[x,y,vx,vy,theta,omega,budget] = rocketManualDynamics(0,1,0,0,initial,phone);
assert(isequal([x y vx vy theta omega budget],initial), ...
    'The vehicle moved before manual flight began.');
phone(10) = 1;
[x,y,vx,vy,~,~,budget] = rocketManualDynamics(0,1,0,4,initial,phone);
assert(isequal([x y vx vy budget],[initial(1:4) initial(7)]), ...
    'The vehicle or budget changed while the phone was disconnected.');

phone(10) = 0;
[~,~,vx,vy,theta,omega] = rocketManualDynamics(p.mass*p.gravity,1,0,4,initial,phone);
assert(abs(vx-p.manualLateralAcceleration*p.dt)<1e-12 && abs(vy)<1e-12 && ...
    theta == 0 && omega == 0,'Manual thrust did not produce the expected acceleration.');
[~,~,vxLevel,vyLevel] = rocketManualDynamics(p.mass*p.gravity,0,0,4,initial,phone);
assert(abs(vxLevel-vx)<1e-12 && abs(vyLevel)<1e-12, ...
    'Level phone unexpectedly braked horizontal momentum.');
[~,~,vxBrake,vyFall] = rocketManualDynamics(0,-1,0,5,initial,phone);
assert(abs(vxBrake)<1e-12 && abs(vyFall+p.gravity*p.dt)<1e-12, ...
    'Counter-thrust or gravity did not act as expected.');
[~,y,vx,vy] = rocketManualDynamics(0,0,0,6,initial,phone);
assert(y == p.catchAltitude && vx == 0 && vy == 0,'Successful catch did not latch.');
clear rocketManualDynamics
fprintf('MANUAL MODE PASS: direct commands, preflight hold, loss pause, inertia, gravity and catch.\n');
end
