function [a,r] = g03_yaw(xy,c)
% xy-base = r*e_r+s*e_t, choosing the outward solution r>=0.
% Returns NaN if xy is inside the offset circle or yaw is singular at r=0.
d = reshape(xy,1,2)-c.baseXY;
rho = hypot(d(1),d(2)); s = c.sideStations(end);
a = NaN; r = NaN;
if rho <= abs(s)+1e-10, return; end
r = sqrt((rho-abs(s))*(rho+abs(s)));
a = atan2(d(2),d(1))-atan2(s,r);
a = atan2(sin(a),cos(a));
end
