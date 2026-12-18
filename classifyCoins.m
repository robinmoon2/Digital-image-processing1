function coins = classifyCoins(coins, tol)
% CLASSIFYCOINS  Step 6: give each coin a value from its metal and its diameter.
%
%   coins : table from identifyCoins (needs diamMm, hue, ringRatio)
%   tol   : max allowed diameter error in mm (default 1.25 = half of the usual
%           2.5 mm step between two coins of the same metal)
%
% First the colour gives the metal, then the diameter is compared only with
% the coins made of this metal:
%   copper : 1c 2c 5c        gold : 10c 20c 50c
%   silver ring : 2 euro     gold ring : 1 euro

if nargin < 2, tol = 1.25; end

% Reference table (diameters in mm, values in euros)
refDiam  = [16.25 18.75 21.25 19.75 22.25 24.25 23.25 25.75];
refValue = [0.01  0.02  0.05  0.10  0.20  0.50  1.00  2.00];
refName  = {'1c','2c','5c','10c','20c','50c','1€','2€'};
refMetal = {'copper','copper','copper','gold','gold','gold','goldRing','silverRing'};

% Colour limits
maxRatioSilverRing = 0.65;   % ring much less coloured than the centre
minRatioGoldRing   = 1.75;   % ring much more coloured than the centre
hueLimit           = 76;     % deg, below = copper, above = gold

n     = height(coins);
value = zeros(n,1);
name  = cell(n,1);
metal = cell(n,1);
err   = zeros(n,1);

for i = 1:n                          % loop over the coins
    % 1. Metal from the colour
    if coins.ringRatio(i) < maxRatioSilverRing
        metal{i} = 'silverRing';
    elseif coins.ringRatio(i) > minRatioGoldRing
        metal{i} = 'goldRing';
    elseif coins.hue(i) < hueLimit
        metal{i} = 'copper';
    else
        metal{i} = 'gold';
    end

    % 2. Nearest diameter among the coins of this metal
    e = abs(coins.diamMm(i) - refDiam);
    e(~strcmp(refMetal, metal{i})) = inf;
    [err(i), best] = min(e);

    if err(i) <= tol
        value(i) = refValue(best);
        name{i}  = refName{best};
    else
        value(i) = 0;                % size and colour do not fit together
        name{i}  = '?';
    end
end

coins.metal = metal;
coins.name  = name;
coins.value = value;
coins.errMm = err;
end
