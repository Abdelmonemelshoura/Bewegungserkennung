clc; clear; close all;

% Stereo-Parameter laden
load('stereoParams_D.mat');

% Anzahl der Stereo-Bildpaare
numFrames = 22;
trajectory3D = [];

for i = 1:numFrames
    leftImg = imread(sprintf('L_%d.jpg', i));
    rightImg = imread(sprintf('R_%d.jpg', i));

    % Entzerrte Bilder
    [leftUndist, rightUndist] = rectifyStereoImages(leftImg, rightImg, stereoParams_D);

    % === Drohnenerkennung in linkem Bild ===
    grayL = rgb2gray(leftUndist);  
    bwL = imbinarize(imadjust(grayL), 'adaptive', 'ForegroundPolarity','dark','Sensitivity',0.4);
    bwL = bwareafilt(bwL, 1);  % größte Komponente behalten
    propsL = regionprops(bwL, 'Centroid');
    if isempty(propsL)
        warning("Keine Drohne in L_%d erkannt!", i); continue;
    end
    centroidL = propsL(1).Centroid;

    % === Drohnenerkennung in rechtem Bild ===
    grayR = rgb2gray(rightUndist);  
    bwR = imbinarize(imadjust(grayR), 'adaptive', 'ForegroundPolarity','dark','Sensitivity',0.4);
    bwR = bwareafilt(bwR, 1);  % größte Komponente behalten
    propsR = regionprops(bwR, 'Centroid');
    if isempty(propsR)
        warning("Keine Drohne in R_%d erkannt!", i); continue;
    end
    centroidR = propsR(1).Centroid;

    % 3D-Rekonstruktion
    point3D = triangulate(centroidL, centroidR, stereoParams_D);
    trajectory3D = [trajectory3D; point3D];
end

% Plot
figure;
plot3(trajectory3D(:,1), trajectory3D(:,3), trajectory3D(:,2), '-o', 'LineWidth', 2);
xlabel('X [mm]'); ylabel('Y [mm]'); zlabel('Z [mm]');
title('3D-Trajektorie der Drohne');
grid on; axis equal;
