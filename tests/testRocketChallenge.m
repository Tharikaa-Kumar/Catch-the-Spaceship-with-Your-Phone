function results = testRocketChallenge()
% testRocketChallenge Verify physical impulse, setup hold and disturbed capture.
p = rocketParameters();
rocketLanderDynamics(p.mass*p.gravity,0,1,4,[0 30 0 0 0 0 100],0);
impulse = 0;
for k = 1:151
    t = (k-1)*p.dt;
    [force,~] = rocketExternalForce(t,23,4,double(k==1),1,900);
    [x,~,vx,~,theta,omega] = rocketLanderDynamics(p.mass*p.gravity,0,0,4,[0 30 0 0 0 0 100],force);
    impulse = impulse+force*p.dt;
    assert(abs(vx-impulse/p.mass)<1e-10,'Force did not obey horizontal impulse/mass.');
    assert(theta==0 && omega==0,'Center-of-mass force created an artificial torque.');
    if k>1
        assert(abs(x-previousX-vx*p.dt)<1e-10,'Position changed outside the dynamics integrator.');
    end
    previousX = x;
end
assert(abs(impulse-1350)<1e-7,'Raised-cosine pulse impulse is incorrect.');
rows = zeros(20,5);
k = 0;
for offset = [-6 -3 0 3 6]
    for scenario = [3 7 8 9]
        k = k+1;
        d = simulateRocketScenario(scenario,[offset 30 0 0 0 0 100],180,0,1);
        assert(d.State(end)==6,'Disturbed scenario did not capture.');
        assert(all(d.ExternalForce(d.State<=3)==0),'Force disturbed setup/calibration.');
        assert(all(d.ExternalForce(d.Y<=14)==0),'Force intruded into precision capture.');
        if scenario==3
            setup = d.State<=3;
            assert(max(abs(d.X(setup)-offset))<1e-8,'Setup removed the starting offset.');
        end
        assert(max(abs(d.Theta))<11.5,'Disturbance caused excessive attitude.');
        rows(k,:) = [offset scenario d.Time(end) d.X(end) max(abs(d.Theta))];
    end
end
calm = simulateRocketScenario(3,[-6 30 0 0 0 0 100],180,0,0);
push = simulateRocketScenario(3,[-6 30 0 0 0 0 100],180,0,1);
phoneSteered = simulateRocketScenario(8,[-6 30 0 0 0 0 100],180,0,1);
lowGuidance = phoneSteered.Y < 8 & phoneSteered.Y > p.blendAltitude+0.2 & phoneSteered.State == 4;
assert(any(lowGuidance) && all(phoneSteered.DesiredVx(lowGuidance)>0.9), ...
    'Phone input did not remain active near capture.');
assert(all(abs(phoneSteered.EffectivePosition(lowGuidance))<=p.steeringLimit+1e-9), ...
    'Selected position exceeded the configured limit.');
clear rocketFlightController
phoneDiagnostic = zeros(1,13);
rocketFlightController(0,0,15,0,0,0,0,3,0,phoneDiagnostic);
for k = 1:50
    rocketFlightController(1,0,15,0,0,0,0,4,0,phoneDiagnostic);
end
[~,~,above] = rocketFlightController(0,0,5.2,0,0,0,0,4,0,phoneDiagnostic);
[~,~,blending] = rocketFlightController(0,0,4.5,0,0,0,0,4,0,phoneDiagnostic);
[~,~,capture] = rocketFlightController(0,0,4.0,0,0,0,0,5,0,phoneDiagnostic);
assert(abs(above(1)-1)<1e-9 && abs(blending(1)-0.5)<1e-9 && capture(1)==0, ...
    'Selected position did not taper smoothly into automatic capture.');
aligned = simulateRocketScenario(3,[0 30 0 0 0 0 100],180,0,0);
atFifteen = find(aligned.Y<=15,1);
assert(~isempty(atFifteen) && aligned.Time(end)-aligned.Time(atFifteen)<15, ...
    'Aligned descent from 15 m exceeded the timing target.');
onset = find(abs(push.ExternalForce)>1,1);
assert(abs(push.VX(onset-1))<0.1,'Neutral phone did not hold sideways speed near zero.');
assert(min(push.VX(push.ForceActive>0))<-0.2,'Pulse did not push the vehicle left.');
common = min(height(push),height(calm));
assert(max(abs(push.X(1:common)-calm.X(1:common)))>0.5,'Disturbance had no meaningful trajectory effect.');
writetable(calm,'diagnostics/challenge_calm.csv');
writetable(push,'diagnostics/challenge_force.csv');
results = array2table(rows,'VariableNames',{'InitialX','PhoneScenario','CatchTime','FinalX','PeakAttitude'});
writetable(results,'diagnostics/challenge_results.csv');
model = 'MATLABMobileRocketLander';
load_system(model);
in = Simulink.SimulationInput(model);
in = in.setModelParameter('StopTime','180','EnablePacing','off');
in = in.setBlockParameter([model '/Phone Mode'],'Value','2');
in = in.setBlockParameter([model '/Synthetic Scenario'],'Value','3');
in = in.setBlockParameter([model '/Show Dashboard'],'Value','0');
out = sim(in);
state = out.logsout.get('MissionLogic_1').Values;
assert(state.Data(end)==6,'Compiled challenge model did not capture.');
altitude = out.logsout.get('LanderDynamics_2').Values;
atFour = find(altitude.Data<=4,1);
assert(~isempty(atFour) && state.Time(end)-state.Time(atFour)<15, ...
    'Compiled off-center capture exceeded the timing target.');
for name = {'LanderDynamics_3','LanderDynamics_4','LanderDynamics_6','LanderDynamics_9'}
    values = out.logsout.get(name{1}).Values.Data;
    assert(values(end)==0,'Captured model must stop translation, rotation and engine.');
end
save('diagnostics/challenge_slx.mat','out');
fig = plotRocketDiagnostic(push.Time,[push.ExternalForce],{'Applied lateral force'}, ...
    'External Lateral Force Applied to the Vehicle','Force (N)','diagnostics/challenge_force.png');
close(fig);
n = min(height(calm),height(push));
fig = plotRocketDiagnostic(push.Time(1:n),[calm.X(1:n) push.X(1:n)],{'Calm flight','Force disturbance'}, ...
    'Vehicle Position With and Without the External Push','Position (m)','diagnostics/challenge_position.png');
close(fig);
fig = plotRocketDiagnostic(push.Time(1:n),[calm.VX(1:n) push.VX(1:n)],{'Calm flight','Force disturbance'}, ...
    'Horizontal Velocity Changes Under the External Push','Velocity (m/s)','diagnostics/challenge_velocity.png');
close(fig);
fprintf('CHALLENGE PASS: Newton/impulse check, setup hold, 20 captures, course reversal and compiled SLX.\n');
disp(results);
end
