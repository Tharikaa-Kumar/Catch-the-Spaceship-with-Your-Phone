function results = testRocketFinalApproach()
% testRocketFinalApproach Verify faster alignment without weakening capture limits.
rows = zeros(21,5);
k = 0;
for offset = [-6 -4 -2 0 2 4 6]
    for velocity = [-0.5 0 0.5]
        d = simulateRocketScenario(3,[offset 4 velocity 0 0 0 100],120,1,0);
        k = k+1;
        capture = find(d.Result>0,1);
        assert(~isempty(capture) && d.Result(end)==1, ...
            'Final approach failed for x=%g vx=%g.',offset,velocity);
        assert(abs(d.X(capture))<=1 && abs(d.VX(capture))<=0.35 && ...
            abs(d.VY(capture))<=0.35 && abs(d.Theta(capture))<=3 && abs(d.Omega(capture))<=2, ...
            'Capture limits were exceeded.');
        slow = d.PrecisionLock<0.5 & d.DesiredVY < -0.1;
        assert(all(abs(d.X(slow))<=2 & d.X(slow).*d.VX(slow)<=0 & ...
            abs(d.VX(slow))<=0.5 & abs(d.Theta(slow))<=6 & abs(d.Omega(slow))<=3 & ...
            d.Y(slow)>3.65), 'Slow approach was allowed outside its alignment limits.');
        rows(k,:) = [offset velocity d.Time(end) max(abs(d.Theta)) abs(d.VY(capture))];
    end
end
results = array2table(rows,'VariableNames', ...
    {'InitialX','InitialVx','CatchTime','PeakAttitudeDeg','IncomingDescentSpeed'});
writetable(results,'diagnostics/final_approach_results.csv');
% Exercise near-catch recovery with incoming vertical and sideways motion.
for offset = [-2 -1.5 0 1.5 2]
    for velocity = [-0.4 0 0.4]
        for attitude = [-6 0 6]
            d = simulateRocketScenario(3,[offset 3.7 velocity -0.3 attitude 0 100],120,1,0);
            capture = find(d.Result>0,1);
            assert(~isempty(capture) && d.Result(end)==1 && abs(d.VY(capture))<=0.35, ...
                'Low-altitude recovery failed for x=%g vx=%g attitude=%g.',offset,velocity,attitude);
        end
    end
end
neutral = simulateRocketScenario(3,[-6 30 0 0 0 0 100],180,0,1);
atFour = find(neutral.Y<=4,1);
assert(~isempty(atFour) && neutral.State(end)==6 && neutral.Time(end)-neutral.Time(atFour)<15, ...
    'The off-center final alignment exceeded its timing target.');
fprintf('FINAL APPROACH PASS: 66 captures, original catch limits, and faster off-center alignment.\n');
end
