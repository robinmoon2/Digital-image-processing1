function [labels, stages] = separateCoins(mask, seedCoeff)
% SEPARATECOINS  Step 4: split touching coins with distance transform + watershed.
%   mask      : logical, true = coin
%   seedCoeff : fraction of each blob's peak kept as seed
if nargin < 2, seedCoeff = 0.8; end

% Distance from each coin pixel to the NEAREST paper pixel (black pixel)
D = bwdist(~mask);

% threshold relative to the maximum of EACH blob
seeds = false(size(mask));
CC = bwconncomp(mask);
for k = 1:CC.NumObjects
    idx  = CC.PixelIdxList{k};
    dmax = max(D(idx));
    seeds(idx) = D(idx) > seedCoeff * dmax;
end

% Landscape: peaks -> valleys, seeds + background as minima
landscape = imimposemin(-D, seeds | ~mask);

% Watershed 
L = watershed(landscape);
L(~mask) = 0;                         % remove the paper basin

% Renumber consecutively; 4-connectivity so regions can't reconnect diagonally across a 1-pixel watershed line
labels = bwlabel(L > 0, 4);

stages = struct('dist', D, 'seeds', seeds, ...
    'landscape', landscape, 'labels', labels);
end