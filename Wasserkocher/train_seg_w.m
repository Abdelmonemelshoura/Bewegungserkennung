% 22.11.2024 Segmentierung allein geschafft

clear all
close all
clc

load('gtruth_w.mat')
imds = imageDatastore(gTruth_w.imageFilename);
imageFile = '4.jpg';
boxes = gTruth_w{:, end};  
for i = 1:numel(boxes)
    if iscell(boxes{i})  % Falls noch eine Zellstruktur existiert, extrahiere sie
        boxes{i} = boxes{i}{1};
    end
    
    % Falls die Bounding Box nur (x, y) enthält, ergänze width & height
    if size(boxes{i}, 2) == 2
        width = 50 * ones(size(boxes{i}, 1), 1);  % Dummy-Breite
        height = 50 * ones(size(boxes{i}, 1), 1); % Dummy-Höhe
        boxes{i} = [boxes{i}, width, height];    % Ergänze Spalten
    end
end
boxTable = table(boxes, 'VariableNames', {'BoundingBoxes'});
blds = boxLabelDatastore(boxTable);
labels = blds.LabelData{1, 2};
% Extrahiere die Polygon-Koordinaten aus `cell` (doppelt verschachtelt)
polygon = gTruth_w.wass{1};  

if iscell(polygon)  % Falls es noch eine `cell` ist, entpacke sie
    polygon = polygon{1};  % Jetzt ist es eine `double`-Matrix
end
masks = poly2mask(polygon(:,1), polygon(:,2), 720, 1280);
dataDir = 'C:\Users\abdel\Downloads\wasserkocher';
annsDir = fullfile(dataDir,'train_seg_SOLOV2_v1');
files = dir(fullfile(annsDir, '*.mat'));
ds = fileDatastore(annsDir,FileExtensions=".mat",ReadFcn=@matReaderBinData);
rng("default");
numImages = length(ds.Files);
numTrain = floor(0.7*numImages);
numVal = floor(0.15*numImages);

shuffledIndices = randperm(numImages);
trainDS = subset(ds,shuffledIndices(1:numTrain));
valDS   = subset(ds,shuffledIndices(numTrain+1:numTrain+numVal));
testDS  = subset(ds,shuffledIndices(numTrain+numVal+1:end));

gsSample = preview(trainDS);
gsImg = gsSample{1};
boxes = gsSample{2};
labels = gsSample{3};
masks  = gsSample{4};

overlayedMasks = insertObjectMask(gsImg,masks,Opacity=0.5);
imshow(overlayedMasks)
showShape("rectangle",boxes,Label=string(labels),Color="green");
networkToTrain = solov2("resnet50-coco", "was");
options = trainingOptions("sgdm", ...
    InitialLearnRate=0.0005, ...
    LearnRateSchedule="piecewise", ...
    LearnRateDropPeriod=1, ...
    LearnRateDropFactor=0.99, ...
    Momentum=0.9, ...
    MaxEpochs=8, ...
    MiniBatchSize=4, ...
    ExecutionEnvironment="auto", ...
    VerboseFrequency=5, ...
    Plots="training-progress", ...
    ResetInputNormalization=false, ...
    ValidationData=valDS, ...
    ValidationFrequency=25, ...
    GradientThreshold=35, ...
    OutputNetwork="best-validation-loss");
sample = read(trainDS);
networkToTrain = solov2("resnet50-coco", categories(sample{3}));
net_seg = trainSOLOV2(trainDS,networkToTrain,options);
save('trainedSOLOV2.mat', 'net_seg');