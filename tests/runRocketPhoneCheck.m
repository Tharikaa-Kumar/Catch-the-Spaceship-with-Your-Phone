function out = runRocketPhoneCheck(seconds)
% runRocketPhoneCheck Run a paced live mission and export actual stream timing.
if nargin == 0
    seconds = 35;
end
model = 'MATLABMobileRocketLander';
load_system(model);
in = Simulink.SimulationInput(model);
in = in.setModelParameter('StopTime',num2str(seconds),'EnablePacing','on','PacingRate','1');
in = in.setBlockParameter([model '/Phone Mode'],'Value','0');
in = in.setBlockParameter([model '/Show Dashboard'],'Value','1');
out = sim(in);
meta = out.logsout.get('PhoneStream_2').Values;
phone = out.logsout.get('PhoneControls_4').Values;
state = out.logsout.get('MissionLogic_1').Values;
desiredVx = out.logsout.get('PhoneControls_1').Values;
m = reshape(meta.Data,4,[])';
d = reshape(phone.Data,13,[])';
data = array2table([meta.Time m d state.Data(:) desiredVx.Data(:)],'VariableNames', ...
    {'SimulationTime','SensorTime','SampleId','WallTime','Transport', ...
    'Fresh','Age','FreshCount','Progress','Spread','Neutral','RelativeRoll','RawRoll', ...
    'Delayed','Lost','CalibrationCount','Rejected','ArrivalInterval','State','DesiredVx'});
writetable(data,'diagnostics/phone_stream_real.csv');
save('diagnostics/live_phone_check.mat','out','data');
fresh = data.Fresh>0;
arrivals = data.WallTime(fresh);
if numel(arrivals)>=2
    rate = (numel(arrivals)-1)/(arrivals(end)-arrivals(1));
    fprintf('Live check: %d fresh arrivals, %.2f Hz, final mission state %g.\n',numel(arrivals),rate,data.State(end));
    fig = plotRocketDiagnostic(data.WallTime,[data.Fresh data.Delayed],{'Fresh arrival','Stale warning'}, ...
        'Live Phone Freshness and Delayed Data','Status (0 or 1)','diagnostics/phone_freshness_real.png');
    close(fig);
    intervals = data.ArrivalInterval;
    intervals(~fresh | ~isfinite(intervals)) = NaN;
    usable = fresh & isfinite(intervals);
    fig = plotRocketDiagnostic(data.WallTime(usable),intervals(usable),{'Arrival interval'}, ...
        'Live Phone Observed Sample Arrival Intervals','Interval (s)','diagnostics/phone_intervals_real.png');
    close(fig);
    fig = plotRocketDiagnostic(data.WallTime,[data.RawRoll data.Neutral],{'Raw roll','Neutral roll'}, ...
        'Live Phone Roll and Calibrated Neutral','Angle (deg)','diagnostics/calibration_real.png');
    close(fig);
else
    fprintf('Live check: no usable stream yet; final state %g.\n',data.State(end));
end
end
