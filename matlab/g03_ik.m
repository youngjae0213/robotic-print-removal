function [q, status] = g03_ik(pose,c,branch,previous)
% Analytic IK for forward-facing work with a fixed tangential offset, matching g03_model.
% branch = -1 or +1, sign of geometric elbow angle (theta3).
% status = 1 valid, -1 reach/yaw undefined, -2 joint limits.
q = nan(1,4); status = -1;
[a,r] = g03_yaw(pose(1:2),c);
if ~isfinite(a), return; end
phi = pose(4);
rw = r-c.shoulderRadial-(c.tipOffset(1)*cos(phi)-c.tipOffset(2)*sin(phi));
zw = pose(3)-c.shoulderZ-(c.tipOffset(1)*sin(phi)+c.tipOffset(2)*cos(phi));
l1 = c.link(1); l2 = c.link(2);
d = (rw^2+zw^2-l1^2-l2^2)/(2*l1*l2);
if abs(d) > 1+1e-10, return; end
d = min(1,max(-1,d));
if hypot(rw,zw) < 1e-10 && abs(l1-l2) < 1e-10, return; end
a3 = atan2(branch*sqrt(max(0,1-d^2)),d);
a2 = atan2(zw,rw)-atan2(l2*sin(a3),l1+l2*cos(a3));
u = [a,a2,a3,phi-a2-a3];
raw = (u-c.qZero)./c.qSign;
ref = previous;
if isempty(ref), ref=(c.qMin+c.qMax)/2; end
lo = ceil((c.qMin-raw-1e-10)/(2*pi)); hi = floor((c.qMax-raw+1e-10)/(2*pi));
status = -2;
if any(lo>hi), return; end
q = raw + 2*pi*min(hi,max(lo,round((ref-raw)/(2*pi))));
status = 1;
end
