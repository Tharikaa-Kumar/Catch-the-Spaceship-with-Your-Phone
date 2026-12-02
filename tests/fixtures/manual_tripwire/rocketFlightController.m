function [thrust,gimbal,diagnostic] = rocketFlightController(~,~,~,~,~,~,~,~,~,~)
% Test-only tripwire: fail if the assisted controller executes.
%#codegen
coder.extrinsic('manualControllerTripwire');
manualControllerTripwire();
thrust = 0;
gimbal = 0;
diagnostic = zeros(1,6);
end
