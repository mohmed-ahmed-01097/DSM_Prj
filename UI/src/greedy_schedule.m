function [flexP, schedTbl] = greedy_schedule(L0,P,dt_min,devices,M,PI,Pcap)
% GREEDY_SCHEDULE  Cheaper fallback that respects capacity and time windows.
N = numel(P); D = numel(devices);
flexP = zeros(N,1);
StartIndex=zeros(D,1); EndIndex=zeros(D,1);
Name=strings(D,1); Power_kW=zeros(D,1); Energy_kWh=zeros(D,1); StartHour=zeros(D,1); EndHour=zeros(D,1);

% Candidate starts per device
cand = cell(D,1);
for i=1:D
    eIdx = hour_to_index(devices(i).Earliest_h, dt_min, N);
    lIdx = hour_to_index(devices(i).Latest_h, dt_min, N);
    lIdx = max(eIdx, min(lIdx, N - M(i) + 1));
    if devices(i).Auto
        cand{i} = eIdx:lIdx;
    else
        fs = hour_to_index(parseHHMM(devices(i).Start,0), dt_min, N);
        cand{i} = max(eIdx, min(fs, lIdx));
    end
end

% Rank devices by cheapest achievable average price window
bestAvg = inf(D,1); bestS = zeros(D,1);
for i=1:D
    S = cand{i};
    if isempty(S), bestAvg(i)=inf; bestS(i)=0; continue; end
    a = inf; sBest=S(1);
    for s=S
        idx = s:min(s+M(i)-1,N); m=numel(idx); if m==0, continue; end
        aNow = mean(P(idx),'omitnan');
        if aNow < a, a = aNow; sBest=s; end
    end
    bestAvg(i)=a; bestS(i)=sBest;
end
[~, order] = sort(bestAvg,'ascend');

for jj=1:D
    i = order(jj);
    Name(i)=devices(i).Name; Power_kW(i)=PI(i);
    Energy_kWh(i)= PI(i)*(M(i)*dt_min/60);
    S = cand{i};
    if isempty(S), continue; end
    % Try starts sorted by avg cost
    costs = arrayfun(@(s) mean(P(s:min(s+M(i)-1,N)),'omitnan'), S);
    [~,perm]=sort(costs,'ascend');
    placed=false;
    for kk=perm(:)'
        s=S(kk); idx = s:min(s+M(i)-1,N);
        if ~isfinite(Pcap) || all(L0(idx)+flexP(idx)+PI(i) <= Pcap+1e-9)
            flexP(idx) = flexP(idx) + PI(i);
            StartIndex(i)=s; EndIndex(i)=idx(end);
            StartHour(i)=(s-1)*dt_min/60; EndHour(i)=(idx(end)-1)*dt_min/60;
            placed=true; break
        end
    end
    if ~placed
        StartIndex(i)=0; EndIndex(i)=0; StartHour(i)=NaN; EndHour(i)=NaN;
    end
end

schedTbl = table(Name, StartIndex, StartHour, EndIndex, EndHour, Power_kW, Energy_kWh);
end