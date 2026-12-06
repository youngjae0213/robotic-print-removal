"""Render presentation figures and compute failure tables from the MATLAB CSVs."""
from pathlib import Path
from collections import Counter
import csv
import argparse

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
from matplotlib.lines import Line2D
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--data", type=Path, default=ROOT / "results/baseline")
args = parser.parse_args()
DATA = args.data
FIG = DATA / "figures"
FIG.mkdir(exist_ok=True)
INK, MUTED = "#172b3d", "#425973"
TEAL, COPPER, BLUE, GREY = "#087e73", "#b94431", "#30619c", "#778391"
GRID, CREAM = "#dbe5ec", "#fff0eb"
plt.rcParams.update({
    "font.family": "DejaVu Sans", "font.size": 10, "text.color": INK,
    "axes.labelcolor": INK, "axes.titlecolor": INK, "axes.edgecolor": "#a6b6c4",
    "axes.spines.top": False, "axes.spines.right": False,
    "xtick.color": MUTED, "ytick.color": MUTED, "axes.axisbelow": True,
    "savefig.facecolor": "white", "svg.fonttype": "none",
})


def read(name):
    return np.atleast_1d(np.genfromtxt(DATA / name, delimiter=",", names=True))


def save(fig, name):
    fig.savefig(FIG / f"{name}.png", dpi=200)
    fig.savefig(FIG / f"{name}.svg")
    svg = FIG / f"{name}.svg"
    svg.write_bytes(b"\n".join(line.rstrip() for line in svg.read_bytes().splitlines()) + b"\n")
    plt.close(fig)


def title(fig, heading, sub, foot=None):
    fig.text(.075, .938, heading, fontsize=19, weight="bold")
    fig.text(.075, .878, sub, fontsize=10, color=MUTED)
    if foot:
        fig.text(.075, .025, foot, fontsize=8.6, color=MUTED)


def grid(ax):
    ax.grid(axis="y", color=GRID, lw=.8)


def legend(fig, handles, labels):
    fig.legend(handles, labels, loc="upper right", bbox_to_anchor=(.95, .847),
               frameon=False, ncol=len(labels), fontsize=8.8)


fixed = read("center_fixed.csv")
stage = read("center_stage.csv")
beds = read("bed_grid.csv")
bed_model = np.loadtxt(DATA / "bed_extent.csv", delimiter=",", skiprows=1)
xmin, xmax, ymin, ymax = bed_model * 1000
phases = {1: "Approach", 2: "Detach", 3: "Push-off", 4: "Return"}
reason = {1: "Unreachable / IK", 2: "Joint angle limit", 4: "Bed clearance",
          8: "Singularity margin", 16: "Joint speed limit", 32: "Contact torque limit",
          64: "Outlet / corridor", 128: "Required contact missing"}

nominal = np.rad2deg(stage["pitch_rad"][0])
fixed_pitch = np.rad2deg(fixed["pitch_rad"][0])
fixed_label = f"Fixed {fixed_pitch:.2g}° reference"
fixed_note = " The fixed reference violates a modeled check." if np.any(fixed["bitmask"]) else ""

if (DATA / "entry_pitch_sweep.csv").exists():
    sweep = read("entry_pitch_sweep.csv")
    # First failure is counted once per run by phase. A reason bit can co-occur.
    per_angle = []
    stage_counts, reason_counts = Counter(), Counter()
    for row in sweep:
        bits = [int(row[f"first_flag_grid_{i}"]) for i in range(1, 10)]
        stages = [int(row[f"first_stage_grid_{i}"]) for i in range(1, 10)]
        count = Counter(stages)
        assert count[0] == row["full_cycles_passed_of_9"]
        stage_counts.update(n for n in stages if n)
        for flag in bits:
            reason_counts.update(bit for bit in reason if flag & bit)
        per_angle.append([row["entry_pitch_deg"], count[0], 9-count[0], *(count[p] for p in phases)])
    with (DATA / "failure_by_pitch.csv").open("w", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["entry_pitch_deg", "pass", "fail", "approach", "detach", "push_off", "return"])
        for row in per_angle:
            writer.writerow([f"{row[0]:.10g}", *row[1:]])

    n_tests = len(sweep) * 9
    n_failed = sum(stage_counts.values())
    nom = int(np.argmin(abs(sweep["entry_pitch_deg"] - nominal)))
    criterion = ["# Entry-pitch sweep: first-failure statistics", "",
                 f"**{n_tests} simulated runs:** {len(sweep)} entry pitches × 9 starting locations. "
                 f"**{n_tests-n_failed} passed; {n_failed} failed.** Counts are angle–location trials, not unique bed locations. "
                 "Lift and push-off settings were held fixed.", "",
                 "| First failed phase | Runs | Share of failed runs |",
                 "|---|---:|---:|"]
    for i, text in phases.items():
        count = stage_counts[i]
        criterion.append(f"| {text} | {count} | {(count/n_failed if n_failed else 0):.1%} |")
    criterion += ["", "| First-failure reason | Runs with reason |", "|---|---:|"]
    for bit, count in reason_counts.most_common():
        criterion.append(f"| {reason[bit]} | {count} |")
    criterion += ["", "Phase is counted once per run. If several reason bits are set at the first failed sample, each reason is counted once.", "",
                  "## By entry pitch", "",
                  "| Entry pitch (°) | Pass / 9 | Fail | Approach | Detach | Push-off | Return |", "|---:|---:|---:|---:|---:|---:|---:|"]
    for a, *v in per_angle:
        criterion.append(f"| {a:.2f} | "+ " | ".join(map(str, v))+" |")
    ids = [str(i) for i in range(1,10) if sweep[nom][f"first_flag_grid_{i}"] == 0]
    criterion += ["", f"At the nearest tested pitch to nominal ({sweep[nom]['entry_pitch_deg']:.2f}°), "
                  f"the passing locations are {', '.join(ids) if ids else 'none'}, "
                  "numbered in increasing X, then increasing Y. This is feasibility under the modeled checks."]
    (DATA / "Failure_Summary.md").write_text("\n".join(criterion)+"\n", encoding="utf-8")

    fig, ax = plt.subplots(figsize=(8.4, 4.65))
    fig.subplots_adjust(left=.095, right=.958, bottom=.188, top=.78)
    theta, count = sweep["entry_pitch_deg"], sweep["full_cycles_passed_of_9"]
    ax.plot(theta, count, color=TEAL, alpha=.5, lw=1.6)
    ax.scatter(theta,count,s=34,color=TEAL,zorder=3)
    ax.scatter(theta[nom],count[nom],s=100,facecolor="white",edgecolor=TEAL,lw=2,zorder=4)
    ax.annotate(f"Nominal {theta[nom]:.2f}°   •   {int(count[nom])} / 9", (theta[nom],count[nom]), (-28,5.6),
                color=TEAL, fontsize=10, weight="bold",
                arrowprops={"arrowstyle":"-", "lw":1.1,"color":TEAL})
    ax.set(xlim=(-42,2),ylim=(-.4,9.45),yticks=range(10),
           xlabel="Entry pitch (°)",ylabel="Grid locations passing (out of 9)")
    grid(ax)
    title(fig,"Passing locations vs. entry pitch",
          "1 in J1 spacing · 200/200 mm links · Lift and push-off settings held constant",
          "J1 spacing is the distance from the robot arm’s base housing to the 3D printer body.")
    save(fig,"01_pass_count_vs_entry_pitch")

# Independent, readable figures per physical quantity with a small panel per joint.
for order, stem, heading, quantity, pre, suffix, mult in [
    (2,"joint_position","Joint position","Angle (°)","q","_rad",180/np.pi),
    (3,"joint_speed","Joint velocity","Velocity (°/s)","dq","_rad_s",180/np.pi),
    (4,"joint_torque","Joint torque from the assumed contact force","Torque (N·m)","tau","_Nm",1)]:
    fig,axs=plt.subplots(2,2,figsize=(8.8,5.65),sharex=True)
    fig.subplots_adjust(left=.12,right=.95,top=.75,bottom=.15,wspace=.30,hspace=.45)
    for i,ax in enumerate(axs.flat,1):
        fld=f"{pre}{i}{suffix}"
        ref,=ax.plot(fixed["time_s"],fixed[fld]*mult,"--",color=GREY,lw=1.45)
        run,=ax.plot(stage["time_s"],stage[fld]*mult,color=TEAL,lw=1.85)
        ax.axhline(0,color=GRID,lw=.7)
        ax.set(title=f"J{i}",ylabel=quantity,xlim=(0,stage["time_s"][-1]))
        ax.title.set_ha("left"); ax.title.set_x(0); grid(ax)
    for ax in axs[-1]: ax.set_xlabel("Time (s)")
    note = ("Torques omit gravity and inertia." if order==4 else "Curves show the commanded model motion.") + fixed_note
    title(fig,heading,"Center grid location",note)
    legend(fig,[run,ref],["Staged",fixed_label])
    save(fig,f"{order:02d}_{stem}")

fig,axs=plt.subplots(2,1,figsize=(8.8,5.8),sharex=True)
fig.subplots_adjust(left=.12,right=.95,top=.75,bottom=.15,hspace=.55)
for ax,row,name in zip(axs,[fixed,stage],[fixed_label,"Staged pitch"]):
    ax.axhspan(-18,0,color=CREAM)
    ax.axhline(0,color=COPPER,lw=1)
    lines=[]
    for fld,lbl,cl in [("blade_gap_m","Blade",BLUE),("holder_gap_m","Holder","#774992"),("shaft_gap_m","Shaft",TEAL)]:
        val=np.where(np.isfinite(row[fld]),1000*row[fld],np.nan)
        line,=ax.plot(row["time_s"],val,color=cl,label=lbl,lw=1.65)
        lines.append(line)
    ax.set(title=name,ylabel="Gap (mm)",ylim=(-18,91),xlim=(0,stage["time_s"][-1]))
    ax.title.set_ha("left"); ax.title.set_x(0); grid(ax)
axs[-1].set_xlabel("Time (s)")
title(fig,"Tool–bed clearance","Center grid location. A negative gap indicates interference.",
      "A line can disappear when its component is beyond the bed footprint.")
legend(fig,lines,["Blade","Holder","Forward shaft"])
save(fig,"05_tool_bed_clearance")

fig,ax=plt.subplots(figsize=(8.4,4.65))
fig.subplots_adjust(left=.11,right=.95,top=.75,bottom=.18)
for row,style,col in [(fixed,"--",GREY),(stage,"-",TEAL)]:
    ax.plot(row["time_s"],np.rad2deg(row["pitch_rad"]),style,color=col,lw=1.8)
ax.set(xlabel="Time (s)",ylabel="Tool pitch (°)",xlim=(0,stage["time_s"][-1]),ylim=(-18.5,13.5))
grid(ax)
title(fig,"Tool pitch over the cycle","Center grid location  /  Positive pitch points the tip upward")
legend(fig,ax.lines[::-1],["Staged",fixed_label])
save(fig,"06_tool_pitch")

fig=plt.figure(figsize=(10.3,5.9))
ref=fig.add_axes([.07,.30,.24,.42]);ref.imshow(plt.imread(ROOT/"assets/cad_assembly_reference.jpg"));ref.axis("off")
fig.text(.19,.265,"CAD orientation reference",ha="center",fontsize=9,weight="bold")
fig.text(.19,.231,"Robot is on the low-X side",ha="center",fontsize=8.5,color=MUTED)
ax=fig.add_axes([.46,.205,.44,.57])
ax.imshow(plt.imread(ROOT/"assets/cad_bed_registered.png"),extent=(xmin,xmax,ymin,ymax),
          origin="upper",aspect="equal",zorder=0)
ax.add_patch(Rectangle((xmin,ymin),xmax-xmin,ymax-ymin,fill=False,ls=(0,(4,2)),lw=1.0,edgecolor="#657a8f",zorder=1))
ax.plot([xmax,xmax],[ymin,ymax],color=BLUE,lw=2.4,zorder=2)
ax.annotate("Outlet (+X)",xy=(xmax,ymax-7),xytext=(xmax-5,ymax+18),color=BLUE,ha="right",fontsize=9,weight="bold",
            arrowprops={"arrowstyle":"-","color":BLUE,"lw":1})
ax.annotate("Robot-side edge",xy=(xmin,ymax-13),xytext=(xmin+8,ymax+18),ha="left",va="baseline",
            fontsize=9,weight="bold",color=BLUE,arrowprops={"arrowstyle":"-|>","color":BLUE,"lw":1.1})
def route(rows,col,ls,width):
    x,y=1000*rows["x_m"],1000*rows["y_m"]
    ax.plot(x,y,ls,color=col,lw=width,zorder=3)
    j=max(0,len(x)-14)
    ax.annotate("",xy=(x[-1],y[-1]),xytext=(x[j],y[j]),
                arrowprops={"arrowstyle":"-|>","color":col,"lw":width},zorder=4)
route(stage[stage["leg"]<=4],BLUE,"--",1.65)
route(stage[stage["leg"]==8],TEAL,"-",2.1)
for i,r in enumerate(beds,1):
    x,y=r["x_m"]*1000,r["y_m"]*1000
    ok=bool(r["stage_ok"]); col=TEAL if ok else COPPER
    ax.scatter([x],[y],s=138,c="white",marker="o" if ok else "D",edgecolors=col,linewidth=1.75,zorder=5)
    ax.text(x,y,str(i),ha="center",va="center",color=col,weight="bold",fontsize=9,zorder=6)
ax.set(xlim=(xmin-7,xmax+28),ylim=(ymin-12,ymax+29),
       xlabel="Bed X (mm)  ·  positive toward outlet",ylabel="Bed Y (mm)")
handles=[Line2D([],[],marker=m,color="none",markeredgecolor=c,markerfacecolor="white",markeredgewidth=1.6) for c,m in ((TEAL,"o"),(COPPER,"D"))]
handles += [Line2D([],[],ls=l,color=c,lw=1.6) for l,c in (("--",BLUE),("-",TEAL))]
fig.legend(handles,["Pass","Fail","Center entry","Center push-off"],ncol=4,loc="lower center",
           bbox_to_anchor=(.673,.070),frameon=False,fontsize=8.2,columnspacing=1.3)
title(fig,"Bed grid on the CAD build plate",f"Nominal staged entry pitch {nominal:.2f}°  /  {int(beds['stage_ok'].sum())} of {len(beds)} locations pass",
      "CAD image is aligned to the rectangular model extent for context. Locations and arrows use the model coordinates.")
save(fig,"07_bed_grid_on_cad")
