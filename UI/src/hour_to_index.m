function idx = hour_to_index(h, dt_min, N)
idx = floor(h*60/dt_min)+1;
idx = max(1, min(N, idx));
end