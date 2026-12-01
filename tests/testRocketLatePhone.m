function testRocketLatePhone()
% testRocketLatePhone Exercise delayed discovery without real phone hardware.
assert(~bdIsLoaded('MATLABMobileRocketLander') && isempty(rocketMobileConnection('get',[])), ...
    'Run this mock test in a separate MATLAB session with no demo phone receiver.');
fixture = fullfile(pwd,'tests','fixtures','mobile_stub');
previousPath = path;
cleanup = onCleanup(@() restore(previousPath));
addpath(fixture,'-begin');
rehash;
clear mobiledev mobiledevlist mockRocketTransport rocketPhoneSource rocketMobileConnection
assert(startsWith(which('mobiledev'),fixture) && startsWith(which('mobiledevlist'),fixture), ...
    'Mobile sensor test doubles were not selected.');
mockRocketTransport('reset');

% No phone is initially available: neither automatic discovery nor a manual
% retry may blindly construct a second receiver.
rocketPhoneSource(0,0,0,1);
fig = figure('Visible','off');
figureCleanup = onCleanup(@() close(fig));
button = uicontrol(fig,'Style','pushbutton','String','Reconnect Phone');
reconnectRocketPhone(button,[]);
assert(strcmp(button.Enable,'off'),'An inactive model allowed a phone retry.');
[~,requested,processed] = rocketMobileConnection('get',[]);
assert(requested==processed,'An inactive model queued a retry.');
reconnectRocketPhone();
rocketPhoneSource(0,0,0,0);
rocketPhoneSource(0,0,0,0);
[device,requested,processed,status] = rocketMobileConnection('get',[]);
assert(isempty(device) && requested==processed && strcmp(status,'waiting'), ...
    'An absent phone was reported as connected or left the retry pending.');
assert(mockRocketTransport('count')==0,'Absent-phone retry constructed a receiver.');

% A phone opening Sensors later is discovered automatically, even without
% another click. The created receiver must produce new orientation samples.
mockRocketTransport('mode','ready');
pause(1.1);
[~,metadata] = rocketPhoneSource(0,0,0,0);
[device,~,~,status] = rocketMobileConnection('get',[]);
assert(isa(device,'MockRocketPhone') && metadata(2)>0 && strcmp(status,'receiving'), ...
    'A late-arriving phone did not produce fresh orientation data.');
assert(mockRocketTransport('count')==1 && mockRocketTransport('name')=="Student phone", ...
    'Discovery did not select the available student phone.');

% A retry starts a new discovery promptly, rather than waiting for the
% ordinary polling interval.
clear rocketPhoneSource
rocketMobileConnection('clear',[]);
mockRocketTransport('reset');
rocketPhoneSource(0,0,0,1);
mockRocketTransport('mode','ready');
reconnectRocketPhone();
rocketPhoneSource(0,0,0,0);
rocketPhoneSource(0,0,0,0);
[device,requested,processed] = rocketMobileConnection('get',[]);
assert(isa(device,'MockRocketPhone') && requested==processed, ...
    'Manual retry did not discover the newly available phone immediately.');

% A phone already in use must not be opened a second time; when another
% phone is available, the available device takes precedence.
clear rocketPhoneSource
rocketMobileConnection('clear',[]);
mockRocketTransport('reset');
mockRocketTransport('mode','in_use');
rocketPhoneSource(0,0,0,1);
[device,~,~,status] = rocketMobileConnection('get',[]);
assert(isempty(device) && strcmp(status,'in_use') && mockRocketTransport('count')==0, ...
    'An existing connection was reopened or its status was hidden.');
clear rocketPhoneSource
rocketMobileConnection('clear',[]);
mockRocketTransport('reset');
mockRocketTransport('mode','ready_and_in_use');
rocketPhoneSource(0,0,0,1);
assert(mockRocketTransport('name')=="Student phone",'Available phone was not preferred.');

% Ambiguous devices and a duplicate-device error get explicit statuses.
clear rocketPhoneSource
rocketMobileConnection('clear',[]);
mockRocketTransport('reset');
mockRocketTransport('mode','multiple');
rocketPhoneSource(0,0,0,1);
[device,~,~,status] = rocketMobileConnection('get',[]);
assert(isempty(device) && strcmp(status,'multiple') && mockRocketTransport('count')==0, ...
    'Multiple available phones were not reported safely.');
clear rocketPhoneSource
rocketMobileConnection('clear',[]);
mockRocketTransport('reset');
mockRocketTransport('mode','duplicate');
rocketPhoneSource(0,0,0,1);
[device,~,~,status] = rocketMobileConnection('get',[]);
assert(isempty(device) && strcmp(status,'in_use'), 'Duplicate-connection error was hidden.');
clear figureCleanup
clear cleanup
fprintf('LATE PHONE PASS: delayed arrival, retry, ownership, multiple phones and duplicate errors.\n');
end

function restore(previousPath)
rocketMobileConnection('clear',[]);
clear rocketPhoneSource rocketMobileConnection mobiledev mobiledevlist mockRocketTransport
path(previousPath);
rehash;
end
