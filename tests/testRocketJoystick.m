function testRocketJoystick()
% testRocketJoystick Verify marker steering, neutral hold, limits, and capture.
p = rocketParameters();
d = simulateRocketScenario(14,[-6 30 0 0 0 0 100],180,0,1);
assert(d.State(end)==6,'Joystick preview did not capture.');
right = find(d.Time>=13.5,1);
level = find(d.Time>=19,1);
levelLater = find(d.Time>=23,1);
left = find(d.Time>=25.5,1);
released = find(d.Time>=35,1);
assert(d.DesiredVx(right)>0.9 && d.VX(right)>0.3,'Right tilt did not move right.');
assert(abs(d.DesiredVx(level))<1e-9 && abs(d.EffectivePosition(level)-d.EffectivePosition(levelLater))<1e-9, ...
    'Level phone did not hold the selected position.');
assert(d.DesiredVx(left)<-0.4,'Left tilt did not request leftward motion.');
assert(abs(d.DesiredVx(released))<1e-9 && abs(d.VX(released))<0.1, ...
    'The vehicle did not settle after the marker was held.');
atFifteen = find(d.Y<=15,1);
assert(d.Time(end)-d.Time(atFifteen)<15,'Aligned preview descent was too slow.');

% The selected position stays inside the configured horizontal range.
clear rocketFlightController
[~,~,outward] = rocketFlightController(1,p.steeringLimit,10,0,0,0,0,4,0);
[~,~,inward] = rocketFlightController(-1,p.steeringLimit,10,0,0,0,0,4,0);
assert(abs(outward(1)-p.steeringLimit)<1e-9 && inward(1)<outward(1), ...
    'Position limit did not preserve inward control.');

% A misaligned final capture commands a hold until the vehicle aligns.
[~,~,unaligned] = rocketFlightController(0,3,3.8,0,0,0,0,5,0);
assert(unaligned(5)==0 && unaligned(4)==0,'Unaligned capture did not hold altitude.');
fprintf('JOYSTICK PASS: both directions, neutral hold, limits, timing, and capture hold.\n');
end
