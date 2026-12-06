# Link and pitch sweep at 5 in J1 spacing

J1 spacing is the distance from the robot arm’s base housing to the 3D printer body.

252 designs, 2268 angle–link-pair–location runs, 846 passes and 1422 first failures.

| Case | Entry pitch (deg) | L23/L34 (mm) | Pass / 9 | Min scaled sigma (m) | Max torque / limit |
|---|---:|---:|---:|---:|---:|
| 1 in J1 spacing · 200/200 mm links | -14.54 | 200/200 | 4 | 0.0394 | 45.5% |
| 5 in J1 spacing · 200/200 mm links | -14.54 | 200/200 | 0 | — | — |
| 5 in J1 spacing · shortest links at best coverage | -14.54 | 250/250 | 6 | 0.0448 | 55.1% |
| 5 in J1 spacing · highest minimum singular value | -25.00 | 325/325 | 6 | 0.0905 | 70.4% |
| 5 in J1 spacing · lowest torque fraction | -14.04 | 300/200 | 6 | 0.0434 | 45.3% |
| 5 in J1 spacing · lowest torque fraction at nominal pitch | -14.54 | 300/200 | 6 | 0.0434 | 45.4% |

## First failed phase

| Phase | Trials |
|---|---:|
| Approach | 511 |
| Detach | 28 |
| Push-off | 883 |
| Return | 0 |

| First failure bit | Trials carrying bit |
|---|---:|
| Outlet corridor | 573 |
| Tool–bed clearance | 426 |
| Joint speed limit | 220 |
| Singularity margin | 161 |
| Joint angle limit | 62 |

Multiple first-failure bits can be set for the same run. Torque and singularity metrics in the comparison use only passing trajectories.
The fixed straight push corridor is checked separately from the ability of the arm to follow the path.
