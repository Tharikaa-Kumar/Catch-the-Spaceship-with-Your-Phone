function diagnosticRocketLander()
% diagnosticRocketLander Generate controller and synthetic phone diagnostics.
if ~isfolder('diagnostics')
    mkdir('diagnostics');
end
step = simulateRocketScenario(3,[0 30 0 0 0 0 100],50,2);
flight = simulateRocketScenario(8,[-6 30 0 0 0 0 100],240);
phone = simulateRocketScenario(7,[-6 30 0 0 0 0 100],35);
writetable(step,'diagnostics/steering_steps.csv');
writetable(flight,'diagnostics/full_mission.csv');
writetable(phone,'diagnostics/phone_synthetic.csv');
make(step.Time,[step.DesiredVx step.VX],{'Marker speed','Vehicle speed'},'Marker and Vehicle Sideways Speed','Speed (m/s)','steering_speed');
make(step.Time,step.VX,{'Horizontal velocity'},'Horizontal Velocity During Steering Steps','Velocity (m/s)','vx');
make(step.Time,[step.DesiredAttitude step.Theta],{'Desired attitude','Actual attitude'},'Desired and Actual Vehicle Attitude','Angle (deg)','attitude');
make(step.Time,[step.GimbalCommand step.ActualGimbal],{'Commanded gimbal','Actual gimbal'},'Engine Gimbal Command and Response','Angle (deg)','gimbal');
make(flight.Time,flight.Y,{'Altitude'},'Vehicle Descent to the 3 m Catch','Altitude (m)','altitude');
make(flight.Time,[flight.DesiredVY flight.VY],{'Desired vertical velocity','Actual vertical velocity'},'Controlled Descent Velocity','Velocity (m/s)','descent_velocity');
make(phone.Time,[phone.Fresh phone.Lost],{'Fresh sample','Signal lost'},'Synthetic Phone Freshness and Signal Loss','Status (0 or 1)','phone_freshness_synthetic');
interval = phone.ArrivalInterval;
interval(~isfinite(interval)) = NaN;
make(phone.Time,interval,{'Observed arrival interval'},'Synthetic Phone Sample Arrival Intervals','Interval (s)','phone_intervals_synthetic');
make(phone.Time,[phone.RawRoll phone.Neutral],{'Raw roll','Neutral roll'},'Synthetic Phone Roll and Locked Calibration','Angle (deg)','calibration_synthetic');
retry = simulateRocketScenario(5,[-6 30 0 0 0 0 100],10);
writetable(retry,'diagnostics/calibration_retry.csv');
make(retry.Time,[retry.RawRoll retry.Neutral],{'Raw roll','Neutral roll'}, ...
    'Phone Calibration Restarts After Movement','Angle (deg)','calibration_retry');
make(retry.Time,retry.Spread,{'Circular standard deviation'}, ...
    'Phone Calibration Circular Spread','Spread (deg)','calibration_spread');
% Screenshots exercise the preserved dashboard geometry at actual export size.
for state = [0 1 5 6]
    i = find(flight.State==state,1);
    if isempty(i)
        continue
    end
    if state == 5
        i = min(height(flight),i+50);
    elseif state == 6
        i = min(height(flight),i+1); % Export arrested post-capture state.
    end
    row = flight(i,:);
    if state == 0
        waiting = simulateRocketScenario(13,[-6 30 0 0 0 0 100],0);
        row = waiting(1,:);
    end
    pd = row{1,25:37};
    cd = row{1,19:24};
    updateRocketLanderDashboard(row.X,row.Y,row.VX,row.VY,row.Theta,row.Omega,row.MissionBudget, ...
        row.ActualGimbal,row.ThrustLevel,row.ThrustDirection,state,row.Result,row.Score,row.DesiredVx,pd,row.Countdown,cd,1,1);
    fig = findall(groot,'Type','figure','Name','Catch Your Spaceship');
    fig = fig(1);
    historical = findall(fig,'-isa','matlab.graphics.animation.AnimatedLine');
    if ~isempty(historical) && state >= 4
        clearpoints(historical);
        addpoints(historical,flight.X(1:10:i),flight.Y(1:10:i));
    end
    exportapp(fig, sprintf('diagnostics/dashboard_state_%d.png',state));
end
fprintf('Diagnostics saved in diagnostics/. Synthetic timing plots are clearly labeled.\n');
end

function make(t,values,names,chartTitle,units,name)
fig = plotRocketDiagnostic(t,values,names,chartTitle,units,['diagnostics/' name '.png']);
close(fig);
end
