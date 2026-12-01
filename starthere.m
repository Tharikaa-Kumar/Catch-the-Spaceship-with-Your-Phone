%[text] # Catch the Spaceship with Your Phone
%[text] Use MATLAB Mobile to guide a simulated spaceship. Tilt your phone to move a marker, and the Simulink flight controller steers the vehicle toward it.
%[text] ## Set up your phone
%[text] 1. Install **MATLAB Mobile** and sign in with the same MathWorks account you use for MATLAB Online or desktop MATLAB.
%[text] 2. Open **Sensors**. Under **More > Sensor Access**, enable access and allow any requested phone permissions.
%[text] 3. Turn on **Orientation**, set **Stream to** to **MATLAB**, and start streaming. Keep MATLAB Mobile open on the Sensors screen. \
%[text] **Using desktop MATLAB?** Install the MATLAB Support Package for Apple iOS Sensors or Android Sensors from the Add-On Explorer.
%%
%[text] ## Start the mission
%[text] Run this section to open the Simulink model, then press **Run** in the model. The phone can connect after the simulation starts; the model waits and retries automatically.
%[text] Hold the phone still during calibration and the countdown. Tilt left or right to move the marker, then level the phone to hold it while the flight controller guides the spaceship.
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
