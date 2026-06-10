clc; clear; close all;

%% 1️⃣ Lade Bilder
imageFolder = "C:\Users\abdel\Downloads\Pflanze"; 
imageFiles = dir(fullfile(imageFolder, '*.jpg'));  
imds = imageDatastore(fullfile(imageFolder, {imageFiles.name}));
numImages = numel(imds.Files);

%% 2️⃣ Feature-Extraktion mit SIFT
numFeatures = 1000;  
pointsList = cell(numImages, 1);
featuresList = cell(numImages, 1);

for i = 1:numImages
    img = imread(imds.Files{i});
    grayImg = rgb2gray(img); 
    points = detectSIFTFeatures(grayImg); 
    points = points.selectStrongest(numFeatures); 
    [features, validPoints] = extractFeatures(grayImg, points);
    pointsList{i} = validPoints;
    featuresList{i} = features;
end

%% 3️⃣ Kamera-Parameter definieren
focalLength = [800, 800];
principalPoint = [640, 360]; 
imageSize = [720, 1280];
cameraParams = cameraIntrinsics(focalLength, principalPoint, imageSize);

%% 4️⃣ Feature-Matching & Bewegungsberechnung
tformList = cell(numImages-1, 1);
xyzPointsList = cell(numImages-1, 1);

for i = 1:numImages-1
    indexPairs = matchFeatures(featuresList{i}, featuresList{i+1}, ...
                               'Unique', true, 'MaxRatio', 0.8, 'MatchThreshold', 40);

    if size(indexPairs, 1) < 5
        warning("Nicht genügend Matches zwischen Bild %d und %d gefunden. Überspringe.", i, i+1);
        continue;
    end

    numMatches = min(300, size(indexPairs, 1)); 
    matchedPoints1 = pointsList{i}(indexPairs(1:numMatches,1));
    matchedPoints2 = pointsList{i+1}(indexPairs(1:numMatches,2));

    % 🔹 Fix: RANSAC stabiler machen
    [E, inliers] = estimateEssentialMatrix(matchedPoints1, matchedPoints2, cameraParams, ...
                                           'MaxDistance', 3.0, 'Confidence', 95, 'MaxNumTrials', 10000);

    inlierPoints1 = matchedPoints1(inliers);
    inlierPoints2 = matchedPoints2(inliers);

    if length(inlierPoints1) < 5
        warning("Nicht genügend Inlier-Punkte zwischen Bild %d und %d. Überspringe.", i, i+1);
        continue;
    end

    [relativeOrientation, relativeLocation] = relativeCameraPose(E, cameraParams, inlierPoints1, inlierPoints2);

    % ✅ Fix: Falls zwei Lösungen, nehme die erste
    if size(relativeOrientation,3) > 1
        relativeOrientation = relativeOrientation(:,:,1);
    end

    % ✅ Fix: `rigid3d` korrekt verwenden
    tformList{i} = rigid3d(relativeOrientation, relativeLocation);

    % 🔹 Fix: Projektsionsmatrizen berechnen & Triangulation durchführen
    P1 = cameraMatrix(cameraParams, eye(3), [0, 0, 0]);
    P2 = cameraMatrix(cameraParams, relativeOrientation, relativeLocation);
    xyzPointsList{i} = triangulate(inlierPoints1, inlierPoints2, P1, P2);
end

%% 5️⃣ Visualisierung
figure;
hold on;
for i = 1:numImages-1
    if ~isempty(xyzPointsList{i})
        pcshow(xyzPointsList{i});
    end
end
title('3D Rekonstruktion');
xlabel('X'); ylabel('Y'); zlabel('Z');
hold off;
