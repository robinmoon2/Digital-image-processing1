function [coins, stages] = identifyCoins(labels, k, N)
% IDENTIFYCOINS  Step 5: measure the size and the colour of each coin blob.
%
%   labels : label image from separateCoins (0 = paper)
%   k      : scale in px/mm after rectification
%   N      : RGB image from normalizePaper (paper = [1 1 1])
%
%   coins  : table with one row per coin (0 rows if no coin was found)
%     diamMm    minimum width of the blob = diameter used for classification
%     lengthMm  maximum width, only for comparison
%     hue       mean colour of the coin: copper ~ 60 deg, gold ~ 90 deg
%     ringRatio colour strength of the ring / of the centre:
%               ~1 one metal,  < 1 silver ring (2 euro),  > 1 gold ring (1 euro)
%
% Why the minimum width: a coin is a short cylinder. From the side we see its
% top face AND its edge, so the blob gets longer in the viewing direction. In the
% direction across it nothing is added: the width is still the true diameter.

props = regionprops(labels, 'Area', 'Centroid', 'BoundingBox', 'ConvexImage');
props = props([props.Area] > 0);         % skip label numbers with no pixels
n     = numel(props);

id = (1:n)';
[diamMm, lengthMm, hue, ringRatio] = deal(zeros(n, 1));
cent = reshape([props.Centroid], 2, [])';        % [x y], also works when n = 0

lab = rgb2lab(N);
a   = lab(:,:,2);
b   = lab(:,:,3);

for i = 1:n
    %% Size: a coin is convex, so the convex hull repairs small bites (glare)
    hull = props(i).ConvexImage;
    f    = regionprops(double(hull), 'MinFeretProperties', 'MaxFeretProperties');
    diamMm(i)   = f.MinFeretDiameter / k;
    lengthMm(i) = f.MaxFeretDiameter / k;

    %% Colour: compare the centre disc with the outer ring
    [h, w]  = size(hull);
    r0      = floor(props(i).BoundingBox(2)) + (1:h);
    c0      = floor(props(i).BoundingBox(1)) + (1:w);
    [X, Y]  = meshgrid(c0, r0);
    rho     = hypot(X - cent(i,1), Y - cent(i,2)) / (diamMm(i) * k / 2);  % 1 = rim
    ac = a(r0, c0);  bc = b(r0, c0);

    centre = rho < 0.50;
    ring   = rho > 0.78 & rho < 0.92;
    disc   = rho < 0.92;
    chromaCentre = hypot(median(ac(centre)), median(bc(centre)));
    chromaRing   = hypot(median(ac(ring)),   median(bc(ring)));
    ringRatio(i) = chromaRing / max(chromaCentre, eps);
    hue(i)       = atan2d(median(bc(disc)), median(ac(disc)));
end

coins = table(id, diamMm, lengthMm, hue, ringRatio, cent(:,1), cent(:,2), ...
    'VariableNames', {'id','diamMm','lengthMm','hue','ringRatio','cx','cy'});
stages = struct('labels', labels, 'k', k);
end
