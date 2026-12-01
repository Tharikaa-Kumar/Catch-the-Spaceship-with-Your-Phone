%% Catch the Spaceship with Your Phone
%[text] # Catch the Spaceship with Your Phone
%[text] Use MATLAB Mobile to guide a simulated spaceship. Phone tilt moves a marker, and a Simulink flight controller steers the vehicle toward it.
%[text] ## Set up your phone
%[text] 1. Install MATLAB Mobile on your phone and sign in with the same MathWorks account you use for MATLAB Online or desktop MATLAB.
%[text] 2. Open **Sensors**. Under **More > Sensor Access**, enable access and allow any requested phone permissions.
%[text] 3. Turn on **Orientation**, set **Stream to** to **MATLAB**, and start streaming. Keep MATLAB Mobile open on the Sensors screen. \
%[text] If you use desktop MATLAB, install the MATLAB Support Package for Apple iOS Sensors or Android Sensors from the Add-On Explorer.
%[text] ## Start the mission
%[text] Run this section to open the model, then press **Run** in Simulink. The model waits and retries if your phone connects later. Select **Reconnect Phone** for an immediate retry.
%[text] Hold the phone still during calibration and the countdown. Tilt left or right to move the marker, then level the phone to hold it while the flight controller guides the spaceship.
if isfolder('runtime')
    addpath('runtime');
end
buildRocketLanderDemo();
