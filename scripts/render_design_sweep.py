"""Summarize the 5-inch factorial sweep and render PNG/SVG figures."""
from collections import Counter, defaultdict
import csv
from pathlib import Path
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import BoundaryNorm, ListedColormap
from matplotlib.lines import Line2D
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / "results/design-sweep"
FIG = OUT / "figures"
FIG.mkdir(parents=True,exist_ok=True)

def read(name):
    return np.atleast_1d(np.genfromtxt(OUT / name,delimiter=",",names=True))

data = read("trials.csv")
ref = read("references.csv")  # one-inch reference only
assert np.unique(data["mate_in"]).tolist()==[5]
assert np.unique(ref["mate_in"]).tolist()==[1]
NOM = -14.5362434679
ANGLES = np.unique(data["entry_pitch_deg"])
NOM = float(ANGLES[np.argmin(abs(ANGLES-NOM))])
L23,L34 = (np.unique(data[k]) for k in ("L23_mm","L34_mm"))
grouped = defaultdict(list)
for u in data:
    grouped[float(u["entry_pitch_deg"]),int(u["L23_mm"]),int(u["L34_mm"])].append(u)
assert len(grouped)==len(ANGLES)*len(L23)*len(L34)
assert all(sorted(int(r["grid_id"]) for r in v)==list(range(1,10)) for v in grouped.values())

PHASE = {1:"Approach",2:"Detach",3:"Push-off",4:"Return"}
REASON = {1:"Unreachable / IK",2:"Joint angle limit",4:"Tool–bed clearance",
          8:"Singularity margin",16:"Joint speed limit",32:"Assumed torque limit",
          64:"Outlet corridor",128:"Required contact"}
SHORT = {1:"IK",2:"Q",4:"GAP",8:"SIG",16:"SPD",32:"TQ",64:"OUT",128:"TIP"}

def summarize(rows):
    rows=np.array(rows)
    assert len(rows)==9
    passed=rows["pass"]==1
    passing=rows[passed]
    phase=Counter(int(i) for i in rows["first_failed_phase"] if i)
    reason=Counter(bit for i in rows["first_failure_bits"] for bit in REASON if int(i)&bit)
    p=tuple(int(i) for i in passing["grid_id"])
    torques=[float(np.max(passing[f"peak_abs_tau{i}_Nm"])) if p else np.nan for i in range(1,5)]
    return {
        "mate_in":float(rows[0]["mate_in"]),
        "entry_pitch_deg":float(rows[0]["entry_pitch_deg"]),
        "L23_mm":int(rows[0]["L23_mm"]),"L34_mm":int(rows[0]["L34_mm"]),
        "total_links_mm":int(rows[0]["L23_mm"]+rows[0]["L34_mm"]),
        "locations_pass":len(p),"passing_ids":" ".join(map(str,p)),
        "outlet_corridor_ok":int(rows["outlet_corridor_ok"].sum()),
        "min_wrist_reach_margin_all_mm":float(np.min(rows["wrist_reach_margin_mm"])),
        "min_scaled_sigma_passing_m":float(np.min(passing["min_scaled_sigma_m"])) if p else np.nan,
        "max_torque_fraction_passing":float(np.max(passing["max_torque_limit_fraction"])) if p else np.nan,
        "peak_contact_torque_passing_Nm":max(torques),
        **{f"peak_abs_tau{i}_passing_Nm":torques[i-1] for i in range(1,5)},
        **{f"first_phase_{i}":phase[i] for i in PHASE},
        **{f"first_reason_{i}":reason[i] for i in REASON},
    }

def write(name, rows):
    with (OUT/name).open("w",newline="",encoding="utf-8") as f:
        w=csv.DictWriter(f,list(rows[0]),lineterminator="\n")
        w.writeheader(); w.writerows(rows)

summary={k:summarize(grouped[k]) for k in sorted(grouped)}
all_summ=list(summary.values())
write("design_summary.csv",all_summ)
old1=summarize(ref); old5=summary[(NOM,200,200)]
maxpass=max(s["locations_pass"] for s in all_summ)
assert maxpass>0, "No feasible design to rank"
best=[k for k,v in summary.items() if v["locations_pass"]==maxpass]

S="min_scaled_sigma_passing_m"; T="max_torque_fraction_passing"
shortest=min(best,key=lambda k:(sum(k[1:]),abs(k[0]-NOM),-summary[k][S],summary[k][T],k))
margin=min(best,key=lambda k:(-summary[k][S],sum(k[1:]),abs(k[0]-NOM),summary[k][T],k))
effortNom=min((k for k in best if k[0]==NOM),key=lambda k:(summary[k][T],sum(k[1:]),-summary[k][S],k))
effort=min(best,key=lambda k:(summary[k][T],sum(k[1:]),abs(k[0]-NOM),-summary[k][S],k))
# Holding the entry pitch near nominal is the tie-breaker for the shortest design;
# margin and torque report alternative, explicit objectives.
pick=[("1 in J1 spacing · 200/200 mm links",old1),("5 in J1 spacing · 200/200 mm links",old5),
      ("5 in J1 spacing · shortest links at best coverage",summary[shortest]),("5 in J1 spacing · highest minimum singular value",summary[margin]),
      ("5 in J1 spacing · lowest torque fraction",summary[effort]),
      ("5 in J1 spacing · lowest torque fraction at nominal pitch",summary[effortNom])]
write("representative_designs.csv", [{"case":name,**v} for name,v in pick])
print("Shortest links / maximum singular value / lowest torque fraction:",shortest,margin,effort,"coverage",maxpass)
print("Outlets:",sorted(set(s["outlet_corridor_ok"] for s in all_summ)))
for name,v in pick:
    print(name,[(x,v[x]) for x in ("locations_pass","passing_ids",S,T,"peak_contact_torque_passing_Nm","min_wrist_reach_margin_all_mm")])

INK,MUTED,TEAL,RED,BLUE = "#142b3e","#50657a","#087e73","#ac4935","#326299"
GRID="#e0e9ef"
plt.rcParams.update({"font.family":"DejaVu Sans","font.size":10,"axes.spines.top":False,"axes.spines.right":False,
  "text.color":INK,"axes.labelcolor":INK,"axes.titlecolor":INK,"axes.edgecolor":"#a6b7c5",
  "xtick.color":MUTED,"ytick.color":MUTED,"axes.axisbelow":True,"svg.fonttype":"none"})

def head(fig,title,sub,foot=None):
    fig.text(.074,.955,title,fontsize=19,weight="bold",va="top")
    fig.text(.074,.895,sub,fontsize=10.2,color=MUTED,va="top")
    if foot:
        fig.text(.074,.027,foot,fontsize=8.5,color=MUTED,va="bottom")

def save(fig,name):
    fig.savefig(FIG/f"{name}.png",dpi=200,facecolor="white")
    fig.savefig(FIG/f"{name}.svg",facecolor="white")
    svg = FIG / f"{name}.svg"
    svg.write_bytes(b"\n".join(line.rstrip() for line in svg.read_bytes().splitlines()) + b"\n")
    plt.close(fig)

def grid(ax):
    ax.grid(axis="y",color=GRID,lw=.8)

# 1: pitch facets, two independent link lengths on the axes.
fig,axs=plt.subplots(2,4,figsize=(12.2,7.65),sharex=True,sharey=True)
fig.subplots_adjust(left=.085,right=.95,bottom=.14,top=.81,wspace=.20,hspace=.32)
palette=ListedColormap(["#f1f5f8","#dcebe9","#c7e2db","#9fd4c8","#70bdae",
                         "#4ba698","#288b80","#117467","#075b50","#03483f"])
norm=BoundaryNorm(np.arange(-.5,10),palette.N)
for i,(ax,pitch) in enumerate(zip(axs.flat,ANGLES)):
    C=np.array([[summary[(pitch,int(x),int(y))]["locations_pass"] for x in L23] for y in L34])
    mesh=ax.imshow(C,origin="lower",cmap=palette,norm=norm,aspect="equal",interpolation="nearest")
    for jj,ii in np.ndindex(C.shape):
        ax.text(ii,jj,str(C[jj,ii]),ha="center",va="center",
                color=INK if C[jj,ii]<5 else "white",fontsize=9.2)
    ax.set_title(f"{pitch:+.2f}°"+("  ·  nominal" if pitch==NOM else ""),fontsize=10.3,loc="left")
    ax.set(xticks=range(len(L23)),yticks=range(len(L34)))
    if i>=3:
        ax.tick_params(labelbottom=True)
        ax.set_xticklabels([str(int(x)) for x in L23],fontsize=7.5)
    if i%4==0:
        ax.set_yticklabels([str(int(x)) for x in L34],fontsize=8.5)
    ax.tick_params(length=0)
    if pitch==shortest[0]:
        i23=int(np.where(L23==shortest[1])[0][0]); i34=int(np.where(L34==shortest[2])[0][0])
        ax.add_patch(plt.Rectangle((i23-.48,i34-.48),.96,.96,fill=False,color="#f0ae4d",lw=2.2))
panel=axs.flat[-1];panel.axis("off")
cb=fig.colorbar(mesh,cax=panel.inset_axes([.08,.56,.82,.10]),orientation="horizontal",ticks=[0,3,6,9])
cb.outline.set_visible(False)
panel.text(.10,.79,"Locations passing (of 9)",transform=panel.transAxes,fontsize=9.2,weight="bold")
panel.text(.10,.25,f"Gold: {shortest[1]}/{shortest[2]} mm links\nat nominal entry pitch",transform=panel.transAxes,fontsize=8.8,color=MUTED)
fig.supxlabel("Joint 2–3 link length  L23 (mm)",x=.51,y=.092,fontsize=10.5)
fig.supylabel("Joint 3–4 link length  L34 (mm)",x=.022,y=.47,fontsize=10.5)
head(fig,"Pitch and link length at 5 in J1 spacing",
     f"{len(ANGLES)} pitches × {len(L23)} upper-arm lengths × {len(L34)} forearm lengths   /   Nine start locations per design",
     "Cells count complete cycles passing the modeled checks. Pitch is varied during entry only.")
save(fig,"01_three_variable_heatmaps")

fig,ax=plt.subplots(figsize=(8.85,4.8))
fig.subplots_adjust(left=.117,right=.95,bottom=.18,top=.78)
env=[max(s["locations_pass"] for k,s in summary.items() if k[0]==p) for p in ANGLES]
base=[summary[(p,200,200)]["locations_pass"] for p in ANGLES]
shortest_pair_coverage=[summary[(p,shortest[1],shortest[2])]["locations_pass"] for p in ANGLES]
ax.plot(ANGLES,env,"-o",lw=2.3,color=TEAL,label="Best across all link pairs")
if shortest_pair_coverage!=env:
    ax.plot(ANGLES,shortest_pair_coverage,"--^",lw=1.3,color=BLUE,label=f"{shortest[1]}/{shortest[2]} mm links")
ax.plot(ANGLES,base,":s",lw=1.5,color=RED,label="200/200 mm links")
ceil=int(old5["outlet_corridor_ok"])
ax.axhline(ceil,ls="--",lw=1.15,color="#7f8b97",label=f"Current path's outlet ceiling ({ceil}/9)")
ax.scatter([shortest[0]],[maxpass],s=100,facecolor="white",edgecolor=TEAL,lw=1.8,zorder=5)
ax.set(xlabel="Entry pitch (°)",ylabel="Passing locations (out of 9)",yticks=range(10),ylim=(-.35,9.4))
ax.legend(frameon=False,loc="best",fontsize=8.5);grid(ax)
head(fig,"Coverage vs. entry pitch at 5 in J1 spacing",
     "The 200/200 mm links are compared with the best link pair at each sampled angle.",
     "Outlet eligibility comes from the unchanged straight push path and is independent of link length.")
save(fig,"02_pitch_coverage_envelope")

fig,axs=plt.subplots(1,2,figsize=(11.55,5.05))
fig.subplots_adjust(left=.10,right=.947,bottom=.205,top=.762,wspace=.41)
coldata=[100*summary[k][T] for k in best]
ax=axs[0]
dot=ax.scatter([sum(k[1:]) for k in best],[summary[k][S] for k in best],
               c=coldata,cmap="viridis_r",s=32,alpha=.85)
ax.set(xlabel="Total length L23 + L34 (mm)",ylabel="Minimum scaled singular value (m)")
ax.axhline(.035,color="#a5aaae",ls="--",lw=1)
grid(ax)
cb=fig.colorbar(dot,ax=ax,pad=.02);cb.set_label("Peak torque / limit (%)");cb.outline.set_visible(False)
ax=axs[1]
ax.scatter(coldata,[summary[k][S] for k in best],s=31,c=TEAL,alpha=.4)
for k,mark,color in [(shortest,'D',RED),(margin,'^',BLUE),(effort,'s',TEAL)]:
    s=summary[k]
    label=f"{k[1]}/{k[2]} mm · {k[0]:.2f}°".replace("-", "−")
    ax.scatter(100*s[T],s[S],s=73,marker=mark,facecolor="white",edgecolor=color,lw=1.7,label=label,zorder=5)
ax.set(xlabel="Peak torque / corresponding limit (%)",ylabel="Minimum scaled singular value (m)")
ax.legend(frameon=False,fontsize=8,loc="best");grid(ax)
head(fig,"Trade-offs among best-coverage designs",
     f"Only designs passing {maxpass} of 9 locations are shown. Larger singular value and lower torque fraction are preferable.",
     "Computed on passing trajectories only. Contact-force torque excludes gravity, inertia and structural loading.")
save(fig,"03_length_torque_singularity_tradeoffs")

fig,axs=plt.subplots(1,3,figsize=(11.8,5.1),sharey=True)
fig.subplots_adjust(left=.079,right=.97,bottom=.235,top=.735,wspace=.25)
photo=plt.imread(ROOT/"assets/cad_bed_registered.png")
for i,(ax,rows,ttl) in enumerate(zip(axs,[ref,grouped[(NOM,200,200)],grouped[shortest]],
                      ["A   J1 spacing: 1 in\n200/200 mm links", "B   J1 spacing: 5 in\n200/200 mm links", "C   J1 spacing: 5 in\n250/250 mm links"])):
    rows=np.array(rows)
    start=238.49+(float(rows[0]["mate_in"])-1)*25.4; end=start+266.
    lo,hi=-103.9,152.1
    ax.imshow(photo,extent=(start,end,lo,hi),origin="upper",alpha=.76,zorder=0)
    ax.plot([end,end],[lo,hi],color=BLUE,lw=2)
    trackfile = (ROOT/"results/baseline/center_stage.csv" if i==0 else OUT/"representative/center_stage.csv")
    if i!=1 and trackfile.exists():
        route=np.genfromtxt(trackfile,delimiter=",",names=True)
        for ids,style,color in [(route["leg"]<=4,"--",BLUE),(route["leg"]==8,"-",TEAL)]:
            x,y=route["x_m"][ids]*1000,route["y_m"][ids]*1000
            ax.plot(x,y,style,lw=1.35,color=color,zorder=2)
            k=max(0,len(x)-13)
            ax.annotate("",xy=(x[-1],y[-1]),xytext=(x[k],y[k]),
                        arrowprops={"arrowstyle":"-|>","lw":1.1,"color":color},zorder=2)
    for r in rows:
        x,y=r["x_m"]*1000,r["y_m"]*1000; ok=bool(r["pass"]); colour=TEAL if ok else RED
        ax.scatter(x,y,s=114,marker="o" if ok else "D",c="white",edgecolors=colour,lw=1.4,zorder=3)
        ax.text(x,y,str(int(r["grid_id"])),ha="center",va="center",color=colour,fontsize=8.2,weight="bold",zorder=4)
    ax.annotate("Robot side",xy=(start,hi),xytext=(start+6,hi+21),ha="left",
                color=BLUE,fontsize=7.1,arrowprops={"arrowstyle":"-|>","color":BLUE,"lw":.8})
    ax.annotate("Outlet +X",xy=(end,hi),xytext=(end-7,hi+21),ha="right",
                color=BLUE,fontsize=7.1,arrowprops={"arrowstyle":"-|>","color":BLUE,"lw":.8})
    ax.set(title=ttl+f"  ({int(rows['pass'].sum())}/9)",xlabel="Model X (mm)",xlim=(start-6,end+22),ylim=(lo-7,hi+31))
axs[0].set_ylabel("Model Y (mm)")
handles=[Line2D([],[],marker=m,color="none",markeredgecolor=c,markerfacecolor="white",markeredgewidth=1.4) for c,m in ((TEAL,"o"),(RED,"D"))]
handles += [Line2D([],[],ls=l,color=c,lw=1.5) for l,c in (("--",BLUE),("-",TEAL))]
fig.legend(handles,["Pass","Fail","Center entry","Center push-off"],ncol=4,loc="lower center",bbox_to_anchor=(.52,.075),frameon=False,fontsize=8.5)
head(fig,"How robot-to-printer distance affects coverage",
     "J1 spacing is the distance from the robot arm’s base housing to the 3D printer body.",
     "At 5 in, the printer is 101.6 mm farther along +X. All cases use the same −14.54° entry pitch.")
save(fig,"04_cad_grid_layout_comparison")

fig,ax=plt.subplots(figsize=(8.85,4.9))
fig.subplots_adjust(left=.14,right=.95,bottom=.22,top=.76)
theta=ANGLES
counts=np.array([[sum(s[f"first_phase_{i}"] for k,s in summary.items() if k[0]==p)
                  for p in theta] for i in PHASE])
nb=len(L23)*len(L34)*9
pos=np.arange(len(theta));bot=np.zeros(len(theta))
for i,(name,color) in enumerate(zip(PHASE.values(),[RED,"#d49f55",BLUE,"#7b8392"])):
    ax.bar(pos,counts[i],bottom=bot,color=color,label=name)
    bot+=counts[i]
ax.bar(pos,nb-bot,bottom=bot,color=TEAL,label="Pass")
ax.set(xticks=pos,xticklabels=[f"{p:.2f}" for p in theta],xlabel="Entry pitch (°)",
       ylabel="Angle–link pair–location trials",ylim=(0,nb*1.06))
ax.legend(frameon=False,ncol=5,fontsize=8,loc="lower left",bbox_to_anchor=(0,1.01),borderaxespad=0);grid(ax)
head(fig,"First failures at 5 in J1 spacing",
     f"Each bar includes {nb} runs: all {len(L23)*len(L34)} link pairs at the 9 bed locations.",
     "A run is counted in its earliest failed phase, or as passing.")
save(fig,"05_first_failure_stage_by_pitch")
phase_rows=[]
for j,p in enumerate(ANGLES):
    subset=[s for s in all_summ if s["entry_pitch_deg"]==p]
    phase_rows.append({"entry_pitch_deg":p,"best_locations_pass":max(s["locations_pass"] for s in subset),
       "designs_at_max_coverage":sum(s["locations_pass"]==maxpass for s in subset),
       "passing_runs":int(nb-counts[:,j].sum()),**{f"first_phase_{i}":int(counts[i-1,j]) for i in PHASE}})
write("pitch_summary.csv",phase_rows)

n=len(data)
cpass=int(data["pass"].sum())
why=Counter(bit for i in data["first_failure_bits"] for bit in REASON if int(i)&bit)
lines=["# Link and pitch sweep at 5 in J1 spacing", "",
       "J1 spacing is the distance from the robot arm’s base housing to the 3D printer body.", "",
       f"{len(summary)} designs, {n} angle–link-pair–location runs, {cpass} passes and {n-cpass} first failures.", "",
       "| Case | Entry pitch (deg) | L23/L34 (mm) | Pass / 9 | Min scaled sigma (m) | Max torque / limit |",
       "|---|---:|---:|---:|---:|---:|"]
for name,s in pick:
    ss=f"{s[S]:.4f}" if np.isfinite(s[S]) else "—"
    tt=f"{s[T]:.1%}" if np.isfinite(s[T]) else "—"
    lines.append(f"| {name} | {s['entry_pitch_deg']:.2f} | {s['L23_mm']}/{s['L34_mm']} | {s['locations_pass']} | {ss} | {tt} |")
lines+=["","## First failed phase","","| Phase | Trials |","|---|---:|"]
lines.extend(f"| {PHASE[i]} | {int(counts[i-1].sum())} |" for i in PHASE)
lines+=["","| First failure bit | Trials carrying bit |","|---|---:|"]
lines.extend(f"| {REASON[b]} | {n} |" for b,n in why.most_common())
lines+=["","Multiple first-failure bits can be set for the same run. Torque and singularity metrics in the comparison use only passing trajectories.",
        "The fixed straight push corridor is checked separately from the ability of the arm to follow the path."]
(OUT/"Design_Results.md").write_text("\n".join(lines)+"\n",encoding="utf8")
