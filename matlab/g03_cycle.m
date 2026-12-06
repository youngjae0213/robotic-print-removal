function out = g03_cycle(xy, mode, c, plan)
% Test one full prescribed cycle, trying both continuous IK branches.
% Flags: 1 reach/IK, 2 joint range, 4 blade-bed clearance, 8 singularity,
%        16 speed, 32 optional contact torque budget, 64 outlet edge/corridor,
%        128 missing prescribed tip contact. Release is assumed after lift.
if nargin<4 || isempty(plan)
    plan=g03_plan_cycle(xy,mode,c);
else
    geom=rmfield(c,{'link','scaleLength','sigmaMin','qMin','qMax','qSpeedMax','qZero','qSign','torqueMax','tag'});
    assert(isequal(reshape(xy,1,2),plan.xy) && strcmpi(mode,plan.mode) && ...
        isequaln(geom,plan.geometry),'Cached plan must match all path settings.');
end
t=plan.t; xd=plan.target; dxd=plan.targetVelocity; ids=plan.phase; forces=plan.forces;
scl=diag([1,1,1,c.scaleLength]);
out = evaluate(-1);
alternate = evaluate(1);
if (~out.pass && alternate.pass) || ...
   (~out.pass && ~alternate.pass && quality(alternate)>quality(out))
    out=alternate;
end
names={'xy','mode','edge','t','target','targetVelocity','phase','forces','leg', ...
    'requiredClearance','knots','pushTravel','nominalPartFinalXY','pushDirection','pushYaw', ...
    'outletOK','partClearancePastOutlet','tipEdgeClearancePastOutlet'};
for k=1:numel(names), out.(names{k})=plan.(names{k}); end

    function result=evaluate(branch)
        n=numel(t);
        Q=nan(n,4); V=Q; P=Q; Tau=Q; sig=nan(n,1); clearZ=sig;
        flags=zeros(n,1); tipGap=clearZ; bladeGap=clearZ; holderGap=clearZ; shaftGap=clearZ;
        frontOnBed=false(n,1); expectedContact=frontOnBed;
        if ~plan.outletOK, flags(ids==3)=64; end
        prev=[];
        for j=1:n
            [q,status]=g03_ik(xd(j,:),c,branch,prev);
            if status<0
                flags(j)=flags(j)-status;
                continue;
            end
            if j>1 && all(isfinite(Q(j-1,:)))
                dqSample=abs(q-Q(j-1,:))/(t(j)-t(j-1));
            else
                dqSample=zeros(1,4);
            end
            prev=q;
            [actual,J,~]=g03_model(q,c);
            Q(j,:)=q; P(j,:)=actual;
            normalized=scl*J;
            sv=svd(normalized);
            sig(j)=sv(end);
            if sig(j)<c.sigmaMin, flags(j)=flags(j)+8; end
            if sig(j)>1e-10
                V(j,:)=(normalized\(scl*dxd(j,:).')).';
                if any(max(abs(V(j,:)),dqSample)>c.qSpeedMax+1e-10), flags(j)=flags(j)+16; end
            end
            clearZ(j)=plan.gap(j); tipGap(j)=plan.tipGap(j);
            frontOnBed(j)=plan.frontOnBed(j); bladeGap(j)=plan.bladeGap(j);
            holderGap(j)=plan.holderGap(j); shaftGap(j)=plan.shaftGap(j);
            expectedContact(j)=plan.expectedContact(j);
            flags(j)=flags(j)+plan.geoFlag(j);
            Tau(j,:)=(J(1:3,:).'*forces(j,:).').';
            if ~isempty(c.torqueMax) && any(abs(Tau(j,:))>c.torqueMax)
                flags(j)=flags(j)+32;
            end
        end
        result=struct('q',Q,'qd',V,'pose',P,'tauContact',Tau,'sigma',sig, ...
            'clearance',clearZ,'bladeGap',bladeGap,'holderGap',holderGap,'shaftGap',shaftGap,'tipGap',tipGap,'frontOnBed',frontOnBed, ...
            'contactRequired',expectedContact, ...
            'flag',flags,'pass',all(flags==0),'branch',branch);
        j=find(flags~=0,1);
        if isempty(j)
            result.firstStage=0; result.firstFlag=0;
        else
            result.firstStage=ids(j); result.firstFlag=flags(j);
        end
    end
end

function value=quality(r)
j=find(r.flag~=0,1);
if isempty(j), j=numel(r.flag)+1; end
value=j+sum(isfinite(r.q(:,1)))/(numel(r.flag)+1);
end
