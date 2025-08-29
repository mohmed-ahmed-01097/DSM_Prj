function [P, meta] = tariff_prices_horizon(inputs, t_hours, rtpVol, seed, cppStart, cppDur, rgdpAmp)
% TARIFF_PRICES_HORIZON  Horizon-aware price vector + metadata for plotting.
%   • Flat/Seasonal: constant
%   • TOU: weekday/weekend bands (off/shoulder/peak)
%   • CPP: daily event windows at cppStart..cppStart+cppDur
%   • RGDP: per-day bell-shaped solar effect mapped to prices
%   • RTP: nonrepeating drift + OU-like noise across the entire horizon
%   • Block: P = NaN (billing handled separately; marginal tiers shown in plot)

rng(seed);
N       = numel(t_hours);
dt_h    = inputs.dt_min/60;
days    = floor(t_hours/24);
hod     = t_hours - 24*days;
isWeekend = mod(days,7) >= 5;   % assume day0=Mon; Sat/Sun => weekend

P = zeros(N,1);
cppMask = false(N,1);
touBand = categorical(repmat("off",N,1),["off","shoulder","peak"]);

switch inputs.tariff
    case 'Flat'
        P(:) = 0.12;

    case 'Seasonal'
        switch inputs.season
            case 'Winter', P(:) = 0.10;
            case 'Summer', P(:) = 0.20;
            otherwise,     P(:) = 0.12;
        end

    case 'TOU'
        wk = ~isWeekend;
        off = true(N,1);
        sh  = wk & (hod>=7  & hod<11);
        pk  = wk & (hod>=18 & hod<23);
        off(sh|pk) = false;

        P(off) = 0.08;
        P(sh)  = 0.15;  touBand(sh) = "shoulder";
        P(pk)  = 0.20;  touBand(pk) = "peak";

    case 'CPP'
        base = 0.12; P(:)=base;
        for d = unique(days').'
            s = cppStart + 24*d;
            e = s + cppDur;
            m = (t_hours >= s) & (t_hours < e);
            cppMask(m) = true;
        end
        P(cppMask) = 0.50;

    case 'RGDP'
        for d = unique(days').'
            m = (days==d);
            tLocal = hod(m);
            R = rgdpAmp * exp(-0.5*((tLocal-13)/3.2).^2); % 0..1 around midday
            pDay = zeros(size(R));
            for i=1:numel(R)
                if R(i) <= 0.2
                    pDay(i) = 0.15;
                elseif R(i) >= 0.5
                    pDay(i) = 0.05;
                else
                    pDay(i) = 0.15 - (R(i)-0.2)*(0.10/0.3);
                end
            end
            P(m) = pDay;
        end

    case 'RTP'
        base  = 0.155 + 0.012*sin(2*pi*(t_hours-16)/24) - 0.010*sin(2*pi*t_hours/8);
        % Discrete OU noise
        sigma = rtpVol * 0.025; theta = 0.20; mu = 0;
        eps = zeros(N,1);
        for k=2:N
            eps(k) = eps(k-1) + theta*(mu - eps(k-1))*dt_h + sigma*sqrt(dt_h)*randn;
        end
        P = base + eps;
        P = max(0.05, min(0.40, P));

    case 'Block'
        P(:) = NaN; % use marginal tiers per-interval during billing/plotting

    otherwise
        error('Unknown tariff model: %s', inputs.tariff);
end

meta.isWeekend = isWeekend;
meta.cppMask   = cppMask;
meta.touBand   = touBand;
meta.notes     = sprintf('%s over %d h, dt=%.2f h', inputs.tariff, inputs.hours, dt_h);
end