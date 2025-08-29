function P = tou_profile(t)
% Off-Peak (22–6): 0.08
% Peak (6–10, 17–21): 0.20
% Shoulder: 0.12
P = 0.12*ones(size(t));
off = (t>=22 | t<6);
peak = ((t>=6 & t<10) | (t>=17 & t<21));
P(off)  = 0.08;
P(peak) = 0.20;
end