function data = diagnoseRocketPhoneStream(seconds)
% diagnoseRocketPhoneStream Measure real orientlog freshness using monotonic time.
% Stop Simulink first; this utility owns the phone connection until reset/release.
% Timestamp difference measures sensor cadence, not absolute one-way latency.
if nargin == 0
    seconds = 30;
end
assert(seconds>0 && seconds<=600,'Choose a duration from 0 to 600 seconds.');
if ~isfolder('diagnostics')
    mkdir('diagnostics');
end
rows = zeros(ceil(seconds/0.02)+100,10);
k = 0;
lastId = 0;
lastArrival = NaN;
repeatStart = 0;
lastRoll = NaN;
cleanup = onCleanup(@releaseRocketPhoneStream);
clock = tic;
while toc(clock) < seconds
    t = toc(clock);
    [orientation,meta] = rocketPhoneSource(t,0,0,double(k==0));
    fresh = meta(2)>lastId;
    interval = NaN;
    if fresh
        interval = meta(3)-lastArrival;
        lastArrival = meta(3);
        lastId = meta(2);
        if orientation(3) ~= lastRoll
            repeatStart = meta(3);
        end
        lastRoll = orientation(3);
    end
    age = meta(3)-lastArrival;
    k = k+1;
    if k > size(rows,1)
        rows = [rows; zeros(100,10)]; %#ok<AGROW>
    end
    rows(k,:) = [meta orientation(3) double(fresh) interval age meta(3)-repeatStart double(age>=0.75)];
    drawnow limitrate;
    pause(0.02);
end
data = array2table(rows(1:k,:),'VariableNames',{'SensorTime','SampleId','ArrivalTime','Transport', ...
    'RawRoll','Fresh','InterArrival','Age','RepeatedValueDuration','Stale'});
writetable(data,'diagnostics/phone_stream_real.csv');
arrivals = data.ArrivalTime(data.Fresh>0);
if numel(arrivals)>=2
    rate = (numel(arrivals)-1)/(arrivals(end)-arrivals(1));
    fprintf('Observed fresh arrivals: %d; effective receiver rate %.2f Hz; stale ticks %d.\n', ...
        numel(arrivals),rate,sum(data.Stale));
    fig = plotRocketDiagnostic(data.ArrivalTime,[data.Fresh data.Stale],{'Fresh arrival','Stale warning'}, ...
        'Live Phone Freshness and Delayed Data','Status (0 or 1)','diagnostics/phone_freshness_real.png');
    close(fig);
    usable = data.Fresh>0 & isfinite(data.InterArrival);
    fig = plotRocketDiagnostic(data.ArrivalTime(usable),data.InterArrival(usable),{'Arrival interval'}, ...
        'Live Phone Observed Sample Arrival Intervals','Interval (s)','diagnostics/phone_intervals_real.png');
    close(fig);
else
    fprintf('Only %d fresh samples observed. Enable Orientation and start streaming in MATLAB Mobile.\n',numel(arrivals));
end
% Release the stream; subsequent model startup creates a fresh session.
clear cleanup
clear rocketPhoneSource
end
