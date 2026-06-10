I1 = imread('C:\Users\abdel\Downloads\Drohnen\76\frame_074__.png');
I2 = imread('C:\Users\abdel\Downloads\Drohnen\76\frame_075__.png');
[J1, J2] = rectifyStereoImages(I1, I2, stereoParams_D);
figure;
imshow(stereoAnaglyph(J1, J2), 'InitialMagnification', 50);
title('Nach der Gleichrichtung');
grayJ1 = rgb2gray(J1);
grayJ2 = rgb2gray(J2);
disparityMap = disparity(grayJ1, grayJ2);
figure;
imshow(disparityMap, [min(disparityMap(:)), max(disparityMap(:))], 'InitialMagnification', 50);
colormap('jet'); % Verwenden Sie eine Farbskala, um Tiefenunterschiede zu visualisieren
colorbar; % Farbleiste anzeigen
title('Disparitätskarte');
point3D = reconstructScene(disparityMap, stereoParams_D);
xyzPoints = reshape(point3D, [], 3);
validLinearIdx = ~isnan(point3D(:,:,3)); % Erstellen der M x N Maske basierend auf der Z-Koordinate
validLinearIdx = validLinearIdx(:);       % Umwandeln in einen Spaltenvektor (M*N) x 1

% 3. Nur die gültigen 3D-Punkte auswählen
ptCloud = pointCloud(xyzPoints(validLinearIdx,:));

% Optional: 3D-Punktwolke visualisieren
figure;
pcshow(ptCloud); % Zeigt die 3D-Punktwolke an
xlabel('X'); % Beschriftung der X-Achse
ylabel('Y'); % Beschriftung der Y-Achse
zlabel('Z'); % Beschriftung der Z-Achse (Tiefe)
title('3D-Rekonstruktion');