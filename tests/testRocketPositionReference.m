function testRocketPositionReference()
% testRocketPositionReference Verify marker steering and phone-loss behavior.
clear rocketFlightController
p = rocketParameters();
phone = zeros(1,13);
[~,~,d] = rocketFlightController(0,-6,15,0,0,0,0,3,-6,phone);
assert(abs(d(1)+6)<1e-9,'Setup did not preserve the initial position.');
[~,~,d] = rocketFlightController(0,-6,15,0,0,0,0,4,-6,phone);
assert(abs(d(1)+6)<1e-9,'Marker did not start at the vehicle.');
for k = 1:50
    [~,~,d] = rocketFlightController(1,-6,15,0,0,0,0,4,-6,phone);
end
assert(abs(d(1)+5)<1e-9,'Right tilt did not move the marker right.');
[~,~,held] = rocketFlightController(0,-6,15,0,0,0,0,4,-6,phone);
assert(abs(held(1)-d(1))<1e-9 && held(2)>0, ...
    'Level phone did not hold the marker while guiding the vehicle.');
for k = 1:25
    [~,~,d] = rocketFlightController(-1,-6,15,0,0,0,0,4,-6,phone);
end
assert(abs(d(1)+5.5)<1e-9,'Left tilt did not move the marker left.');
phone(9) = 1;
[~,~,delayed] = rocketFlightController(1,-5.8,15,0,0,0,0,4,-6,phone);
assert(abs(delayed(1)-d(1))<1e-9,'Delayed data moved the marker.');
phone(9) = 0;
phone(10) = 1;
[~,~,lost] = rocketFlightController(1,-5.8,15,0.4,0,0,0,4,-6,phone);
assert(abs(lost(1)+5.8)<1e-9 && lost(2)<0,'Signal loss did not brake at the vehicle position.');
phone(10) = 0;
[~,~,restored] = rocketFlightController(0,-5.8,15,0,0,0,0,4,-6,phone);
assert(abs(restored(1)+5.8)<1e-9,'Reconnection jumped to an old marker position.');
for k = 1:1200
    [~,~,d] = rocketFlightController(1,-5.8,15,0,0,0,0,4,-6,phone);
end
assert(abs(d(1)-p.steeringLimit)<1e-9,'Marker exceeded its configured limit.');
[~,~,capture] = rocketFlightController(0,3,3.8,0,0,0,0,5,-6,phone);
assert(capture(1)==0 && capture(5)==0,'Far-off capture did not center and hold altitude.');
[~,~,approach] = rocketFlightController(0,1.5,3.8,-0.2,0,0,0,5,-6,phone);
assert(approach(4)==0 && abs(approach(5)+0.18)<1e-9, ...
    'Near-center inward motion did not permit the slow approach.');
[~,~,outward] = rocketFlightController(0,1.5,3.8,0.2,0,0,0,5,-6,phone);
assert(outward(5)==0,'Outward motion did not hold altitude.');
[~,~,low] = rocketFlightController(0,1.5,3.6,-0.2,0,0,0,5,-6,phone);
assert(low(5)==0,'Low unaligned capture did not hold altitude.');
clear rocketFlightController
loss = simulateRocketScenario(7,[-6 30 0 0 0 0 100],35,0,1);
lostRows = loss.Lost>0.5 & loss.State==4 & loss.Y>5;
assert(any(lostRows) && max(abs(loss.EffectivePosition(lostRows)-loss.X(lostRows)))<1e-8, ...
    'Lost phone did not rebase the marker to the vehicle.');
delayed = find(loss.Delayed>0.5 & loss.Lost<0.5 & loss.State==4 & loss.Time>12 & loss.Time<17);
assert(numel(delayed)>1 && max(abs(diff(loss.EffectivePosition(delayed))))<1e-8, ...
    'Delayed data did not hold the selected position.');
recovered = find(loss.Lost<0.5 & loss.FreshCount>=p.requiredFresh & loss.Time>=17,1);
assert(~isempty(recovered) && abs(loss.EffectivePosition(recovered)-loss.EffectivePosition(recovered-1))<0.1, ...
    'Reconnection caused a marker jump.');
clear rocketFlightController
fprintf('POSITION REFERENCE PASS: initialization, steering, neutral hold, loss, limit, and capture.\n');
end
