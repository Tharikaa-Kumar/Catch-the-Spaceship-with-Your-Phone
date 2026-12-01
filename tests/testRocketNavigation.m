function testRocketNavigation()
% testRocketNavigation Verify model switching without disturbing a phone receiver.
% Run in a separate MATLAB session with no open demo models or receiver.
live = 'MATLABMobileRocketLander';
preview = 'RocketLanderPreview';
assert(~bdIsLoaded(live) && ~bdIsLoaded(preview) && isempty(rocketMobileConnection('get',[])), ...
    'Run in a separate MATLAB session with both demo models closed and no receiver.');
projectFolder = pwd;
previousPath = path;
previousActive = getappdata(groot,'RocketLanderActiveModel');
cleanup = onCleanup(@() restoreSession(live,preview,previousPath,previousActive));
load_system(fullfile(projectFolder,[live '.slx']));
load_system(fullfile(projectFolder,'great-demo',[preview '.slx']));
assert(bdIsLoaded(live) && bdIsLoaded(preview),'Both models should open together.');

phone = MockRocketPhone();
phone.Logging = true;
rocketMobileConnection('set',phone);
set_param([live '/Phone Mode'],'Value','2');
set_param([live '/Synthetic Scenario'],'Value','14');
set_param(preview,'SimulationCommand','start');
pause(4);
assert(strcmp(get_param(preview,'SimulationStatus'),'running') && ...
    strcmp(rocketActiveModel(),preview),'Preview did not start as the active model.');
try
    setupRocketLanderModel(live);
    error('RocketLander:MissingGuard','The second simulation was not blocked.');
catch problem
    assert(strcmp(problem.identifier,'RocketLander:OtherModelRunning'), ...
        'Starting another simulation did not trigger the expected guard.');
end
assert(rocketMobileConnection('get',[])==phone && phone.Logging, ...
    'Opening the preview changed the shared phone receiver.');
set_param(preview,'SimulationCommand','stop');

set_param(live,'SimulationCommand','start');
pause(4);
assert(strcmp(get_param(live,'SimulationStatus'),'running') && ...
    strcmp(rocketActiveModel(),live),'Live model did not become active.');
resetRocketLanderDemo();
pause(4);
assert(strcmp(get_param(live,'SimulationStatus'),'running') && ...
    rocketMobileConnection('get',[])==phone && phone.Logging, ...
    'Switching or restarting changed the shared receiver.');
set_param(live,'SimulationCommand','stop');

set_param(preview,'SimulationCommand','start');
pause(4);
resetRocketLanderDemo();
pause(4);
assert(strcmp(get_param(preview,'SimulationStatus'),'running') && ...
    strcmp(rocketActiveModel(),preview) && rocketMobileConnection('get',[])==phone && phone.Logging, ...
    'The preview did not restart with the receiver intact.');
set_param(preview,'SimulationCommand','stop');
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
button = findall(fig,'Type','uicontrol','Tag','RocketRestartButton');
assert(isscalar(button),'Preview restart button was not found.');
set_param(live,'SimulationCommand','update');
assert(strcmp(rocketActiveModel(),live),'Live model did not update.');
feval(button.Callback,button,[]);
pause(4);
assert(strcmp(get_param(preview,'SimulationStatus'),'running') && ...
    strcmp(get_param(live,'SimulationStatus'),'stopped') && ...
    rocketMobileConnection('get',[])==phone && phone.Logging, ...
    'A preview dashboard restart launched the wrong model or changed the receiver.');
clear cleanup
fprintf('NAVIGATION PASS: open models, switching, guarded starts, dashboard ownership and receiver preservation.\n');
end

function restoreSession(live,preview,previousPath,previousActive)
models = {live,preview};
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
if isempty(previousActive)
    if isappdata(groot,'RocketLanderActiveModel')
        rmappdata(groot,'RocketLanderActiveModel');
    end
else
    setappdata(groot,'RocketLanderActiveModel',previousActive);
end
path(previousPath);
end
