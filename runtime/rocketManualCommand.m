function [thrust,lateral,diagnostic] = rocketManualCommand(phone,throttle,state)
% rocketManualCommand Map student inputs directly to thrust and lateral force.
% Lateral is normalized to [-1,1]; no position or velocity feedback is used.
%#codegen
p = rocketParameters();
thrust = p.maxThrust*min(1,max(0,throttle));
lateral = 0;
if state >= 4 && state <= 5 && phone(9) <= 0.5 && phone(10) <= 0.5
    roll = phone(7);
    demand = sign(roll)*max(0,abs(roll)-p.steeringDeadband);
    lateral = p.rollSign*demand/(p.fullSteeringRoll-p.steeringDeadband);
    lateral = min(1,max(-1,lateral));
end
diagnostic = [0 lateral 0 0 0 0];
end
