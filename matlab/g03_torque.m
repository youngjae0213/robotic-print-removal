function [tau, margin] = g03_torque(Q,W,c,bias,limits)
% W rows [Fx,Fy,Fz,Mx,My,Mz] applied BY the robot to the environment,
% resolved in the world frame ABOUT the same blade tip used by g03_model.
% Q rows are corresponding joint positions (rad), not arbitrary time offsets.
% bias can be an N-by-4 array or one row (e.g. estimated gravity torques).
% limits: optional 1-by-4 allowable absolute joint torques (N m).
assert(size(Q,2)==4 && size(W,2)==6 && size(Q,1)==size(W,1), ...
    'Expected N-by-4 Q and matched N-by-6 W.');
assert(all(isfinite(Q(:))) && all(isfinite(W(:))),'Use finite joint and wrench data.');
if nargin<4 || isempty(bias), bias=zeros(1,4); end
assert(size(bias,2)==4 && (size(bias,1)==1 || size(bias,1)==size(Q,1)));
tau=zeros(size(Q));
for i=1:size(Q,1)
    [~,~,~,Jw]=g03_model(Q(i,:),c);
    tau(i,:)=(Jw.'*W(i,:).').';
end
tau=tau+bias;
margin=[];
if nargin>=5 && ~isempty(limits)
    assert(numel(limits)==4 && all(limits(:)>0),'Provide four positive joint limits.');
    margin=reshape(limits,1,4)-abs(tau);
end
end
