function g03_plot_design_sweep(outDir,showFigures)
% Plot any 3-variable sweep saved by g03_sweep_design in MATLAB.
% Writes PNG and, in MATLAB, editable FIG files to matlab_figures/.
if nargin<1 || isempty(outDir), outDir=fullfile(fileparts(fileparts(mfilename('fullpath'))),'results','design-sweep'); end
if nargin<2, showFigures=true; end
A=dlmread(fullfile(outDir,'trials.csv'),',',1,0);
pitch=unique(A(:,3)); left=unique(A(:,4)); right=unique(A(:,5));
folder=fullfile(outDir,'matlab_figures'); if ~exist(folder,'dir'), mkdir(folder); end
visibility='off'; if showFigures, visibility='on'; end
np=numel(pitch); nc=min(4,np); nr=ceil(np/nc);
h=figure('Color','w','Name','L23 / L34 / pitch sweep','Visible','off');
set(h,'Visible',visibility,'Units','pixels','Position',[80,80,1120,max(420,325*nr)]);
best=zeros(np,1); old=nan(np,1); cap=zeros(np,1);
for k=1:np
    G=A(A(:,3)==pitch(k),:); C=nan(numel(right),numel(left));
    for ix=1:numel(left)
        for iy=1:numel(right)
            S=G(G(:,4)==left(ix) & G(:,5)==right(iy),:);
            if ~isempty(S)
                assert(size(S,1)==9,'Each design must have exactly nine grid rows.');
                C(iy,ix)=sum(S(:,9));
                cap(k)=max(cap(k),sum(S(:,13)));
                if left(ix)==200 && right(iy)==200, old(k)=C(iy,ix); end
            end
        end
    end
    best(k)=max(C(:));
    ax=subplot(nr,nc,k,'Parent',h);
    imagesc(ax,C,[0,9]); axis(ax,'xy'); axis(ax,'image');
    cmap=interp1([0,.4,.7,1],[.95,.97,.98;.68,.86,.82;.17,.53,.44;.02,.28,.24],linspace(0,1,10));
    colormap(ax,cmap);
    set(ax,'FontSize',9,'XTick',1:numel(left),'YTick',1:numel(right), ...
           'XTickLabel',cellstr(num2str(left,'%g')),'YTickLabel',cellstr(num2str(right,'%g')));
    xlabel(ax,'L23 (mm)'); ylabel(ax,'L34 (mm)');
    title(ax,sprintf('Entry %.2f deg',pitch(k)));
    for ix=1:numel(left)
        for iy=1:numel(right)
            rgb=[.06,.12,.17]; if C(iy,ix)>5, rgb=[1,1,1]; end
            text(ax,ix,iy,sprintf('%g',C(iy,ix)),'Color',rgb,'HorizontalAlignment','center');
        end
    end
end
finish(h,'design_heatmaps');
h=figure('Color','w','Name','Entry pitch and coverage','Visible',visibility,'Position',[80,80,850,500]);
ax=axes('Parent',h); hold(ax,'on');
plot(ax,pitch,best,'-o','LineWidth',1.8,'DisplayName','Best link pair');
if any(isfinite(old)), plot(ax,pitch,old,'--s','LineWidth',1.4,'DisplayName','200/200 mm'); end
plot(ax,pitch,cap,':','LineWidth',1.5,'DisplayName','Outlet eligibility ceiling');
grid(ax,'on'); set(ax,'YTick',0:9); ylim(ax,[-.4,9.4]);
xlabel(ax,'Entry pitch (deg)'); ylabel(ax,'Passing locations (out of 9)');
title(ax,sprintf('Coverage vs. entry pitch (%.3g in J1 spacing)',A(1,1))); legend(ax,'Location','northeast');
finish(h,'design_coverage_vs_pitch');

    function finish(fig,stem)
        if exist('OCTAVE_VERSION','builtin')==0, savefig(fig,fullfile(folder,[stem '.fig'])); end
        print(fig,fullfile(folder,[stem '.png']),'-dpng','-r150');
        if ~showFigures, close(fig); end
    end
end
