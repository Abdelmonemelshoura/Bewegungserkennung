clear; close all; clc;

%% === 1. Bilder laden ===
I1 = imread('C:\Users\abdel\Downloads\Drohnen\L_12.jpg');
I2 = imread('C:\Users\abdel\Downloads\Drohnen\L_11.jpg');
figure;
imshowpair(I1, I2, 'montage');
title('Original Images');

%% === 2. Stereo-Kalibrierung laden ===
% stereoParams_D ist ein stereoParameters-Objekt
load('C:\Users\abdel\Downloads\Drohnen\stereoParams_D.mat');

%% === 3. Bilder entzerren ===
I1u = undistortImage(I1, stereoParams_D.CameraParameters1);
I2u = undistortImage(I2, stereoParams_D.CameraParameters2);
figure;
imshowpair(I1u, I2u, 'montage');
title('Undistorted Images');

%% === 4. Merkmale detektieren und tracken ===
imagePoints1 = detectMinEigenFeatures(im2gray(I1u), 'MinQuality', 0.01);

% Visualisierung
figure;
imshow(I1u, 'InitialMagnification', 50);
title('150 Strongest Corners from the First Image');
hold on;
plot(selectStrongest(imagePoints1, 150));

% Point Tracker
tracker = vision.PointTracker('MaxBidirectionalError', 1, 'NumPyramidLevels', 5);
initialize(tracker, imagePoints1.Location, I1u);

[imagePoints2, validIdx] = step(tracker, I2u);
matchedPoints1 = imagePoints1.Location(validIdx, :);
matchedPoints2 = imagePoints2(validIdx, :);

% Visualisierung
figure;
showMatchedFeatures(I1u, I2u, matchedPoints1, matchedPoints2);
title('Tracked Features');

%% === 5. Essentielle Matrix + relative Pose ===
intrinsics1 = stereoParams_D.CameraParameters1.Intrinsics;
[E, epipolarInliers] = estimateEssentialMatrix( ...
    matchedPoints1, matchedPoints2, intrinsics1, 'Confidence', 99.99);

inlierPoints1 = matchedPoints1(epipolarInliers, :);
inlierPoints2 = matchedPoints2(epipolarInliers, :);

figure;
showMatchedFeatures(I1u, I2u, inlierPoints1, inlierPoints2);
title('Epipolar Inliers');

% Relative Pose bestimmen
relPose = estrelpose(E, intrinsics1, inlierPoints1, inlierPoints2);

%% === 6. Dichtere Feature-Erkennung für Triangulation ===
border = 30;
roi = [border, border, size(I1u, 2)-2*border, size(I1u, 1)-2*border];
densePoints1 = detectMinEigenFeatures(im2gray(I1u), 'ROI', roi, 'MinQuality', 0.001);

tracker = vision.PointTracker('MaxBidirectionalError', 1, 'NumPyramidLevels', 5);
initialize(tracker, densePoints1.Location, I1u);

[densePoints2, validIdx] = step(tracker, I2u);
matchedPoints1 = densePoints1.Location(validIdx, :);
matchedPoints2 = densePoints2(validIdx, :);

%% === 7. Kameramatrizen aufstellen ===
camMatrix1 = cameraMatrix(stereoParams_D.CameraParameters1, eye(3), [0 0 0]);
camMatrix2 = cameraMatrix(stereoParams_D.CameraParameters2, ...
    relPose.Rotation, relPose.Translation);

%% === 8. Triangulation ===
points3D = triangulate(matchedPoints1, matchedPoints2, camMatrix1, camMatrix2);

%% === 9. Farben der Punkte aus Bild holen ===
numPixels = size(I1u, 1) * size(I1u, 2);
allColors = reshape(I1u, [numPixels, 3]);
colorIdx = sub2ind([size(I1u, 1), size(I1u, 2)], ...
    round(matchedPoints1(:,2)), round(matchedPoints1(:,1)));
color = allColors(colorIdx, :);

ptCloud = pointCloud(points3D, 'Color', color);

%% === 10. Visualisierung ===
cameraSize = 0.3;
figure;
plotCamera('Size', cameraSize, 'Color', 'r', 'Label', 'Cam1', 'Opacity', 0);
hold on; grid on;
plotCamera('AbsolutePose', relPose, 'Size', cameraSize, ...
    'Color', 'b', 'Label', 'Cam2', 'Opacity', 0);

pcshow(ptCloud, 'VerticalAxis', 'y', 'VerticalAxisDir', 'down', 'MarkerSize', 45);

camorbit(0, -30);
camzoom(1.5);
xlabel('x'); ylabel('y'); zlabel('z');
title('Up to Scale Reconstruction of the Scene');
