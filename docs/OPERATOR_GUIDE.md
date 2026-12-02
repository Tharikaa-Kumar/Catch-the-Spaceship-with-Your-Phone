# Facilitator guide

For the manual challenge, set **Challenge Mode** to `2` while the model is stopped. Phone tilt applies sideways thrust, and the on-screen slider controls vertical thrust. At 0% the engine is off. About 66% balances gravity and holds the current vertical speed; below it accelerates downward, while above it slows a descent. Begin braking early. Leveling the phone stops sideways thrust, but momentum continues, so tilt in the opposite direction to brake. A successful catch needs both speeds below 0.35 m/s inside the catch zone. The rocket freezes if the phone signal is lost and resumes when fresh data returns.

For moving catch arms, select **Challenge Mode** `3`. The manual controls are the same. Guide the rocket into the moving catch zone and keep its sideways speed within 0.35 m/s of the arms' speed; vertical speed must also be within 0.35 m/s. The arms and rocket pause together if the phone signal is lost.

1. Open this project in MATLAB and run `starthere`; press the model Run button. For an automation launch use `launchRocketLanderDemo()` so the dashboard opens visibly after the tool returns.
2. Hand over the phone whenever ready. The model holds altitude and retries discovery automatically while the student opens Sensors. On MATLAB Mobile: connect to the same MATLAB account, enable Sensor Access and Orientation, choose Stream to MATLAB, and start streaming. Press **Reconnect Phone** for an immediate retry if needed.
3. If a visible device handle helps setup, run `rocketMobile = connectRocketPhone()`. Do not create another independent mobiledev object; it can occupy the same connection.
4. Ask the student to hold a comfortable neutral grip. Wait for stable calibration progress and CALIBRATION COMPLETE, then 3-2-1.
5. Verify once that tilting the phone right moves the desired-position circle right. If reversed, stop, change `p.rollSign` to -1 in runtime/rocketParameters.m, and restart. Level the phone to hold the marker; the flight controller continues guiding the vehicle toward it.
6. Explain that the circle stays at the rocket?s height and represents only the desired horizontal position. The student moves it while the flight controller stabilizes the vehicle and controls descent. Guide the marker toward the catch zone early. From 5 m to 4 m, automatic centering blends in; below 4 m the controller completes the catch, showing SLOW APPROACH or HOLDING ALTITUDE as needed.
7. PHONE DATA DELAYED is a warning, not proof of disconnection, and holds the marker; PHONE SIGNAL LOST moves the reference to the vehicle to brake rather than continuing toward a stale position. Reconnection in flight keeps the same calibrated neutral; setup loss requires calibration again.
8. To repeat with the same laptop and phone, click **Restart Mission** on the dashboard. The mission resets and the same phone is reused; hold it still for a fresh neutral calibration. The button can also restart an active flight. Stopping and running the model again is an alternative; `resetRocketLanderDemo(false)` stops without restarting.

For the phone diagnostic commands below, first run `addpath('runtime','tests')` from the project folder. If no fresh samples arrive, check Sensor Access, Stream to MATLAB, Orientation and logging on the phone. With the model stopped and the phone already streaming, `measureRocketPhoneCadence(10)` reports fresh-sample arrival intervals without changing logging; it is not a total gesture-to-screen latency measurement. MATLAB connection status alone is insufficient. Use `testPhone` for 30 s of actual timing logs, or `runRocketPhoneCheck(35)` for calibration plus live mission diagnostics. If the network is unavailable, change the visible Phone Mode block to 2 and Synthetic Scenario to 14. Return Phone Mode to 0 for the next real student.

The blue curve is history; the cyan arrow shows physical thrust direction, and the yellow nozzle shows the physical gimbal angle. The scripted synthetic preview starts at 28 m and took 41.10 simulation seconds in testing; larger corrections can take longer while the controller aligns for capture. Allow more wall time on slow hosts. Close the dashboard only after stopping the mission, since the running updater can recreate it.


Challenge: the vehicle now holds the starting lateral offset during setup. A force pulse near 23 m pushes it left by default. Ask the student to guide the marker toward the catch zone and level the phone to hold it while the controller responds. Set Challenge Mode to 0 for calm practice; choose Peak Lateral Force N sign/strength before restarting. Describe the pulse as an external load in the lunar model, not atmospheric wind. Feedback still helps the vehicle recover, so this illustrates disturbance rejection rather than an arcade failure deadline.

Presenter arc: show the offset (why preparation should preserve the challenge), show the push (why feedback matters under unmeasured loads), and compare X/VX/force traces after capture (why physical evidence matters more than appearance).


Show the result first using `great-demo/RocketLanderPreview.slx` at 5x synthetic pace. Stop it, then run the root live model for the student. Both models can remain open, but only one simulation can run at a time. The synthetic preview uses simulated phone connection/calibration. In the model, double-click Flight and Catch to show the feedback/control details after the preview.


Physical assumptions, conservation checks and ideal-capture limits are documented in PHYSICS_MODEL.md. Mission budget is a game resource, not fuel.

Use **Reconnect Phone** on the running live dashboard for an immediate retry. The model keeps trying if the phone is not yet available. Setup requires fresh samples and calibration; an interruption during active flight retains the locked neutral. If the dashboard says the phone is already in use, release its existing receiver in that MATLAB session before retrying. For multiple available phones, stop the model, inspect `mobiledevlist`, connect the intended phone by name with `connectRocketPhone("device name")`, then restart.


If MATLAB reports that the phone connection already exists, first stop the model. When `rocketMobile` is the receiver created for this demo, release and recreate it with:

```matlab
delete(rocketMobile)
clear rocketMobile rocketPhoneSource rocketMobileConnection
rocketMobile = connectRocketPhone();
```

This releases the receiver in the current MATLAB session only. A phone connection held by another MATLAB session must be released in that session. Keep the phone awake on the Sensors screen and confirm fresh orientation samples before restarting the model.
