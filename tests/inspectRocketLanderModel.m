function inspectRocketLanderModel()
% inspectRocketLanderModel Save inventory, signatures, charts, dimensions, rates.
% Explicit file writing also works when automation captures command output.
if ~isfolder('diagnostics')
    mkdir('diagnostics');
end
report = cell(5000,1);
n = 1;
report{n} = version;
files = [dir('*.m'); dir(fullfile('runtime','*.m'))];
for k = 1:numel(files)
    file = fullfile(files(k).folder,files(k).name);
    n = n+1;
    report{n} = sprintf('%s (%d bytes): %d Code Analyzer issues',files(k).name, ...
        files(k).bytes,numel(checkcode(file,'-id')));
    fileText = fileread(file);
    if startsWith(strtrim(fileText),'function')
        name = files(k).name(1:end-2);
        n = n+1;
        report{n} = sprintf('nargin=%d nargout=%d',nargin(name),nargout(name));
    end
end
model = 'MATLABMobileRocketLander';
load_system(model);
set_param(model,'SimulationCommand','update');
n = n+1;
report{n} = sprintf('Solver=%s dt=%s stop=%s pacing=%s',get_param(model,'Solver'), ...
    get_param(model,'FixedStep'),get_param(model,'StopTime'),num2str(get_param(model,'PacingRate')));
root = sfroot;
charts = root.find('-isa','Stateflow.EMChart');
for k = 1:numel(charts)
    if startsWith(charts(k).Path,[model '/'])
        n = n+1;
        report{n} = sprintf('%s\n%s',charts(k).Path,charts(k).Script);
    end
end
modelFunction = str2func(model);
modelFunction([],[],[],'compile');
termination = onCleanup(@() modelFunction([],[],[],'term'));
blocks = find_system(model,'LookUnderMasks','all','Type','block');
for k = 1:numel(blocks)
    n = n+1;
    report{n} = sprintf('%s | %s | %s | %s',blocks{k},get_param(blocks{k},'BlockType'), ...
        jsonencode(get_param(blocks{k},'CompiledPortDimensions')), ...
        mat2str(get_param(blocks{k},'CompiledSampleTime')));
end
clear termination
writelines(string(report(1:n)),'diagnostics/model_inspection.txt');
fprintf('Model inspection saved: %d blocks, %d MATLAB files.\n',numel(blocks),numel(files));
end
