function testRocketReconnect()
% testRocketReconnect Verify restart callback with the actual receiver interface.
previousPath = path;
original = rocketMobileConnection('get',[]);
cleanup = onCleanup(@() restore(original,previousPath));
addpath('tests');
phone = MockRocketPhone();
rocketMobileConnection('set',phone);
clear rocketPhoneSource
state = 0;
for k = 1:32
    [orientation,meta] = rocketPhoneSource(0,0,0,0);
    [~,connected,ready] = rocketPhoneControls(orientation,meta(1),meta(2),meta(3),meta(4),state,double(k==1));
    if connected && state==0
        state = 1;
    elseif ready
        state = 4;
    end
    pause(0.11);
end
assert(state==4,'Mock fresh stream did not calibrate.');
before = meta;
reconnectRocketPhone();
rocketPhoneSource(0,0,0,0);
rocketPhoneSource(0,0,0,0);
[~,requested,processed] = rocketMobileConnection('get',[]);
assert(requested==processed,'Reconnect request was not processed.');
assert(phone.StopCount>=1,'Callback did not restart receiver logging.');
% The source's first reset packet must clear readiness, not the flight neutral.
rocketMobileConnection('restart',[]);
[orientation,restarting] = rocketPhoneSource(0,0,0,0);
[~,connected,ready,pd] = rocketPhoneControls(orientation,restarting(1),restarting(2), ...
    restarting(3),restarting(4),4,0);
assert(connected==0 && pd(3)==0 && ready==1,'Restart failed to clear fresh-sample readiness safely.');
reacquired = false;
for k = 1:8
    [orientation,meta] = rocketPhoneSource(0,0,0,0);
    [~,connected,ready,pd] = rocketPhoneControls(orientation,meta(1),meta(2),meta(3),meta(4),4,0);
    reacquired = reacquired || connected>0;
    assert(ready==1 && pd(6)==0,'Restart reset the locked flight neutral.');
    pause(0.11);
end
assert(meta(2)>before(2) && meta(3)>=before(3),'Restart reset sample ID or wall clock.');
assert(reacquired,'Receiver did not reacquire fresh samples after restart.');
clear cleanup
fprintf('RECONNECT PASS: callback, logging restart, fresh reacquisition, monotonic ID/time and locked neutral.\n');
end

function restore(original,previousPath)
% Non-live input is isolated; explicitly release this test's cached mock.
clear rocketPhoneSource
rocketMobileConnection('set',original);
path(previousPath);
end
