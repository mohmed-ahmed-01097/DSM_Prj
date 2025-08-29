function cache = computeLoadTariff_cached(inputs, rtpVol, seed, cppStart, cppDur, rgdpAmp, cache)
% COMPUTELOADTARIFF_CACHED  Builds base profile + horizon-aware tariff.
% Caches by (dt_min, hours, tariff, season, loadProf, rtpVol, seed, cpp,...).

if nargin<7 || isempty(cache)
    cache = struct();
end

% Detect change in "shape" inputs (recompute grid/load)
shapeInputs = rmfield(inputs, {'tariff','season'}); % grid & base depend on dt/hours/loadProf
if ~isfield(cache,'shapeInputs') || ~isequal(cache.shapeInputs, shapeInputs)
    N = inputs.hours*60/inputs.dt_min;
    t_hours = (0:N-1)'*inputs.dt_min/60;
    L0 = base_profile(t_hours, inputs.loadProf);  % kW
    % Optional normalization to ~20 kWh/day (commented for purity):
    % L0 = scale_energy_to(L0, 20*(inputs.hours/24), inputs.dt_min);
    cache.N = N; cache.t_hours = t_hours; cache.L0 = L0; cache.shapeInputs = shapeInputs;
end

% (Re)compute tariff series when any tariff parameter changes
tariffInputs = inputs; % includes tariff + season
paramKey = [rtpVol ifelse(isempty(rtpVol),NaN,rtpVol) ... %#ok<NBRAK>
    ifelse(isempty(seed),NaN,seed) ifelse(isempty(cppStart),NaN,cppStart) ...
    ifelse(isempty(cppDur),NaN,cppDur) ifelse(isempty(rgdpAmp),NaN,rgdpAmp)]; %#ok<NBRAK>
% robust key structure:
newKey = struct('inputs',tariffInputs,'rtpVol',rtpVol,'seed',seed,'cppStart',cppStart,'cppDur',cppDur,'rgdpAmp',rgdpAmp);

if ~isfield(cache,'tariffKey') || ~isequal(cache.tariffKey, newKey)
    [P, metaP] = tariff_prices_horizon(inputs, cache.t_hours, rtpVol, seed, cppStart, cppDur, rgdpAmp);
    cache.P = P;
    cache.metaP = metaP;
    cache.tariffKey = newKey;
end
end

%% ========================================================================
%  SMALL HELPERS
%  ========================================================================

function Ls = scale_energy_to(L, target_kWh, dt_min)
% SCALE_ENERGY_TO  Affine scaling to match daily energy target.
E = sum(L)*dt_min/60;
Ls = ifelse(E==0, L, L*(target_kWh/E));
end

function idx = hour_to_index(h, dt_min, N)
% Convert hour-of-horizon (0..H) to 1-based index in [1..N].
idx = floor(h*60/dt_min) + 1;
idx = max(1, min(N, idx));
end

function y = ifelse(cond, a, b)
% Vectorized ternary
if cond, y = a; else, y = b; end
end

function v = getfield_default(s, field, default)
% Safe getfield with default fallback
if isfield(s,field) && ~isempty(s.(field)), v = s.(field); else, v = default; end
end

function h = parseHHMM(str, fallback)
% Parse 'HH:MM' into hours (double). fallback used if parsing fails.
try
    t0 = datetime(string(str),'InputFormat','HH:mm');
    h  = hour(t0) + minute(t0)/60;
catch, h = fallback;
end
end

function s = hourToHHMM(h)
% Convert fractional hour to 'HH:MM' (24h clock), wrapping as needed.
h = mod(h,24);
HH = floor(h); MM = round((h - HH)*60);
if MM==60, MM=0; HH=mod(HH+1,24); end
s = sprintf('%02d:%02d', HH, MM);
end