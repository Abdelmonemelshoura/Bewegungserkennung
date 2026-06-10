%% Verfügbare Kameras auflisten und initialisieren
camList = webcamlist;

% Kameras initialisieren
camLeft = webcam(2);
camLeft.Resolution = '1920x1080';

camRight = webcam(1);
camRight.Resolution = '1920x1080';

% VideoWriter mit hoher Framerate (150 FPS)
videoLeft = VideoWriter('left_videot_f2.avi', 'Motion JPEG AVI');
open(videoLeft);

videoRight = VideoWriter('right_videot_f2.avi', 'Motion JPEG AVI');
open(videoRight);

% Live-Vorschau vorbereiten
figure;
h = imshow(zeros(1080, 3840, 3, 'uint8'));  % Leeres Bild (1080p x 2)
title('Live Stereo-Video - Aufnahme läuft...');
set(gcf, 'Position', get(0, 'Screensize'));  % Vollbild

% Aufnahmezeit (300 Sekunden = 5 Minuten)
recordingTime =10;
startTime = tic;

disp('Videoaufnahme gestartet...');
while toc(startTime) < recordingTime
    % Frames aufnehmen
    frameLeft = snapshot(camLeft);
    frameRight = snapshot(camRight);
    
    % Frames in Videos schreiben
    writeVideo(videoLeft, frameLeft);
    writeVideo(videoRight, frameRight);
    
    % Live-Vorschau aktualisieren
    combinedFrame = [frameLeft frameRight];
    set(h, 'CData', combinedFrame);
    drawnow limitrate;
end

% Ressourcen freigeben
close(videoLeft);
close(videoRight);
clear camLeft camRight;

disp('Videoaufnahme erfolgreich beendet.');
title('Aufnahme abgeschlossen - Videos gespeichert');
pause(3);