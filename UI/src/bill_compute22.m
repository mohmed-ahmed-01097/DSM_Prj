function [bill,P] = bill_compute(L, P, dt_min, tariff)
% Compute bill in $
e = L * dt_min/60; % kWh per interval
switch tariff
    case 'Block'
        % Daily block tiers approximated by dividing monthly tiers by 30:
        T1 = 100;   % kWh
        T2 = 200;   % kWh
        r1 = 0.10; r2 = 0.15; r3 = 0.20;
        E = sum(e);
        e1 = min(E, T1);
        e2 = min(max(E-T1,0), T2-T1);
        e3 = max(E-T2,0);
        bill = e1*r1 + e2*r2 + e3*r3;

        % For visualization, we start with baseline 0.10 then adjust in billing.
        % Price per interval shown ~ 0.10..0.20 as indicative.
        % (Block tiers applied accurately in bill_compute)
        % Here show marginal ladder by cumulative share of day.
        temp_E = 0;
        for i = 1:length(e)
            temp_E = temp_E + e(i);
            if (temp_E > T2)
                P(i) = r3;
            elseif(temp_E > T1)
                P(i) = r2;
            else
                P(i) = r1;
            end
        end
    otherwise
        bill = dot(e, P);
end
end
