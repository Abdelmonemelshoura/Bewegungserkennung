close all
clc

load("gTruth_w.mat");
saveDir = 'C:\Users\abdel\Downloads\wasserkocher\train_seg_RCNN_v0';
numImages = 19;  
for i = 1:numImages
    imageFile = sprintf('%d.jpg', i);
    photo = imread(imageFile);
    blds = boxLabelDatastore(gTruth_w(:, 2));
    boxes = blds.LabelData{i};  
    labels = blds.LabelData{i, 2};  
    polygonData = gTruth_w.wass{i};  

    if iscell(polygonData) 
        polygonData = polygonData{1};
    end
    if size(polygonData, 2) ~= 2
        error("Fehler: polygonData hat die falsche Größe (%dx%d). Erwartet Nx2.", size(polygonData,1), size(polygonData,2));
    end

    masks = poly2mask(double(polygonData(:,1)), double(polygonData(:,2)), size(photo,1), size(photo,2));

    % Speicherpfad für die vorbereitete Datei
    saveFileName = sprintf('prepare_w%d.mat', i);
    saveFilePath = fullfile(saveDir, saveFileName);

    % Speichere die vorbereiteten Daten
    save(saveFilePath, 'imageFile', 'boxes', 'labels', 'masks');
    fprintf('✅ Datei %s gespeichert.\n', saveFileName);
end

disp('🚀 Alle Bilder wurden erfolgreich verarbeitet und gespeichert.');