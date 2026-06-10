% Erstelle geschätzte Kameraparameter
focalLength = [800, 800]; % Geschätzte Brennweite in Pixeln
principalPoint = [640, 360]; % Mittelpunkt des Bildsensors (je nach Bildgröße anpassen)
imageSize = [720, 1280]; % Falls deine Bilder 720p sind

% Erstelle die Kamera-Parameter-Struktur
cameraParams = cameraIntrinsics(focalLength, principalPoint, imageSize);
% Speichere die Parameter für den vSLAM-Code
save('cameraParams.mat', 'cameraParams');
