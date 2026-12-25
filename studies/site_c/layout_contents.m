function c = layout_contents(site, CT, xy)
%LAYOUT_CONTENTS  The fictional contents of a layout (file *_contents.csv) in metres east/north of the middle of the fence.
%   Rule for the access road: it ends on the first public road or track (an OpenStreetMap way of the site) that it meets on its way from the gate;
%   if it meets none it keeps its drawn end. c.access_trimmed says which. Nothing here is a real facility: gate, roads and blocks are invented.
c = struct('access', [], 'inner', [], 'blocks', {{}}, 'access_trimmed', false, 'access_end_way', NaN);
a = CT(CT.kind == "access_road", :);  c.access = xy(a.lat, a.lon);
a = CT(CT.kind == "inner_road", :);  c.inner = xy(a.lat, a.lon);
nm = unique(CT.name(CT.kind == "block"), 'stable');
for i = 1:numel(nm), a = CT(CT.name == nm(i), :);  q = xy(a.lat, a.lon);  c.blocks{end+1} = [q; q(1,:)]; end
best = Inf;
if isfield(site, 'roads') && ~isempty(site.roads) && isfield(site.roads, 'ways')
    for w = 1:numel(site.roads.ways)
        R = xy(site.roads.ways(w).lat(:), site.roads.ways(w).lon(:));
        [xi, yi] = polyxpoly(c.access(:,1), c.access(:,2), R(:,1), R(:,2));
        if ~isempty(xi)
            d = hypot(xi - c.access(1,1), yi - c.access(1,2));  [dm, j] = min(d);
            if dm < best, best = dm;  hit = [xi(j) yi(j)];  c.access_end_way = site.roads.ways(w).id; end
        end
    end
end
if isfinite(best), c.access = [c.access(1,:); hit];  c.access_trimmed = true; end
end
