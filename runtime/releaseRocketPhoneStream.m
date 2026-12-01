function releaseRocketPhoneStream()
% releaseRocketPhoneStream Stop the shared live stream without device discovery.
% Used only by explicit live reset and real-stream diagnostic cleanup.
device = rocketMobileConnection('get',[]);
if ~isempty(device)
    try
        device.Logging = false;
    catch
        % A disconnected or released device may no longer accept configuration.
    end
end
end
