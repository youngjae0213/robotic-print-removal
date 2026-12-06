function cfg = g03_config()
% GROUP 03 CAD-BASED GEOMETRY. Lengths in m, joint angles and pitch in rad.
% World XY is parallel to the parked bed, +Z up. Positive pitch raises the tip.
cfg.tag = 'CAD MODEL / J1 SPACING: 1 IN / PUSH-OFF';
cfg.baseXY = [0,0];
cfg.bedZ = .107;
cfg.shoulderZ = cfg.bedZ + .137;
cfg.shoulderRadial = 0;
cfg.link = [.200,.200];       % axis-to-axis lengths in the pitch plane
cfg.tipOffset = [.140,.0005]; % forward and up from J4 at pitch zero
% STEP nominal, assuming shoulder/elbow/wrist mating faces are seated.
% +side is e_t=[-sin(yaw),cos(yaw),0]. A new assembled STEP can verify it.
% [shoulder datum, elbow mating plane, wrist mating plane, cutting-tip center]
cfg.sideStations = [0,.050,.092,.106]; % links add 50+42 mm; scraper adds 14 mm
cfg.qZero = [0,0,0,0];
cfg.qSign = [1,1,1,1];
cfg.qMin = [-180,-160,-160,-165]*pi/180; % provisional
cfg.qMax = [ 180, 160, 160, 165]*pi/180;
cfg.qSpeedMax = [120,120,120,150]*pi/180; % provisional rad/s
cfg.bedXY = [.23849,.50449;-.10390,.15210]; % 5->1 inch x-mate, in parked pose
cfg.trayEdges = {'xmax'};
cfg.partXY = [.04755,.11393]; % axis-aligned proxy for Benchy footprint
cfg.bladeWidth = .060;
% STEP polygons [forward,up] relative to the LOW front-center of the blade.
% Extrusion widths in g03_blade_gap: exact flat blade, conservative holder
% envelope (includes the holder's rounded shoulders in a 64 mm wide box).
cfg.bladeProfile = [-30,-1.875; 0,0; 0,1; -30,1]/1000;
cfg.holderProfile = [-40,-6.5; -30,-6.5; -30,5.5; -40,5.5]/1000;
cfg.holderWidth = .064;
% Conservative extrusions of the CAD taper (x=34..102) and root collar
% (x=5.916..34). These cover the shaft ahead of the J4 actuator housing.
cfg.shaftProfile = {[-106,-11.9878; -38,-9.5; -38,8.5; -106,10.9878]/1000, ...
                    [-134.084,-15.5; -106,-15.5; -106,14.5; -134.084,14.5]/1000};
cfg.shaftWidth = [.023,.030];
cfg.sideClearance = .0004;
cfg.entryHeight = .0015;
cfg.contactTol = 1e-7;
cfg.slideLead = .008;
cfg.stroke = .005;
cfg.outletExtra = .008;        % extra travel ALONG the push ray after clearance
cfg.pitchFixed = 0;            % comparison baseline; flat heel may penetrate
% Lowest permissible gap at tip contact: u*sin(pitch)+z*cos(pitch)>=0.
% Use the steepest lower feature; the taper front [-38,-9.5] governs.
profile = [cfg.bladeProfile; cfg.holderProfile; vertcat(cfg.shaftProfile{:})];
lower = profile(:,2)<0;
cfg.pitchContactMax = -max(atan2(-profile(lower,2),-profile(lower,1)));
contact = cfg.pitchContactMax - .5*pi/180;
apex = 10*pi/180;
cfg.pitchStages = [contact,apex,contact];
% Prescribed apex lift keeps even the entire forward assembly clear if it
% is all over the bed. Start rising and pitching together after insertion.
cfg.lift = max(.012, .002-min(profile*[sin(apex);cos(apex)]));
cfg.dt = .040;
cfg.sigmaMin = .035;           % illustrative threshold after row scaling
cfg.scaleLength = sum(cfg.link);
% [forward along the blade yaw, up], N; by approach, detach, push, return.
% Prescribed point-force scenario; no mass, center of mass, or gravity.
cfg.stageForce = [0,0; 15,6; 5,0; 0,0];
cfg.torqueMax = [9,24,9,8];    % scenario reference limits, N m
end
