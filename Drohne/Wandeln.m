% Video laden
videoPath = 'C:\Users\abdel\Downloads\Drohnen\Right_videot_f1.avi';
outputDir = 'C:\Users\abdel\Downloads\Drohnen\F4';
mkdir(outputDir);
% Video-Objekt erstellen
v = VideoReader(videoPath);
targetFPS = 2;

% Berechne Frame-Abstand
frameInterval = round(v.FrameRate / targetFPS);
frameCount = 0;
savedFrame = 0;

% Loop über alle Frames
while hasFrame(v)
    frame = readFrame(v);
    frameCount = frameCount + 1;

    if mod(frameCount, frameInterval) == 1
        savedFrame = savedFrame + 1;
        filename = fullfile(outputDir, sprintf('R_%02d.jpg', savedFrame));
        imwrite(frame, filename);
    end
end

fprintf('Fertig: %d Bilder gespeichert in %s\n', savedFrame, outputDir);
