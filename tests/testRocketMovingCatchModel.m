function testRocketMovingCatchModel()
% testRocketMovingCatchModel Exercise the moving catch in the compiled model.
% Run in a separate MATLAB session with the demo model and receiver closed.
model = 'MATLABMobileRocketLander';
assert(~bdIsLoaded(model) && isempty(rocketMobileConnection('get',[])), ...
    'Run this test in a separate MATLAB session with the model and receiver closed.');
assert(isempty(findall(groot,'Type','figure','Name','Catch Your Spaceship')), ...
    'Close the demo dashboard before running this test.');
load_system(model);
cleanup = onCleanup(@() restoreModel(model));

success = movingRun(model,[0 3.2 0.5 -0.2 0 0 100],3,15,true);
state = success.logsout.get('MissionLogic_1').Values.Data;
assert(state(end)==6,'A centered rocket matching the moving arms did not catch.');
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
left = findall(fig,'Tag','RocketCatchArmLeft');
right = findall(fig,'Tag','RocketCatchArmRight');
collar = findall(fig,'Tag','RocketCaptureCollar');
corridor = findall(fig,'Tag','RocketCatchCorridor');
assert(isscalar(left) && isscalar(right) && isscalar(collar) && isscalar(corridor), ...
    'The catch display is missing its arms, collar or corridor.');
assert(abs(left.XData(end)-collar.XData(1))<1e-9 && ...
    abs(right.XData(end)-collar.XData(end))<1e-9 && strcmp(corridor.Visible,'off'), ...
    'The moving arms do not meet the rocket after a successful catch.');
close(fig);

miss = movingRun(model,[0 3.2 0 -0.2 0 0 100],3,15,true);
state = miss.logsout.get('MissionLogic_1').Values.Data;
assert(state(end)==7,'Excessive sideways speed relative to the arms did not miss.');
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
result = findall(fig,'Tag','RocketCatchResult');
assert(isscalar(result) && any(strcmp(string(result.String),'SPEED VS ARMS TOO HIGH')), ...
    'The dashboard did not explain the moving-arm speed mismatch.');
close(fig);

pauseRun = movingRun(model,[-6 30 0 0 0 0 100],7,23);
rocket = pauseRun.logsout.get('LanderDynamics_1').Values;
catchZone = pauseRun.logsout.get('CatchZonePosition').Values;
catchSpeed = pauseRun.logsout.get('CatchZoneVelocity').Values;
phone = pauseRun.logsout.get('PhoneControls_4').Values;
diagnostic = squeeze(phone.Data).';
lost = find(diagnostic(:,10)>0.5 & rocket.Time>10 & rocket.Time<20);
assert(numel(lost)>20 && max(abs(diff(rocket.Data(lost))))<1e-9 && ...
    max(abs(diff(catchZone.Data(lost))))<1e-9 && max(abs(catchSpeed.Data(lost)))<1e-9, ...
    'The rocket or catch arms moved while the phone was disconnected.');
resumed = find(rocket.Time>rocket.Time(lost(end))+0.3 & rocket.Time<22);
assert(abs(catchZone.Data(resumed(end))-catchZone.Data(resumed(1)))>0.01, ...
    'The catch arms did not resume moving after the phone recovered.');
force = pauseRun.logsout.get('ExternalForce_1').Values.Data;
assert(max(abs(force))<1e-9,'The assisted push affected the moving-catch challenge.');
clear cleanup
fprintf('MOVING MODEL PASS: relative catch, miss, phone-loss pause and recovery.\n');
end

function output = movingRun(model,initial,scenario,stopTime,showDashboard)
if nargin < 5
    showDashboard = false;
end
input = Simulink.SimulationInput(model);
input = input.setModelParameter('StopTime',num2str(stopTime),'EnablePacing','off');
input = input.setBlockParameter([model '/Challenge Mode'],'Value','3');
input = input.setBlockParameter([model '/Phone Mode'],'Value','2');
input = input.setBlockParameter([model '/Synthetic Scenario'],'Value',num2str(scenario));
input = input.setBlockParameter([model '/Show Dashboard'],'Value',num2str(double(showDashboard)));
input = input.setBlockParameter([model '/Initial Condition'],'Value',mat2str(initial));
output = sim(input);
end

function restoreModel(model)
if bdIsLoaded(model)
    close_system(model,0);
end
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
if ~isempty(fig)
    close(fig);
end
end
