function devices = mobiledevlist()
% Test double: expose deterministic late-arriving mobile devices.
devices = mockRocketTransport('list');
end
