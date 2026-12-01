function testRocketLatePhoneModel()
% testRocketLatePhoneModel Exercise the live-model retry using mock sensors.
% Run in an isolated MATLAB session; no real mobiledev objects are created.
assert(~bdIsLoaded('MATLABMobileRocketLander') && isempty(rocketMobileConnection('get',[])), ...
    'Run this mock test in a separate MATLAB session with no demo phone receiver.');
fixture = fullfile(pwd,'tests','fixtures','mobile_stub');
previousPath = path;
model = 'MATLABMobileRocketLander';
fig = figure('Visible','off');
cleanup = onCleanup(@() restore(previousPath,fig,model));
addpath(fixture,'-begin');
rehash;
clear mobiledev mobiledevlist mockRocketTransport rocketPhoneSource rocketMobileConnection
assert(startsWith(which('mobiledev'),fixture) && startsWith(which('mobiledevlist'),fixture), ...
    'Mobile sensor test doubles were not selected.');
mockRocketTransport('reset');
load_system(model);
set_param([model '/Phone Mode'],'Value','0');
set_param([model '/Show Dashboard'],'Value','0');
set_param(model,'StopTime','30','EnablePacing','on','PacingRate','1');
set_param(model,'SimulationCommand','start');
pause(1.5);
assert(strcmp(get_param(model,'SimulationStatus'),'running'),'Model did not start.');
[device,~,~,status] = rocketMobileConnection('get',[]);
assert(isempty(device) && strcmp(status,'waiting'),'Model did not wait for the absent phone.');

% Student opens Sensors, then presses the actual retry callback.
mockRocketTransport('mode','ready');
button = uicontrol(fig,'Style','pushbutton','String','Reconnect Phone');
reconnectRocketPhone(button,[]);
assert(strcmp(button.Enable,'off'),'Retry button did not show the pending request.');
pause(2);
[device,requested,processed] = rocketMobileConnection('get',[]);
assert(isa(device,'MockRocketPhone') && device.Connected && device.Logging && ...
    device.OrientationSensorEnabled && requested==processed, ...
    'Live model did not acquire the newly available phone.');
assert(mockRocketTransport('count')==1,'Live model created duplicate receivers.');
set_param(model,'SimulationCommand','stop');

% A stale window must not initiate a new connection after the model stops.
button.Enable = 'on';
reconnectRocketPhone(button,[]);
assert(strcmp(button.Enable,'off') && strcmp(button.String,'Start model to connect'), ...
    'Stopped-model retry button remained active.');
clear cleanup
fprintf('LIVE MODEL RETRY PASS: late sensor arrival, manual retry and stopped-window guard.\n');
end

function restore(previousPath,fig,model)
if bdIsLoaded(model)
    if ~strcmp(get_param(model,'SimulationStatus'),'stopped')
        set_param(model,'SimulationCommand','stop');
    end
    close_system(model,0);
end
if isgraphics(fig)
    close(fig);
end
rocketMobileConnection('clear',[]);
clear rocketPhoneSource rocketMobileConnection mobiledev mobiledevlist mockRocketTransport
path(previousPath);
rehash;
end
