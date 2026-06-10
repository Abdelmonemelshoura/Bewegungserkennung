%% 🟢 1️⃣ Initialisierung
clear; clc; close all;

% 🔹 Zielgröße für den Encoder (Höhe x Breite)
targetSize = [384, 1280];  

% 🔹 Bildordner & Laden der Dateien
imageFolder = "C:\Users\abdel\Downloads\Pflanze";  
imageFiles = dir(fullfile(imageFolder, "*.jpg")); 
numImages = length(imageFiles);

% 🔹 Geladenes Mask R-CNN Modell
load('trainedMaskRCNN.mat');

% 🔹 ONNX-Modelle für Tiefenschätzung laden
encoderNet = importNetworkFromONNX("monodepth2_encoder.onnx");
decoderNet = importNetworkFromONNX("monodepth2_decoder.onnx");

% 🔹 Speicher für Punktwolken
allPointClouds = cell(1, numImages);

%% 🟢 2️⃣ Objekterkennung & 3D-Pipeline
for i = 1:numImages
    % 🔹 1️⃣ Bild laden
    img = imread(fullfile(imageFolder, imageFiles(i).name));

    % 🔹 2️⃣ Mask R-CNN auf Bild anwenden
    [masks, labels, scores, boxes] = segmentObjects(net, img, Threshold=0.2);
    
    % 🔹 3️⃣ Falls mehrere Objekte erkannt wurden, nehme das größte
    if size(boxes, 1) > 1
        [~, maxIdx] = max(scores);  
        mask = masks(:,:,maxIdx);
    else
        mask = masks(:,:,1);
    end
    
    % 🔹 4️⃣ Pflanze ausschneiden & Hintergrund entfernen
    imgMasked = img .* uint8(mask);
    
    % 🔹 5️⃣ Größe anpassen & Normalisieren
    imgMasked = imresize(imgMasked, targetSize); 
    imgMasked = double(imgMasked) / 255;
    imgInput = dlarray(permute(imgMasked, [1,2,3]), "SSCB");
    
    % 🔹 6️⃣ Tiefenschätzung der erkannten Pflanze
    encoderOutput = predict(encoderNet, imgInput);

    % 🟢 Falls nötig, Padding hinzufügen (von 64 → 512 Kanäle)
    if size(encoderOutput, 3) < 512
        encoderOutput = extractdata(encoderOutput); % Konvertiere dlarray zu numerischem Array
        encoderOutput = padarray(encoderOutput, [0, 0, 512 - size(encoderOutput, 3), 0], 0, 'post');
        encoderOutput = dlarray(encoderOutput, "SSCB"); % Wieder zu dlarray konvertieren
    end

    % 🟢 Decoder ausführen
    depthMap = predict(decoderNet, encoderOutput);
    depthMap = squeeze(depthMap);  % Unnötige Dimensionen entfernen

    % 🔹 **Konvertiere depthMap zu `double` für imresize**
    depthMap = double(extractdata(depthMap)); 

    % 🔹 Ungültige Werte bereinigen
    depthMap(isnan(depthMap)) = 0;  % Ersetze NaN durch 0
    depthMap(isinf(depthMap)) = 0;  % Ersetze Inf durch 0

    % 🔹 Min-Max Normalisierung
    depthMin = min(depthMap(:));
    depthMax = max(depthMap(:));

    if depthMin ~= depthMax
        depthMap = (depthMap - depthMin) / (depthMax - depthMin); % Skaliert auf [0,1]
    else
        depthMap = zeros(size(depthMap)); % Falls alle Werte gleich sind, setze auf 0
    end

    % 🔹 7️⃣ Tiefenkarte anzeigen (Fenster bleibt immer gleich)
    figure(1); clf;
    depthMapResized = imresize(depthMap, [384, 1280]); % ✅ Jetzt sicher numerisch!
    imshow(depthMapResized, []); colormap(jet); colorbar;
    title(['Tiefenkarte der Pflanze - Bild ' num2str(i)]);
    pause(3); % Wartezeit für bessere Visualisierung

    % 🔹 8️⃣ 3D-Koordinaten erzeugen
    [X, Y] = meshgrid(1:size(depthMap,2), 1:size(depthMap,1)); 
    Z = double(depthMap); 
    
    % 🔹 9️⃣ Punktwolke für Pflanze erstellen
    points3D = gather(double([X(:), Y(:), Z(:)]));
    ptCloud = pointCloud(points3D);  
    allPointClouds{i} = ptCloud;

    % 🔹 🔟 Punktwolke anzeigen (Fenster bleibt immer gleich)
    figure(2); clf;
    pcshow(ptCloud, 'MarkerSize', 10);
    title(['Punktwolke der Pflanze - Bild ' num2str(i)]);
    pause(3);
end
