function sweep=g03_sweep_entry(outDir,c0)
% Reproduce the entry-pitch sweep; lift and push-off conditions are fixed.
% Use g03_run(false,outDir,c0) first to generate the 9 grid positions.
if nargin<1 || isempty(outDir), outDir=fullfile(fileparts(fileparts(mfilename('fullpath'))),'results','baseline'); end
if nargin<2, c0=g03_config(); end
angles=sort([0,-5,-10,-12,-13,-14,c0.pitchContactMax*180/pi, ...
    c0.pitchStages(1)*180/pi,-15,-16,-18,-20,-22,-25,-28,-30,-35,-40]);
A=dlmread(fullfile(outDir,'bed_grid.csv'),',',1,0);
assert(size(A,1)==9,'Expected nine grid points from g03_run.');
xy=mean(c0.bedXY,2).';
[~,center]=min(sum((A(:,1:2)-xy).^2,2));
base=g03_cycle(xy,'stage',c0); pose=base.knots(5,:); e=base.pushDirection;
sweep=zeros(numel(angles),25);
for k=1:numel(angles)
    c=c0; c.pitchStages(1)=angles(k)*pi/180; p=pose; p(4)=c.pitchStages(1);
    [gap,~,~,blade,holder,shaft]=g03_blade_gap(p,e,c);
    ok=zeros(1,9); flags=ok; phase=ok;
    for i=1:9
        r=g03_cycle(A(i,1:2),'stage',c);
        ok(i)=r.pass; flags(i)=r.firstFlag; phase(i)=r.firstStage;
    end
    sweep(k,:)=[angles(k),1000*[gap,blade,holder,shaft],sum(ok),ok(center),flags,phase];
end
h=['entry_pitch_deg,min_tool_gap_mm,blade_gap_mm,holder_gap_mm,shaft_gap_mm,' ...
    'full_cycles_passed_of_9,center_full_cycle_passed'];
for i=1:9, h=[h,sprintf(',first_flag_grid_%d',i)]; end %#ok<AGROW>
for i=1:9, h=[h,sprintf(',first_stage_grid_%d',i)]; end %#ok<AGROW>
id=fopen(fullfile(outDir,'entry_pitch_sweep.csv'),'w');
assert(id>=0,'Cannot write sweep CSV.');
cleaner=onCleanup(@()fclose(id));
fprintf(id,'%s\n',h);
fprintf(id,[repmat('%.10g,',1,24),'%.10g\n'],sweep.');
end
