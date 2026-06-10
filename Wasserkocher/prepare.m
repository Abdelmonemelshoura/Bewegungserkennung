close all
clc

imds = imageDatastore(gTruth.imageFilename);
blds = boxLabelDatastore(gTruth(:,2));
imageFile = 'p1.jpg';
boxes = blds.LabelData{1};
labels = blds.LabelData{1, 2};
photo = imread(imageFile);
masks = poly2mask(gTruth.pfn{1,1}(:,1), gTruth.pfn{1,1}(:,2), size(photo,1), size(photo,2));

clear blds gTruth imds photo
filepath = fullfile('C:\Users\abdel\Downloads\Pflanze\train_seg_RCNN_v0','p1.jpg.mat');
save(filepath)