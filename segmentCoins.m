function [mask, coinsOnly, stages] = segmentCoins(smoothRGB, k)
% SEGMENTCOINS  Step 3: separate the coins from the white paper with a binary mask.
%
%   smoothRGB : output of smoothImage (paper = [1 1 1])
%   k         : scale in px/mm, all sizes below are given in mm
%
%   mask      : logical, true = coin, false = paper
%   coinsOnly : RGB image with the paper set to black
%   stages    : struct with intermediate images for the report
%
% Feature  : dE = colour distance to the paper in L*a*b*.
% Threshold: half of the highest dE found within 2 mm (half-maximum rule).
%            Copper has a strong contrast and silver a weak one, so one global
%            threshold is too high for silver and too low for copper.

rPeakMm  = 2.0;     % neighbourhood used to find the local contrast
minDE    = 10;      % below this colour distance a pixel is always paper
rCloseMm = 1.2;     % closes gaps in the outline of a silver ring
rOpenMm  = 3.0;     % removes everything thinner than 6 mm (folds, shadows)
minDiam  = 14;      % mm, smaller than the smallest coin (1c = 16.25 mm)

%% Feature: distance to white paper, which is (L,a,b) = (100,0,0)
lab = rgb2lab(smoothRGB);
dE  = sqrt((lab(:,:,1) - 100).^2 + lab(:,:,2).^2 + lab(:,:,3).^2);
dE  = imgaussfilt(dE, 0.2*k);

%% Adaptive threshold: half of the local maximum
localMax = imdilate(dE, strel('disk', round(rPeakMm*k)));
level    = max(0.5 * localMax, minDE);
bw       = dE > level;

%% Clean the mask
% A thin strip of table can stay along the border of the page. Remove it BEFORE
% filling: a closed frame would be filled and the whole page would become a coin.
noFrame = imclearborder(bw);
closed = imclose(noFrame, strel('disk', round(rCloseMm*k)));    % close the outlines
filled = imfill(closed, 'holes');                          % outline -> full disc
opened = imopen(filled, strel('disk', round(rOpenMm*k)));  % remove thin objects
mask   = bwareaopen(opened, round(pi * (minDiam/2)^2 * k^2));

%% Extract the coins
coinsOnly = min(smoothRGB, 1) .* mask;
stages = struct('feature', dE, 'level', level, 'binary', bw, ...
    'closed', closed, 'filled', filled, 'opened', opened, 'final', mask);
end
