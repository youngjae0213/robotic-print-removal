function g03_verify()
% Regression tests. They verify the stated model, not hardware performance.
c=g03_config();
file=fullfile(fileparts(fileparts(mfilename('fullpath'))),'assets','blender_reference_poses.csv');
A=dlmread(file,',',1,0);
old=c;
old.baseXY=[.290,-.220]; old.shoulderZ=.140; old.link=[.250,.230];
old.tipOffset=[.110,-.035]; old.sideStations=zeros(1,4);
ef=0;
for i=1:size(A,1)
    x=g03_model(A(i,1:4)*pi/180,old);
    p=[A(i,5:7),A(i,8)*pi/180];
    ef=max(ef,norm(x(1:3)-p(1:3)));
    assert(abs(atan2(sin(x(4)-p(4)),cos(x(4)-p(4))))<1e-7);
end
assert(ef<2e-7);
q0=zeros(1,4);
[p0,J0,P0]=g03_model(q0,c);
assert(norm(p0-[.540,.106,c.shoulderZ+.0005,0])<1e-12);
assert(norm(P0(:,2).'-c.sideStations)<1e-12);
assert(abs(J0(1,1)+c.sideStations(end))<1e-12 && abs(J0(2,1)-.540)<1e-12);
assert(rank(J0)<4,'Fully extended elbow should be singular.');
[~,state]=g03_ik([3,3,3,0],c,-1,[]); assert(state==-1);
[~,state]=g03_ik([.05,0,c.bedZ,0],c,-1,[]); assert(state==-1);

ej=0; ei=0; ec=0;
for side=[1,-1]
    test=c; test.sideStations=side*c.sideStations;
    test.qZero=[.1,.2,-.25,.1]; test.qSign=[-1,1,-1,-1];
    for elbow=[-1,1]
        for yaw=[-2.5,-.5,0,.6,2.3]
            u=[yaw,.25,elbow*.9,-.35];
            q=(u-test.qZero)./test.qSign;
            [p,J,~,Jw]=g03_model(q,test);
            [q2,state]=g03_ik(p,test,elbow,q);
            assert(state==1);
            ei=max(ei,norm(g03_model(q2,test)-p));
            Jfd=zeros(4);
            for k=1:4
                v=zeros(1,4); v(k)=1e-6;
                Jfd(:,k)=(g03_model(q+v,test)-g03_model(q-v,test)).'/(2e-6);
            end
            ej=max(ej,max(abs(J(:)-Jfd(:))));
            v=[.3,-.5,.25,1]'; W=[-5,3,8,1,0,0];
            tau=g03_torque(q,W,test);
            ec=max(ec,abs(tau*v-W*(Jw*v)));
        end
    end
end
assert(ei<1e-10 && ej<1e-8 && ec<1e-12);

xy=mean(c.bedXY,2).'; e=[1,0];
[g,h,on,b,m]=g03_blade_gap([xy,c.bedZ,0],e,c);
assert(on && abs(h)<1e-12 && abs(b+.001875)<1e-12 && abs(m+.0065)<1e-12 && g<=m);
[g,h,on,b,m,sh]=g03_blade_gap([xy,c.bedZ,c.pitchStages(1)],e,c);
assert(on && abs(h)<1e-12 && abs(b)<1e-12 && m>0 && sh>=0 && abs(g)<1e-12);
[g,h,on,b,m]=g03_blade_gap([xy,c.bedZ,-6*pi/180],e,c);
assert(on && abs(h)<1e-12 && abs(b)<1e-12 && m<0 && g<=m);
[g,~,on,b,m]=g03_blade_gap([c.bedXY(1,2)+.01,xy(2),c.bedZ,c.pitchStages(3)],e,c);
assert(~on && b>0 && m>0 && isfinite(g));
[g,~,on]=g03_blade_gap([c.bedXY(1,2)+.16,xy(2),c.bedZ,c.pitchStages(3)],e,c);
assert(~on && isinf(g));
for edge=1:2
    y=c.bedXY(2,edge)+(2*edge-3)*c.bladeWidth/4;
    [g,~,on]=g03_blade_gap([xy(1),y,c.bedZ,c.pitchStages(1)],e,c);
    assert(on && abs(g)<1e-12);
end
fixed=g03_cycle(xy,'fixed',c);
stage=g03_cycle(xy,'stage',c);
assert(~fixed.pass && any(bitand(fixed.flag(fixed.leg==4),4)~=0), ...
    'Flat baseline should fail the real blade/holder contact geometry.');
assert(stage.pass,'The staged center path should pass the modeled checks.');
assert(all(diff(stage.t)>0) && max(stage.phase)==4 && max(stage.leg)==10);
assert(norm(fixed.target(:,1:3)-stage.target(:,1:3),'fro')<1e-12);
assert(norm(stage.q(1,:)-stage.q(end,:))<1e-10);
assert(norm(stage.qd([1,end],:),'fro')<1e-10);
assert(max(max(abs(diff(stage.q))))<.2);
assert(norm(stage.pose-stage.target,'fro')<1e-10);
assert(max(max(abs(g03_torque(stage.q,[stage.forces,zeros(numel(stage.t),3)],c)-stage.tauContact)))<1e-12);
assert(max(abs(stage.tauContact(:,1)))>.01,'Yaw must see torque from the off-axis push.');
assert(strcmp(stage.edge,'xmax') && stage.outletOK && stage.partClearancePastOutlet>0 && stage.tipEdgeClearancePastOutlet>0);
ip=stage.leg==8;
assert(any(stage.frontOnBed(ip)) && any(~stage.frontOnBed(ip)));
assert(all(stage.contactRequired(stage.frontOnBed & ip)));
assert(all(stage.clearance>=stage.requiredClearance-c.contactTol));
assert(abs(norm(stage.knots(5,1:2)-stage.knots(4,1:2))-c.slideLead-c.stroke)<1e-12);
assert(all(abs(stage.target(stage.leg==8 | stage.leg==9,4)-c.pitchStages(3))<1e-12));
assert(all(abs(stage.knots(9,1:2)-stage.knots(10,1:2))<1e-12) && stage.knots(10,3)>stage.knots(9,3));
a=c; a.dt=.005;
fine=g03_cycle(xy,'stage',a);
assert(fine.pass,'The staged center path must also pass at 5 ms spacing.');
fprintf('Preliminary zero-offset FK checks: %d Blender poses (max XYZ error %.3g m)\n',size(A,1),ef);
fprintf('CAD-offset FK/IK: %.3g | Jacobian finite difference: %.3g | wrench power: %.3g\n',ei,ej,ec);
fprintf('CAD blade/holder/shaft contact PASS; flat baseline rejects penetration.\n');
fprintf('Center push-off PASS, 5 ms samples: %d, outlet part %.2f mm, blade edge %.2f mm.\n', ...
    numel(fine.t),1e3*fine.partClearancePastOutlet,1e3*fine.tipEdgeClearancePastOutlet);
end
