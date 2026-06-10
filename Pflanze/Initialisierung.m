clear; clc; close all;

% 🔹 Zielgröße für den Encoder (Höhe x Breite)
targetSize = [384, 1280];  

% 🔹 Bildordner & Laden der Dateien
imageFolder = "C:\Users\abdel\Downloads\Pflanze";  
imageFiles = dir(fullfile(imageFolder, "*.jpg")); 
numImages = length(imageFiles);

% 🔹 Geladenes Mask R-CNN Modell (zur Objekterkennung)
load('trainedMaskRCNN.mat');

% 🔹 ONNX-Modelle für Tiefenschätzung laden
encoderNet = importNetworkFromONNX("monodepth2_encoder.onnx");
decoderNet = importNetworkFromONNX("monodepth2_decoder.onnx");

% 🔹 Speicher für Punktwolken
allPointClouds = cell(1, numImages);
