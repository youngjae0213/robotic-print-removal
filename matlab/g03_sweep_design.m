function trials=g03_sweep_design(outDir,entryDeg,L23mm,L34mm,mateInches,dt)
% Sweep insertion pitch in degrees and two joint-center distances in mm.
% All other settings are fixed. Passing-only metrics are NaN for failures.
% Example: g03_sweep_design([],[-20,-15],[250,275],[225,250]);
if nargin<1 || isempty(outDir)
    outDir=fullfile(fileparts(fileparts(mfilename('fullpath'))),'results','design-sweep');
end
if nargin<5 || isempty(mateInches), mateInches=5; end
c0=g03_config_layout(mateInches);
if nargin<2 || isempty(entryDeg)
    entryDeg=[-25,-20,-17,c0.pitchStages(1)*180/pi,c0.pitchContactMax*180/pi,-13,-10];
end
if nargin<3 || isempty(L23mm), L23mm=200:25:325; end
if nargin<4 || isempty(L34mm), L34mm=200:25:325; end
if nargin>=6 && ~isempty(dt), c0.dt=dt; end
validateattributes(entryDeg,{'numeric'},{'vector','finite','real','nonempty','>=',-89,'<=',89});
validateattributes(L23mm,{'numeric'},{'vector','finite','real','nonempty','positive'});
validateattributes(L34mm,{'numeric'},{'vector','finite','real','nonempty','positive'});
validateattributes(c0.dt,{'numeric'},{'scalar','finite','real','positive'});
entryDeg=unique(entryDeg); L23mm=unique(L23mm); L34mm=unique(L34mm);
if ~exist(outDir,'dir'), mkdir(outDir); end
xy=g03_grid_locations(c0);
trials=nan(9*numel(entryDeg)*numel(L23mm)*numel(L34mm),24); n=0;
% Keep c.scaleLength = 0.4 m for comparable scaled singular values.
for a=reshape(entryDeg,1,[])
    c0.pitchStages(1)=a*pi/180;
    plans=cell(9,1);
    for g=1:9, plans{g}=g03_plan_cycle(xy(g,:),'stage',c0); end
    for L1=reshape(L23mm,1,[])
        for L2=reshape(L34mm,1,[])
            c=c0; c.link=[L1,L2]/1000;
            for g=1:9
                p=plans{g}; r=g03_cycle(xy(g,:),'stage',c,p);
                [rw,zw]=wristPlan(p.target,c);
                dd=hypot(rw,zw);
                reachMargin=min(min(sum(c.link)-dd,dd-abs(diff(c.link))));
                extra=nan(1,10);
                if r.pass
                    peak=max(abs(r.tauContact),[],1);
                    extra=[min(r.sigma),peak,max(peak./c.torqueMax), ...
                           max(abs(r.qd),[],1)*180/pi];
                end
                n=n+1;
                trials(n,:)=[mateInches,c.dt,a,L1,L2,g,xy(g,:),r.pass,r.firstStage, ...
                    r.firstFlag,r.branch,p.outletOK,1000*reachMargin,extra];
            end
        end
    end
    fprintf('%.3f in, pitch %.6g deg: %d / %d trials evaluated\n',mateInches,a,n,size(trials,1));
end
header=['mate_in,max_time_step_s,entry_pitch_deg,L23_mm,L34_mm,grid_id,x_m,y_m,pass,' ...
    'first_failed_phase,first_failure_bits,elbow_branch,outlet_corridor_ok,wrist_reach_margin_mm,' ...
    'min_scaled_sigma_m,peak_abs_tau1_Nm,peak_abs_tau2_Nm,peak_abs_tau3_Nm,peak_abs_tau4_Nm,' ...
    'max_torque_limit_fraction,peak_abs_qd1_deg_s,peak_abs_qd2_deg_s,peak_abs_qd3_deg_s,peak_abs_qd4_deg_s'];
id=fopen(fullfile(outDir,'trials.csv'),'w'); assert(id>=0,'Cannot write design trial CSV.');
cleaner=onCleanup(@()fclose(id)); %#ok<NASGU>
fprintf(id,'%s\n',header);
fprintf(id,[repmat('%.12g,',1,23),'%.12g\n'],trials.');
end

function [rw,zw]=wristPlan(target,c)
d=target(:,1:2)-c.baseXY;
rho2=sum(d.^2,2);
r=sqrt(max(0,rho2-c.sideStations(end)^2));
phi=target(:,4);
rw=r-c.shoulderRadial-(c.tipOffset(1)*cos(phi)-c.tipOffset(2)*sin(phi));
zw=target(:,3)-c.shoulderZ-(c.tipOffset(1)*sin(phi)+c.tipOffset(2)*cos(phi));
end
