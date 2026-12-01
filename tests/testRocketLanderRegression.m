function results = testRocketLanderRegression()
% testRocketLanderRegression Assert connection, calibration, controller and SLX behavior.
% Run with results=testRocketLanderRegression(). Throws on any failed assertion.
if ~isfolder('diagnostics')
    mkdir('diagnostics');
end
labels = strings(0,1);
metrics = zeros(0,5);
for scenario = [1 2 3 4 5 6 7 8 9 10 11 12 13]
    d = simulateRocketScenario(scenario,[-6 30 0 0 0 0 100],35);
    if scenario == 13
        assert(all(d.State==0),'No phone advanced the mission.');
        assert(max(abs(d.Y-30))<0.02,'Waiting autopilot lost altitude.');
    else
        assert(any(d.State==4),'Phone scenario never reached guidance.');
        i = find(d.State==2,1);
        assert(d.CalibrationCount(i)>=8 && d.Spread(i)<=4,'Calibration quality failed.');
        assert(d.Time(i)>=2,'Calibration completed too early.');
    end
    if scenario == 1 || scenario == 2
        start = 10+5*double(scenario==2);
        assert(all(d.State(d.Time<start)==0),'Late-phone mission advanced before arrival.');
    elseif scenario == 4
        assert(abs(d.Neutral(end)-37)<1e-8,'Nonzero neutral failed.');
    elseif scenario == 5
        assert(any(d.Rejected>0),'Moving calibration was accepted.');
        assert(d.Time(find(d.State==2,1))>5.5,'Movement did not extend calibration.');
    elseif scenario == 6
        assert(any(d.State(d.Time>1.8 & d.Time<4.4)==0),'Calibration loss did not return to waiting.');
    elseif scenario == 7
        assert(any(d.Lost(d.Time>14 & d.Time<17)),'Guidance loss missing.');
        assert(abs(d.DesiredVx(find(d.Time>=16,1)))<0.05,'Lost steering did not decay to neutral.');
        assert(d.DesiredVx(find(d.Time>=18,1))>0.9,'Reconnection did not resume locked-neutral guidance.');
    elseif scenario == 8
        assert(max(d.DesiredVx)>0.99,'+90 roll mapping failed.');
    elseif scenario == 9
        assert(min(d.DesiredVx)<-0.99,'-90 roll mapping failed.');
    elseif scenario == 10
        assert(abs(d.DesiredVx(find(d.Time>=21,1)))<1e-8,'Neutral mapping failed.');
    elseif scenario == 11
        assert(any(d.Delayed),'Stale warning missing.');
        assert(~any(d.Lost(d.Time>10 & d.Time<11)),'Short delay declared disconnection.');
    elseif scenario == 12
        assert(abs(abs(d.Neutral(end))-180)<1,'Circular calibration wrap failed.');
    end
    assert(longestSaturation(d)<2,'Gimbal stayed saturated too long in phone scenario.');
    % Held samples never increment calibrationCount.
    delta = diff(d.CalibrationCount);
    assert(~any(delta>0 & d.Fresh(2:end)==0),'Calibration counted stale values.');
    labels(end+1,1) = "Phone "+scenario; %#ok<AGROW>
    metrics(end+1,:) = [d.Time(end) d.X(end) max(abs(d.Theta)) mean(abs(d.GimbalCommand)>=7.99) max(d.Rejected)]; %#ok<AGROW>
end
for offset = [-6 -4 -3 0 3 4 6]
    for velocity = [-1 0 1]
        d = simulateRocketScenario(3,[offset 10 velocity 0 0 0 100],160,1);
        assert(d.Y(end)<=3 && d.Result(end)==1,'Precision capture failed for x=%g vx=%g.',offset,velocity);
        assert(any(d.PrecisionLock),'No precision lock.');
        descending = d.Y <= 5 & d.DesiredVY < -0.1;
        assert(all(d.PrecisionLock(descending)==1),'Fast catch descent resumed without lock.');
        assert(max(abs(d.Theta))<=7.5,'Precision attitude overshoot.');
        labels(end+1,1) = "Precision x="+offset+" vx="+velocity; %#ok<AGROW>
        metrics(end+1,:) = [d.Time(end) d.X(end) max(abs(d.Theta)) mean(abs(d.GimbalCommand)>=7.99) 0]; %#ok<AGROW>
    end
end
d = simulateRocketScenario(3,[0 30 0 0 0 0 100],50,2);
right = find(d.Time>=11,1);
left = find(d.Time>=31,1);
rightSettled = find(d.Time>=23,1);
leftSettled = find(d.Time>=43,1);
assert(d.VX(right)>0.3,'Right steering did not produce rightward motion.');
assert(d.VX(left)<-0.3,'Left steering did not produce leftward motion.');
assert(abs(d.VX(rightSettled))<0.1 && abs(d.VX(leftSettled))<0.1, ...
    'Level phone did not slow sideways motion.');
assert(max(abs(d.Theta))<=10.5,'Steering attitude exceeds limit.');
assert(mean(abs(d.GimbalCommand)>=7.99)<0.02,'Gimbal persistently saturated.');
writetable(d,'diagnostics/steering_steps.csv');
labels(end+1,1) = "Sideways speed steps";
metrics(end+1,:) = [d.Time(end) d.X(end) max(abs(d.Theta)) mean(abs(d.GimbalCommand)>=7.99) 0];
for scenario = [3 8 9 10 7]
    d = simulateRocketScenario(scenario,[-6 30 0 0 0 0 100],240);
    assert(d.State(end)==6,'Full mission failed for scenario %g.',scenario);
    labels(end+1,1) = "Full mission "+scenario; %#ok<AGROW>
    metrics(end+1,:) = [d.Time(end) d.X(end) max(abs(d.Theta)) mean(abs(d.GimbalCommand)>=7.99) 0]; %#ok<AGROW>
    if scenario == 8
        writetable(d,'diagnostics/full_mission.csv');
    end
end
for offset = [-6 -3 0 3 6]
    for velocity = [-1 0 1]
        d = simulateRocketScenario(3,[offset 30 velocity 0 0 0 100],180);
        assert(d.State(end)==6,'Full initial-condition sweep failed.');
        assert(longestSaturation(d)<2,'Full mission gimbal saturation burst too long.');
        labels(end+1,1) = "Full start x="+offset+" vx="+velocity; %#ok<AGROW>
        metrics(end+1,:) = [d.Time(end) d.X(end) max(abs(d.Theta)) mean(abs(d.GimbalCommand)>=7.99) 0]; %#ok<AGROW>
    end
end
% A model tick blocked for three seconds must preserve the loss event even
% when it returns with a fresh sensor sample. Five new arrivals restore eligibility.
for k = 1:20
    t = (k-1)*0.2;
    rocketPhoneControls([0 0 0],t,k,t,1,double(k>5),double(k==1));
end
[~,connected,~,pd] = rocketPhoneControls([0 0 0],7,21,7,1,4,0);
assert(pd(10)==1 && connected==0,'Blocking-call outage was hidden by a fresh arrival.');
for k = 22:25
    t = 7+(k-21)*0.2;
    [~,connected,~,pd] = rocketPhoneControls([0 0 0],t,k,t,1,4,0);
end
assert(connected==1 && pd(10)==0,'Fresh-sample recovery did not clear outage.');
[invalidSteering,~,~,~] = rocketPhoneControls([],NaN,0,0,0,0,1);
assert(invalidSteering==0,'Malformed orientation caused steering.');
% Test the actual compiled model and reset twice using SimulationInput overrides.
model = 'MATLABMobileRocketLander';
load_system(model);
set_param(model,'SimulationCommand','update');
for mode = [1 2 2]
    in = Simulink.SimulationInput(model);
    in = in.setModelParameter('StopTime','18','EnablePacing','off');
    in = in.setBlockParameter([model '/Phone Mode'],'Value',num2str(mode));
    in = in.setBlockParameter([model '/Synthetic Scenario'],'Value','1');
    in = in.setBlockParameter([model '/Show Dashboard'],'Value','0');
    in = in.setBlockParameter([model '/Challenge Mode'],'Value','0');
    out = sim(in);
    state = out.logsout.get('MissionLogic_1').Values.Data;
    y = out.logsout.get('LanderDynamics_2').Values.Data;
    assert(state(1)==0 && abs(y(1)-30)<1e-9,'Model reset failed.');
    if mode == 1
        assert(all(state==0),'No-phone SLX changed mission state.');
    else
        assert(any(state==4),'Delayed synthetic SLX did not reach guidance.');
    end
end
files = [dir('*.m'); dir(fullfile('runtime','*.m'))];
for k = 1:numel(files)
    file = fullfile(files(k).folder,files(k).name);
    assert(isempty(checkcode(file,'-id')),'Code Analyzer warnings: %s',file);
end
results = array2table(metrics,'VariableNames',{'Duration','TerminalX','MaxAttitude','SaturationFraction','Rejected'});
results.Scenario = labels;
writetable(results,'diagnostics/regression_results.csv');
save('diagnostics/regression_results.mat','results');
disp(results);
fprintf('PASS: %d algorithm scenarios, 3 SLX simulations, runtime Code Analyzer checks.\n',height(results));
end

function seconds = longestSaturation(d)
saturated = abs(d.GimbalCommand)>=7.99;
edges = diff([false; saturated; false]);
starts = find(edges==1);
stops = find(edges==-1);
seconds = 0;
if ~isempty(starts)
    seconds = max(stops-starts)*0.02;
end
end
