function cache = computeLoadTariff(ui, cache)
% computeLoadTariff - recomputes load & tariff only if UI values changed
%
% Inputs:
%   ui    - struct with handles (ui.ddDtTime, ui.ddPlotRange, ui.ddTariff, ui.ddSeason, ...)
%   cache - struct storing last used inputs and results
%
% Usage:
%   persistent cache
%   [L0,P,t,N,dt_min] = computeLoadTariff(ui, cache);

    if nargin < 2 || isempty(cache)
        cache = struct();
    end

    % --- Current selections ---
    dt_min     = str2double(erase(ui.ddDtTime.Value,'_min'));  % e.g. "15_min" -> 15
    plotRange  = ui.ddPlotRange.Value;                         % 'Day','Week','Month'
    tariff     = ui.ddTariff.Value;                            % 'Flat','TOU',...
    season     = ui.ddSeason.Value;                            % 'Winter',...
    loadProf   = str2double(ui.ddLoadProf.Value);              % '1',...
    
    % --- Compute new ---
    switch plotRange
        case 'Day'
            hours = 24;
        case 'Week'
            hours = 24*7;
        case 'Month'
            hours = 24*30;
        otherwise
            hours = 24;
    end

    % --- Hash inputs into a struct ---
    inputs = struct('dt_min',dt_min,'hours',hours,'tariff',tariff,...
                    'season',season,'loadProf',loadProf);

    
    % --- If inputs are same as last time, return cached results ---
    if isfield(cache,'inputs') && isequal(inputs, cache.inputs)
        %return;

        L0     = cache.L0;
        N      = cache.N;
        t_hours= cache.t_hours;
          
    else

        N = hours*60/dt_min;
        t_hours = (0:N-1)'*dt_min/60; % hours

        % Base household load
        L0 = base_profile(t_hours, loadProf);
%         L0 = scale_energy_to(L0, 20, dt_min);
%         if max(L0) > 4
%             L0 = min(L0,4);
%             L0 = scale_energy_to(L0, 20, dt_min);
%         end
    end

    % Tariff prices
    rtpVol   = ui.slRTPvol.Value;
    seed     = ui.spSeed.Value;
    cppStart = ui.spCPPstart.Value;
    cppDur   = ui.spCPPdur.Value;
    rgdpAmp  = ui.slRGDPamp.Value;

    P = tariff_prices(inputs, t_hours, rtpVol, seed, cppStart, cppDur, rgdpAmp);

    % --- Store in cache for next call ---
    cache.L0      = L0;
    cache.P       = P;
    cache.N       = N;
    cache.t_hours = t_hours;
    cache.inputs  = inputs;

end


%% ===== Helper functions =====
function Ls = scale_energy_to(L, target_kWh, dt_min)
    E = sum(L)*dt_min/60;
    if E == 0
        Ls = L;
    else
        Ls = L*(target_kWh/E);
    end
end
