function [J, k, corners, stages] = rectifyPage(I, pxPerMm, paperMm)
% RECTIFYPAGE  Step 0: find the sheet of paper and warp it to a flat top-down view.
%
%   I       : RGB photo that shows the whole sheet with its 4 corners
%   pxPerMm : resolution of the rectified image (default 10 px/mm)
%   paperMm : sheet size [short long] in mm (default A4 = [210 297])
%
%   J       : rectified RGB image, the sheet fills the whole image
%   k       : scale of J in px/mm (= pxPerMm, known exactly, nothing estimated)
%   corners : 4x2 [x y] sheet corners in I, clockwise from the top left
%   stages  : struct with intermediate results for the report
%
% Method: white mask -> biggest blob -> rough corners -> straight line fitted
% on each side -> corners = line intersections -> projective transform.

if nargin < 2 || isempty(pxPerMm), pxPerMm = 10; end
if nargin < 3 || isempty(paperMm), paperMm = [210 297]; end

%% 1. Mask of the white paper (bright and colourless)
hsv   = rgb2hsv(im2double(I));
white = mat2gray(hsv(:,:,3) - hsv(:,:,2));   % paper highest than background ( wood ) !!! metal
bw    = imbinarize(white, graythresh(white));
bw    = imopen(bw, strel('disk', 5));        % cut thin bridges to other white areas

% The sheet should not touch the frame (a wall or window in the back can): drop border blobs, unless removes too much.
inner = imclearborder(bw);
if nnz(inner) > 0.05 * numel(bw), bw = inner; end
bw = bwareafilt(bw, 1);                      % biggest blob = the sheet
bw = imfill(bw, 'holes');                    % fill coins and punched holes

%% 2. Rough corners: the biggest 4-sided polygon inside the outline of the sheet
% This works for any rotation of the sheet in the photo.
B = bwboundaries(bw, 'noholes');  B = B{1};
x = B(:,2);  y = B(:,1);
[~, tl] = min(x + y);   [~, tr] = max(x - y);
[~, br] = max(x + y);   [~, bl] = min(x - y);
c0 = [x([tl tr br bl]) y([tl tr br bl])];         % already clockwise

%% 3. Refine: fit a straight line on each side, corners = intersections
P     = [x y];
lines = zeros(4, 3);                         % a*x + b*y + c = 0
for s = 1:4
    p1 = c0(s, :);  p2 = c0(mod(s, 4) + 1, :);
    L  = norm(p2 - p1);  u = (p2 - p1) / L;  nrm = [-u(2) u(1)];
    t  = (P - p1) * u';                      % position along the side
    d  = abs((P - p1) * nrm');               % distance from the rough side
    on = t > 0.1*L & t < 0.9*L & d < max(3, 0.02*L);   % skip the corners
    Q  = P(on, :);
    for it = 1:5                             % robust fit: drop points far from the line
        m  = mean(Q, 1);
        [~, ~, V] = svd(Q - m, 'econ');      % total least squares line
        n  = V(:, 2)';                       % normal of the line
        r  = abs((Q - m) * n');              % distance of each point to the line
        keep = r <= max(1, 2.5 * median(r)); % bumps (glare on the table) are outliers
        if all(keep), break; end
        Q = Q(keep, :);
    end
    lines(s, :) = [n, -n * m'];
end
corners = zeros(4, 2);
for s = 1:4
    h = cross(lines(mod(s - 2, 4) + 1, :), lines(s, :));   % previous side x this side
    corners(s, :) = h(1:2) / h(3);
end

%% 4. Portrait or landscape: which one gives a possible camera?
% A low camera makes the sheet look shorter, so the side lengths in the photo
% are not reliable. 
f      = 0.75 * max(size(I, [1 2]));         % typical phone focal length in px
centre = [size(I,2) size(I,1)] / 2;
formats = [paperMm(1) paperMm(2); paperMm(2) paperMm(1)];   % [width height]
score  = zeros(2, 1);
for m = 1:2
    w = formats(m,1);  h = formats(m,2);
    T = fitgeotform2d([0 0; w 0; w h; 0 h], (corners - centre) / f, 'projective');
    score(m) = abs(log(norm(T.A(:,1)) / norm(T.A(:,2))));   % 0 = perfect
end
[~, m] = min(score);
sizeMm = formats(m, :);
Wp = round(sizeMm(1) * pxPerMm);
Hp = round(sizeMm(2) * pxPerMm);

%% 5.Homography transform
target = [0.5 0.5; Wp+0.5 0.5; Wp+0.5 Hp+0.5; 0.5 Hp+0.5];
tform  = fitgeotform2d(corners, target, 'projective');
J      = imwarp(I, tform, 'OutputView', imref2d([Hp Wp]), 'FillValues', 255);
k      = pxPerMm;

stages = struct('paperMask', bw, 'roughCorners', c0, 'corners', corners, ...
    'tform', tform, 'sizeMm', sizeMm);
end
