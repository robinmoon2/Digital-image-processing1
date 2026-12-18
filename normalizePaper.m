function [N, paper] = normalizePaper(I)
% NORMALIZEPAPER  Step 1: divide the image by the colour of the paper.
%
%   I     : rectified RGB image of the sheet (uint8 or double)
%
%   N     : double RGB image where the paper is white = [1 1 1] everywhere.
%           Glare can be brighter than the paper, so values > 1 are possible.
%   paper : estimated paper colour at each pixel (same size as I)
%
% The paper in a photo is never really white: it is bluish, and darker on the
% side away from the light. The paper colour is modelled by a smooth surface
%     c(x,y) = c1 + c2*x + c3*y + c4*x^2 + c5*x*y + c6*y^2     (per channel)
% fitted on the paper pixels only. Coins are rejected as outliers.

I = im2double(I);
[H, W, ~] = size(I);

%% 1. Fit on a small image (fast, and the averaging removes noise)
s = imresize(I, 0.1, 'box');
[h, w, ~] = size(s);
A = surfaceTerms(h, w);
V = reshape(s, [], 3);                        % one row per pixel: [R G B]

isPaper = true(h*w, 1);
for it = 1:15
    c   = A(isPaper, :) \ V(isPaper, :);      % least squares
    res = vecnorm(V - A*c, 2, 2);             % colour distance to the surface
    sigma   = 1.4826 * median(res(isPaper));  % robust standard deviation
    isPaper = res < max(3*sigma, 0.01);       % coins are far from the surface
end

%% 2. Evaluate the surface at full size and divide
paper = reshape(surfaceTerms(H, W) * c, H, W, 3);
paper = max(paper, 0.05);                     % never divide by ~0
N     = I ./ paper;
end

function A = surfaceTerms(h, w)
[x, y] = meshgrid(linspace(-1, 1, w), linspace(-1, 1, h));
x = x(:);  y = y(:);
A = [ones(h*w, 1), x, y, x.^2, x.*y, y.^2];
end
