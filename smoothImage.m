function [smoothRGB, smoothGray] = smoothImage(I)
% SMOOTHIMAGE  Step 2: reduce noise and paper texture before segmentation.
%
%   I          : RGB image from normalizePaper (paper = [1 1 1])
%
%   smoothRGB  : smoothed colour image
%   smoothGray : same in grayscale
%
% Bilateral filter: smooths the flat areas but keeps the coin edges sharp.
I = im2double(I);
patch = I(1:min(50,end), 1:min(50,end), :);   % corner of the sheet = paper only
param = 2 * var(patch(:));                    % smoothing strength from the paper noise
param = max(param, 1e-4);                     % must be > 0, also on a perfect image

smoothRGB  = imbilatfilt(I, param);
smoothGray = rgb2gray(smoothRGB);
end
