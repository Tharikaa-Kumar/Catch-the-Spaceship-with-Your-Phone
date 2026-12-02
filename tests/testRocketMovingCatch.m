function testRocketMovingCatch()
% testRocketMovingCatch Verify moving geometry, relative capture and pause.
p = rocketParameters();
phone = zeros(1,13);
enterManualFlight(phone);
for k = 1:300
    [~,~,~,~,~,catchX,catchVx] = step(0,30,0,0,3,phone);
end
assert(abs(catchX-p.movingCatchAmplitude)<0.01 && abs(catchVx)<0.01, ...
    'The catch arms did not reach the expected turning point.');
phone(10) = 1;
for k = 1:20
    [~,~,~,~,~,pausedX,pausedVx] = step(0,30,0,0,3,phone);
    assert(abs(pausedX-catchX)<1e-12 && pausedVx==0, ...
        'The arms moved while the phone signal was lost.');
end
phone(10) = 0;
[~,~,~,~,~,resumedX] = step(0,30,0,0,3,phone);
assert(resumedX<catchX,'The arms did not resume their sweep.');

enterManualFlight(phone);
[~,~,~,~,~,catchX,catchVx] = step(0,30,0,0,3,phone);
[state,result] = step(catchX,3,catchVx,-0.2,3,phone);
assert(state==6 && result==1, ...
    'A centered approach matching the moving arms did not catch.');

enterManualFlight(phone);
[~,~,~,~,~,catchX] = step(0,30,0,0,3,phone);
[state,result] = step(catchX,3,0,-0.2,3,phone);
assert(state==7 && result==-1, ...
    'Excessive sideways speed relative to the arms did not miss.');

enterManualFlight(phone);
for k = 1:300
    [~,~,~,~,~,catchX,catchVx] = step(0,30,0,0,3,phone);
end
[state,result] = step(0,3,catchVx,-0.2,3,phone);
assert(abs(catchX)>1 && state==7 && result==-1, ...
    'A rocket outside the moving catch zone did not miss.');

enterManualFlight(phone);
[~,~,~,~,~,fixedX,fixedVx] = step(0,30,0,0,2,phone);
assert(fixedX==0 && fixedVx==0,'The fixed manual challenge no longer uses a stationary catch zone.');
clear rocketMissionLogic
fprintf('MOVING CATCH PASS: sweep, pause/resume and relative catch conditions.\n');
end

function enterManualFlight(phone)
clear rocketMissionLogic
rocketMissionLogic(0,30,0,0,0,0,100,1,0,0,1,3,phone);
rocketMissionLogic(0,30,0,0,0,0,100,1,1,0.1,0,3,phone);
rocketMissionLogic(0,30,0,0,0,0,100,1,1,1,0,3,phone);
state = rocketMissionLogic(0,30,0,0,0,0,100,1,1,4.1,0,3,phone);
assert(state==4,'The synthetic setup did not reach manual flight.');
end

function [state,result,score,stop,countdown,catchX,catchVx] = step(x,y,vx,vy,mode,phone)
[state,result,score,stop,countdown,catchX,catchVx] = ...
    rocketMissionLogic(x,y,vx,vy,0,0,100,1,1,5,0,mode,phone);
end
