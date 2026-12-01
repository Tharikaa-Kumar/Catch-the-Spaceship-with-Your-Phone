# Catch Your Spaceship: phone-free preview

Open `RocketLanderPreview.slx` and press Run. The simulated phone moves the desired-position marker, and the flight controller guides the vehicle through an external push to a catch.

For live interaction, open `MATLABMobileRocketLander.slx` in the main project. Both models can stay open; stop one simulation before running the other.

The preview starts at 28 m and uses 5x simulation pacing. Its dashboard updates at 2.5 Hz in simulation time; sensing, guidance, and dynamics run at 50 Hz. Select **Restart Mission** to replay it. See `PHYSICS_MODEL.md` for the model assumptions.
