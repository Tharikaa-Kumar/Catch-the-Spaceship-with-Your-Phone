function initializeRocketLanderDashboard()
% initializeRocketLanderDashboard Show waiting instructions before phone I/O.
% Model StartFcn invokes this so a slow initial device lookup cannot hide UI.
model = rocketActiveModel();
challengeBlock = [model '/Challenge Mode'];
challengeMode = slResolve(get_param(challengeBlock,'Value'),challengeBlock);
if challengeMode == 2 || challengeMode == 3
    rocketManualThrottle('reset',0);
end
showBlock = [model '/Show Dashboard'];
enabled = slResolve(get_param(showBlock,'Value'),showBlock);
if enabled <= 0.5
    return
end
initialBlock = [model '/Initial Condition'];
initial = reshape(slResolve(get_param(initialBlock,'Value'),initialBlock),1,[]);
p = rocketParameters();
phone = zeros(1,13);
phone(2) = Inf;
phone(10) = 1;
control = [0 0 0 0 0 11];
updateRocketLanderDashboard(initial(1),initial(2),initial(3),initial(4),initial(5),initial(6), ...
    initial(7),0,p.mass*p.gravity/p.maxThrust,initial(5),0,0,0,0,phone,0,control,1,1);
drawnow;
end
