% TEST  Run the coin recognition on one photo and show every step.
photo = 'image_side.jpeg';        % or 'image_top2.jpeg', 'full_page.jpeg'

I0 = imread(photo);
[coins, st] = recognizeCoins(I0);

%% Step 0: detect the white A4 page and flatten it (top-down view)
figure('Name', 'Step 0: page');
subplot(1,3,1); imshow(I0); hold on
plot(st.corners([1:4 1],1), st.corners([1:4 1],2), 'g-', 'LineWidth', 2);
plot(st.corners(:,1), st.corners(:,2), 'ro', 'MarkerSize', 10, 'LineWidth', 2);
title('Detected page');
subplot(1,3,2); imshow(st.page.paperMask); title('Paper mask');
subplot(1,3,3); imshow(st.rectified);
title(sprintf('Rectified %gx%g mm, k = %g px/mm', st.page.sizeMm, st.k));

%% Steps 1-3: paper colour, smoothing and segmentation
sg = st.segment;
figure('Name', 'Steps 1-3: segmentation');
subplot(2,4,1); imshow(st.rectified);        title('Rectified page');
subplot(2,4,2); imshow(st.normalized);       title('Paper = white');
subplot(2,4,3); imshow(st.smooth);           title('Smoothed');
subplot(2,4,4); imshow(sg.feature, [0 60]);  title('Colour distance \DeltaE');
subplot(2,4,5); imshow(sg.level, [0 60]);    title('Local threshold');
subplot(2,4,6); imshow(sg.binary);           title('\DeltaE > threshold');
subplot(2,4,7); imshow(st.mask);             title('Final mask');
subplot(2,4,8); imshow(st.coinsOnly);        title('Coins only');

%% Step 4: split touching coins
sp = st.separate;
figure('Name', 'Step 4: touching coins');
subplot(1,4,1); imshow(sp.dist, []);         title('Distance');
subplot(1,4,2); imshow(sp.seeds);            title('Seeds');
subplot(1,4,3); imshow(sp.landscape, [-max([sp.dist(:); 1]) 0]); title('Landscape');
subplot(1,4,4); imshow(label2rgb(st.labels, 'jet', 'k', 'shuffle')); title('Coins');

%% Steps 5-6: measure and classify
fprintf('%s: %d coins found\n', photo, height(coins));
if height(coins) == 0
    error('No coin found: check the "Paper mask" and "Final mask" figures.');
end
disp(coins(:, {'id','diamMm','lengthMm','hue','ringRatio','metal','name','errMm'}))
fprintf('Total: %.2f €\n', sum(coins.value));

% Show the value of each coin on the rectified page
figure('Name', 'Result'); imshow(st.rectified); hold on
visboundaries(st.labels > 0, 'Color', 'g', 'LineWidth', 1);
for i = 1:height(coins)
    text(coins.cx(i), coins.cy(i), coins.name{i}, 'Color', 'k', ...
        'BackgroundColor', 'w', 'Margin', 1, 'FontSize', 11, ...
        'FontWeight', 'bold', 'HorizontalAlignment', 'center');
end
title(sprintf('Total = %.2f €', sum(coins.value)));
