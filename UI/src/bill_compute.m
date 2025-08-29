function [bill, P_plot] = bill_compute(L, P_in, t_hours, dt_min, tariff)
% BILL_COMPUTE  Exact billing.
% For 'Block', apply 3-tier daily structure with reset at each midnight:
%   Tier1: 0–100 kWh @$0.10, Tier2: next 100 kWh @$0.15, Tier3: >200 @$0.20
% For other tariffs, use dot(e, P).
%
% Returns:
%   bill   — total $ over the horizon
%   P_plot — per-interval price used for visualization (for Block: marginal tier
%            price by day; otherwise equals input P_in)

e = L * dt_min/60; % kWh/interval
N = numel(e);

switch tariff
    case 'Block'
        T1=100; T2=200; r1=0.10; r2=0.15; r3=0.20;
        P_plot = zeros(N,1);
        bill = 0;
        dayIdx = floor(t_hours/24);
        for d = unique(dayIdx').'
            m = (dayIdx==d);
            eDay = e(m);
            cumE = cumsum(eDay);
            pDay = r1*ones(sum(m),1);
            pDay(cumE > T1) = r2; pDay(cumE > T2) = r3;
            P_plot(m) = pDay;
            bill = bill + sum(eDay .* pDay);
        end

    otherwise
        % Replace NaN if any (shouldn't happen except Block)
        P_use = P_in; if any(isnan(P_use)), P_use(isnan(P_use)) = 0.12; end
        bill = dot(e, P_use);
        P_plot = P_use;
end
end