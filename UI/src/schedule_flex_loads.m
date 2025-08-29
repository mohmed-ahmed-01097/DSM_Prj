function [flexP, schedTbl, usedGreedy] = schedule_flex_loads(L0, P, dt_min, devices, opts)
% SCHEDULE_FLEX_LOADS  Cost-minimizing, constraint-aware scheduling.
% INPUTS:
%   L0 [N,1]  : base load (kW)
%   P  [N,1]  : price ($/kWh); may be NaN for Block (we still minimize cost
%               by treating NaN as tier-1 baseline during placement)
%   dt_min    : time step (minutes)
%   devices   : struct array with fields:
%               .Name, .kWh, .Duration_h, .Auto (logical), .Start (HH:MM),
%               .Earliest_h, .Latest_h, .Power_kW
%   opts      : .Pcap_kW (cap on L0+flex)   [Inf => no cap]
%               .StartStep_min (granularity of start decisions)
% OUTPUTS:
%   flexP     : scheduled flexible power (kW)
%   schedTbl  : table of decisions
%   usedGreedy: true if intlinprog missing/fails and greedy used

if nargin<5, opts = struct(); end
if ~isfield(opts,'Pcap_kW'), opts.Pcap_kW = inf; end
if ~isfield(opts,'StartStep_min'), opts.StartStep_min = dt_min; end

N = numel(L0);
flexP = zeros(N,1); usedGreedy = false;

% Treat NaN prices (Block) as baseline for scheduling cost (we'll bill later)
P_cost = P;
if any(isnan(P_cost)), P_cost(isnan(P_cost)) = 0.12; end

% Normalize device fields + discrete durations
D  = numel(devices);
M  = zeros(D,1);  % duration in samples
PI = zeros(D,1);  % power kW
fixedStarts = nan(D,1);
for i = 1:D
    devices(i).Name = string(getfield_default(devices(i),'Name', sprintf('Dev_%d',i))); %#ok<GFLD>
    devices(i).Auto = logical(getfield_default(devices(i),'Auto', true));
    devices(i).Start= string(getfield_default(devices(i),'Start','00:00'));
    devices(i).Earliest_h = getfield_default(devices(i),'Earliest_h', 0);
    devices(i).Latest_h   = getfield_default(devices(i),'Latest_h', 24);
    pow = getfield_default(devices(i),'Power_kW', devices(i).kWh/devices(i).Duration_h);
    PI(i) = pow;
    M(i)  = max(1, round(devices(i).Duration_h*60/dt_min));

    if ~devices(i).Auto
        h0 = parseHHMM(devices(i).Start, 0);
        fixedStarts(i) = hour_to_index(h0, dt_min, N);
    end
end

% If Optimization Toolbox unavailable, use greedy immediately
haveMILP = ~isempty(which('intlinprog'));
if ~haveMILP
    [flexP, schedTbl] = greedy_schedule(L0,P_cost,dt_min,devices,M,PI,opts.Pcap_kW);
    usedGreedy = true; return;
end

% Decision variables: x_{i,s} ∈ {0,1} for feasible starts s ∈ S_i
startStep = max(1, round(opts.StartStep_min/dt_min));
S = cell(D,1);
for i=1:D
    eIdx = hour_to_index(devices(i).Earliest_h, dt_min, N);
    lIdx = hour_to_index(devices(i).Latest_h, dt_min, N);
    lIdx = max(eIdx, min(lIdx, N - M(i) + 1));  % fit entirely
    if isnan(fixedStarts(i))
        S{i} = eIdx:startStep:lIdx;
    else
        fs = max(eIdx, min(fixedStarts(i), lIdx));
        S{i} = fs;
    end
end

% Map (i,k) -> column index
idxOf = cell(D,1); col = 0;
for i=1:D
    idxOf{i} = zeros(numel(S{i}),1);
    for k=1:numel(S{i})
        col = col + 1;
        idxOf{i}(k) = col;
    end
end
nVars = col;
if nVars==0
    schedTbl = table(); return;
end

% Objective: minimize ∑_{i,k} x_{ik} * (PI(i)*∑_{t in run} P_cost(t))
f = zeros(nVars,1);
for i=1:D
    for k=1:numel(S{i})
        s = S{i}(k);
        runIdx = s:(s+M(i)-1); runIdx(runIdx>N) = [];
        f(idxOf{i}(k)) = PI(i) * sum(P_cost(runIdx));
    end
end

% Equality: one start per device
Aeq = zeros(D,nVars); beq = zeros(D,1);
for i=1:D
    if isempty(S{i}), continue; end
    Aeq(i, idxOf{i}) = 1; beq(i) = 1;
end

% Capacity: for each t, ∑_{i,k: t∈run(i,s)} x_{ik}*PI(i) ≤ Pcap - L0(t)
finiteCap = isfinite(opts.Pcap_kW);
if finiteCap
    rows = []; cols = []; vals = [];
    b = zeros(N,1);
    rowcnt = 0;
    for t=1:N
        rowcnt = rowcnt + 1;
        b(rowcnt) = max(0, opts.Pcap_kW - L0(t));
        for i=1:D
            for k=1:numel(S{i})
                s = S{i}(k);
                if t>=s && t<=s+M(i)-1
                    rows(end+1) = rowcnt; %#ok<AGROW>
                    cols(end+1) = idxOf{i}(k);
                    vals(end+1) = PI(i);
                end
            end
        end
    end
    A = sparse(rows,cols,vals,N,nVars);
else
    A = []; b = [];
end

lb = zeros(nVars,1); ub = ones(nVars,1);
intcon = 1:nVars;

try
    optsMILP = optimoptions('intlinprog','Display','off');
    [x,~,exitflag] = intlinprog(f,intcon,A,b,Aeq,beq,lb,ub,optsMILP);
    if exitflag <= 0
        [flexP, schedTbl] = greedy_schedule(L0,P_cost,dt_min,devices,M,PI,opts.Pcap_kW);
        usedGreedy = true; return;
    end
catch
    [flexP, schedTbl] = greedy_schedule(L0,P_cost,dt_min,devices,M,PI,opts.Pcap_kW);
    usedGreedy = true; return;
end

% Construct schedule and flexP
x = round(x);
flexP = zeros(N,1);
Name = strings(D,1); StartIndex=zeros(D,1); EndIndex=zeros(D,1);
Power_kW=zeros(D,1); Energy_kWh=zeros(D,1); StartHour=zeros(D,1); EndHour=zeros(D,1);

for i=1:D
    Name(i) = devices(i).Name;
    Power_kW(i) = PI(i);
    Energy_kWh(i) = PI(i)*(M(i)*dt_min/60);
    if isempty(S{i}), continue; end
    [~,kk] = max(x(idxOf{i}));
    s = S{i}(kk);
    StartIndex(i) = s; EndIndex(i) = s + M(i) - 1;
    StartHour(i)  = (s-1)*dt_min/60;
    EndHour(i)    = (EndIndex(i)-1)*dt_min/60;
    runIdx = s:EndIndex(i); runIdx(runIdx>N) = [];
    flexP(runIdx) = flexP(runIdx) + PI(i);
end

schedTbl = table(Name, StartIndex, StartHour, EndIndex, EndHour, Power_kW, Energy_kWh);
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