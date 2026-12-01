function model = rocketActiveModel()
% rocketActiveModel Identify the model that owns the current dashboard.
model = getappdata(groot,'RocketLanderActiveModel');
if isempty(model) || ~bdIsLoaded(model)
    model = 'MATLABMobileRocketLander';
end
end
