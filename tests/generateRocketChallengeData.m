function profile = generateRocketChallengeData()
% generateRocketChallengeData Save the deterministic external load in SI units.
% Representative 3 s smooth push, not measured atmospheric wind data.
if ~isfolder('data')
    mkdir('data');
end
p = rocketParameters();
time = (0:p.dt:3)';
force = -900*0.5*(1-cos(2*pi*time/3));
profile = table(time,force,force/p.mass,'VariableNames',{'TimeSeconds','ForceN','AccelerationMps2'});
writetable(profile,'data/external_force_profile.csv');
end
