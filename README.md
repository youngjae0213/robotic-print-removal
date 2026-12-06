# Robotic print removal

A four-joint robot uses a scraper to remove a printed part from a parked build plate and push it toward a collection outlet. This project uses a SolidWorks reference assembly and a MATLAB kinematic model to ask: **How do printer placement, scraper entry pitch, and arm link lengths affect the number of locations the robot can service?**

**Key result:** At the same −14.54° entry pitch, the 200/200 mm links pass **4 of 9** test locations at 1 in J1 spacing and **0 of 9** at 5 in. At 5 in, changing to 250/250 mm links restores coverage to **6 of 9**.

**J1 spacing** is short for **J1-to-printer spacing**: the nominal SolidWorks distance-mate setting between the robot's Joint 1 base and the printer references. Changing it from 1 to 5 in moves the printer 101.6 mm along model +X. Link pairs are listed in **J2–J3 / J3–J4** order. A location passes when the full simulated cycle passes the modeled checks.

## 1. The removal cycle

<img src="assets/cad_assembly_reference.jpg" alt="SolidWorks reference view of the scraper arm beside the 3D printer" width="480">

The arm approaches from the low-X side, touches down before the part, and inserts the scraper under its edge. It then lifts, lowers to a push pose, and pushes the released part past the +X bed edge before retracting. The model assumes the part releases and follows the push; it checks the arm and tool motion through that cycle.

## 2. Choose an entry pitch at 1 in J1 spacing

The tip is meant to touch the bed during insertion. The rest of the tool needs room. With the 200/200 mm links, the four best-covered locations still pass at the simulated shaft-contact boundary (about −14.04°). At −14.00°, none pass. The selected −14.54° entry adds about **0.34 mm** of modeled shaft clearance at the center during insertion. Lift and push settings were held fixed during the sweep.

![Pass count versus entry pitch for the 200/200 mm links](results/baseline/figures/01_pass_count_vs_entry_pitch.png)

[Pitch sweep CSV](results/baseline/entry_pitch_sweep.csv) · [First-failure report](results/baseline/Failure_Summary.md) · [Tool clearance plot](results/baseline/figures/05_tool_bed_clearance.png)

## 3. Compare the two printer placements

The nine start points stay fixed relative to the plate. Moving the printer moves all nine points in the robot's coordinate system. The arrows show the scraper's entry and push directions for the center location in the passing cases.

![CAD bed comparison for 1 in with 200/200 mm links, 5 in with 200/200 mm links, and 5 in with 250/250 mm links](results/design-sweep/figures/04_cad_grid_layout_comparison.png)

| J1 spacing | J2–J3 / J3–J4 | Passing locations | IDs |
|---|---:|---:|---|
| 1 in | 200 / 200 mm | 4 / 9 | 5, 6, 8, 9 |
| 5 in | 200 / 200 mm | 0 / 9 | — |
| 5 in | 250 / 250 mm | 6 / 9 | 4–9 |

## 4. Explain the limit at 5 in J1 spacing

The full sweep tested **7 entry pitches × 6 upper-arm lengths × 6 forearm lengths**, or **252 designs and 2,268 cycles**. The 200/200 mm links never passed a location at 5 in. The best combinations reached 6/9. Locations 1–3 fall outside the model's straight push corridor, so changing the links alone cannot recover them. Across all runs, push-off was the most common first failed phase (883), followed by approach (511) and detach (28). The phase counts include all parameter combinations.

[Link and pitch heatmaps](results/design-sweep/figures/01_three_variable_heatmaps.png) · [Coverage by pitch](results/design-sweep/figures/02_pitch_coverage_envelope.png) · [Failure statistics](results/design-sweep/Design_Results.md) · [Full trial CSV](results/design-sweep/trials.csv)

## 5. Compare designs that all reach 6/9

| Links (mm) | Entry pitch | Minimum scaled singular value | Peak contact torque / joint limit | Why compare it? |
|---|---:|---:|---:|---|
| **250 / 250** | −14.54° | 0.0448 m | 55.1% | Symmetric pair, tied for the shortest total length that reaches 6/9 |
| 300 / 200 | −14.54° | 0.0434 m | 45.4% | Lower contact torque at the same entry pitch and total length |
| 325 / 325 | −25.00° | 0.0905 m | 70.4% | Highest minimum singular value in the sweep |

A larger minimum singular value means the sampled path stays farther from a loss of controllable motion in the scaled task coordinates. The reported value is the worst over passing paths only. The torque fraction uses assumed contact forces and reference joint limits. The plot also marks the overall lowest-torque 6/9 case: **300/200 mm at −14.04°**, with **45.3%** near the shaft-contact boundary.

![Link length, contact torque, and singularity trade-offs among the 6-of-9 designs](results/design-sweep/figures/03_length_torque_singularity_tradeoffs.png)

**Suggested next test:** Use 250/250 mm at −14.54° as the symmetric 5 in reference. Compare it with 300/200 mm at the same pitch if the contact torque budget matters. To attempt the last three locations, change the push path or outlet placement. Before making hardware claims, measure the release force and check full-assembly clearance, gravity, inertia, and collection behavior.

## Download and reproduce

| Group | Individual files |
|---|---|
| 1 in baseline | [All figures (PNG and SVG)](results/baseline/figures) · [Bed grid CSV](results/baseline/bed_grid.csv) · [Center trajectory CSV](results/baseline/center_stage.csv) · [Pitch statistics CSV](results/baseline/failure_by_pitch.csv) |
| 5 in design sweep | [All figures (PNG and SVG)](results/design-sweep/figures) · [All trials CSV](results/design-sweep/trials.csv) · [Design summary CSV](results/design-sweep/design_summary.csv) · [Representative designs CSV](results/design-sweep/representative_designs.csv) |
| 5 in, 250/250 mm | [Individual cycle figures](results/design-sweep/representative/figures) · [Bed grid CSV](results/design-sweep/representative/bed_grid.csv) · [Center trajectory CSV](results/design-sweep/representative/center_stage.csv) |
| Source and documentation | [MATLAB source](matlab) · [Python rendering scripts](scripts) · [CAD references](assets) · [Methodology](docs/methodology.md) · [Reproduction steps](docs/reproduce.md) · [CSV field guide](docs/data-dictionary.md) |

On GitHub, open a file and select **Download raw file** to download it individually. Use PNGs directly in slides or SVGs for vector editing. The presentation order is **mechanism → entry pitch → spacing comparison → coverage limit → design trade-off and next test**.
