%% 🟢 1️⃣ Initialisierung
clear; clc; close all;

% 🔹 Zielgröße für das Modell (Höhe x Breite)
targetSize = [192, 640];  

% 🔹 Speicherpfade setzen
dataDir = "C:\Users\abdel\Downloads\Drohnen\76";
depthMapDir = fullfile(dataDir, "depth_maps");
pointCloudDir = fullfile(dataDir, "point_clouds");
finalPointCloudFile = fullfile(dataDir, "final_3D_plant.ply");

% 🔹 Ordner erstellen (falls nicht vorhanden)
if ~exist(depthMapDir, 'dir'), mkdir(depthMapDir); end
if ~exist(pointCloudDir, 'dir'), mkdir(pointCloudDir); end

% 🔹 Bilddaten laden
imageFiles = dir(fullfile(dataDir, "*.jpg"));
numImages = length(imageFiles);

% 🔹 Segmentierungsmodell laden
load('trainedMaskRCNN_D.mat');

% 🔹 ONNX-Modelle für Tiefenschätzung laden
encoderNet = importNetworkFromONNX("monodepth2_encoder.onnx");
decoderNet = importNetworkFromONNX("monodepth2_decoder.onnx");

% 🔹 Punktwolken-Speicher
allPointClouds = cell(1, numImages);

%% 🟢 2️⃣ Segmentierung, Tiefenkarte & Punktwolken-Erzeugung
for i = 1:numImages
    % 🔹 1️⃣ Bild laden
    img = imread(fullfile(imageFiles(i).folder, imageFiles(i).name));

    % 🔹 2️⃣ SOLOv2-Segmentierung auf Bild anwenden
    results = segmentObjects(net, img, Threshold=0.1);
    
    % 🔹 3️⃣ Falls kein Objekt erkannt wurde, überspringen
    if isempty(results) || size(results, 3) == 0
        fprintf("⚠ Keine Wasserkocher erkannt in Bild %d\n", i);
        continue;
    end
    
    % 🔹 4️⃣ Falls mehrere Objekte erkannt wurden, wähle das größte
    objectAreas = sum(results(:,:,:), [1 2]);  % Pixelanzahl pro Maske berechnen
    [~, maxIdx] = max(objectAreas);
    mask = results(:,:,maxIdx);
    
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

    % 🔹 **Konvertiere depthMap zu `double` für Verarbeitung**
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

    % 🔹 8️⃣ **Tiefenkarte anzeigen & speichern**
    figure;
    imshow(imresize(depthMap, [384, 1280]), []); colormap(jet); colorbar;
    title(['Tiefenkarte der Pflanze - Bild ' num2str(i)]);
    pause(2);

    depthMapFile = fullfile(depthMapDir, sprintf("depthmap_%d.png", i));
    imwrite(depthMap, depthMapFile);
    fprintf("✅ Tiefenkarte gespeichert: %s\n", depthMapFile);

    % 🔹 9️⃣ **3D-Punktwolke erstellen**
    [X, Y] = meshgrid(1:size(depthMap,2), 1:size(depthMap,1)); 
    Z = double(depthMap); 
    points3D = [X(:), Y(:), Z(:)];
    ptCloud = pointCloud(points3D);  
    allPointClouds{i} = ptCloud;

    % 🔹 🔟 Punktwolke anzeigen & speichern
    figure;
    pcshow(ptCloud, 'MarkerSize', 10);
    title(['Punktwolke der Pflanze - Bild ' num2str(i)]);
    pause(2);

    pointCloudFile = fullfile(pointCloudDir, sprintf("pointcloud_%d.ply", i));
    pcwrite(ptCloud, pointCloudFile);
    fprintf("✅ Punktwolke gespeichert: %s\n", pointCloudFile);
end

%% 🟢 3️⃣ Punktwolken fusionieren
validClouds = allPointClouds(~cellfun('isempty', allPointClouds));
if isempty(validClouds)
    error("❌ Keine validen Punktwolken gefunden!");
end

globalPointCloud = validClouds{1};
for i = 2:numel(validClouds)
    tform = pcregistericp(validClouds{i}, globalPointCloud);
    transformedPointCloud = pctransform(validClouds{i}, tform);
    globalPointCloud = pcmerge(globalPointCloud, transformedPointCloud, 0.01);
end

globalPointCloud = pcdenoise(globalPointCloud);

% 🔹 **Finale Punktwolke speichern**
pcwrite(globalPointCloud, finalPointCloudFile, 'Encoding', 'binary');
fprintf("✅ Finale 3D-Punktwolke gespeichert: %s\n", finalPointCloudFile);
