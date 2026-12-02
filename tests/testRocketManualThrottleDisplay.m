function testRocketManualThrottleDisplay()
% testRocketManualThrottleDisplay Check throttle guidance and failure feedback.
% Run in a separate MATLAB session with the model, dashboard and receiver closed.
model = 'MATLABMobileRocketLander';
assert(~bdIsLoaded(model) && isempty(findall(groot,'Type','figure','Name','Catch Your Spaceship')) ...
    && isempty(rocketMobileConnection('get',[])), ...
    'Run this test in a separate MATLAB session with the demo closed.');
previousPath = path;
previousActive = getappdata(groot,'RocketLanderActiveModel');
cleanup = onCleanup(@() restoreSession(model,previousPath,previousActive));
load_system(model);
set_param([model '/Challenge Mode'],'Value','2');
setappdata(groot,'RocketLanderActiveModel',model);
clear updateRocketLanderDashboard rocketManualThrottle
rocketManualThrottle('reset',0);
phone = zeros(1,13);
control = zeros(1,6);
updateRocketLanderDashboard(-1.14,3,1.47,-8.77,0,0,98.7,0,0,0, ...
    7,-1,0,0,phone,0,control,1,1);
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
helpText = findall(fig,'Tag','RocketManualThrottleHelp');
result = findall(fig,'Tag','RocketCatchResult');
assert(isscalar(helpText) && any(strcmp(string(helpText.String),'0%: ENGINE OFF')) && ...
    any(strcmp(string(helpText.String),'~66%: VERTICAL SPEED HOLDS')), ...
    'The throttle guidance is missing.');
assert(isscalar(result) && any(strcmp(string(result.String),'DESCENT TOO FAST')), ...
    'The largest catch violation was not shown.');
clear cleanup
fprintf('THROTTLE DISPLAY PASS: engine-off guidance and primary failure reason.\n');
end

function restoreSession(model,previousPath,previousActive)
fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
if ~isempty(fig)
    close(fig);
end
if bdIsLoaded(model)
    close_system(model,0);
end
clear updateRocketLanderDashboard rocketManualThrottle
path(previousPath);
if isempty(previousActive)
    if isappdata(groot,'RocketLanderActiveModel')
        rmappdata(groot,'RocketLanderActiveModel');
    end
else
    setappdata(groot,'RocketLanderActiveModel',previousActive);
end
end
