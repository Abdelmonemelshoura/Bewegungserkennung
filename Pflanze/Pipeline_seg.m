%% 🟢 1️⃣ Initialisierung
clear; clc; close all;

% 🔹 Zielgröße für den Encoder (Höhe x Breite)
targetSize = [192, 640];  

% 🔹 Bildordner & Laden der Dateien
imageFolder = "C:\Users\abdel\Downloads\Pflanze";  
imageFiles = dir(fullfile(imageFolder, "*.jpg")); 
numImages = length(imageFiles);

% 🔹 GELADENES SOLOv2-Segmentierungsmodell
load('trainedSOLOV2.mat');

% 🔹 ONNX-Modelle für Tiefenschätzung laden
encoderNet = importNetworkFromONNX("monodepth2_encoder.onnx");
decoderNet = importNetworkFromONNX("monodepth2_decoder.onnx");

% 🔹 Speicher für Punktwolken
allPointClouds = cell(1, numImages);

%% 🟢 2️⃣ Segmentierung, Tiefenkarte & Punktwolken-Erzeugung
for i = 1:numImages
    % 🔹 1️⃣ Bild laden
    img = imread(fullfile(imageFolder, imageFiles(i).name));
    [H, W, C] = size(img);

    % 🔹 2️⃣ SOLOv2 auf Bild anwenden
    masks = segmentObjects(net_seg, img, Threshold=0.15);

    % 🔹 3️⃣ Falls mehrere Objekte erkannt wurden, nehme das größte
    if size(masks, 3) > 1
        maskAreas = squeeze(sum(sum(masks, 1), 2)); % Fläche jedes Objekts berechnen
        [~, maxIdx] = max(maskAreas);  
        mask = masks(:,:,maxIdx); % Größte Maske wählen
    elseif size(masks, 3) == 1
        mask = masks; % Einzelne Maske direkt nutzen
    else
        % **Falls kein Objekt erkannt wurde, Dummy-Maske setzen**
        mask = zeros(H, W);
        disp("⚠ Keine Pflanze erkannt in Bild " + num2str(i));
    end
    
    % 🔹 4️⃣ **Maske auf Bildgröße skalieren (falls nötig)**
    if size(mask, 1) ~= H || size(mask, 2) ~= W
        mask = imresize(mask, [H, W], 'nearest');
    end

    % 🔹 5️⃣ Pflanze ausschneiden & Hintergrund entfernen
    imgMasked = img .* uint8(mask);

    % 🔹 6️⃣ Größe anpassen & Normalisieren
    imgMasked = imresize(imgMasked, targetSize); 
    imgMasked = double(imgMasked) / 255;
    imgInput = dlarray(permute(imgMasked, [1,2,3]), "SSCB");

    % 🔹 7️⃣ Tiefenschätzung der erkannten Pflanze
    encoderOutput = predict(encoderNet, imgInput);

    % 🟢 Falls nötig, Padding hinzufügen (von 64 → 512 Kanäle)
    if size(encoderOutput, 3) < 512
        encoderOutput = extractdata(encoderOutput);
        encoderOutput = padarray(encoderOutput, [0, 0, 512 - size(encoderOutput, 3), 0], 0, 'post');
        encoderOutput = dlarray(encoderOutput, "SSCB");
    end

    % 🟢 Decoder ausführen
    depthMap = predict(decoderNet, encoderOutput);
    depthMap = squeeze(depthMap);

    % 🔹 **Konvertiere depthMap zu `double` für imresize**
    depthMap = double(extractdata(depthMap)); 

    % 🔹 Ungültige Werte bereinigen
    depthMap(isnan(depthMap)) = 0;
    depthMap(isinf(depthMap)) = 0;

    % 🔹 Min-Max Normalisierung
    depthMin = min(depthMap(:));
    depthMax = max(depthMap(:));
    if depthMin ~= depthMax
        depthMap = (depthMap - depthMin) / (depthMax - depthMin);
    else
        depthMap = zeros(size(depthMap));
    end

    % 🔹 8️⃣ **Tiefenkarte anzeigen**
    figure(100 + i); % **Jede Tiefenkarte bekommt ein neues Fenster**
    clf;
    depthMapResized = imresize(depthMap, [384, 1280]);
    imshow(depthMapResized, []); colormap(jet); colorbar;
    title(['Tiefenkarte der Pflanze - Bild ' num2str(i)]);
    pause(2); 

    % 🔹 9️⃣ 3D-Koordinaten erzeugen
    [X, Y] = meshgrid(1:size(depthMap,2), 1:size(depthMap,1)); 
    Z = double(depthMap); 
    
    % 🔹 🔟 Punktwolke für Pflanze erstellen
    points3D = gather(double([X(:), Y(:), Z(:)]));
    ptCloud = pointCloud(points3D);  
    allPointClouds{i} = ptCloud;

    % 🔹 🔟 **Punktwolke anzeigen**
    figure(200 + i); % **Jede Punktwolke bekommt ein neues Fenster**
    clf;
    pcshow(ptCloud, 'MarkerSize', 10);
    title(['Punktwolke der Pflanze - Bild ' num2str(i)]);
    pause(2);
end

%% 🟢 3️⃣ Punktwolken fusionieren
globalPointCloud = allPointClouds{1};
for i = 2:numImages
    tform = pcregistericp(allPointClouds{i}, globalPointCloud);
    transformedPointCloud = pctransform(allPointClouds{i}, tform);
    globalPointCloud = pcmerge(globalPointCloud, transformedPointCloud, 0.01);
end

globalPointCloud = pcdenoise(globalPointCloud);

%% 🟢 4️⃣ **Finale 3D-Rekonstruktion**
figure(999); % **Fixes Fenster für die 3D-Rekonstruktion**
clf;
shp = alphaShape(globalPointCloud.Location, 5);
plot(shp);
title("3D-Rekonstruktion der Pflanze");

%% 🔹 5️⃣ Finale Punktwolke speichern
pcwrite(globalPointCloud, 'final_3D_plant_seg.ply', 'Encoding', 'binary');
