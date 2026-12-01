function data = testRocketLiveRecovery()
% testRocketLiveRecovery Verify actual stream stop/resume without radio changes.
% Uses one registered mobiledev; stops Logging for three seconds after setup.
% Stop the model first. Keep the phone steady while it calibrates.
device = connectRocketPhone();
cleanup = onCleanup(@() restoreStream(device));
rows = zeros(1500,9);
clock = tic;
state = 0;
k = 0;
stopped = false;
resumed = false;
while toc(clock)<18
    t = toc(clock);
    if t>=10 && ~stopped
        device.Logging = false;
        stopped = true;
    elseif t>=13 && ~resumed
        device.Logging = true;
        resumed = true;
    end
    [orientation,meta] = rocketPhoneSource(t,0,0,double(k==0));
    [desiredVx,connected,ready,pd] = rocketPhoneControls(orientation,meta(1),meta(2),meta(3),meta(4),state,double(k==0));
    [state,~,~,~,~] = rocketMissionLogic(0,30,0,0,0,0,100,connected,ready,meta(3),double(k==0));
    k = k+1;
    rows(k,:) = [meta(3) pd(1) connected pd(9) pd(10) pd(6) ready state desiredVx];
    drawnow limitrate;
    pause(0.02);
end
data = array2table(rows(1:k,:),'VariableNames', ...
    {'WallTime','Fresh','Connected','Delayed','Lost','Neutral','Ready','State','DesiredVx'});
writetable(data,'diagnostics/live_recovery.csv');
assert(sum(data.Fresh)>15,'Not enough actual phone data for live recovery verification.');
assert(any(data.Lost(data.WallTime>=12 & data.WallTime<14)),'Actual stream interruption was not detected.');
assert(any(data.Connected(data.WallTime>=15)>0),'Actual stream did not reconnect.');
fprintf('LIVE RECOVERY PASS: %d fresh arrivals; logging interruption detected and recovered.\n',sum(data.Fresh));
fig = plotRocketDiagnostic(data.WallTime,[data.Connected data.Lost],{'Eligible connection','Signal lost'}, ...
    'Live Phone Stream Interruption and Recovery','Status (0 or 1)','diagnostics/live_recovery.png');
close(fig);
clear cleanup
end

function restoreStream(device)
device.Logging = true;
end
