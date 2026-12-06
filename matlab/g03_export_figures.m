function g03_export_figures(resultsDir,showFigures,saveGraphics)
% Restore separate MATLAB plots from results CSVs. MATLAB writes PNG + FIG.
% In Octave, use its available graphics toolkit; PNG only.
if nargin<1 || isempty(resultsDir), resultsDir=fullfile(fileparts(fileparts(mfilename('fullpath'))),'results','baseline'); end
if nargin<2, showFigures=true; end
if nargin<3, saveGraphics=true; end
d=fullfile(resultsDir,'matlab_figures');
if saveGraphics && ~exist(d,'dir'), mkdir(d); end
asset=fullfile(fileparts(fileparts(mfilename('fullpath'))),'assets');
fix=readCsv(fullfile(resultsDir,'center_fixed.csv'));
stg=readCsv(fullfile(resultsDir,'center_stage.csv'));
tf=v(fix,'time_s'); ts=v(stg,'time_s');
fixedPitch=v(fix,'pitch_rad'); fixedName=sprintf('Fixed %.2g deg reference',fixedPitch(1)*180/pi);
teal=[.03,.49,.45]; grey=[.47,.52,.57]; blue=[.19,.38,.61]; red=[.73,.27,.19]; purple=[.46,.29,.57];
spec={ '02_joint_position','Joint position (bed center)','Angle (deg)','q','_rad',180/pi; ...
       '03_joint_speed','Joint velocity (bed center)','Velocity (deg/s)','dq','_rad_s',180/pi; ...
       '04_joint_torque','Assumed contact torque (bed center; no gravity/inertia)','Torque (N m)','tau','_Nm',1 };
for k=1:size(spec,1)
    h=figureFor(spec{k,2});
    for q=1:4
        ax=subplot(2,2,q,'Parent',h); hold(ax,'on');
        key=sprintf('%s%d%s',spec{k,4},q,spec{k,5});
        f1=plot(ax,ts,v(stg,key)*spec{k,6},'Color',teal,'LineWidth',1.7);
        f2=plot(ax,tf,v(fix,key)*spec{k,6},'--','Color',grey,'LineWidth',1.4);
        title(ax,sprintf('J%d',q)); ylabel(ax,spec{k,3});
        if q>2, xlabel(ax,'Time (s)'); end
        if q==1, legend(ax,[f1,f2],{'Staged',fixedName},'Location','northeast'); end
        tidy(ax); xlim(ax,[0,ts(end)]);
    end
    finish(h,spec{k,1});
end
h=figureFor('Tool-bed clearance (bed center)');
for k=1:2
    ax=subplot(2,1,k,'Parent',h); hold(ax,'on');
    if k==1, r=fix; label=fixedName; else, r=stg; label='Staged'; end
    a=plot(ax,v(r,'time_s'),finite(v(r,'blade_gap_m'))*1000,'Color',blue,'LineWidth',1.6);
    b=plot(ax,v(r,'time_s'),finite(v(r,'holder_gap_m'))*1000,'Color',purple,'LineWidth',1.6);
    s=plot(ax,v(r,'time_s'),finite(v(r,'shaft_gap_m'))*1000,'Color',teal,'LineWidth',1.6);
    plot(ax,[0,ts(end)],[0,0],'Color',red,'LineWidth',1);
    if k==1, legend(ax,[a,b,s],{'Blade','Holder','Forward shaft'},'Location','northeast'); end
    title(ax,label); ylabel(ax,'Gap (mm)'); tidy(ax); xlim(ax,[0,ts(end)]); ylim(ax,[-18,91]);
end
xlabel(ax,'Time (s)'); finish(h,'05_tool_bed_clearance');
h=figureFor('Tool pitch (bed center)');
ax=axes('Parent',h); hold(ax,'on');
a=plot(ax,ts,v(stg,'pitch_rad')*180/pi,'Color',teal,'LineWidth',1.7);
b=plot(ax,tf,v(fix,'pitch_rad')*180/pi,'--','Color',grey,'LineWidth',1.4);
legend(ax,[a,b],{'Staged',fixedName},'Location','northeast');
title(ax,'Tool pitch over the cycle'); xlabel(ax,'Time (s)'); ylabel(ax,'Tool pitch (deg)');
tidy(ax); xlim(ax,[0,ts(end)]); finish(h,'06_tool_pitch');

gridData=readCsv(fullfile(resultsDir,'bed_grid.csv'));
bed=readCsv(fullfile(resultsDir,'bed_extent.csv'));
h=figureFor('Bed grid on CAD build plate');
ax=axes('Parent',h);
xb=[v(bed,'xmin_m'),v(bed,'xmax_m')]*1000;
yb=[v(bed,'ymin_m'),v(bed,'ymax_m')]*1000;
plate=imread(fullfile(asset,'cad_bed_registered.png'));
image(ax,xb,yb,flip(plate,1)); hold(ax,'on');
set(ax,'YDir','normal','Layer','top'); axis(ax,'equal');
plot(ax,xb([1,2,2,1,1]),yb([1,1,2,2,1]),'--','Color',grey);
plot(ax,[xb(2),xb(2)],yb,'Color',blue,'LineWidth',2);
xx=v(stg,'x_m')*1000; yy=v(stg,'y_m')*1000;
x=v(gridData,'x_m')*1000; y=v(gridData,'y_m')*1000; ok=logical(v(gridData,'stage_ok'));
ng=numel(ok);
leg=v(stg,'leg');
a=pathArrow(ax,find(leg<=4),blue,'--'); b=pathArrow(ax,find(leg==8),teal,'-');
c=plot(ax,x(ok),y(ok),'o','Color',teal,'MarkerFaceColor','w','MarkerSize',13,'LineWidth',1.5);
f=plot(ax,x(~ok),y(~ok),'d','Color',red,'MarkerFaceColor','w','MarkerSize',13,'LineWidth',1.5);
for j=1:ng
    if ok(j), col=teal; else, col=red; end
    text(ax,x(j),y(j),num2str(j),'Color',col,'FontWeight','bold','HorizontalAlignment','center');
end
text(ax,xb(1)+3,yb(2)+12,'Robot-side edge','Color',blue,'HorizontalAlignment','left');
text(ax,xb(2)-3,yb(2)+12,'Outlet (+X)','Color',blue,'HorizontalAlignment','right');
legend(ax,[c,f,a,b],{'Pass','Fail','Center entry','Center push-off'},'Location','eastoutside');
xlabel(ax,'Bed X (mm); positive toward outlet'); ylabel(ax,'Bed Y (mm)');
title(ax,sprintf('Staged pitch: %d / %d grid locations pass',sum(ok),ng));
tidy(ax); set(ax,'YGrid','off'); xlim(ax,[xb(1)-7,xb(2)+28]); ylim(ax,[yb(1)-12,yb(2)+24]);
finish(h,'07_bed_grid_on_cad');

sweepFile=fullfile(resultsDir,'entry_pitch_sweep.csv');
if exist(sweepFile,'file')
    sw=readCsv(sweepFile); t=v(sw,'entry_pitch_deg'); [t,idx]=sort(t);
    n=v(sw,'full_cycles_passed_of_9'); n=n(idx);
    h=figureFor('Passing grid locations vs entry pitch'); ax=axes('Parent',h);
    plot(ax,t,n,'-o','Color',teal,'MarkerFaceColor',teal,'LineWidth',1.35);
    title(ax,'Passing locations vs entry pitch'); xlabel(ax,'Entry pitch (deg)');
    ylabel(ax,'Passing locations (of 9)'); ylim(ax,[-.4,9.45]);
    set(ax,'YTick',0:9); tidy(ax); finish(h,'01_pass_count_vs_entry_pitch');
end

    function l=pathArrow(ax,ix,col,style)
        l=plot(ax,xx(ix),yy(ix),style,'Color',col,'LineWidth',1.8);
        i=ix(max(1,end-12)); j=ix(end);
        quiver(ax,xx(i),yy(i),xx(j)-xx(i),yy(j)-yy(i),0,'Color',col,'LineWidth',1.5);
    end
    function h=figureFor(name)
        visible='off'; if showFigures, visible='on'; end
        h=figure('Name',name,'NumberTitle','off','Color','w','Visible',visible, ...
                 'Units','pixels','Position',[90,90,900,625]);
    end
    function finish(h,key)
        if saveGraphics
            if exist('OCTAVE_VERSION','builtin')==0, savefig(h,fullfile(d,[key '.fig'])); end
            print(h,fullfile(d,[key '.png']),'-dpng','-r150');
        end
        if ~showFigures, close(h); end
    end
end

function tidy(ax)
set(ax,'Box','off','FontSize',11,'FontName','DejaVu Sans','LineWidth',.8,'TickDir','out','YGrid','on');
end
function x=finite(x)
x(~isfinite(x))=NaN;
end
function s=readCsv(path)
id=fopen(path,'r'); assert(id>=0,'Cannot open %s',path);
cleaner=onCleanup(@()fclose(id));
s.keys=strsplit(fgetl(id),','); s.values=dlmread(path,',',1,0);
end
function x=v(s,key)
col=find(strcmp(s.keys,key),1);
assert(~isempty(col),'Missing column %s',key);
x=s.values(:,col);
end
