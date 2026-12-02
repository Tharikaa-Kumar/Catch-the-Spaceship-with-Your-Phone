function testRocketManualControllerIsolation()
% testRocketManualControllerIsolation Check that manual mode bypasses assistance.
% Run in a separate MATLAB session with the demo models and receiver closed.
model = 'MATLABMobileRocketLander';
assert(~bdIsLoaded(model) && ~bdIsLoaded('RocketLanderPreview') && ...
    isempty(rocketMobileConnection('get',[])), ...
    'Run this test in a separate MATLAB session with both models and the receiver closed.');
source = pwd;
previousPath = path;
previousActive = getappdata(groot,'RocketLanderActiveModel');
testFolder = tempname(tempdir);
mkdir(testFolder);
cleanup = onCleanup(@() restoreSession(source,previousPath,previousActive,testFolder));
copyfile(fullfile(source,'runtime'),fullfile(testFolder,'runtime'));
copyfile(fullfile(source,[model '.slx']),fullfile(testFolder,[model '.slx']));
copyfile(fullfile(source,'setupRocketLanderModel.m'),fullfile(testFolder,'setupRocketLanderModel.m'));
fixture = fullfile(source,'tests','fixtures','manual_tripwire');
copyfile(fullfile(fixture,'rocketFlightController.m'),fullfile(testFolder,'runtime','rocketFlightController.m'));
copyfile(fullfile(fixture,'manualControllerTripwire.m'),fullfile(testFolder,'runtime','manualControllerTripwire.m'));
cd(testFolder);
addpath(fullfile(testFolder,'runtime'),'-begin');
clear rocketFlightController rocketManualCommand rocketManualDynamics rocketParameters
rehash;
assert(startsWith(which('rocketFlightController'),testFolder),'The controller tripwire was not selected.');
load_system(fullfile(testFolder,[model '.slx']));

input = Simulink.SimulationInput(model);
input = input.setModelParameter('StopTime','15','EnablePacing','off');
input = input.setBlockParameter([model '/Phone Mode'],'Value','2');
input = input.setBlockParameter([model '/Synthetic Scenario'],'Value','14');
input = input.setBlockParameter([model '/Show Dashboard'],'Value','0');
for mode = [2 3]
    input = input.setBlockParameter([model '/Challenge Mode'],'Value',num2str(mode));
    output = sim(input);
    state = output.logsout.get('MissionLogic_1').Values.Data;
    assert(state(end)>=4,'The manual simulation did not reach flight.');
end

input = input.setModelParameter('StopTime','2');
input = input.setBlockParameter([model '/Challenge Mode'],'Value','1');
triggered = false;
try
    sim(input);
catch problem
    triggered = contains(getReport(problem),'assisted flight controller was called');
end
assert(triggered,'The tripwire did not detect the controller in assisted mode.');
clear cleanup
fprintf('CONTROLLER ISOLATION PASS: both manual modes bypass the assisted controller.\n');
end

function restoreSession(source,previousPath,previousActive,testFolder)
model = 'MATLABMobileRocketLander';
if bdIsLoaded(model)
    if ~strcmp(get_param(model,'SimulationStatus'),'stopped')
        set_param(model,'SimulationCommand','stop');
    end
    close_system(model,0);
end
clear rocketFlightController manualControllerTripwire rocketManualCommand rocketManualDynamics rocketParameters
cd(source);
path(previousPath);
if isempty(previousActive)
    if isappdata(groot,'RocketLanderActiveModel')
        rmappdata(groot,'RocketLanderActiveModel');
    end
else
    setappdata(groot,'RocketLanderActiveModel',previousActive);
end
tempRoot = regexprep(tempdir,'[\\/]+$','');
if isfolder(testFolder) && strcmpi(fileparts(testFolder),tempRoot)
    rmdir(testFolder,'s');
end
end
