# Model and assumptions

The model uses four revolute joints: J1 for yaw and J2–J4 for pitch. Forward kinematics maps joint angles to the scraper tip position and pitch. Inverse kinematics finds the joint angles for the timed Cartesian targets. The model includes STEP-derived cross-sections for the cutting blade, holder, and forward shaft, plus lateral offsets between the pitching joints and tip. The Benchy footprint is represented by a 47.55 × 113.93 mm rectangle. See the [dimension register](../assets/model_dimensions.csv) and [CAD image notes](../assets/CAD_SOURCE.md).

Model +Z points up. The bed lies parallel to XY at 107 mm; +X points toward the selected outlet. The XY origin is the J1 axis projection. The 1 in case has bed X limits of 238.49 and 504.49 mm; the 5 in case has limits of 340.09 and 606.09 mm. Both use Y limits of −103.90 and 152.10 mm. J1 spacing is the distance from the robot arm’s base housing to the 3D printer body. The 1 in and 5 in values are the SolidWorks placement settings along model X. For reference, the near bed edge is 238.49 mm or 340.09 mm from the J1 axis along +X, respectively. Grid IDs increase along +X within each row, then along +Y across rows.

## What a pass means

The model evaluates one complete approach, detach, push-off and return cycle per grid location. It checks inverse kinematics, joint angles and speeds, clearance and required tip contact, minimum scaled singular value, assumed contact torque limits, and geometric outlet eligibility. The geometric model permits the intended contact at the tip. The removal cycle uses a lift and a push beyond the bed edge; there is no final tilt-to-dump step.

The nine simulated locations are a sample of task coverage, not a continuous workspace map. The source applies a fixed push path and treats the part as released and pushed by the blade. It does not solve adhesion, contact dynamics, or tray collection. Tool clearance covers the modeled blade, holder, and shaft against the bed; it does not constitute whole-assembly collision validation. The CAD crop is aligned to the model rectangle for orientation only.

## Jacobian and torque metrics

For task coordinates `[x, y, z, pitch]`, the fourth row of the Jacobian is multiplied by a fixed characteristic length of 0.4 m before computing singular values. For a given passing path, the metric is the smallest singular value of the scaled matrix over all its time samples. A reported design value is the minimum across all its passing paths. The simulation uses 0.035 m as the cutoff. The characteristic length remains fixed across the sweep so the results are compared on the same scale.

Contact torque uses the translational Jacobian transpose and the assumed point force. The force scenarios are 0 N on approach/return, 15 N forward and 6 N up on detach, and 5 N forward on push. The reference torque limits are [9, 24, 9, 8] N·m. The plotted fraction is the highest absolute torque divided by the corresponding joint limit across all joints, sampled times, and passing paths. Link and tool masses, gravity, inertia, and motor selection are outside this calculation.

The [numerical checks](../results/design-sweep/VALIDATION.txt) include a 10 ms resampling of 45 cases with the same pass/fail classifications as the 40 ms study.
