function device = mobiledev(name)
% Test double: create only the configured mock receiver.
if nargin == 0
    name = "";
end
device = mockRocketTransport('create',name);
end
