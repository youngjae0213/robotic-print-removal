# Reproduce the results

Run MATLAB from the repository root. The archived numerical runs used GNU Octave 9.4. MATLAB can also save separate native `.fig` files through the plotting functions.

```matlab
addpath('matlab');
g03_verify;

% 1 in J1 spacing, 200/200 mm
g03_run(false);
g03_sweep_entry;

% 5 in J1 spacing, full factorial sweep
g03_sweep_design;

% 5 in J1 spacing, representative 250/250 mm cycle
c = g03_config_layout(5);
c.link = [0.250, 0.250];
g03_run(false, fullfile('results','design-sweep','representative'), c);
```

The 1 in reference rows used in the 5 in comparison are saved in `results/design-sweep/references.csv`. To regenerate the 1 in reference, run the following from the same MATLAB session:

```matlab
sweepDir = fullfile('results','design-sweep');
scratchDir = tempname;
c = g03_config();
nominal = c.pitchStages(1) * 180 / pi;
g03_sweep_design(scratchDir, nominal, 200, 200, 1, 0.04);
copyfile(fullfile(scratchDir,'trials.csv'), fullfile(sweepDir,'references.csv'));
```

The exact five design combinations for the 10 ms check are listed in [fine_check_10ms.csv](../results/design-sweep/fine_check_10ms.csv). To run a new sweep without overwriting the published data:

```matlab
customDir = fullfile(tempdir,'print-removal-sweep');
g03_sweep_design(customDir, [-20,-15], [250,275], [225,250], 5, 0.04);
g03_plot_design_sweep(customDir, false);
```

Run the presentation renderers from a shell to update the committed PNG, SVG, and summary files. The design-sweep renderer expects the full archived 5 in study and matching baseline and representative CSVs.

```sh
python -m pip install -r requirements.txt
python scripts/render_results.py
python scripts/render_design_sweep.py
python scripts/render_results.py --data results/design-sweep/representative
```

Call `g03_export_figures([], false)` or `g03_plot_design_sweep([], false)` in MATLAB to export the native figures using the default paths.
