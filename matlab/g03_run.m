function result = g03_run(makePlots,outDir,c)
% Run: g03_run (separate MATLAB figures and CSVs) or g03_run(false) (CSV only).
if nargin<1, makePlots=true; end
if nargin<2 || isempty(outDir), outDir=fullfile(fileparts(fileparts(mfilename('fullpath'))),'results','baseline'); end
if nargin<3, c=g03_config(); end
if ~exist(outDir,'dir'), mkdir(outDir); end
modes={'fixed','stage'};
center=mean(c.bedXY,2).';
cycles={g03_cycle(center,modes{1},c),g03_cycle(center,modes{2},c)};
xy=g03_grid_locations(c);
data=zeros(size(xy,1),8);
for j=1:size(xy,1)
    data(j,1:2)=xy(j,:);
    for k=1:2
        r=g03_cycle(xy(j,:),modes{k},c);
        data(j,2+3*(k-1)+(1:3))=[r.pass,r.firstStage,r.firstFlag];
    end
end
csv(fullfile(outDir,'bed_grid.csv'), ...
    'x_m,y_m,fixed_ok,fixed_first_stage,fixed_bitmask,stage_ok,stage_first_stage,stage_bitmask',data);
csv(fullfile(outDir,'bed_extent.csv'),'xmin_m,xmax_m,ymin_m,ymax_m', ...
    [c.bedXY(1,:),c.bedXY(2,:)]);
for k=1:2
    r=cycles{k}; s=modes{k};
    if r.pass
        csv(fullfile(outDir,['animation_',s,'.csv']), ...
            'time_s,q1_rad,q2_rad,q3_rad,q4_rad',[r.t,r.q]);
    else
        % Avoid stale motion data if a later CAD revision fails this cycle.
        old = fullfile(outDir,['animation_',s,'.csv']);
        if exist(old,'file'), delete(old); end
    end
    csv(fullfile(outDir,['center_',s,'.csv']), ...
        ['time_s,phase,x_m,y_m,z_m,pitch_rad,fk_x_m,fk_y_m,fk_z_m,fk_pitch_rad,' ...
        'q1_rad,q2_rad,q3_rad,q4_rad,dq1_rad_s,dq2_rad_s,dq3_rad_s,dq4_rad_s,' ...
        'Fx_N,Fy_N,Fz_N,tau1_Nm,tau2_Nm,tau3_Nm,tau4_Nm,sigma_min_m,clearance_m,bitmask,' ...
        'leg,tip_gap_m,required_clearance_m,front_over_bed,tip_contact_required,blade_gap_m,holder_gap_m,shaft_gap_m'], ...
        [r.t,r.phase,r.target,r.pose,r.q,r.qd,r.forces,r.tauContact,r.sigma,r.clearance,r.flag, ...
         r.leg,r.tipGap,r.requiredClearance,r.frontOnBed,r.contactRequired, ...
         r.bladeGap,r.holderGap,r.shaftGap]);
    % Prescribed motion for separate contact/adhesion analysis: touchdown to lift apex.
    a=find(r.leg==4,1)-1;
    b=find(r.leg==5,1,'last');
    j=a:b; E=r.pushDirection;
    U=r.target(j,1:2)-r.target(a,1:2);
    csv(fullfile(outDir,['comsol_motion_',s,'.csv']), ...
        'time_from_entry_s,forward_m,lift_m,absolute_pitch_rad,relative_rotation_rad', ...
        [r.t(j)-r.t(a),U*E.',r.target(j,3)-r.target(a,3), ...
         r.target(j,4),r.target(j,4)-r.target(a,4)]);
    fprintf('%s: %d/9 sampled locations, center pass=%d (first flag=%d)\n', ...
        s,sum(data(:,3+3*(k-1))),r.pass,r.firstFlag);
    fprintf('  Outlet: %s | part margin %.2f mm | cutting edge margin %.2f mm\n', ...
        r.edge,1000*r.partClearancePastOutlet,1000*r.tipEdgeClearancePastOutlet);
end
fprintf('%s\n',c.tag);
fileID=fopen(fullfile(outDir,'MODEL_STATUS.txt'),'w');
fprintf(fileID,'%s\n%s\n',c.tag, ...
  ['STEP blade, holder, and forward shaft vs parked bed. Assumed release and rear push. ' ...
   'No outlet angle/hold, tray dynamics, wrist-housing/link/frame collisions, gravity, or hardware validation.']);
fclose(fileID);
if makePlots
    g03_export_figures(outDir,true);
end
result=struct('center',{cycles},'grid',data,'config',c);
end

function csv(path,header,A)
fid=fopen(path,'w'); assert(fid>=0,'Could not open output file.');
finish=onCleanup(@()fclose(fid));
fprintf(fid,'%s\n',header);
spec=[repmat('%.10g,',1,size(A,2)-1),'%.10g\n'];
fprintf(fid,spec,A.');
end
