clear; close all; clc;

%% === 1. Bilder laden ===
I1 = imread('C:\Users\abdel\Downloads\Drohnen\25.jpg');
I2 = imread('C:\Users\abdel\Downloads\Drohnen\26.jpg');

% Lade trainiertes Mask R-CNN
load('trainedSOLOV2_D.mat'); % enthält Variable "net"
load('net.mat');
% Segmentiere Objekt (z.B. Drohne) in beiden Bildern
[masks1, ~, ~, ~] = segmentObjects(net, I1, Threshold=0.1);
[masks2, ~, ~, ~] = segmentObjects(net, I2, Threshold=0.1);

% Kombiniere alle Masken zu einer einzigen Maske pro Bild
combinedMask1 = any(masks1, 3);
combinedMask2 = any(masks2, 3);

% Maskierte Bilder erstellen
I1_masked = I1; I2_masked = I2;
for c = 1:3
    I1_masked(:,:,c) = I1(:,:,c) .* uint8(combinedMask1);
    I2_masked(:,:,c) = I2(:,:,c) .* uint8(combinedMask2);
end

figure;
imshowpair(I1_masked, I2_masked, 'montage');
title("Objektmaskierte Bilder");

%% === 2. Kamerakalibrierung laden ===
load('C:\Users\abdel\Downloads\wasserkocher\cameraParams_.mat');
intrinsics = calibrationSession.CameraParameters.Intrinsics;

% Bilder entzerren
I1u = undistortImage(I1_masked, intrinsics);
I2u = undistortImage(I2_masked, intrinsics);

%% === 3. Feature-Erkennung & Tracking nur in Maskenregion ===
gray1 = rgb2gray(I1u);
gray2 = rgb2gray(I2u);

% Optional: Maske auf Graubild anwenden, um Hintergrund zu unterdrücken
gray1(~combinedMask1) = 0;
gray2(~combinedMask2) = 0;

% Features nur in maskierter Region erkennen
points1 = detectMinEigenFeatures(gray1, 'MinQuality', 0.001);
tracker = vision.PointTracker('MaxBidirectionalError', 2, 'NumPyramidLevels', 5);
initialize(tracker, points1.Location, I1u);
[points2, validIdx] = step(tracker, I2u);

matchedPoints1 = points1.Location(validIdx, :);
matchedPoints2 = points2(validIdx, :);

% Zeige Matches
figure;
showMatchedFeatures(I1u, I2u, matchedPoints1, matchedPoints2);
title("Gültige Feature-Korrespondenzen (Objekt)");

%% === 4. Essentielle Matrix & Pose berechnen ===
[E, inliers] = estimateEssentialMatrix(...
    matchedPoints1, matchedPoints2, intrinsics, Confidence=99.99);

inlierPoints1 = matchedPoints1(inliers, :);
inlierPoints2 = matchedPoints2(inliers, :);

relPose = estrelpose(E, intrinsics, inlierPoints1, inlierPoints2);

%% === 5. Triangulation & 3D-Rekonstruktion ===
camMatrix1 = cameraProjection(intrinsics, rigidtform3d);
camMatrix2 = cameraProjection(intrinsics, pose2extr(relPose));

% 3D-Punkte berechnen
points3D = triangulate(inlierPoints1, inlierPoints2, camMatrix1, camMatrix2);

% Farbwerte aus erstem Bild extrahieren
numPixels = size(I1u, 1) * size(I1u, 2);
allColors = reshape(I1u, [numPixels, 3]);
colorIdx = sub2ind([size(I1u, 1), size(I1u, 2)], ...
    round(inlierPoints1(:,2)), round(inlierPoints1(:,1)));
color = allColors(colorIdx, :);

% Punktwolke erstellen
ptCloud = pointCloud(points3D, 'Color', color);

%% === 6. Visualisierung ===
figure;
plotCamera('Size', 0.3, 'Color', 'r', 'Label', '1', 'Opacity', 0);
hold on; grid on;
plotCamera('AbsolutePose', relPose, 'Size', 0.3, ...
           'Color', 'b', 'Label', '2', 'Opacity', 0);
pcshow(ptCloud, 'VerticalAxis', 'y', 'VerticalAxisDir', 'down', 'MarkerSize', 45);
xlabel("x"); ylabel("y"); zlabel("z");
title("3D-Rekonstruktion (nur Objekt)");
camorbit(0, -30);
camzoom(1.5);
