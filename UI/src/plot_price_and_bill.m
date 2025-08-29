function cumBill = plot_price_and_bill(ax, t_hours, L, P_in, tariff, dt_min, metaP)
% PLOT_PRICE_AND_BILL  Left axis: price + interval cost bars.
% Right axis: cumulative bill. Adds TOU/CPP shading. For Block tariff,
% computes per-day marginal tier prices so the display aligns with billing.

N = numel(t_hours);
dt_h = dt_min/60;
e = L * dt_h;              % kWh/interval
% Derive per-interval price for plotting (handle Block)
switch tariff
    case 'Block'
        % daily marginal tiers (same as in bill_compute)
        T1=100; T2=200; r1=0.10; r2=0.15; r3=0.20;
        P = zeros(N,1);
        dayIdx = floor(t_hours/24);
        for d = unique(dayIdx').'
            m = (dayIdx==d);
            cumE = cumsum(e(m));
            pDay = r1*ones(sum(m),1);
            pDay(cumE > T1) = r2; pDay(cumE > T2) = r3;
            P(m) = pDay;
        end
    otherwise
        P = P_in;
        if any(isnan(P)), P(isnan(P)) = 0.12; end
end

costInterval = e .* P;
cumBill = cumsum(costInterval);

cla(ax); hold(ax,'on');         % clear current axes
yyaxis(ax,'left'); cla(ax);     % clear left axis
yyaxis(ax,'right'); cla(ax);    % clear right axis
yyaxis(ax,'left');              % return to left axis for plotting

% Shading for CPP windows
if isfield(metaP,'cppMask') && any(metaP.cppMask)
    mask = metaP.cppMask;
    draw_shading(ax, t_hours, mask, [1 0.9 0.9], dt_h, 0.5);
end

% Light tint for TOU bands
if isfield(metaP,'touBand')
    tint_sh = metaP.touBand=="shoulder";
    tint_pk = metaP.touBand=="peak";
    draw_shading(ax, t_hours, tint_sh, [0.92 0.96 1.00], dt_h, 0.2);
    draw_shading(ax, t_hours, tint_pk, [0.95 0.92 1.00], dt_h, 0.2);
end

% Bars for interval cost
bar(ax, t_hours, costInterval, 1.0, 'FaceAlpha',0.35, 'EdgeColor','none');

% Price curve (left axis)
plot(ax, t_hours, P, 'LineWidth',1.8);

% Cumulative bill (right axis)
yyaxis(ax,'right');
plot(ax, t_hours, cumBill, 'LineWidth',1.8, 'LineStyle','-');
ylabel(ax, 'Cumulative bill [$]');

yyaxis(ax,'left');
ylabel(ax, 'Price [$ / kWh]');
xlabel(ax, 'Hour of horizon');
title(ax, 'Price, interval cost, cumulative bill');
grid(ax,'on');
xlim(ax, [0, max(t_hours)+eps]);

legend(ax, {'Interval cost [$]','Price [$ / kWh]','Cumulative bill [$]'}, ...
    'Location','northwest');

hold(ax,'off');
end
