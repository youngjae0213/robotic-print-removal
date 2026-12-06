function c=g03_config_layout(mateInches)
% Reposition the printer only along X from the 1-inch reference.
% This models the unchanged parked pose translated by the change in mate.
if nargin<1, mateInches=5; end
assert(isscalar(mateInches) && isfinite(mateInches) && mateInches>=0);
c=g03_config();
c.bedXY(1,:)=c.bedXY(1,:)+(mateInches-1)*.0254;
c.tag=sprintf('CAD MODEL / J1 SPACING: %.3g IN / PUSH-OFF',mateInches);
end
