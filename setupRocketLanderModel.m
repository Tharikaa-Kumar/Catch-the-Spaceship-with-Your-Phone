function setupRocketLanderModel(model)
% setupRocketLanderModel Select the model's runtime and protect the active mission.
if nargin == 0
    model = 'MATLABMobileRocketLander';
end
models = {'MATLABMobileRocketLander','RocketLanderPreview'};
for index = 1:numel(models)
    other = models{index};
    if ~strcmp(other,model) && bdIsLoaded(other) && ...
            ~strcmp(get_param(other,'SimulationStatus'),'stopped')
        error('RocketLander:OtherModelRunning', ...
            'Stop the other rocket simulation before running this model.');
    end
end
file = get_param(model,'FileName');
if isempty(file)
    folder = pwd;
else
    folder = fileparts(file);
end
runtimeFolder = fullfile(folder,'runtime');
if ~isfolder(runtimeFolder)
    projectFolder = fileparts(folder);
    if isfile(fullfile(projectFolder,'MATLABMobileRocketLander.slx'))
        runtimeFolder = fullfile(projectFolder,'runtime');
    end
end
addpath(folder,'-end');
if isfolder(runtimeFolder)
    addpath(runtimeFolder,'-begin');
end
rehash;
setappdata(groot,'RocketLanderActiveModel',model);
clear rocketParameters rocketPhoneControls rocketFlightController rocketLanderDynamics
clear rocketMissionLogic rocketExternalForce rocketPhoneSource updateRocketLanderDashboard
clear initializeRocketLanderDashboard
end
