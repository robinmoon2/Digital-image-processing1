function k = estimateScale(diamPx)
% ESTIMATESCALE  Find the px/mm scale that best fits the euro diameters.
refDiam = [16.25 18.75 19.75 21.25 22.25 23.25 24.25 25.75];
kList   = linspace(max(diamPx)/30, min(diamPx)/14, 1500);  % allowed range
bestCost = inf;
for kk = kList
    cost = 0;
    for i = 1:numel(diamPx)
        cost = cost + min(abs(diamPx(i)/kk - refDiam));   % nearest coin
    end
    if cost < bestCost
        bestCost = cost;
        k = kk;
    end
end
end