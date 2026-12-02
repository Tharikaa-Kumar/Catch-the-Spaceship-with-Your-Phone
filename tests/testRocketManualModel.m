function testRocketManualModel()
% testRocketManualModel Exercise manual catches and phone-loss recovery.
% Use a separate MATLAB session with no live phone receiver.
model = 'MATLABMobileRocketLander';
assert(~bdIsLoaded(model) && isempty(rocketMobileConnection('get',[])), ...
    'Run this test in a separate MATLAB session with the model closed and no live phone receiver.');
load_system(model);
cleanup = onCleanup(@() close_system(model,0));

success = manualRun(model,[0 3.2 0 -0.2 0 0 100],3,15);
state = success.logsout.get('MissionLogic_1').Values.Data;
assert(state(end)==6,'A slow, centered manual approach did not catch.');

miss = manualRun(model,[0 3.2 0 -0.6 0 0 100],3,15);
state = miss.logsout.get('MissionLogic_1').Values.Data;
assert(state(end)==7,'An excessively fast manual approach did not miss.');

finalApproach = manualRun(model,[-2 3.8 0 0 0 0 100],14,15);
state = finalApproach.logsout.get('MissionLogic_1').Values.Data;
position = finalApproach.logsout.get('LanderDynamics_1').Values.Data;
altitude = finalApproach.logsout.get('LanderDynamics_2').Values.Data;
assert(state(end)==5 && position(end)>position(1)+0.1 && abs(altitude(end)-altitude(1))<0.05, ...
    'The student lost manual steering or automatic descent began during final approach.');

pauseRun = manualRun(model,[-6 30 0 0 0 0 100],7,23);
x = pauseRun.logsout.get('LanderDynamics_1').Values;
y = pauseRun.logsout.get('LanderDynamics_2').Values;
budget = pauseRun.logsout.get('LanderDynamics_7').Values;
phone = pauseRun.logsout.get('PhoneControls_4').Values;
diagnostic = squeeze(phone.Data).';
lost = find(diagnostic(:,10)>0.5 & x.Time>10 & x.Time<20);
assert(numel(lost)>20 && max(abs(diff(x.Data(lost))))<1e-9 && ...
    max(abs(diff(y.Data(lost))))<1e-9 && max(abs(diff(budget.Data(lost))))<1e-9, ...
    'The rocket or budget changed during phone loss.');
resumed = find(x.Time>x.Time(lost(end))+0.3 & x.Time<22);
assert(abs(x.Data(resumed(end))-x.Data(resumed(1)))>0.01, ...
    'Manual flight did not resume after fresh phone samples returned.');
force = pauseRun.logsout.get('ExternalForce_1').Values.Data;
assert(max(abs(force))<1e-9,'The assisted challenge push affected manual mode.');
clear cleanup
fprintf('MANUAL MODEL PASS: catch, miss, manual final approach, phone-loss pause and recovery.\n');
end

function output = manualRun(model,initial,scenario,stopTime)
input = Simulink.SimulationInput(model);
input = input.setModelParameter('StopTime',num2str(stopTime),'EnablePacing','off');
input = input.setBlockParameter([model '/Challenge Mode'],'Value','2');
input = input.setBlockParameter([model '/Phone Mode'],'Value','2');
input = input.setBlockParameter([model '/Synthetic Scenario'],'Value',num2str(scenario));
input = input.setBlockParameter([model '/Show Dashboard'],'Value','0');
input = input.setBlockParameter([model '/Initial Condition'],'Value',mat2str(initial));
output = sim(input);
end
