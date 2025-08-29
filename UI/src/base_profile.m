function L = base_profile(t, profileID)
% base_profile - Generate repeated 24h household load profile
%
% Inputs:
%   t          - time vector in hours (can be >24h)
%   profileID  - integer 1..10 selects different load shape
%
% Output:
%   L          - load profile (kW)

    if nargin < 2
        profileID = 1; % default
    end

    % reduce to 0-24h cycle
    tDay = mod(t,24);

    switch profileID
        case 1
            % Morning + evening peaks
            bg = 0.3;
            p1 = 1.8*exp(-0.5*((tDay-8)/1.2).^2);
            p2 = 2.5*exp(-0.5*((tDay-19)/1.8).^2);
            midday = 0.4*exp(-0.5*((tDay-13)/3.5).^2);
            L = bg + p1 + p2 + 0.2*midday;

        case 2
            % High night usage (night owl family)
            bg = 0.4;
            night = 1.5*exp(-0.5*((tDay-2)/2).^2);
            eve   = 2.0*exp(-0.5*((tDay-21)/1.5).^2);
            L = bg + night + eve;

        case 3
            % Working family (high evening load only)
            bg = 0.25;
            eve = 3.0*exp(-0.5*((tDay-20)/2).^2);
            L = bg + eve;

        case 4
            % Stay-at-home (spread load all day)
            bg = 0.5;
            mid = 1.5*exp(-0.5*((tDay-12)/4).^2);
            L = bg + mid;

        case 5
            % Early risers (big morning load)
            bg = 0.3;
            morn = 2.5*exp(-0.5*((tDay-7)/1.5).^2);
            eve  = 1.0*exp(-0.5*((tDay-19)/2).^2);
            L = bg + morn + eve;

        case 6
            % Shift workers (peak at midnight)
            bg = 0.3;
            mid = 2.5*exp(-0.5*((tDay-0)/2).^2);
            morn = 1.0*exp(-0.5*((tDay-9)/2).^2);
            L = bg + mid + morn;

        case 7
            % High midday load (AC or cooking)
            bg = 0.4;
            mid = 3.0*exp(-0.5*((tDay-13)/2).^2);
            eve = 1.0*exp(-0.5*((tDay-19)/2).^2);
            L = bg + mid + eve;

        case 8
             % Almost flat load but with small random fluctuations
            base = 1.5; % kW
            noise = 0.2*sin(2*pi*tDay/24*3) ...   % 3 cycles per day
                  + 0.1*sin(2*pi*tDay/24*12) ... % higher freq variation
                  + 0.05*randn(size(tDay));      % random noise
            L = max(0, base + noise); % keep non-negative

        case 9
            % Weekend-like: late morning, late evening
            bg = 0.3;
            morn = 1.5*exp(-0.5*((tDay-10)/2).^2);
            late = 2.5*exp(-0.5*((tDay-22)/1.5).^2);
            L = bg + morn + late;

        case 10
            % Very energy-efficient (low overall)
            L = 0.2 + 0.5*exp(-0.5*((tDay-19)/3).^2);

        otherwise
            error('profileID must be between 1 and 10');
    end
end
