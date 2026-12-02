function value = rocketManualThrottle(action, requested)
% rocketManualThrottle Store the manual slider setting as a fraction of full thrust.
persistent throttle
p = rocketParameters();
if isempty(throttle) || strcmp(action,'reset')
    throttle = p.mass*p.gravity/p.maxThrust;
end
if strcmp(action,'set')
    throttle = min(1,max(0,requested));
end
value = throttle;
end
