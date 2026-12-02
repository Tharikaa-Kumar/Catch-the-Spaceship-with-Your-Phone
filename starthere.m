%[text] # Catch the Spaceship with Your Phone
%[text] Use MATLAB Mobile and Simulink to guide a simulated spaceship to a catch. Choose assisted flight or a manual challenge.
%[text] ## Set up your phone
%[text] 1. Install **MATLAB Mobile** and sign in with the same MathWorks account you use for MATLAB Online or desktop MATLAB.
%[text] 2. Open **Sensors**. Under **More > Sensor Access**, enable access and allow any requested phone permissions.
%[text] 3. Turn on **Orientation**, set **Stream to** to **MATLAB**, and start streaming. Keep MATLAB Mobile open on the Sensors screen. \
%[text] **Using desktop MATLAB?** Install the MATLAB Support Package for Apple iOS Sensors or Android Sensors from the Add-On Explorer.
%%
%[text] ## Start the mission
%[text] Run this section to open the Simulink model. With the model stopped, set **Challenge Mode** to **0** for assisted flight without a push, **1** for assisted flight with a push, **2** for manual flight, or **3** for manual flight with moving catch arms. Then press **Run** in the model.
%[text] Hold the phone still during calibration and the countdown. The phone can connect after the simulation starts; the model waits and retries automatically.
%[text] In assisted flight, tilt to move the marker and level the phone to hold it. In manual flight, tilt to apply sideways thrust and use the on-screen throttle to control descent. Leveling the phone stops sideways thrust; tilt the other way to slow sideways motion. For moving arms, match their position and sideways speed.
%[text] **Manual throttle:** 0% turns the engine off. About 66% balances gravity and holds the current vertical speed. Above 66% slows a descent, so begin braking early.
%[text] If needed, select **Reconnect Phone** for an immediate retry. Select **Restart Mission** to play again.
if isfolder('runtime')
    addpath('runtime');
end
buildRocketLanderDemo();

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"inline"}
%---
