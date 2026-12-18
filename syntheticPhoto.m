function I = syntheticPhoto(names, xy, tiltDeg, azimuthDeg, rollDeg)
% SYNTHETICPHOTO  Draw a simple 3D scene: euro coins on an A4 sheet on a table.
% Only used to test the program with coins and angles that we have no photo of.
%
%   names      : cell array of coin names, e.g. {'1c','2€'}
%   xy         : n x 2 coin centres on the sheet in mm, [0..210, 0..297]
%   tiltDeg    : camera angle, 0 = from above, 60 = very low
%   azimuthDeg : side of the sheet from which the camera looks
%   rollDeg    : rotation of the camera around its own axis

allNames = {'1c','2c','5c','10c','20c','50c','1€','2€'};
diam  = [16.25 18.75 21.25 19.75 22.25 24.25 23.25 25.75];
thick = [1.67 1.67 1.67 1.93 2.14 2.38 2.33 2.20];
copper = [0.62 0.38 0.26]; gold = [0.70 0.60 0.30]; silver = [0.62 0.62 0.62];
outer = [copper; copper; copper; gold; gold; gold; gold; silver];
core  = [copper; copper; copper; gold; gold; gold; silver; gold];

% Camera that looks at the middle of the sheet
W = 1200;  H = 1600;  f = 0.75*H;
K = [f 0 W/2; 0 f H/2; 0 0 1];
dist = 560;
Rx = [1 0 0; 0 cosd(tiltDeg) sind(tiltDeg); 0 -sind(tiltDeg) cosd(tiltDeg)];
Rz = @(q) [cosd(q) -sind(q) 0; sind(q) cosd(q) 0; 0 0 1];
R  = Rz(rollDeg) * Rx * Rz(azimuthDeg);
project = @(X) K * (R * (X - [105; 148.5; 0]) + [0; 0; dist]);   % z < 0 = up

I = repmat(reshape([0.80 0.60 0.30], 1, 1, 3), H, W);            % table
I = paint(I, project([0 210 210 0; 0 0 297 297; 0 0 0 0]), [0.78 0.78 0.83]);
q = linspace(0, 2*pi, 181);
for i = 1:numel(names)
    j = find(strcmp(allNames, names{i}));
    disc = @(r, z) project([xy(i,1) + r*cos(q); xy(i,2) + r*sin(q); -z*ones(size(q))]);
    for z = linspace(0, thick(j), 12)
        I = paint(I, disc(diam(j)/2, z), 0.6*outer(j,:));        % edge of the coin
    end
    I = paint(I, disc(diam(j)/2, thick(j)), outer(j,:));         % top face
    I = paint(I, disc(0.36*diam(j), thick(j)), core(j,:));
end

% Light gradient, blur and noise as in a real photo
[gx, gy] = meshgrid(linspace(-1, 1, W), linspace(-1, 1, H));
I = I .* (1 + 0.08*gx - 0.06*gy);
I = imgaussfilt(I, 1.2);
I = im2uint8(I + 0.01*randn(size(I)));
end

function I = paint(I, p, colour)
bw = poly2mask(p(1,:)./p(3,:), p(2,:)./p(3,:), size(I,1), size(I,2));
for ch = 1:3
    layer = I(:,:,ch);  layer(bw) = colour(ch);  I(:,:,ch) = layer;
end
end
