function results = testRocketAttitudeResponses()
% testRocketAttitudeResponses Exercise actual plant at altitude/thrust combinations.
p = rocketParameters();
rows = zeros(12,5);
trace = zeros(1501,4);
k = 0;
for altitude = [30 8 4 3.3]
    for thrust = [1000 1458 2000]
        k = k+1;
        command = 0;
        clear rocketFlightController
        measured = zeros(1501,3);
        for j = 1:1501
            [~,~,~,~,theta,omega,~,gimbal] = ...
                rocketLanderDynamics(thrust,command,double(j==1),4,[0 1000 0 0 0 0 100]);
            [~,command,cd] = rocketFlightController(3,-3,altitude,0,0,theta,omega,4);
            measured(j,:) = [theta command gimbal];
        end
        error = abs(theta-cd(3));
        overshoot = max(measured(:,1))-cd(3);
        saturation = mean(abs(measured(:,2))>=7.99)*30;
        assert(error<0.05,'Attitude settling failed: y=%g thrust=%g',altitude,thrust);
        assert(overshoot<0.3,'Attitude overshoot failed.');
        assert(saturation<1.5,'Attitude gimbal saturation lasted too long.');
        rows(k,:) = [altitude thrust error max(0,overshoot) saturation];
        if altitude == 30
            trace(:,1) = (0:1500)'*p.dt;
            trace(:,k+1) = measured(:,1);
        end
    end
end
results = array2table(rows,'VariableNames',{'ControllerAltitude','Thrust','FinalError','Overshoot','SaturationSeconds'});
writetable(results,'diagnostics/attitude_regression.csv');
fig = plotRocketDiagnostic(trace(:,1),trace(:,2:4),{'1000 N','1458 N','2000 N'}, ...
    'Attitude Step Response at Three Thrust Levels','Angle (deg)','diagnostics/attitude_thrust_steps.png');
close(fig);
disp(results);
end
