function prepareRocketPreview()
% prepareRocketPreview Package a self-contained, phone-free end-state preview.
liveModel = 'MATLABMobileRocketLander';
model = 'RocketLanderPreview';
rootFile = fullfile(pwd,[liveModel '.slx']);
load_system(rootFile);
assert(strcmp(get_param(liveModel,'SimulationStatus'),'stopped'),'Stop the live model before preparing preview.');
assert(~bdIsLoaded(model),'Close the preview model before preparing a new copy.');
folder = fullfile(pwd,'great-demo');
if ~isfolder(folder)
    mkdir(folder);
end
runtime = ["rocketParameters.m","rocketPhoneControls.m","rocketPhoneSource.m","rocketMobileConnection.m", ...
    "rocketSyntheticPhone.m","rocketExternalForce.m","rocketFlightController.m","rocketLanderDynamics.m", ...
    "rocketMissionLogic.m","updateRocketLanderDashboard.m","initializeRocketLanderDashboard.m", ...
    "resetRocketLanderDemo.m","connectRocketPhone.m","reconnectRocketPhone.m", ...
    "releaseRocketPhoneStream.m","rocketActiveModel.m", ...
    "rocketManualThrottle.m","rocketManualCommand.m","rocketManualDynamics.m"];
for file = runtime
    copyfile(fullfile('runtime',file),fullfile(folder,file));
end
copyfile('setupRocketLanderModel.m',fullfile(folder,'setupRocketLanderModel.m'));
writelines(["%% Open the phone-free preview"; ...
    "%[text] Press Run to watch the synthetic mission."; ...
    "open_system('RocketLanderPreview.slx');"],fullfile(folder,'starthere.m'));
copyfile(fullfile('docs','PHYSICS_MODEL.md'),fullfile(folder,'PHYSICS_MODEL.md'));
previewFile = fullfile(folder,[model '.slx']);
copyfile(rootFile,previewFile);
load_system(previewFile);
set_param(model,'InitFcn','setupRocketLanderModel(''RocketLanderPreview'');', ...
    'PostLoadFcn', ...
    'addpath(fileparts(get_param(''RocketLanderPreview'',''FileName'')),''-end'');');
set_param([model '/Initial Condition'],'Value','[-6 28 0 0 0 0 100]');
set_param([model '/Phone Mode'],'Value','2');
set_param([model '/Synthetic Scenario'],'Value','14');
set_param([model '/Challenge Mode'],'Value','1');
set_param(model,'PacingRate','5','EnablePacing','on','StopTime','100');
note = Simulink.Annotation(model, ...
    'SYNTHETIC PREVIEW: starts at 28 m; simulated phone stream and catch at 5x pace.');
note.Position = [250 -275 1210 -210];
note.FontSize = 15;
save_system(model);
close_system(model,0);
fprintf('Standalone preview saved as great-demo/RocketLanderPreview.slx.\n');
end
