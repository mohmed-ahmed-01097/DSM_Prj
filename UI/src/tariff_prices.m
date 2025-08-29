function P = tariff_prices(inputs, t_hours, rtpVol, seed, cppStart, cppDur, rgdpAmp)
% tariff_prices - Generate electricity price profile according to model
% Repeats the 24-hour pattern over the full simulation period
%
% Inputs:
%   inputs   - struct(dt_min,hours,tariff,season,loadProf)
%   t_hours  - Time vector in hours (full simulation, e.g., 24*7)
%   rtpVol   - RTP volatility (0–1)
%   seed     - Random seed
%   cppStart - Hour of CPP start
%   cppDur   - CPP duration in hours
%   rgdpAmp  - RGDP amplitude (0–1)
%
% Output:
%   P        - Price vector same length as t_hours

rng(seed); % reproducibility

% --- generate 24-hour vector ---
N_day = 24*60/inputs.dt_min;           % points in 1 day
t_day = (0:N_day-1)'*inputs.dt_min/60; % 0..24h

% Generate base 24-hour price
basePrice = 0.12; % $/kWh

%% Base reference price ($/kWh) - hours 0..24
switch inputs.tariff
    case 'Flat'
        P = basePrice * ones(size(t_hours));
    case 'Block'
        % Price per interval shown ~ 0.10..0.20 as indicative.
        % (Block tiers applied accurately in bill_compute)
        P = zeros(size(t_hours));
    case 'TOU'
        hr = mod(t_day,24);
        P_day = 0.08*ones(N_day,1);
        P_day(hr>=7 & hr<11) = 0.15;
        P_day(hr>=18 & hr<23) = 0.20;

        % --- Repeat over full simulation period ---
        n_total = length(t_hours);
        n_repeat = ceil(n_total/N_day);
        P_day = repmat(P_day, 1, n_repeat);
        P     = P_day(1:n_total); % trim to exact length

    case 'RTP'
        rng(seed);
        base = 0.155 + 0.015*sin(2*pi*(t_hours-16)/24) - 0.015*sin(2*pi*(t_hours)/8);
        noise = rtpVol*0.02*randn(size(t_hours));
        P = base + noise;
        % scale to [0.06, 0.25]
        P = normalize_to_range(P, 0.06, 0.25);
    case 'Seasonal'
        switch inputs.season
            case 'Winter',       P = 0.10 * ones(size(t_hours));
            case 'Summer',       P = 0.20 * ones(size(t_hours));
            otherwise,           P = 0.12 * ones(size(t_hours));
        end
    case 'CPP'
        P_day = basePrice * ones(N_day,1);
        idxStart = hour_to_index(cppStart, inputs.dt_min, numel(t_day));
        durN = round(cppDur*60/inputs.dt_min);
        idxEnd = min(idxStart+durN-1, numel(t_day));
        P_day(idxStart:idxEnd) = 0.50;

        % --- Repeat over full simulation period ---
        n_total = length(t_hours);
        n_repeat = ceil(n_total/N_day);
        P_day = repmat(P_day, 1, n_repeat);
        P     = P_day(1:n_total); % trim to exact length

    case 'RGDP'
        % Renewable profile: bell-shaped midday peak (0..1)
        R = rgdpAmp * exp(-0.5*((t_day-13)/3.2).^2);
        R = min(max(R,0),1);
        % Map R to price: <0.2 -> 0.15, >0.5 -> 0.05, linear in between
        P_day = zeros(size(R));
        for i=1:numel(R)
            if R(i) <= 0.2
                P_day(i) = 0.15;
            elseif R(i) >= 0.5
                P_day(i) = 0.05;
            else
                % linear from (0.2,0.15) to (0.5,0.05)
                P_day(i) = 0.15 - (R(i)-0.2)*(0.10/0.3);
            end
        end

        % --- Repeat over full simulation period ---
        n_total = length(t_hours);
        n_repeat = ceil(n_total/N_day);
        P_day = repmat(P_day, 1, n_repeat);
        P     = P_day(1:n_total); % trim to exact length

    otherwise
        error('Unknown tariff model: %s', model);
end
end