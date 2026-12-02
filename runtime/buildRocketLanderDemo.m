function buildRocketLanderDemo(rebuild)
% buildRocketLanderDemo Open/update model; explicitly rebuild with true.
% Ordinary reruns never delete the SLX. Builder is retained for reproducibility.
if nargin == 0
    rebuild = false;
end
model = 'MATLABMobileRocketLander';
if isfile([model '.slx']) && ~rebuild
    load_system(model);
    set_param(model, 'SimulationCommand', 'update');
    open_system(model);
    return
end
if bdIsLoaded(model)
    assert(strcmp(get_param(model, 'SimulationStatus'), 'stopped'), 'Stop the model before rebuilding.');
    close_system(model, 0);
end
if isfile([model '.slx'])
    if ~isfolder('backups')
        mkdir('backups');
    end
    copyfile([model '.slx'], fullfile('backups', ['prebuild_' char(datetime('now','Format','yyyyMMdd_HHmmss')) '.slx']));
end
new_system(model);
set_param(model, 'SolverType', 'Fixed-step', 'Solver', 'FixedStepDiscrete', ...
    'FixedStep', '0.02', 'StopTime', 'Inf', 'EnablePacing', 'on', 'PacingRate', '1', ...
    'ReturnWorkspaceOutputs', 'on', 'SignalLogging', 'on', ...
    'InitFcn', 'setupRocketLanderModel();', ...
    'StartFcn', 'initializeRocketLanderDashboard();', ...
    'PostLoadFcn', 'addpath(fileparts(get_param(''MATLABMobileRocketLander'',''FileName'')));');
constant(model, 'Phone Mode', '0', [20 210 110 240]);
constant(model, 'Synthetic Scenario', '0', [20 265 110 295]);
constant(model, 'Initial Condition', '[-6 30 0 0 0 0 100]', [20 410 150 445]);
constant(model, 'Show Dashboard', '1', [20 470 150 500]);
constant(model, 'Challenge Mode', '1', [220 430 330 460]);
constant(model, 'Peak Lateral Force N', '-900', [220 490 350 525]);
add_block('simulink/Sources/Digital Clock', [model '/Simulation Clock'], 'SampleTime', '0.02', ...
    'Position', [20 95 100 125]);
add_block('simulink/Sources/Step', [model '/Reset'], 'Time', '0.02', 'Before', '1', 'After', '0', ...
    'SampleTime', '0.02', 'Position', [20 150 100 180]);
subsystem(model, 'Phone Stream', ["Simulation Time","Mode","Scenario","Reset"], ["Orientation","Metadata"], ...
    ["function [orientation,metadata]=fcn(t,mode,scenario,reset)"; "%#codegen"; ...
    "coder.extrinsic('rocketPhoneSource');"; "orientation=zeros(1,3); metadata=zeros(1,4);"; ...
    "[orientation,metadata]=rocketPhoneSource(t,mode,scenario,reset);"; "end"], [220 100 380 260]);
subsystem(model, 'Phone Controls', ["Orientation","Metadata","Mission State","Reset"], ...
    ["Marker Rate","Connected","Calibration Ready","Phone Diagnostic"], ...
    ["function [desiredVx,connected,ready,diagnostic]=fcn(orientation,metadata,state,reset)"; "%#codegen"; ...
    "[desiredVx,connected,ready,diagnostic]=rocketPhoneControls(orientation,metadata(1),metadata(2),metadata(3),metadata(4),state,reset);"; "end"], ...
    [450 100 625 275]);
subsystem(model, 'Flight Controller', ["Marker Rate","X","Y","VX","VY","Theta","Omega","State","Initial Condition","Phone Diagnostic","Challenge Mode"], ...
    ["Thrust Command","Gimbal Command","Control Diagnostic"], ...
    ["function [thrust,gimbal,diagnostic]=fcn(steering,x,y,vx,vy,theta,omega,state,initial,phone,challenge)"; "%#codegen"; ...
    "coder.extrinsic('rocketManualThrottle');"; "if challenge == 2 || challenge == 3"; ...
    "throttle=0; throttle=rocketManualThrottle('get',0);"; ...
    "[thrust,gimbal,diagnostic]=rocketManualCommand(phone,throttle,state);"; ...
    "else"; "[thrust,gimbal,diagnostic]=rocketFlightController(steering,x,y,vx,vy,theta,omega,state,initial(1),phone);"; ...
    "end"; "end"], [710 80 900 320]);
plantOutputs = ["X","Y","VX","VY","Theta","Omega","Mission Budget","Actual Gimbal","Thrust Level","Thrust Direction"];
subsystem(model, 'Lander Dynamics', ["Thrust Command","Gimbal Command","Reset","State","Initial Condition","External Force","Challenge Mode","Phone Diagnostic"], ...
    plantOutputs, ["function [x,y,vx,vy,theta,omega,missionBudget,gimbal,level,direction]=fcn(thrust,command,reset,state,initial,externalForce,challenge,phone)"; ...
    "%#codegen"; "if challenge == 2 || challenge == 3"; ...
    "[x,y,vx,vy,theta,omega,missionBudget,gimbal,level,direction]=rocketManualDynamics(thrust,command,reset,state,initial,phone);"; ...
    "else"; "[x,y,vx,vy,theta,omega,missionBudget,gimbal,level,direction]=rocketLanderDynamics(thrust,command,reset,state,initial,externalForce);"; ...
    "end"; "end"], ...
    [1030 80 1220 350]);
subsystem(model, 'Mission Logic', [plantOutputs(1:7),"Connected","Calibration Ready","Metadata","Reset","Challenge Mode","Phone Diagnostic"], ...
    ["State","Result","Score","Stop Command","Countdown","Catch Position","Catch Speed"], ...
    ["function [state,result,score,stop,countdown,catchX,catchVx]=fcn(x,y,vx,vy,theta,omega,missionBudget,connected,ready,metadata,reset,challenge,phone)"; ...
    "%#codegen"; "[state,result,score,stop,countdown,catchX,catchVx]=rocketMissionLogic(x,y,vx,vy,theta,omega,missionBudget,connected,ready,metadata(3),reset,challenge,phone);"; "end"], ...
    [1310 80 1510 360]);
subsystem(model, 'Dashboard', [plantOutputs,"State","Result","Score","Marker Rate","Phone Diagnostic","Countdown", ...
    "Control Diagnostic","Reset","Enabled","External Force","Force Diagnostic","Catch Position","Catch Speed"], strings(1,0), ...
    ["function fcn(x,y,vx,vy,theta,omega,missionBudget,gimbal,level,direction,state,result,score,steering,phone,countdown,control,reset,enabled,externalForce,forceDiagnostic,catchX,catchVx)"; ...
    "%#codegen"; "coder.extrinsic('updateRocketLanderDashboard');"; ...
    "updateRocketLanderDashboard(x,y,vx,vy,theta,omega,missionBudget,gimbal,level,direction,state,result,score,steering,phone,countdown,control,reset,enabled,externalForce,forceDiagnostic,catchX,catchVx);"; "end"], ...
    [1620 70 1810 390]);
subsystem(model, 'External Force', ["Simulation Time","Altitude","State","Reset","Enabled","Peak Force"], ...
    ["Force Command","Force Diagnostic"], ...
    ["function [force,diagnostic]=fcn(time,altitude,state,reset,enabled,peak)"; "%#codegen"; ...
    "[force,diagnostic]=rocketExternalForce(time,altitude,state,reset,enabled,peak);"; "end"], ...
    [450 430 650 620]);
delay(model, 'External Force Delay', '0', [730 455 790 485]);
wire(model, 'Simulation Clock/1', 'External Force/1');
wire(model, 'Lander Dynamics/2', 'External Force/2');
wire(model, 'Reset/1', 'External Force/4');
wire(model, 'Challenge Mode/1', 'External Force/5');
wire(model, 'Peak Lateral Force N/1', 'External Force/6');
wire(model, 'External Force/1', 'External Force Delay/1');
wire(model, 'External Force Delay/1', 'Lander Dynamics/6');
wire(model, 'External Force Delay/1', 'Dashboard/20');
wire(model, 'External Force/2', 'Dashboard/21');
wire(model, 'Initial Condition/1', 'Flight Controller/9');
wire(model, 'Simulation Clock/1', 'Phone Stream/1');
wire(model, 'Phone Mode/1', 'Phone Stream/2');
wire(model, 'Synthetic Scenario/1', 'Phone Stream/3');
wire(model, 'Reset/1', 'Phone Stream/4');
wire(model, 'Phone Stream/1', 'Phone Controls/1');
wire(model, 'Phone Stream/2', 'Phone Controls/2');
wire(model, 'Phone Stream/2', 'Mission Logic/10');
wire(model, 'Phone Controls/1', 'Flight Controller/1');
wire(model, 'Phone Controls/2', 'Mission Logic/8');
wire(model, 'Phone Controls/3', 'Mission Logic/9');
wire(model, 'Phone Controls/4', 'Dashboard/15');
wire(model, 'Phone Controls/4', 'Flight Controller/10');
wire(model, 'Phone Controls/4', 'Lander Dynamics/8');
wire(model, 'Phone Controls/4', 'Mission Logic/13');
wire(model, 'Challenge Mode/1', 'Flight Controller/11');
wire(model, 'Challenge Mode/1', 'Lander Dynamics/7');
wire(model, 'Challenge Mode/1', 'Mission Logic/12');
wire(model, 'Phone Controls/1', 'Dashboard/14');
for k = 1:6
    wire(model, ['Lander Dynamics/' num2str(k)], ['Flight Controller/' num2str(k+1)]);
end
for k = 1:7
    wire(model, ['Lander Dynamics/' num2str(k)], ['Mission Logic/' num2str(k)]);
end
for k = 1:10
    wire(model, ['Lander Dynamics/' num2str(k)], ['Dashboard/' num2str(k)]);
end
for k = 1:3
    wire(model, ['Mission Logic/' num2str(k)], ['Dashboard/' num2str(k+10)]);
end
wire(model, 'Mission Logic/5', 'Dashboard/16');
wire(model, 'Mission Logic/6', 'Dashboard/22');
wire(model, 'Mission Logic/7', 'Dashboard/23');
wire(model, 'Flight Controller/3', 'Dashboard/17');
wire(model, 'Reset/1', 'Phone Controls/4');
wire(model, 'Reset/1', 'Mission Logic/11');
wire(model, 'Reset/1', 'Lander Dynamics/3');
wire(model, 'Reset/1', 'Dashboard/18');
wire(model, 'Initial Condition/1', 'Lander Dynamics/5');
wire(model, 'Show Dashboard/1', 'Dashboard/19');
delay(model, 'Thrust Command Delay', '1458', [930 110 985 140]);
delay(model, 'Gimbal Command Delay', '0', [930 180 985 210]);
delay(model, 'Mission State Delay', '0', [1240 420 1300 450]);
wire(model, 'Flight Controller/1', 'Thrust Command Delay/1');
wire(model, 'Thrust Command Delay/1', 'Lander Dynamics/1');
wire(model, 'Flight Controller/2', 'Gimbal Command Delay/1');
wire(model, 'Gimbal Command Delay/1', 'Lander Dynamics/2');
wire(model, 'Mission Logic/1', 'Mission State Delay/1');
wire(model, 'Mission State Delay/1', 'Phone Controls/3');
wire(model, 'Mission State Delay/1', 'Flight Controller/8');
wire(model, 'Mission State Delay/1', 'Lander Dynamics/4');
wire(model, 'Mission State Delay/1', 'External Force/3');
add_block('simulink/Sinks/Stop Simulation', [model '/Stop Mission'], 'Position', [1650 450 1760 480]);
delay(model, 'Stop Command Delay', '0', [1560 450 1620 480]);
wire(model, 'Mission Logic/4', 'Stop Command Delay/1');
wire(model, 'Stop Command Delay/1', 'Stop Mission/1');
% Explicit port dimensions for every public interface and chart boundary.
sizes = {"Phone Stream", [1 1 1 1], [3 4]; "Phone Controls", [3 4 1 1], [1 1 1 13]; ...
    "Flight Controller", [ones(1,8) 7 13 1], [1 1 6]; "Lander Dynamics", [1 1 1 1 7 1 1 13], ones(1,10); ...
    "Mission Logic", [ones(1,9) 4 1 1 13], ones(1,7); ...
    "Dashboard", [ones(1,14) 13 1 6 1 1 1 3 1 1], []; "External Force", ones(1,6), [1 3]};
for k = 1:size(sizes,1)
    path = [model '/' char(sizes{k,1})];
    ins = find_system(path, 'SearchDepth', 1, 'BlockType', 'Inport');
    outs = find_system(path, 'SearchDepth', 1, 'BlockType', 'Outport');
    for j = 1:numel(ins)
        port = str2double(get_param(ins{j}, 'Port'));
        set_param(ins{j}, 'PortDimensions', dimension(sizes{k,2}(port)), 'OutDataTypeStr', 'double', 'SampleTime', '0.02');
    end
    for j = 1:numel(outs)
        port = str2double(get_param(outs{j}, 'Port'));
        set_param(outs{j}, 'PortDimensions', dimension(sizes{k,3}(port)), 'OutDataTypeStr', 'double');
    end
    root = sfroot;
    chart = root.find('-isa','Stateflow.EMChart','Path',[path '/Algorithm']);
    data = chart.find('-isa','Stateflow.Data');
    for j = 1:numel(data)
        if strcmp(data(j).Scope,'Input')
            data(j).Props.Array.Size = dimension(sizes{k,2}(data(j).Port));
            data(j).DataType = 'double';
        elseif strcmp(data(j).Scope,'Output')
            data(j).Props.Array.Size = dimension(sizes{k,3}(data(j).Port));
            data(j).DataType = 'double';
        end
    end
end
logged = ["Phone Stream","Phone Controls","Flight Controller","Lander Dynamics","Mission Logic","External Force"];
for name = logged
    ports = get_param([model '/' char(name)], 'PortHandles');
    for k = 1:numel(ports.Outport)
        line = get_param(ports.Outport(k), 'Line');
        if line ~= -1
            logName = [strrep(char(name),' ','') '_' num2str(k)];
            if strcmp(name,'Mission Logic') && k == 6
                logName = 'CatchZonePosition';
            elseif strcmp(name,'Mission Logic') && k == 7
                logName = 'CatchZoneVelocity';
            end
            set_param(line, 'Name', logName);
            set_param(ports.Outport(k), 'DataLogging', 'on');
        end
    end
end
annotation = Simulink.Annotation(model, sprintf(['CATCH YOUR SPACESHIP\nPhone input selects assisted guidance or direct manual thrust.\n' ...
    'Phone Mode: 0 LIVE, 1 NO PHONE, 2 SYNTHETIC. Reset: resetRocketLanderDemo.\n' ...
    'Challenge Mode: 0 assisted calm, 1 assisted with push, 2 manual, 3 moving catch.\n' ...
    'Wait -> Calibrate -> Handoff -> Countdown -> Guidance -> Precision -> Caught / Missed.']));
annotation.Position = [220 10 1100 65];
annotation.FontSize = 14;
set_param(model, 'SimulationCommand', 'update');
improveRocketModelLayout();
save_system(model);
open_system(model);
end

function constant(model, name, value, position)
add_block('simulink/Sources/Constant', [model '/' name], 'Value', value, 'Position', position);
end

function delay(model, name, initial, position)
add_block('simulink/Discrete/Unit Delay', [model '/' name], 'SampleTime', '0.02', ...
    'InitialCondition', initial, 'Position', position);
end

function wire(model, source, destination)
add_line(model, source, destination, 'autorouting', 'on');
end

function value = dimension(n)
if n == 1
    value = '1';
else
    value = ['[1 ' num2str(n) ']'];
end
end

function subsystem(model, name, inputNames, outputNames, code, position)
path = [model '/' name];
add_block('simulink/Ports & Subsystems/Subsystem', path, 'Position', position);
Simulink.SubSystem.deleteContents(path);
add_block('simulink/User-Defined Functions/MATLAB Function', [path '/Algorithm'], ...
    'Position', [190 30 560 max(180, 28*numel(inputNames))]);
root = sfroot;
chart = root.find('-isa', 'Stateflow.EMChart', 'Path', [path '/Algorithm']);
chart.Script = char(join(code, newline));
for k = 1:numel(inputNames)
    add_block('simulink/Sources/In1', [path '/' char(inputNames(k))], 'Port', num2str(k), ...
        'Position', [30 28*k 60 28*k+16]);
    add_line(path, [char(inputNames(k)) '/1'], ['Algorithm/' num2str(k)]);
end
for k = 1:numel(outputNames)
    add_block('simulink/Sinks/Out1', [path '/' char(outputNames(k))], 'Port', num2str(k), ...
        'Position', [650 35*k 680 35*k+16]);
    add_line(path, ['Algorithm/' num2str(k)], [char(outputNames(k)) '/1']);
end
end
