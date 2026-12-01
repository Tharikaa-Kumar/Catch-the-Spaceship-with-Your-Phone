function data = simulateRocketScenario(scenario, initialCondition, duration, flightMode, challenge)
% simulateRocketScenario Run actual MATLAB algorithms with model's unit delays.
% flightMode 0 full mission; 1 precision-only; 2 sideways-speed steps at hover.
% Synthetic timing is virtual and independent of execution speed.
if nargin < 2
    initialCondition = [-6 30 0 0 0 0 100];
end
if nargin < 3
    duration = 220;
end
if nargin < 4
    flightMode = 0;
end
if nargin < 5
    challenge = 0;
end
p = rocketParameters();
n = floor(duration/p.dt)+1;
rows = zeros(n, 45);
stateDelay = 0;
thrustDelay = p.mass*p.gravity;
gimbalDelay = 0;
terminalPending = false;
force = 0;
disturbance = zeros(1,3);
for k = 1:n
    t = (k-1)*p.dt;
    reset = double(k == 1);
    if flightMode == 1 && ~terminalPending
        stateDelay = 5;
    elseif flightMode == 2
        stateDelay = 4;
    end
    [x,y,vx,vy,theta,omega,missionBudget,gimbal,level,direction] = ...
        rocketLanderDynamics(thrustDelay,gimbalDelay,reset,stateDelay,initialCondition,force);
    [orientation,meta] = rocketSyntheticPhone(t,scenario);
    [steeringCommand,connected,ready,pd] = rocketPhoneControls(orientation,meta(1),meta(2),meta(3),meta(4),stateDelay,reset);
    [state,result,score,stop,countdown] = ...
        rocketMissionLogic(x,y,vx,vy,theta,omega,missionBudget,connected,ready,t,reset);
    if terminalPending
        state = 6;
        result = 1;
        stop = 1;
    elseif flightMode > 0
        state = stateDelay;
        stop = 0;
        if flightMode == 1 && y <= p.catchAltitude
            stop = 1;
            result = double(abs(x)<=1 && abs(vx)<=0.35 && abs(vy)<=0.35 && abs(theta)<=3 && abs(omega)<=2);
        elseif flightMode == 2
            steeringCommand = 0.7*double(t>=5 && t<12)-0.7*double(t>=25 && t<32);
        end
    end
    controlAltitude = y;
    if flightMode == 2
        controlAltitude = 30;
    end
    [thrust,command,cd] = rocketFlightController(steeringCommand,x,controlAltitude,vx,vy,theta,omega,stateDelay,initialCondition(1),pd);
    if flightMode == 2
        thrust = min(p.maxThrust,max(0,p.mass*(p.gravity-0.9*vy)/max(0.7,cosd(theta-command))));
    end
    rows(k,:) = [t x y vx vy theta omega missionBudget gimbal level direction steeringCommand state result score countdown ...
        thrust command cd pd meta force disturbance];
    [force,disturbance] = rocketExternalForce(t,y,stateDelay,reset,double(challenge>0),-900);
    stateDelay = state;
    thrustDelay = thrust;
    gimbalDelay = command;
    if stop && result > 0 && ~terminalPending
        terminalPending = true;
        stateDelay = 6;
    elseif stop
        rows = rows(1:k,:);
        break
    end
end
names = {'Time','X','Y','VX','VY','Theta','Omega','MissionBudget','ActualGimbal','ThrustLevel','ThrustDirection', ...
    'DesiredVx','State','Result','Score','Countdown','ThrustCommand','GimbalCommand', ...
    'EffectivePosition','DesiredAcceleration','DesiredAttitude','PrecisionLock','DesiredVY','AttitudeLimit', ...
    'Fresh','Age','FreshCount','CalibrationProgress','Spread','Neutral','RelativeRoll','RawRoll', ...
    'Delayed','Lost','CalibrationCount','Rejected','ArrivalInterval','SensorTime','SampleId','WallTime','Transport','ExternalForce','ForceActive','ForceRemaining','ForceTriggered'};
% 45 columns: keep every source/algorithm diagnostic without lossy rounding.
data = array2table(rows,'VariableNames',names);
end
