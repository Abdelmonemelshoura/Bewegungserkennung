focalLength = [800, 800]; % Geschätzte Brennweite (in Pixeln)
principalPoint = [640, 360]; % Optisches Zentrum (abhängig von Bildgröße)
imageSize = [720, 1280]; % Falls Bilder 720p (HD) sind

% Kamera-Parameter-Struktur erstellen und speichern
cameraParams = cameraIntrinsics(focalLength, principalPoint, imageSize);
save('cameraParams.mat', 'cameraParams');


%% === 2. vSLAM & 3D-Rekonstruktion ===
clear; clc;
load('cameraParams.mat'); % Geladene Kamera-Parameter

% Lade zwei aufeinanderfolgende Bilder
img1 = imread('p1.jpg'); % Ersetze durch echte Bildnamen
img2 = imread('p2.jpg');

% Wandle Bilder in Graustufen um
grayImg1 = rgb2gray(img1);
grayImg2 = rgb2gray(img2);

% Feature-Extraktion & Matching
points1 = detectSURFFeatures(grayImg1);
points2 = detectSURFFeatures(grayImg2);
[features1, validPoints1] = extractFeatures(grayImg1, points1);
[features2, validPoints2] = extractFeatures(grayImg2, points2);
matches = matchFeatures(features1, features2);
matchedPoints1 = validPoints1(matches(:, 1));
matchedPoints2 = validPoints2(matches(:, 2));

% Zeichne Matches zur Überprüfung
figure;
showMatchedFeatures(grayImg1, grayImg2, matchedPoints1, matchedPoints2, 'montage');
title('Gefundene Matches zwischen zwei Bildern');

% Berechne Essential-Matrix
[E, inlierIndex] = estimateEssentialMatrix(matchedPoints1, matchedPoints2, cameraParams, ...
    'MaxNumTrials', 5000, 'Confidence', 99.9, 'MaxDistance', 2);

% Falls zu wenige Inlier:
fprintf('Anzahl der Inlier: %d\n', sum(inlierIndex));
if sum(inlierIndex) < 10
    warning('Zu wenige Inlier! Essential-Matrix ist möglicherweise falsch.');
end

% Berechne relative Pose (Rotation & Translation)
[relativeOrientation, relativeLocation] = relativeCameraPose(E, cameraParams, ...
    matchedPoints1(inlierIndex, :), matchedPoints2(inlierIndex, :));

% Erstelle Kameramatrizen
P1 = cameraMatrix(cameraParams, eye(3), [0 0 0]);
P2 = cameraMatrix(cameraParams, relativeOrientation, relativeLocation);

% 3D-Triangulation
xyzPoints = triangulate(matchedPoints1(inlierIndex, :), matchedPoints2(inlierIndex, :), P1, P2);
save('xyzPoints.mat', 'xyzPoints'); % Speichere 3D-Punkte

% Visualisiere 3D-Punkte
figure;
scatter3(xyzPoints(:,1), xyzPoints(:,2), xyzPoints(:,3), 'filled');
xlabel('X'); ylabel('Y'); zlabel('Z');
title('3D-Rekonstruktion aus Triangulation');
grid on; axis equal;

fprintf('3D-Punkte gespeichert in xyzPoints.mat\n');
