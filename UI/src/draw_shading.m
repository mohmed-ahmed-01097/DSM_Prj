function draw_shading(ax, t, mask, color, dt_h, alpha)
% Draw filled patches for boolean mask regions.
if ~any(mask), return; end
yTop = max(ylim(ax));
dmask = diff([false; mask(:); false]);
starts = find(dmask==1); ends = find(dmask==-1)-1;
for k=1:numel(starts)
    xs = [t(starts(k)) t(ends(k))+dt_h];
    patch(ax,[xs(1) xs(2) xs(2) xs(1)], [0 0 yTop yTop], color, ...
        'EdgeColor','none', 'FaceAlpha',alpha);
end
end