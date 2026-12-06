function xy=g03_grid_locations(c)
% IDs 1:9 count in increasing X first, then increasing Y.
% Use 10 mm extra margin beyond the nominal print footprint.
m=c.partXY/2+.010;
x=linspace(c.bedXY(1,1)+m(1),c.bedXY(1,2)-m(1),3);
y=linspace(c.bedXY(2,1)+m(2),c.bedXY(2,2)-m(2),3);
assert(x(1)<x(3) && y(1)<y(3),'Bed too small for selected footprint and margin.');
[X,Y]=ndgrid(x,y); xy=[X(:),Y(:)];
end
