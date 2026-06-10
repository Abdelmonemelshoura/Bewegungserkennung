clear; clc; close all;

%% === 1. Ergänze fehlendes imageFile-Feld (nur beim ersten Mal notwendig) ===
dataDir = 'C:\Users\abdel\Downloads\Drohnen\D';
matDir = fullfile(dataDir, 'train_seg_SOLOV2_v1');
matFiles = dir(fullfile(matDir, '*.mat'));

for k = 1:numel(matFiles)
    filePath = fullfile(matFiles(k).folder, matFiles(k).name);
    data = load(filePath);
    
    if ~isfield(data, 'imageFile')
        [~, name, ~] = fileparts(matFiles(k).name);
        data.imageFile = [name, '.jpg'];  % ggf. an Bild-Endung anpassen
        save(filePath, '-struct', 'data');
    end
end

%% === 2. Custom Reader für Trainingsdaten ===
matReaderBinData = @(filename) readSegmentationData(filename, dataDir);

function out = readSegmentationData(filename, datasetRoot)
    data = load(filename);

    imagePath = fullfile(datasetRoot, data.imageFile);
    if ~isfile(imagePath)
        error("Bild nicht gefunden: %s", imagePath);
    end
    im = imread(imagePath);

    if ~isfield(data, 'boxes') || ~isfield(data, 'masks')
        error("Fehlende Felder in %s", filename);
    end

    numObjects = size(data.boxes, 1);
    out{1} = im;
    out{2} = data.boxes;
    out{3} = repmat(categorical("droh"), [numObjects 1]);  % Label
    out{4} = data.masks;
end

%% === 3. Lade die Daten mit FileDatastore ===
ds = fileDatastore(matDir, 'ReadFcn', matReaderBinData, 'FileExtensions', '.mat');

% Zufällige Aufteilung
rng('default');
numImgs = numel(ds.Files);
shuffled = randperm(numImgs);
numTrain = floor(0.7 * numImgs);
numVal   = floor(0.15 * numImgs);

trainDS = subset(ds, shuffled(1:numTrain));
valDS   = subset(ds, shuffled(numTrain+1 : numTrain+numVal));
testDS  = subset(ds, shuffled(numTrain+numVal+1 : end));

%% === 4. Beispielvisualisierung ===
sample = preview(trainDS);
img = sample{1}; boxes = sample{2}; masks = sample{4};
imgSize = [size(img,1), size(img,2)]; % [Height, Width]

if iscell(masks)
    % Falls masks Zellen enthalten (mehrere Masken als separate Bilder)
    masksResized = cell(size(masks));
    for i = 1:numel(masks)
        masksResized{i} = imresize(masks{i}, imgSize, 'nearest');
    end
    % Optional: Für insertObjectMask ggf. in 3D-Array konvertieren
    % masksStack = cat(3, masksResized{:});
else
    % masks als 3D-Array (Height x Width x NumMasks)
    masksResized = false([imgSize, size(masks,3)]);
    for i = 1:size(masks,3)
        masksResized(:,:,i) = imresize(masks(:,:,i), imgSize, 'nearest');
    end
end

overlay = insertObjectMask(img, masksResized, 'Opacity', 0.4);
figure; imshow(overlay); title("Beispielbild mit Masken");

%% === 5. Netzwerk vorbereiten ===
labels = sample{3};
classNames = categories(labels);
solov2Net = solov2("resnet50-coco", classNames);

%% === 6. Trainingsoptionen ===
options = trainingOptions("sgdm", ...
    'InitialLearnRate', 0.001, ...
    'MaxEpochs', 20, ...
    'MiniBatchSize', 6, ...
    'Momentum', 0.9, ...
    'Shuffle', 'every-epoch', ...
    'ValidationData', valDS, ...
    'ValidationFrequency', 10, ...
    'LearnRateSchedule', 'piecewise', ...
    'LearnRateDropPeriod', 2, ...
    'LearnRateDropFactor', 0.98, ...
    'Verbose', true, ...
    'VerboseFrequency', 10, ...
    'Plots', 'training-progress', ...
    'ExecutionEnvironment', 'auto', ...1
    'OutputNetwork', 'best-validation-loss');

%% === 7. Training starten ===
net_seg_D = trainSOLOV2(trainDS, solov2Net, options);

%% === 8. Netzwerk speichern ===
save('trainedSOLOV2_D.mat', 'net_seg_D');
