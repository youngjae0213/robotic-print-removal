# CSV field guide

| File | Row represents |
|---|---|
| `bed_extent.csv` | XY bed bounds in meters |
| `bed_grid.csv` | One test location, including fixed and staged pitch outcomes |
| `center_fixed.csv`, `center_stage.csv` | One time sample at the center, with requested and FK tip poses, joint angles, speed, load estimates, and clearance |
| `entry_pitch_sweep.csv` | One tested entry pitch with clearance at the center and first-failure flags for the whole grid |
| `failure_by_pitch.csv` | One tested entry pitch with counts of passes and earliest failed phases |
| `trials.csv`, `references.csv`, `fine_check_10ms.csv` | One cycle at a specific spacing, pitch, link pair, grid location, and time step |
| `design_summary.csv`, `representative_designs.csv` | A design aggregated over the nine test locations |
| `pitch_summary.csv` | A pitch aggregated over every link pair and location in the 5 in sweep |
| `animation_stage.csv` | Joint angles and time for the passing staged center cycle |
| `comsol_motion_*.csv` | Prescribed tool displacement and pitch for separate contact analysis; no COMSOL validation is reported |

The legacy field `mate_in` is **J1 spacing**, the distance from the robot arm’s base housing to the 3D printer body, in inches (SolidWorks setting). `L23_mm` and `L34_mm` are J2–J3 and J3–J4 lengths. `pass` and `outlet_corridor_ok` use 1 for true and 0 for false. `wrist_reach_margin_mm` is a planar reach diagnostic across path samples; a negative value means a requested wrist target falls outside the two-link reach interval. The status still comes from the full set of cycle checks. `NaN` marks a passing-only metric that is unavailable on a failed path.

| First failed phase | Code |
|---|---:|
| No failure | 0 |
| Approach | 1 |
| Detach | 2 |
| Push-off | 3 |
| Return | 4 |

| Failure reason | Bit |
|---|---:|
| IK or reach | 1 |
| Joint angle limit | 2 |
| Tool–bed clearance | 4 |
| Singularity margin | 8 |
| Joint speed limit | 16 |
| Assumed torque limit | 32 |
| Outlet corridor | 64 |
| Required contact | 128 |

The reason mask can combine bits. For example, 68 sets both the outlet corridor and clearance bits. Each failed trial is counted once by first phase; it can contribute multiple entries to the first-reason tally. Time-series `bitmask` reports the checks for that particular sample.
