function reconnectRocketPhone(button, ~)
% reconnectRocketPhone Queue a receiver restart without resetting the flight.
% Also callable from the command window as reconnectRocketPhone().
if nargin > 0 && isgraphics(button)
    if strcmp(button.Enable,'off')
        return
    end
    model = rocketActiveModel();
    dashboard = ancestor(button,'figure');
    if ~isempty(dashboard) && isappdata(dashboard,'RocketLanderModel')
        model = getappdata(dashboard,'RocketLanderModel');
    end
    if ~bdIsLoaded(model) || ~strcmp(get_param(model,'SimulationStatus'),'running')
        set(button,'String','Start model to connect','Enable','off');
        return
    end
    if str2double(get_param([model '/Phone Mode'],'Value')) ~= 0
        set(button,'String','Phone input disabled','Enable','off');
        return
    end
    set(button,'String','Reconnecting...','Enable','off');
    drawnow;
end
rocketMobileConnection('restart',[]);
rocketMobileConnection('status','checking');
end
