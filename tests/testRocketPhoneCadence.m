function testRocketPhoneCadence()
% testRocketPhoneCadence Check cadence measurement without changing a receiver.
assert(~bdIsLoaded('MATLABMobileRocketLander') && isempty(rocketMobileConnection('get',[])), ...
    'Run this mock test in an isolated MATLAB session with no demo receiver.');
phone = MockRocketPhone();
phone.Logging = true;
phone.OrientationSensorEnabled = true;
rocketMobileConnection('set',phone);
cleanup = onCleanup(@() rocketMobileConnection('clear',[]));
before = [phone.Connected phone.Logging phone.OrientationSensorEnabled phone.SampleRate];
report = measureRocketPhoneCadence(3);
after = [phone.Connected phone.Logging phone.OrientationSensorEnabled phone.SampleRate];
assert(report.ObservedArrivals>=2 && isfinite(report.MedianIntervalSeconds), ...
    'Fresh mock arrivals were not measured.');
assert(isequal(before,after) && rocketMobileConnection('get',[])==phone, ...
    'Cadence measurement changed the receiver.');
clear cleanup
fprintf('PHONE CADENCE PASS: fresh arrivals measured without changing the receiver.\n');
end
