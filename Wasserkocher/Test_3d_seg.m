%% =========================== Mono-3D-Rekonstruktion ===========================
clear; close all; clc;

%% === 1. Bilder laden ===
I1 = imread('C:\Users\abdel\Downloads\wasserkocher\18g.png');
I2 = imread('C:\Users\abdel\Downloads\wasserkocher\17g.png');
figure;
imshowpair(I1, I2, 'montage');
title('Original Images');

%% === 2. Kamerakalibrierung laden (Mono) ===
load('C:\Users\abdel\Downloads\wasserkocher\cameraParams.mat'); 
cameraParams = calibrationSession.CameraParameters;

% Extrahiere cameraIntrinsics für estrelpose
intrinsics = cameraIntrinsics(cameraParams.FocalLength, ...
                              cameraParams.PrincipalPoint, ...
                              cameraParams.ImageSize);

%% === 3. Bilder entzerren ===
I1u = undistortImage(I1, cameraParams);
I2u = undistortImage(I2, cameraParams);
figure;
imshowpair(I1u, I2u, 'montage');
title('Undistorted Images');

%% === 4. Features erkennen und verfolgen ===
gray1 = im2gray(I1u);
gray2 = im2gray(I2u);

points1 = detectMinEigenFeatures(gray1, 'MinQuality', 0.01);
points1Loc = points1.Location;

tracker = vision.PointTracker('MaxBidirectionalError', 1);
initialize(tracker, points1Loc, gray1);

[points2, validIdx] = step(tracker, gray2);
matchedPoints1 = points1Loc(validIdx, :);
matchedPoints2 = points2(validIdx, :);

figure;
showMatchedFeatures(I1u, I2u, matchedPoints1, matchedPoints2, 'montage');
title('Gültige korrespondierende Punkte');

%% === 5. Essentielle Matrix + relative Pose ===
[E, inliers] = estimateEssentialMatrix(matchedPoints1, matchedPoints2, intrinsics, ...
                                       'Confidence', 99.99, 'MaxNumTrials', 2000);

inlierPoints1 = matchedPoints1(inliers, :);
inlierPoints2 = matchedPoints2(inliers, :);

relPose = estrelpose(E, intrinsics, inlierPoints1, inlierPoints2);

%% === 6. Kameramatrizen berechnen ===
camMatrix1 = cameraMatrix(intrinsics, eye(3), [0 0 0]);
camMatrix2 = cameraMatrix(intrinsics, relPose.Rotation, relPose.Translation);

%% === 7. 3D-Punkte triangulieren ===
points3D = triangulate(inlierPoints1, inlierPoints2, camMatrix1, camMatrix2);

%% === 8. Farben der Punkte holen ===
numPixels = size(I1u, 1) * size(I1u, 2);
allColors = reshape(I1u, [numPixels, 3]);
colorIdx = sub2ind([size(I1u, 1), size(I1u, 2)], ...
    round(inlierPoints1(:,2)), round(inlierPoints1(:,1)));
color = allColors(colorIdx, :);

%% === 9. Punktwolke erstellen ===
ptCloud = pointCloud(points3D, 'Color', color);

%% === 10. Visualisierung ===
figure;
plotCamera('Size', 0.3, 'Color', 'r', 'Label', 'Cam 1', 'Opacity', 0);
hold on; grid on;
plotCamera('AbsolutePose', relPose, 'Size', 0.3, 'Color', 'b', 'Label', 'Cam 2', 'Opacity', 0);

pcshow(ptCloud, 'VerticalAxis', 'y', 'VerticalAxisDir', 'down', 'MarkerSize', 45);
xlabel('x'); ylabel('y'); zlabel('z');
title('3D-Rekonstruktion aus Monokamera (SfM)');
camorbit(0, -30);
camzoom(1.5);
