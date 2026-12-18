% VALIDATECOINS  Compare the program with the known content of each photo.

here = {'1c','2c','5c','10c','20c','50c','1€','2€'};
photos = {
    'image_top2.jpeg', {'2€','2€','2€','50c','50c','10c','5c','5c'}
    'image_side.jpeg', {'2€','2€','2€','50c','50c','10c','5c','5c'}
    'full_page.jpeg',  {'2€','5c','5c','5c','10c'}
    };

%% 1. Real photos, original and rotated
for p = 1:size(photos, 1)
    I = imread(photos{p,1});
    for angle = [0 45 90 180 250]
        J = I;
        if angle ~= 0, J = imrotate(I, angle, 'bilinear', 'loose'); end
        report(sprintf('%s, rotated %3d deg', photos{p,1}, angle), J, photos{p,2});
    end
end

%% 2. Synthetic scenes: all 8 coins, two pairs touching, several camera angles
rng(1);
xy = [50 60; 67.6 60; 160 60; 50 130; 50 151.1; 160 130; 70 210; 140 210];
for tilt = [0 15 30 40 50 60]
    for azimuth = [0 35 90]
        I = syntheticPhoto(here, xy, tilt, azimuth, 0);
        report(sprintf('synthetic, tilt %2d, azimuth %2d', tilt, azimuth), I, here);
    end
end

function report(label, I, truth)
try
    coins = recognizeCoins(I);
    found = coins.name';
    worst = max(coins.errMm);
catch e
    found = {};  worst = NaN;
    fprintf('   error: %s\n', e.message);
end
% Count the coins that are in both lists
left = truth;  good = 0;
for i = 1:numel(found)
    j = find(strcmp(left, found{i}), 1);
    if ~isempty(j), good = good + 1;  left(j) = []; end
end
status = 'OK   ';
if good < numel(truth) || numel(found) ~= numel(truth), status = 'WRONG'; end
fprintf('%s %s: %d/%d correct, %d found, worst size error %.2f mm\n', ...
    status, label, good, numel(truth), numel(found), worst);
end
