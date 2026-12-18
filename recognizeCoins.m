function [coins, stages] = recognizeCoins(I0, pxPerMm)
% RECOGNIZECOINS  Full pipeline: photo of coins on an A4 sheet -> coin table.
%
%   I0      : RGB photo, the 4 corners of the sheet must be visible
%   pxPerMm : resolution of the rectified image (default 10 px/mm)
% - - - - - 
%   coins   : table with one row per coin (name, value, diamMm, metal, ...)
%   stages  : struct with the result of every step, used for the figures

if nargin < 2, pxPerMm = 10; end
seedCoeff = 0.6;

[I, k, corners, page] = rectifyPage(I0, pxPerMm);    % Step 0: flat A4 page
N                     = normalizePaper(I);           % Step 1: paper in white
smoothRGB             = smoothImage(N);              % Step 2: less noise
[mask, coinsOnly, sg] = segmentCoins(smoothRGB, k);  % Step 3: coin mask
[labels, sp]          = separateCoins(mask, seedCoeff);  % Step 4: touching coins
coins                 = identifyCoins(labels, k, N); % Step 5: size and colour
coins                 = classifyCoins(coins);        % Step 6: value

stages = struct('rectified', I, 'k', k, 'corners', corners, 'page', page, ...
    'normalized', N, 'smooth', smoothRGB, 'mask', mask, 'coinsOnly', coinsOnly, ...
    'segment', sg, 'separate', sp, 'labels', labels);
end
