clear; close all; clc;

% Netz laden
load('net.mat');  % Dein trainiertes Mask R-CNN
inputDir = 'C:\Users\abdel\Downloads\Drohnen\Live_Stream\';
outputDir = 'C:\Users\abdel\Downloads\Drohnen\Live_Stream\Results\';
mkdir(outputDir);

% Anzahl der Frames (z. B. 120)
numFrames = 151;

for i = 1:numFrames
    % Bildpfad erstellen
    imgPath = fullfile(inputDir, sprintf('frame_%03d.jpg', i));
    
    % Bild laden
    if isfile(imgPath)
        img = imread(imgPath);
        
        % Segmentierung
        [masks, labels, scores, boxes] = segmentObjects(net, img, 'Threshold', 0.2);
        overlay = insertObjectMask(img, masks);
        
        % Ergebnis anzeigen
        imshow(overlay); title(sprintf('Frame %03d', i));
        
        % Speichern
        outPath = fullfile(outputDir, sprintf('frame_seg_%03d.jpg', i));
        imwrite(overlay, outPath);
        
        % Fortschritt
        fprintf('Verarbeitet Frame %03d/%03d\n', i, numFrames);
        pause(0.05);
    else
        fprintf('Bild %03d nicht gefunden: %s\n', i, imgPath);
    end
end
