# Run and modify the MATLAB model

On the [repository page](../), choose **Code → Download ZIP** and extract the entire repository, or clone it with Git. In MATLAB, set **Current Folder** to the project root, where you can see `README.md`, `matlab/`, and `assets/`. Paste the commands below into the **MATLAB Command Window** and press Enter. The SolidWorks assembly is not needed. The archived numerical runs used GNU Octave 9.4; MATLAB also saves editable `.fig` files.

## 1. Load the baseline and run it

```matlab
addpath('matlab');
c = g03_config();
out = fullfile(pwd,'local-runs','baseline-1in');
g03_run(true, out, c);
```

`g03_config()` loads the default 1 in J1 spacing and 200/200 mm links into the workspace variable `c`. It does not simulate motion. `g03_run(true, out, c)` runs the fixed and staged pitch cases at the nine bed locations, reports the results, and opens plots. Use `g03_run(false, out, c)` to write CSVs without opening or exporting figures. To make figures later from an existing run, use `g03_export_figures(out, true)`.

| What to look at | Where to find it after the baseline run |
|---|---|
| Pass counts | Command Window; the staged baseline should report `4/9 sampled locations, center pass=1` |
| Which locations passed | `local-runs/baseline-1in/bed_grid.csv`; check `stage_ok` |
| Center pose, joint angles, speed, clearance, and torque | `local-runs/baseline-1in/center_stage.csv` |
| Plots | `local-runs/baseline-1in/matlab_figures/` with `true`; MATLAB exports PNG and FIG |

If MATLAB reports an unrecognized project function, run `pwd` to check the current folder and then run `addpath('matlab')` again. You can run `g03_verify` to check the archived baseline model. Run it with the published defaults, since some assertions are specific to that configuration.

## 2. Change parameters and run a new case

For a one-off experiment, change `c` in the Command Window after loading a configuration. For permanent defaults, edit [`matlab/g03_config.m`](../matlab/g03_config.m), save it, then call `c = g03_config()` again so the workspace picks up the changes. Inside the file the configuration is named `cfg`; the examples call the returned value `c`.

| To change | Set this before calling `g03_run` | Meaning |
|---|---|---|
| Printer placement | `c = g03_config_layout(5);` | Set J1 spacing to 5 in, or supply another value in inches. Call this **before** applying other changes; it loads a fresh configuration. |
| Link lengths | `c.link = [0.250, 0.250];` | J2–J3 and J3–J4 axis-to-axis lengths, in meters. |
| Entry pitch only | `c.pitchStages(1) = deg2rad(-17);` | Changes entry while leaving lift and push-off as configured. Negative pitch lowers the tip. |
| Lift or push-off pitch | `c.pitchStages(2)` or `c.pitchStages(3)` | Angles are in radians; use `deg2rad(...)` for degree inputs. Recheck tool clearance if you change either angle. |
| Part size or push distance | `c.partXY`, `c.stroke`, `c.outletExtra` | Model footprint and travel distances, in meters. |
| Joint limits and speed limits | `c.qMin`, `c.qMax`, `c.qSpeedMax` | Angles in radians and speeds in rad/s. Each vector is ordered J1 through J4. |
| Contact loads and torque limits | `c.stageForce`, `c.torqueMax` | Assumed contact forces in N and reference limits in N·m. Gravity and inertia are outside this calculation. |
| Time resolution | `c.dt = 0.01;` | Maximum time sample step, in seconds. |

For example, reproduce the 5 in layout with 250/250 mm links and the published staged pitches:

```matlab
c = g03_config_layout(5);
c.link = [0.250, 0.250];
out5 = fullfile(pwd,'local-runs','5in-250-250');
g03_run(true, out5, c);                          % Expected: staged 6/9, center passes
```

For an entry-angle experiment, start from that same layout, change only entry pitch, and write to a new folder:

```matlab
c.pitchStages(1) = deg2rad(-17);
g03_run(false, fullfile(pwd,'local-runs','5in-250-250-entry-17deg'), c);
```

To change the bed bounds, tool geometry, or offsets, see the comments in `g03_config.m`. When editing link defaults and comparing singular values across runs, keep the same `scaleLength` so the comparison uses the same Jacobian scaling. The published sweep uses 0.4 m.

## 3. Run a sweep

For the **entry pitch sweep**, first generate the bed grid for the same configuration and output folder. Then run the sweep and export its figures:

```matlab
c = g03_config();
out = fullfile(pwd,'local-runs','baseline-1in');
g03_run(false, out, c);
g03_sweep_entry(out, c);                         % Writes entry_pitch_sweep.csv
g03_export_figures(out, false);                  % Saves figures without showing them
```

For an **entry pitch and link-length sweep**, supply lists of pitches in degrees, link lengths in millimeters, spacing in inches, and a time step in seconds. The function builds its own grid; it does not need a prior `g03_run`.

```matlab
out = fullfile(pwd,'local-runs','custom-sweep');
g03_sweep_design(out, [-20,-15], [250,275], [225,250], 5, 0.04);
g03_plot_design_sweep(out, false);
```

This example writes `trials.csv` with 72 rows (2 pitches × 2 upper-arm lengths × 2 forearm lengths × 9 bed locations), plus figures under `matlab_figures/`. For the full published set of 252 designs, run:

```matlab
out = fullfile(pwd,'local-runs','full-5in-sweep');
g03_sweep_design(out);
g03_plot_design_sweep(out, false);
```

## 4. Regenerate the GitHub presentation files

The examples above write to `local-runs/`, leaving the tracked results available for comparison. To recreate the published CSVs and presentation figures, run the following commands in a separate checkout from its project root. These commands write to `results/`.

```matlab
addpath('matlab');
g03_verify;
g03_run(false);
g03_sweep_entry;
g03_sweep_design;

sweepDir = fullfile('results','design-sweep');
c = g03_config_layout(5);
c.link = [0.250, 0.250];
g03_run(false, fullfile(sweepDir,'representative'), c);

scratchDir = tempname;
c = g03_config();
nominal = c.pitchStages(1) * 180 / pi;
g03_sweep_design(scratchDir, nominal, 200, 200, 1, 0.04);
copyfile(fullfile(scratchDir,'trials.csv'), fullfile(sweepDir,'references.csv'));
```

Python is only needed to regenerate the PNG and SVG presentation figures and summary files. In a **terminal** at the project root, run:

```sh
python -m pip install -r requirements.txt
python scripts/render_results.py
python scripts/render_design_sweep.py
python scripts/render_results.py --data results/design-sweep/representative
```

The Python design-sweep renderer expects the full published 5 in sweep, its 1 in reference rows, and the matching center trajectories. For a custom sweep, use `g03_plot_design_sweep` in MATLAB. The five designs used for the optional 10 ms comparison are listed in [fine_check_10ms.csv](../results/design-sweep/fine_check_10ms.csv). See the [CSV field guide](data-dictionary.md) for output columns.
