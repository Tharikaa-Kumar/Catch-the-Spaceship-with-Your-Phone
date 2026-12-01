function launchRocketLanderDemo()
% launchRocketLanderDemo Launch the visible model outside diagnostic capture.
% A short timer lets automation return before the live dashboard is created.
buildRocketLanderDemo();
model = 'MATLABMobileRocketLander';
assert(strcmp(get_param(model,'SimulationStatus'),'stopped'),'Stop the current mission first.');
clear updateRocketLanderDashboard rocketPhoneSource
set_param(model,'EnablePacing','on','PacingRate','1','StopTime','Inf');
launcher = timer('ExecutionMode','singleShot','StartDelay',3, ...
    'TimerFcn',@(~,~) set_param(model,'SimulationCommand','start'), ...
    'StopFcn',@(object,~) delete(object));
start(launcher);
end
