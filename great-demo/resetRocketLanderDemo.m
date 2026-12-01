function resetRocketLanderDemo(startAgain,eventOrModel)
% resetRocketLanderDemo Stop/reset mission and optionally restart (default true).
% Reset waits asynchronously if a synchronous sensor read is still finishing.
model = rocketActiveModel();
if nargin > 1 && (ischar(eventOrModel) || isstring(eventOrModel))
    model = char(eventOrModel);
end
button = [];
if nargin > 1 && isgraphics(startAgain)
    button = startAgain;
    dashboard = ancestor(button,'figure');
    if ~isempty(dashboard) && isappdata(dashboard,'RocketLanderModel')
        model = getappdata(dashboard,'RocketLanderModel');
    end
    if strcmp(button.Enable,'off')
        return
    end
    if ~bdIsLoaded(model)
        set(button,'String','Open model','Enable','off');
        return
    end
    set(button,'String','Restarting...','Enable','off','UserData',true);
    drawnow;
    startAgain = true;
elseif nargin == 0
    startAgain = true;
end
try
    load_system(model);
    if ~strcmp(get_param(model,'SimulationStatus'),'stopped')
        set_param(model,'SimulationCommand','stop');
        if ~strcmp(get_param(model,'SimulationStatus'),'stopped')
            pending = timer('ExecutionMode','fixedSpacing','Period',0.2,'TasksToExecute',150, ...
                'TimerFcn',@(object,~) finishReset(object,model,startAgain), ...
                'StopFcn',@(object,~) delete(object));
            start(pending);
            fprintf('Reset requested; waiting for the current sensor read to finish.\n');
            return
        end
    end
    modeBlock = [model '/Phone Mode'];
    mode = slResolve(get_param(modeBlock,'Value'),modeBlock);
    if mode == 0
        releaseRocketPhoneStream();
    end
    clear rocketPhoneSource rocketPhoneControls rocketMissionLogic rocketLanderDynamics
    fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
    if ~isempty(fig)
        close(fig);
    end
    clear updateRocketLanderDashboard
    if startAgain
        set_param(model,'SimulationCommand','start');
    end
catch problem
    restoreRestartButton(button);
    rethrow(problem);
end
end

function finishReset(object,model,startAgain)
if bdIsLoaded(model) && strcmp(get_param(model,'SimulationStatus'),'stopped')
    stop(object);
    resetRocketLanderDemo(startAgain,model);
elseif object.TasksExecuted >= 150
    warning('RocketLander:ResetPending','Sensor read is still finishing. Press Stop and retry reset.');
    buttons = findall(groot,'Type','uicontrol','Tag','RocketRestartButton');
    for k = 1:numel(buttons)
        restoreRestartButton(buttons(k));
    end
    stop(object);
end
end

function restoreRestartButton(button)
if ~isempty(button) && isgraphics(button)
    set(button,'String','Restart Mission','Enable','on','UserData',false);
end
end
