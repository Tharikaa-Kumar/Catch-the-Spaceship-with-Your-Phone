function output = mockRocketTransport(action, value)
% Deterministic device discovery and construction for late-phone tests.
persistent mode phone createCount chosenName
if isempty(mode)
    mode = 'absent';
    phone = [];
    createCount = 0;
    chosenName = "";
end
output = [];
switch action
    case 'reset'
        mode = 'absent';
        phone = [];
        createCount = 0;
        chosenName = "";
    case 'mode'
        mode = char(value);
    case 'list'
        switch mode
            case 'absent'
                names = strings(0,1);
                statuses = strings(0,1);
            case 'in_use'
                names = "Other phone";
                statuses = "Connected";
            case 'multiple'
                names = ["First phone"; "Second phone"];
                statuses = ["Ready To Connect"; "Ready To Connect"];
            case 'ready_and_in_use'
                names = ["Other phone"; "Student phone"];
                statuses = ["Connected"; "Ready To Connect"];
            otherwise
                names = "Student phone";
                statuses = "Ready To Connect";
        end
        output = table(names,statuses,'VariableNames',{'Device','Status'});
    case 'create'
        createCount = createCount + 1;
        chosenName = string(value);
        if strcmp(mode,'duplicate')
            error('MATLAB:mobilesensor:mobiledev:DeviceAlreadyConnected', ...
                'A receiver already exists.');
        end
        if isempty(phone) || ~isvalid(phone)
            phone = MockRocketPhone();
        end
        output = phone;
    case 'count'
        output = createCount;
    case 'name'
        output = chosenName;
    otherwise
        error('MockRocketTransport:UnknownAction','Unknown test action.');
end
end
