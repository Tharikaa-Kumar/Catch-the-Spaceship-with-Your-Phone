function improveRocketModelLayout()
% improveRocketModelLayout Present the phone-to-guidance-to-flight workflow clearly.
model = 'MATLABMobileRocketLander';
load_system(model);
core = [model '/Flight and Catch'];
assert(strcmp(get_param(model,'SimulationStatus'),'stopped'),'Stop the model before arranging it.');
if ~isempty(find_system(model,'SearchDepth',1,'Name','Flight and Catch'))
    lines = find_system(model,'FindAll','on','SearchDepth',1,'Type','line');
    Simulink.BlockDiagram.routeLine(lines);
    annotations = find_system(model,'FindAll','on','SearchDepth',1,'Type','annotation');
    for k = 1:numel(annotations)
        set_param(annotations(k),'Position',[250 20 1210 115]);
    end
    save_system(model);
    return
end
% Stable logging names do not need to clutter the projected diagram.
names = ["Phone Stream","Phone Controls","Flight Controller","Lander Dynamics","Mission Logic","External Force"];
for name = names
    ports = get_param([model '/' char(name)],'PortHandles');
    for k = 1:numel(ports.Outport)
        port = ports.Outport(k);
        line = get_param(port,'Line');
        if line ~= -1 && strcmp(get_param(port,'DataLogging'),'on')
            set_param(port,'DataLoggingNameMode','Custom','DataLoggingName',get_param(line,'Name'));
            set_param(line,'Name','');
        end
    end
end
details = ["Flight Controller","Lander Dynamics","Mission Logic","Dashboard","External Force", ...
    "Thrust Command Delay","Gimbal Command Delay","Mission State Delay","External Force Delay","Stop Mission","Stop Command Delay"];
handles = zeros(1,numel(details));
for k = 1:numel(details)
    handles(k) = get_param([model '/' char(details(k))],'Handle');
end
Simulink.BlockDiagram.createSubsystem(handles,'Name','Flight and Catch','MakeNameUnique','off');
stages = ["Phone Stream","Phone Controls","Flight and Catch"];
captions = ["Orientation + freshness","Phone input + calibration","Assisted or manual flight + catch"];
positions = {[250 170 440 320],[540 170 750 350],[870 170 1210 470]};
for k = 1:numel(stages)
    block = [model '/' char(stages(k))];
    mask = Simulink.Mask.create(block);
    mask.Display = ['disp(''' char(captions(k)) ''');'];
    set_param(block,'Position',positions{k},'ShowPortLabels','none','FontSize','14','BackgroundColor','lightBlue');
end
annotations = find_system(model,'FindAll','on','SearchDepth',1,'Type','annotation');
for k = 1:numel(annotations)
    delete(annotations(k));
end
header = Simulink.Annotation(model,sprintf(['CATCH YOUR SPACESHIP\nPhone input -> Assisted guidance or manual thrust -> Catch\n' ...
    'Double-click each stage to inspect the model. Phone Mode: 0 live, 2 synthetic.\n' ...
    'Challenge Mode: 0 assisted calm, 1 assisted + push, 2 manual, 3 moving catch.']));
header.Position = [250 20 1210 115];
header.FontSize = 15;
controls = ["Simulation Clock","Reset","Phone Mode","Synthetic Scenario","Initial Condition","Show Dashboard", ...
    "Challenge Mode","Peak Lateral Force N"];
for k = 1:numel(controls)
    y = 150+65*(k-1);
    set_param([model '/' char(controls(k))],'Position',[20 y 190 y+30],'FontSize','12');
end
lines = find_system(model,'FindAll','on','SearchDepth',1,'Type','line');
Simulink.BlockDiagram.routeLine(lines);
set_param(model,'SimulationCommand','update');
modelFunction = str2func(model);
modelFunction([],[],[],'compile');
dimensions = get_param(core,'CompiledPortDimensions');
modelFunction([],[],[],'term');
% Make the automatically created subsystem boundary dimensions explicit.
directions = {'Inport','Outport'};
for direction = directions
    blocks = find_system(core,'SearchDepth',1,'BlockType',direction{1});
    values = dimensions.(direction{1});
    cursor = 1;
    shapes = cell(1,numel(blocks));
    for k = 1:numel(blocks)
        count = values(cursor);
        shapes{k} = values(cursor+1:cursor+count);
        cursor = cursor+count+1;
    end
    for k = 1:numel(blocks)
        index = str2double(get_param(blocks{k},'Port'));
        set_param(blocks{k},'PortDimensions',mat2str(shapes{index}),'OutDataTypeStr','double');
    end
end
save_system(model);
end
