%% 1. Lade deine Bilder in MATLAB
imageFolder = "C:\Users\abdel\Downloads\Pflanze";  % Pfad zu deinen Bildern
imageFiles = dir(fullfile(imageFolder, '*.jpg')); % Alle Bilder laden
imds = imageDatastore(fullfile(imageFolder, {imageFiles.name}));

%% 2. Feature-Extraktion mit ORB
numImages = numel(imds.Files);
pointsList = cell(numImages, 1);
featuresList = cell(numImages, 1);

% Lade das erste Bild und konvertiere es zu Graustufen
firstImage = imread(imds.Files{1});
grayFirstImage = rgb2gray(firstImage);
detector = detectORBFeatures(grayFirstImage); % Jetzt Graustufenbild

for i = 1:numImages
    img = imread(imds.Files{i});
    grayImg = rgb2gray(img); % Konvertiere jedes Bild zu Graustufen
    points = detectORBFeatures(grayImg);
    [features, validPoints] = extractFeatures(grayImg, points);
    pointsList{i} = validPoints;
    featuresList{i} = features;
end

%% 3. Tiefenschätzung (Alternative ohne echte Tiefenbilder)
disparityMapList = cell(numImages-1, 1);
for i = 1:numImages-1
    img1 = rgb2gray(imread(imds.Files{i}));
    img2 = rgb2gray(imread(imds.Files{i+1}));
    disparityMapList{i} = disparitySGM(img1, img2);
end

%% 4. Visual SLAM Pipeline einrichten
vslam = helperVisualSLAM();
vslam.addKeyFrame(pointsList{1}, featuresList{1});

for i = 2:numImages
    vslam.track(pointsList{i}, featuresList{i});
end

%% 5. 3D-Rekonstruktion
% Falls du keine Stereo-Kamera hast, müssen wir eine alternative Methode nutzen
% Hier wird einfach eine Dummy-Projektion gemacht (ersetze dies mit deiner echten Kalibrierung)
stereoParameters = stereoParameters(); % Falls du echte Kalibrierung hast, hier ersetzen!
xyzPoints = reconstructScene(disparityMapList{1}, stereoParameters);

%% 6. Visualisierung
pcshow(xyzPoints); title('3D Rekonstruktion der Szene');