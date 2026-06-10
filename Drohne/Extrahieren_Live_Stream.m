clear; close all; clc;

%% Stereo-Kalibrierung laden
load('C:\Users\abdel\Downloads\Drohnen\Live_Stream\Kalibrierung\Stereo__.mat');
stereoParams = calibrationSession.CameraParameters;

%% Haupt-Loop für Bildpaare 001-080
for i = 1:80
    % Pfade der Bilder
    leftImgPath = sprintf('C:\\Users\\abdel\\Downloads\\Drohnen\\Live_Stream\\left_%03d.jpg', i);
    rightImgPath = sprintf('C:\\Users\\abdel\\Downloads\\Drohnen\\Live_Stream\\right_%03d.jpg', i);
    
    % === 1. Bilder laden ===
    I1 = imread(leftImgPath);
    I2 = imread(rightImgPath);
    
    % === 2. Bilder entzerren ===
    I1 = undistortImage(I1, stereoParams.CameraParameters1);
    I2 = undistortImage(I2, stereoParams.CameraParameters2);
    
    % === 3. Merkmale erkennen und verfolgen ===
    gray1 = im2gray(I1);
    gray2 = im2gray(I2);
    
    points1 = detectMinEigenFeatures(gray1, 'MinQuality', 0.01);
    points1 = points1.Location;
    
    tracker = vision.PointTracker('MaxBidirectionalError', 1);
    initialize(tracker, points1, gray1);
    [points2, validIdx] = step(tracker, gray2);
    matchedPoints1 = points1(validIdx, :);
    matchedPoints2 = points2(validIdx, :);
    
    % === 4. Kamera-Matrizen berechnen ===
    camMatrix1 = cameraMatrix(stereoParams.CameraParameters1, eye(3), [0 0 0]);
    camMatrix2 = cameraMatrix(stereoParams.CameraParameters2, ...
        stereoParams.RotationOfCamera2, stereoParams.TranslationOfCamera2);
    
    % === 5. 3D-Punkte triangulieren ===
    points3D = triangulate(matchedPoints1, matchedPoints2, camMatrix1, camMatrix2);
    
    % === 6. Farben extrahieren ===
    numPixels = size(I1, 1) * size(I1, 2);
    allColors = reshape(I1, [numPixels, 3]);
    colorIdx = sub2ind([size(I1, 1), size(I1, 2)], ...
        round(matchedPoints1(:,2)), round(matchedPoints1(:,1)));
    color = allColors(colorIdx, :);
    
    % === 7. Punktwolke erstellen ===
    ptCloud = pointCloud(points3D, 'Color', color);
    
    % Visualisierung
    figure(i);
    pcshow(ptCloud, 'VerticalAxis', 'y', 'VerticalAxisDir', 'down', 'MarkerSize', 45);
    xlabel('x'); ylabel('y'); zlabel('z');
    title(sprintf('3D-Rekonstruktion für Frame %03d', i));
    
    % Kameras hinzufügen
    hold on;
    plotCamera('Size', 0.3, 'Color', 'r', 'Label', 'Cam 1');
    cam2Pose = rigidtform3d(stereoParams.RotationOfCamera2, stereoParams.TranslationOfCamera2);
    plotCamera('Size', 0.3, 'Color', 'b', 'Label', 'Cam 2', 'AbsolutePose', cam2Pose);
    
    % Speichern der Punktwolke (optional)
    pcwrite(ptCloud, sprintf('pointcloud_%03d.ply', i), 'PLYFormat', 'binary');
end