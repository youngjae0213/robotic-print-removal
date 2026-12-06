function plan=g03_plan_cycle(xy,mode,c)
% Construct a prescribed path and its tool/bed checks once per (xy, pitch).
% The tip path, tool shape, and bed are independent of link lengths.
xy = reshape(xy,1,2);
% Straight approach and push along the blade's forward direction. The
% line is laterally offset from the yaw axis and passes through the part.
[a,r0] = g03_yaw(xy,c);
assert(isfinite(a) && r0>0.065,'Target is too close to the yaw axis for the prescribed approach.');
e = [cos(a),sin(a)];
assert(all(xy-c.partXY/2 >= c.bedXY(:,1).') && ...
       all(xy+c.partXY/2 <= c.bedXY(:,2).'),'Part footprint is outside the bed.');
edgeRadius = min((c.partXY/2)./max(abs(e),eps));
lo = xy - edgeRadius*e;         % first contact on near side of object
sides = [c.bedXY(1,1),c.bedXY(1,2),c.bedXY(2,1),c.bedXY(2,2)];
directions = [e(1),e(1),e(2),e(2)];
ds = (sides-xy([1,1,2,2]))./directions;
ds(ds<=0 | ~isfinite(ds))=Inf;
[dExit,index] = min(ds);
edgeNames = {'xmin','xmax','ymin','ymax'};
edgeName = edgeNames{index};
% Translate the nominal part without rotation, assuming a rear push.
% At the endpoint, its trailing boundary and the whole lower cutting edge
% must clear the ejection plane. Add outletExtra along the direction of push.
axisIndex=1+(index>2);
crossAxis=3-axisIndex;
normalSpeed=abs(e(axisIndex));
lateral=[-e(2),e(1)];
partClear=(c.partXY(axisIndex)/2)/normalSpeed;
frontClear=edgeRadius+(c.bladeWidth/2)*abs(lateral(axisIndex))/normalSpeed;
pushTravel=dExit+max(partClear,frontClear)+c.outletExtra;
outlet=lo+pushTravel*e;
partFinal=xy+pushTravel*e;
allowedOutlet=any(strcmp(edgeName,c.trayEdges));
% Require the nominal footprint to remain between the two transverse sides
% throughout the push to the outlet; no tray geometry is assumed here.
insideCorridor=partFinal(crossAxis)-c.partXY(crossAxis)/2>=c.bedXY(crossAxis,1)-1e-10 && ...
    partFinal(crossAxis)+c.partXY(crossAxis)/2<=c.bedXY(crossAxis,2)+1e-10;
outletOK=allowedOutlet && insideCorridor;
z=c.bedZ;
touch=lo-c.slideLead*e;
home=lo-.065*e;
% Shared tip XYZ path for fixed and stage pitch.
% 1 home, 2 approach, 3 above touchdown, 4 touchdown, 5 inserted,
% 6 lift apex, 7 withdrawn, 8 push contact, 9 push-off endpoint,
% 10 raised at the push pitch, 11 home. No separate outlet rotation or hold.
K=[home,z+.085; lo-.018*e,z+.030; touch,z+c.entryHeight; touch,z; ...
   lo+c.stroke*e,z; lo+c.stroke*e,z+c.lift; touch,z+c.lift; lo,z; ...
   outlet,z; outlet,z+.045; home,z+.085];
if strcmpi(mode,'fixed')
    p=repmat(c.pitchFixed,11,1);
elseif strcmpi(mode,'stage')
    st=c.pitchStages;
    p=[repmat(st(1),5,1);st(2);repmat(st(3),4,1);st(1)];
else
    error('Mode must be fixed or stage.');
end
knots=[K,p];
dur=[.9,1.0,.42,.60,.75,.85,.60,2.0,.7,1.6];
stage=[1,1,1,2,2,2,2,3,4,4];
surfaceLeg=[false,false,true,true,true,false,true,true,true,false];
t=[]; xd=[]; dxd=[]; ids=[]; legs=[]; forces=[]; minGap=[]; mustTouch=[];
for k=1:numel(dur)
    T=dur(k);
    u=linspace(0,1,ceil(T/c.dt)+1).';
    if k>1, u=u(2:end); end % single row at each waypoint
    s=u.^2.*(3-2*u); sd=6*u.*(1-u)/T;
    delta=knots(k+1,:)-knots(k,:);
    t=[t;sum(dur(1:k-1))+T*u]; %#ok<AGROW>
    xd=[xd;knots(k,:)+s*delta]; dxd=[dxd;sd*delta]; %#ok<AGROW>
    ids=[ids;repmat(stage(k),numel(u),1)]; %#ok<AGROW>
    legs=[legs;repmat(k,numel(u),1)]; %#ok<AGROW>
    minGap=[minGap;repmat(c.sideClearance*~surfaceLeg(k),numel(u),1)]; %#ok<AGROW>
    % Touchdown, horizontal insertion and re-contact must put the cutting edge on the bed.
    % During push, the edge only rides on the bed until it passes the outlet.
    mustTouch=[mustTouch;(k==4) | ((k==3 || k==7) & (u==1))]; %#ok<AGROW>
    % Illustrative loads only. Insertion has forward load but no prescribed lifting load.
    amp=sin(pi*u).^2;
    f=c.stageForce(stage(k),:);
    if k==4, f(2)=0; end
    if k==6 || k==7, f=[0,0]; end
    forces=[forces;amp*[f(1)*e,f(2)]]; %#ok<AGROW>
end
plan.xy=xy;
plan.mode=mode;
plan.edge=edgeName;
plan.t=t;
plan.target=xd;
plan.targetVelocity=dxd;
plan.phase=ids;
plan.forces=forces;
plan.leg=legs;
plan.requiredClearance=minGap;
plan.knots=knots;
plan.pushTravel=pushTravel;
plan.nominalPartFinalXY=partFinal;
plan.pushDirection=e;
plan.pushYaw=a;
plan.outletOK=outletOK;
plan.partClearancePastOutlet=sign(e(axisIndex))*(partFinal(axisIndex)-sides(index))-c.partXY(axisIndex)/2;
plan.tipEdgeClearancePastOutlet=sign(e(axisIndex))*(outlet(axisIndex)-sides(index))-c.bladeWidth/2*abs(lateral(axisIndex));

n=numel(t);
gap=nan(n,1); tipGap=gap; bladeGap=gap; holderGap=gap; shaftGap=gap;
frontOnBed=false(n,1);
for j=1:n
    [gap(j),tipGap(j),frontOnBed(j),bladeGap(j),holderGap(j),shaftGap(j)]= ...
        g03_blade_gap(xd(j,:),e,c);
end
expectedContact=mustTouch | (legs==8 & frontOnBed);
geoFlag=4*(gap<minGap-c.contactTol) + ...
    128*(expectedContact & (~frontOnBed | abs(tipGap)>c.contactTol));
plan.gap=gap; plan.tipGap=tipGap; plan.bladeGap=bladeGap;
plan.holderGap=holderGap; plan.shaftGap=shaftGap; plan.frontOnBed=frontOnBed;
plan.expectedContact=expectedContact; plan.geoFlag=geoFlag;
% Guard against reuse after a path-affecting setting changes.
plan.geometry=rmfield(c,{'link','scaleLength','sigmaMin','qMin','qMax','qSpeedMax','qZero','qSign','torqueMax','tag'});
end
