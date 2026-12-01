function testRocketPhoneIsolation()
% testRocketPhoneIsolation Verify non-live input cannot alter a shared receiver.
previousPath = path;
original = rocketMobileConnection('get',[]);
cleanup = onCleanup(@() restore(original,previousPath));
addpath(fileparts(mfilename('fullpath')));
clear rocketPhoneSource
phone = MockRocketPhone();
phone.RawRoll = 37;
rocketMobileConnection('set',phone);
rocketPhoneSource(0,0,0,1);
[~,requested,processed] = rocketMobileConnection('get',[]);
for logging = [true false]
    phone.Logging = logging;
    for mode = [1 2]
        for reset = [0 1]
            settings = [phone.Connected phone.Logging phone.OrientationSensorEnabled phone.SampleRate phone.StopCount];
            [orientation,metadata] = rocketPhoneSource(12,mode,3,reset);
            after = [phone.Connected phone.Logging phone.OrientationSensorEnabled phone.SampleRate phone.StopCount];
            assert(isequal(settings,after),'Non-live mode changed receiver settings.');
            [shared,afterRequested,afterProcessed] = rocketMobileConnection('get',[]);
            assert(shared==phone && afterRequested==requested && afterProcessed==processed, ...
                'Non-live mode changed the shared receiver or restart queue.');
            if mode == 1
                assert(isequal(orientation,zeros(1,3)) && isnan(metadata(1)) && ...
                    isequal(metadata(2:4),[0 12 0]),'No-phone mode leaked held live data.');
            else
                [expectedOrientation,expectedMetadata] = rocketSyntheticPhone(12,3);
                assert(isequaln(orientation,expectedOrientation) && isequaln(metadata,expectedMetadata), ...
                    'Synthetic mode changed its deterministic output.');
            end
        end
    end
end
phone.Logging = true;
releaseRocketPhoneStream();
assert(~phone.Logging,'Explicit live-stream release did not stop logging.');
rocketPhoneSource(0,0,0,1);
assert(phone.Logging,'Live mode did not resume receiver logging.');
testResetModes(phone);
clear cleanup
fprintf('ISOLATION PASS: non-live input/reset preserves receiver; explicit live release/reset and resumption pass.\n');
end

function testResetModes(phone)
model = 'MATLABMobileRocketLander';
wasLoaded = bdIsLoaded(model);
load_system(model);
assert(strcmp(get_param(model,'SimulationStatus'),'stopped'),'Stop the mission before testing receiver isolation.');
modeBlock = [model '/Phone Mode'];
previousMode = get_param(modeBlock,'Value');
previousDirty = get_param(model,'Dirty');
cleanup = onCleanup(@() restoreModel(previousMode,previousDirty,wasLoaded));
for mode = [0 1 2]
    set_param(modeBlock,'Value',num2str(mode));
    phone.Logging = true;
    resetRocketLanderDemo(false);
    assert(phone.Logging==(mode~=0),'Model reset changed logging in the wrong mode.');
end
clear cleanup
end

function restoreModel(previousMode,previousDirty,wasLoaded)
model = 'MATLABMobileRocketLander';
set_param([model '/Phone Mode'],'Value',previousMode);
set_param(model,'Dirty',previousDirty);
if ~wasLoaded
    close_system(model,0);
end
end

function restore(original,previousPath)
clear rocketPhoneSource
rocketMobileConnection('set',original);
path(previousPath);
end
