function testRocketRestartMission()
% testRocketRestartMission Verify restart with a mock phone and the preview.
% Run in an isolated MATLAB session; this test does not use a real phone.
assert(~bdIsLoaded('MATLABMobileRocketLander') && ~bdIsLoaded('RocketLanderPreview') && ...
    isempty(rocketMobileConnection('get',[])), ...
    'Run this test in a separate MATLAB session with no demo phone receiver.');
root = pwd;
previousPath = path;
cleanup = onCleanup(@() restore(root,previousPath));
runMockLive(root,1);
runMockLive(root,2);
runMockLive(root,3);
runPreview(root);
clear cleanup
fprintf('RESTART PASS: same mock receiver, fresh mission, and isolated preview restart.\n');
end

function runMockLive(root,challengeMode)
model = 'MATLABMobileRocketLander';
fixture = fullfile(root,'tests','fixtures','mobile_stub');
addpath(fixture,'-begin');
rehash;
clear mobiledev mobiledevlist mockRocketTransport rocketPhoneSource rocketMobileConnection
assert(startsWith(which('mobiledev'),fixture) && startsWith(which('mobiledevlist'),fixture), ...
    'Mobile sensor test doubles were not selected.');
mockRocketTransport('reset');
mockRocketTransport('mode','ready');
load_system(model);
set_param([model '/Phone Mode'],'Value','0');
set_param([model '/Challenge Mode'],'Value',num2str(challengeMode));
set_param([model '/Show Dashboard'],'Value','0');
set_param(model,'StopTime','30','EnablePacing','on','PacingRate','1');
set_param(model,'SimulationCommand','start');
pause(4);
[phone,~,~,~] = rocketMobileConnection('get',[]);
assert(isa(phone,'MockRocketPhone') && phone.Logging && phone.OrientationSensorEnabled, ...
    'Mock phone was not acquired.');
oldTime = get_param(model,'SimulationTime');
assert(oldTime>2,'Model did not advance before restart.');
if challengeMode == 2 || challengeMode == 3
    rocketManualThrottle('set',0.3);
end
fig = figure('Visible','off','Name','Catch Your Spaceship');
button = uicontrol(fig,'Style','pushbutton','String','Restart Mission', ...
    'Tag','RocketRestartButton','UserData',false,'Callback',@resetRocketLanderDemo);
feval(button.Callback,button,[]);
restarted = false;
for k = 1:60
    pause(0.2);
    if ~isgraphics(fig) && strcmp(get_param(model,'SimulationStatus'),'running')
        [current,~,~,~] = rocketMobileConnection('get',[]);
        if isa(current,'MockRocketPhone') && current.Logging
            restarted = true;
            break
        end
    end
end
assert(restarted,'Mission did not restart with the existing receiver.');
assert(current==phone && mockRocketTransport('count')==1, ...
    'Restart created a duplicate receiver or changed the phone owner.');
if challengeMode == 2 || challengeMode == 3
    p = rocketParameters();
    assert(abs(rocketManualThrottle('get',0)-p.mass*p.gravity/p.maxThrust)<1e-12, ...
        'Manual restart did not restore the initial throttle.');
end
assert(get_param(model,'SimulationTime')<oldTime,'Mission time did not reset.');
set_param(model,'SimulationCommand','stop');

% A completed or stopped live mission can also be restarted from its screen.
fig = figure('Visible','off','Name','Catch Your Spaceship');
button = uicontrol(fig,'Style','pushbutton','String','Restart Mission', ...
    'Tag','RocketRestartButton','UserData',false,'Callback',@resetRocketLanderDemo);
feval(button.Callback,button,[]);
restarted = false;
for k = 1:60
    pause(0.2);
    if ~isgraphics(fig) && strcmp(get_param(model,'SimulationStatus'),'running')
        current = rocketMobileConnection('get',[]);
        if isa(current,'MockRocketPhone') && current.Logging
            restarted = true;
            break
        end
    end
end
assert(restarted && current==phone && mockRocketTransport('count')==1, ...
    'Stopped live mission did not restart with the same receiver.');
set_param(model,'SimulationCommand','stop');
close_system(model,0);
rocketMobileConnection('clear',[]);
clear rocketPhoneSource rocketMobileConnection mobiledev mobiledevlist mockRocketTransport
rmpath(fixture);
rehash;
end

function runPreview(root)
model = 'RocketLanderPreview';
cd(fullfile(root,'great-demo'));
addpath(fullfile(root,'tests'));
if contains([path pathsep],[fullfile(root,'runtime') pathsep])
    rmpath(fullfile(root,'runtime'));
end
clear rocketPhoneSource rocketMobileConnection resetRocketLanderDemo updateRocketLanderDashboard
phone = MockRocketPhone();
phone.Logging = true;
rocketMobileConnection('set',phone);
load_system(fullfile(pwd,[model '.slx']));
in = Simulink.SimulationInput(model);
in = in.setModelParameter('StopTime','100','EnablePacing','off');
in = in.setBlockParameter([model '/Show Dashboard'],'Value','1');
out = sim(in);
state = out.logsout.get('MissionLogic_1').Values;
assert(state.Data(end)==6,'Preview did not finish before restart.');
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
button = findall(fig,'Type','uicontrol','Tag','RocketRestartButton');
assert(isscalar(button) && strcmp(button.Enable,'on'), ...
    'Restart button is not available after preview capture.');
assert(isempty(findall(fig,'Type','uicontrol','Tag','RocketManualThrottle')), ...
    'The assisted preview unexpectedly displays the manual throttle.');
exportapp(fig(1),fullfile(root,'diagnostics','restart_button_preview.png'));
feval(button.Callback,button,[]);
restarted = false;
for k = 1:40
    pause(0.2);
    if strcmp(get_param(model,'SimulationStatus'),'running')
        restarted = true;
        break
    end
end
assert(restarted,'Preview did not restart.');
current = rocketMobileConnection('get',[]);
assert(current==phone && phone.Logging,'Preview restart changed the existing live receiver.');
set_param(model,'SimulationCommand','stop');
close_system(model,0);
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
if ~isempty(fig)
    close(fig);
end
rocketMobileConnection('clear',[]);
clear rocketPhoneSource rocketMobileConnection resetRocketLanderDemo updateRocketLanderDashboard
cd(root);
end

function restore(root,previousPath)
models = {'MATLABMobileRocketLander','RocketLanderPreview'};
for index = 1:numel(models)
    model = models{index};
    if bdIsLoaded(model)
        if ~strcmp(get_param(model,'SimulationStatus'),'stopped')
            set_param(model,'SimulationCommand','stop');
        end
        close_system(model,0);
    end
end
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
if ~isempty(fig)
    close(fig);
end
rocketMobileConnection('clear',[]);
clear rocketPhoneSource rocketMobileConnection mobiledev mobiledevlist mockRocketTransport
cd(root);
path(previousPath);
rehash;
end
