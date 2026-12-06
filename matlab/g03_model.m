function [pose, J, points, Jw] = g03_model(q, c)
% pose=[x,y,z,pitch] of low cutting-edge midpoint; J maps qdot to its rates.
% points=[shoulder;elbow;wrist;tip], with pitch-axis seating-plane stations.
% Jw maps qdot to [vx;vy;vz;wx;wy;wz] at the tip, all in world coordinates.
u = c.qZero + c.qSign.*reshape(q,1,4);
a = u(1); b = u(2); g = b+u(3); p = g+u(4);
er = [cos(a),sin(a),0]; et = [-sin(a),cos(a),0]; ez = [0,0,1];
L = c.link; x = c.tipOffset(1); z = c.tipOffset(2);
sr = x*cos(p)-z*sin(p); sz = x*sin(p)+z*cos(p);
d = c.sideStations;
yawPoint = [c.baseXY,c.shoulderZ];
shoulder = yawPoint + c.shoulderRadial*er + d(1)*et;
elbow = shoulder + L(1)*(cos(b)*er+sin(b)*ez) + (d(2)-d(1))*et;
wrist = elbow + L(2)*(cos(g)*er+sin(g)*ez) + (d(3)-d(2))*et;
tip = wrist + sr*er+sz*ez + (d(4)-d(3))*et;
pose = [tip,p];
points = [shoulder;elbow;wrist;tip];
D = diag(c.qSign);
% d(e_t)/da = -e_r; yaw differentiates the offset too.
Jv = [cross(ez,tip-yawPoint).', cross(-et,tip-shoulder).', ...
      cross(-et,tip-elbow).', cross(-et,tip-wrist).']*D;
J = [Jv;[0,1,1,1]*D];
Jw = [Jv; [ez.', -et.', -et.', -et.']*D];
end
