function [gap, tipGap, frontOnBed, bladeGap, holderGap, shaftGap] = g03_blade_gap(p,e,c)
% Compare yawed and pitched STEP-based prisms to the parked bed.
% p: [world X,Y,Z,pitch] at the low cutting-edge midpoint; e: tool's +forward.
% Front contact is independent from the minimum gap of the modeled tool.
e = reshape(e,1,2);
v = [-e(2),e(1)];
tipGap = p(3)-c.bedZ;
bx=c.bedXY(1,:); by=c.bedXY(2,:);
bed=[bx(1),by(1);bx(2),by(1);bx(2),by(2);bx(1),by(2)]-p(1:2);
B=bed*[e(:),v(:)];
ct=cos(p(4)); st=sin(p(4)); R=[ct,st;-st,ct];
[bladeGap, frontOnBed] = profileGap(B,c.bladeProfile*R,c.bladeWidth,tipGap);
holderGap = profileGap(B,c.holderProfile*R,c.holderWidth,tipGap);
shaftGap=Inf;
for i=1:numel(c.shaftProfile)
    shaftGap=min(shaftGap,profileGap(B,c.shaftProfile{i}*R,c.shaftWidth(i),tipGap));
end
gap=min([bladeGap,holderGap,shaftGap]);
end

function [gap,frontOnBed]=profileGap(B,P,width,tipGap)
tol=1e-10;
bw=width/2;
B=clipBound(clipBound(B,2,1,-bw,tol),2,-1,-bw,tol);
gap=Inf; frontOnBed=false;
if isempty(B), return; end
smin=min(B(:,1)); smax=max(B(:,1));
frontOnBed=smin<=tol && smax>=-tol;
P=clipBound(clipBound(P,1,1,smin,tol),1,-1,-smax,tol);
if ~isempty(P), gap=tipGap+min(P(:,2)); end
end

function out=clipBound(P,dim,sgn,limit,tol)
% Clip an ordered convex polygon to sgn*P(:,dim)>=limit.
out=zeros(0,2);
if isempty(P), return; end
a=P(end,:); da=sgn*a(dim)-limit;
for i=1:size(P,1)
    b=P(i,:); db=sgn*b(dim)-limit;
    ina=da>=-tol; inb=db>=-tol;
    if ina~=inb
        u=min(1,max(0,da/(da-db)));
        out(end+1,:)=a+u*(b-a); %#ok<AGROW>
    end
    if inb, out(end+1,:)=b; end %#ok<AGROW>
    a=b; da=db;
end
end
