function y = normalize_to_range(x, a, b)
xmin = min(x); xmax = max(x);
if xmax==xmin
    y = (a+b)/2*ones(size(x));
else
    y = a + (x - xmin) * (b - a) / (xmax - xmin);
end
end