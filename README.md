# Catch the Spaceship with Your Phone

[![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=Tharikaa-Kumar/Catch-the-Spaceship-with-Your-Phone&file=GetStarted.mlx)

The button opens the GitHub copy of the getting-started Live Script in MATLAB Online.

Tilt your phone to guide a simulated spaceship toward a catch. MATLAB Mobile streams your phone's orientation to MATLAB, and a Simulink model uses it to move a desired-position marker and guide the vehicle. An unexpected push tests your steering and the flight controller's response.

For a hands-on challenge without automatic flight control, choose **Challenge Mode 2**. Tilt your phone to apply sideways thrust and use the throttle slider to descend and slow down. Leveling the phone stops sideways thrust; tilt the other way to brake.

At 0% throttle the engine is off. About 66% holds the current vertical speed; above 66% slows a descent. Begin braking early.

Choose **Challenge Mode 3** to catch the rocket with moving arms. Use the same manual controls and match the arms' position and sideways speed.

[![Watch the Great Demo video](docs/media/preview-catch.png)](docs/media/great-demo.mp4)

[Watch the video](docs/media/great-demo.mp4). It shows the phone-free preview with simulated input, at twice the recorded speed.

![The spaceship and desired-position marker during the synthetic preview](docs/media/preview-guidance.png)

## Try it with a phone

You need MATLAB, Simulink, and MATLAB Mobile. For desktop MATLAB, also install the MATLAB Support Package for Apple iOS Sensors or Android Sensors. The desktop demo was verified with MATLAB R2026b.

1. Set MATLAB's Current Folder to this project, open `GetStarted.mlx`, and run the **Start the mission** section. With the model stopped, choose Challenge Mode: `0` for assisted flight without a push, `1` for assisted flight with a push, `2` for manual flight, or `3` for moving catch arms. Press Run in the model.
2. On your phone, sign in to the same MathWorks account in MATLAB Mobile. Open Sensors, enable Sensor Access and Orientation, select Stream to MATLAB, and start streaming.
3. Hold the phone still for calibration and the countdown. In assisted flight, tilt to move the marker. In manual flight, tilt for sideways thrust and adjust the throttle slider. Guide the rocket toward the catch zone.

The model waits and retries if the phone isn't ready. To retry immediately, select **Reconnect Phone**. To play again with the same phone, select **Restart Mission** and hold the phone still for a fresh calibration.

## Try it without a phone

Open `great-demo/RocketLanderPreview.slx` and press Run. The preview uses simulated phone input. Both models can stay open; stop one simulation before running the other.

## Inside the model

The Simulink model connects the MATLAB Mobile sensor stream to the controls, flight controller, and vehicle dynamics.

![Top level of the synthetic preview Simulink model](docs/media/simulink-model.png)

For setup help and troubleshooting, see the [facilitator guide](docs/OPERATOR_GUIDE.md).

MathWorks users can find the full development history in [GitLab](https://insidelabs-git.mathworks.com/trameshk/catch-the-spaceship-with-your-phone).
