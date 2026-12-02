# Physical model and declared assumptions

The demonstration is an internally consistent, simplified two-dimensional rigid-body controls model. It is not a validated model of an actual spacecraft, atmosphere or capture structure.

## Geometry and mass

The body is a uniform cylinder (length 3.0 m, radius 0.5 m, mass 720 kg) topped by a uniform solid nose cone (height 0.7 m, mass 180 kg). Total mass is 900 kg. The pointed silhouette uses these same dimensions.

The cylinder center is 1.5 m above the engine-pivot/base plane; the cone center is 3.175 m above it. Their mass-weighted center is 1.835 m above the base. X/Y is at this center of mass, coincident with the black catch collar. The engine lever is therefore 1.835 m. Axes use equal metre scales.

Transverse inertia uses the parallel-axis theorem. Cylinder center inertia is `mb*(3*r^2 + L^2)/12`; cone center inertia is `mn*(3*r^2/20 + 3*h^2/80)`. Add each component's `mass*(componentCenter-totalCenter)^2`. The result is **999.0675 kg m^2**, derived rather than independently tuned.

Engine hardware and small decorative fins are included in the equivalent mass approximation; they have no separately modeled drag or aerodynamic moment. This is an explicit hypothetical rigid-body model.

## Forces and rotation

Gravity is constant lunar gravity, 1.62 m/s^2, acting through the center of mass. There is no atmospheric wind or passive rotational air damping.

Theta is clockwise body attitude from vertical; delta is clockwise-producing gimbal deflection. Angles in code are degrees. Physical thrust direction is `phi = theta - delta`.

`ax = (T*sin(phi) + Fexternal)/m`

`ay = T*cos(phi)/m - g`

`alpha = T*lever*sin(delta)/I`

Angular acceleration is converted from radians/s^2 to degrees/s^2 for integration. With no applied torque, angular velocity is conserved. The attitude controller damps rotation by commanding actual thrust-vector torque; there is no unexplained passive damping term.

The external challenge is a 3 s raised-cosine lateral force at the center of mass, with default peak -900 N. Its impulse is -1350 N s. Without other horizontal forces this changes VX by -1.5 m/s. It does not directly change position or attitude. This is a prescribed external load, not a model of gust aerodynamics or pressure-center torque.

## Propulsion and control simplifications

Challenge Mode 2 is a separate, simplified manual challenge. The vehicle stays upright, phone tilt commands sideways acceleration up to 0.5 m/s², and the throttle slider directly commands vertical thrust. Gravity and momentum remain active; leveling the phone removes sideways thrust but does not stop sideways motion. The flight controller, automatic centering, and external force pulse are bypassed. The slider starts at the fixed hover setting (about 66%), which balances gravity and holds the current vertical speed; it does not automatically stop a descent or adjust. Before flight and while the phone signal is lost, the simulation holds the vehicle state while continuing to check for fresh sensor data. The same position and speed limits determine whether the ideal catch succeeds.

Challenge Mode 3 uses the same manual controls and simplified upright dynamics, with catch arms that sweep sinusoidally ±2 m about the center over a 24-second period. The arms freeze with the rocket when the phone signal is lost. A catch requires position within 1 m of the moving zone, sideways speed within 0.35 m/s of the arms, and vertical speed within 0.35 m/s. The ideal capture stops the motion of both the arms and the vehicle; it does not model structural loads.

Total mass and inertia remain constant. Propellant flow, specific impulse and exhaust thermodynamics are not modeled. Thrust responds immediately to the commanded magnitude, while gimbal follows a first-order actuator with time constant 0.052 s and an 8 degree limit.

The phone requests movement of a selected horizontal position. The marker starts at the vehicle?s actual position, moves with tilt, and remains where it is when the phone is level. Above 5 m, position error and marker-speed feedforward select lateral acceleration; the selected position is limited to the configured horizontal range. Between 5 m and 4 m the reference blends toward the fixed catch-zone center; below 4 m the final capture is automatic. Briefly delayed phone data holds the reference; a lost phone rebases it to the vehicle so the controller brakes rather than pursuing a stale target. The lateral acceleration selects a body-attitude target using a hover approximation; attitude/rate feedback commands gimbal. This controller approximation is distinct from the forward force/torque equations. It is tested over the demonstration's descent and thrust envelope, not asserted to be exact inverse dynamics.

From 15 m to 7 m, commanded descent is 1.25 m/s; from 7 m to 5 m it is 0.75 m/s. When aligned, it is 0.40 m/s between 5 m and 4 m and 0.28 m/s below 4 m. If the vehicle is not aligned between 5 m and 4 m, it slows to 0.08 m/s. During precision capture, it may command a 0.18 m/s slow approach while above 3.65 m, within 2 m of center, moving inward or stationary at no more than 0.5 m/s, within 6 degrees of upright, and rotating no faster than 3 degrees/s. Otherwise it holds altitude until alignment. During unaligned correction the controller can use up to 8 degrees of commanded attitude above 3.7 m and 5 degrees below it; the final catch limits remain unchanged. These are controller commands; actual speeds change continuously under the thrust dynamics.

The **mission budget** is a unitless game resource, displayed as percent. It decreases with throttle during active flight and is not charged during preparation. It is not fuel, propellant mass or physical energy. Budget exhaustion ends the exercise as a game rule.

## Idealized capture

The catch plane is 3.0 m at the center-of-mass/collar reference. Capture eligibility checks position, translational velocity, attitude and angular rate. A final simulation step imposes the ideal clamp constraint: position is projected to the catch plane, translation and rotation stop, and thrust is zero. The stop signal is delayed one step so these arrested states are recorded.

An ideal clamp supplies the arrest impulses `Jx = -m*vx`, `Jy = -m*vy` and angular impulse `-I*omega` (omega in radians/s), then supports the vehicle's weight. Finite impact forces, arm compliance, peak structural loads, contact geometry and clamp design are not calculated. Projection corrects the small overshoot caused by the 0.02 s sampled catch event; it is not an in-flight position correction.

## Graphics and numerical method

The circular marker is drawn at the vehicle?s height and indicates only the desired horizontal position. The nozzle shows the physical gimbal angle without amplification; exhaust direction is opposite the simulated thrust direction. Cyan arrow length is scaled for display and is not a physical distance or calibrated force ruler. Vehicle dimensions and axis metre proportions match the defined cylinder/cone body.

The live dashboard updates every ten model steps (5 Hz); the synthetic preview updates every twenty steps (2.5 Hz in simulation time). Sensing, guidance, and dynamics continue at 50 Hz. Dynamics use semi-implicit Euler integration at 0.02 s. This is a numerical approximation, not an analytical solution. Tests verify the defined geometry, inertia, free-spin conservation, force/torque updates, external impulse, control response and ideal capture states. These are verification of this model's equations and implementation, not experimental validation of real hardware.
