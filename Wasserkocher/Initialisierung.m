encoderNet = importNetworkFromONNX("monodepth2_encoder.onnx");
decoderNet = importNetworkFromONNX("monodepth2_decoder.onnx");

% 🔹 Speicher für Punktwolken
allPointClouds = cell(1, numImages);
