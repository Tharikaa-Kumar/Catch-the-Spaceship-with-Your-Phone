function results = testRocketPhysics()
% testRocketPhysics Verify defined rigid-body geometry, conservation and capture.
p = rocketParameters();
bodyCenter = p.bodyLength/2;
noseCenter = p.bodyLength+p.noseHeight/4;
expectedCenter = (p.bodyMass*bodyCenter+p.noseMass*noseCenter)/p.mass;
assert(abs(p.lever-expectedCenter)<1e-12,'Engine pivot/COM lever mismatch.');
expected = p.bodyMass*(3*p.bodyRadius^2+p.bodyLength^2)/12 ...
    +p.bodyMass*(bodyCenter-expectedCenter)^2 ...
    +p.noseMass*(3*p.bodyRadius^2/20+3*p.noseHeight^2/80) ...
    +p.noseMass*(noseCenter-expectedCenter)^2;
assert(abs(p.inertia-expected)<1e-10,'Cylinder/cone inertia mismatch.');
assert(p.catchAltitude-p.lever-p.nozzleLength-p.bellLength>0,'Nozzle penetrates ground at catch.');

% Uniform gravity through COM exerts no torque. Unpowered free spin persists.
initial = [0 30 0 0 0 2 100];
rocketLanderDynamics(0,0,1,4,initial,0);
for k = 1:50
    [~,~,~,~,theta,omega] = rocketLanderDynamics(0,0,0,4,initial,0);
end
assert(abs(omega-2)<1e-12 && abs(theta-2)<1e-10,'Unexplained rotational damping remains.');

% Compare actual thrust direction and torque with rigid-body equations.
initial = [0 30 0 0 0 0 100];
rocketLanderDynamics(1458,4,1,4,initial,0);
[~,~,vx,vy,~,omega,~,gimbal,~,direction] = rocketLanderDynamics(1458,4,0,4,initial,0);
assert(abs(omega-p.dt*rad2deg(1458*p.lever*sind(gimbal)/p.inertia))<1e-10);
assert(abs(vx-p.dt*1458*sind(direction)/p.mass)<1e-10);
assert(abs(vy-p.dt*(1458*cosd(direction)/p.mass-p.gravity))<1e-10);

% Ideal capture projects to the catch plane and arrests motion, not a contact solver.
initial = [0.2 2.999 0.1 -0.2 1 0.5 90];
rocketLanderDynamics(0,0,1,5,initial,0);
[x,y,vx,vy,theta,omega,budget,gimbal,level] = rocketLanderDynamics(1458,4,0,6,initial,0);
assert(x==0.2 && y==p.catchAltitude && theta==1);
assert(vx==0 && vy==0 && omega==0 && level==0 && gimbal==0,'Ideal capture did not arrest motion.');
assert(budget==90,'Capture changed the nonphysical mission budget.');
results = table(p.mass,p.bodyLength,p.bodyRadius,p.lever,p.inertia, ...
    'VariableNames',{'MassKg','BodyLengthM','BodyRadiusM','EngineLeverM','InertiaKgM2'});
writetable(results,'diagnostics/physics_parameters.csv');
fprintf('PHYSICS PASS: geometry/inertia, vacuum free spin, force/torque, ideal capture.\n');
disp(results);
end
