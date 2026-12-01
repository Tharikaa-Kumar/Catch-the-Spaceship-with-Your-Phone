function device = connectRocketPhone(deviceName)
% connectRocketPhone Create/register an operator-visible phone connection.
% Use rocketMobile=connectRocketPhone() before streaming, or pass a device name.
if nargin == 0
    deviceName = "";
end
device = rocketMobileConnection('get',[]);
if isempty(device)
    if strlength(deviceName) > 0
        device = mobiledev(deviceName);
    else
        device = mobiledev;
    end
    rocketMobileConnection('set',device);
end
if device.Connected
    device.OrientationSensorEnabled = true;
    device.SampleRate = 10;
    device.Logging = true;
end
end
