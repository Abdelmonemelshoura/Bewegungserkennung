clear; close all; clc;
try
    r = ryze();
    cam = camera(r);
    disp('Drohne verbunden');
catch
    error('Verbindung fehlgeschlagen');
end

% 2. Startsequenz
takeoff(r);
moveup(r, 'Distance', .2, 'Speed', 0.2);
pause(2);

% 3. Parameter
minGreenIntensity = 30;
minOffset = 30;
duration = 60;
saveInterval = 5;

% 4. Videoaufnahme
firstImg = snapshot(cam);
[height, width] = size(firstImg,[1 2]);
outputVideo = VideoWriter('drone_footage.mp4', 'MPEG-4');
outputVideo.FrameRate = 10;
open(outputVideo);
preview(cam);

% 5. Hauptschleife
tim = tic;
lastSave = 0;
imgCount = 0;

while toc(tim) < duration
    try
        img = snapshot(cam);
        img = imresize(img, [height, width]);
        
        trackBall(r, img, minGreenIntensity, minOffset);
        writeVideo(outputVideo, img);
        
        if toc(tim) - lastSave >= saveInterval
            imgCount = imgCount + 1;
            imwrite(img, sprintf('frame_%03d.jpg', imgCount));
            lastSave = toc(tim);
        end
        
        imshow(img);
        title(sprintf('Tracking (%.1fs/%ds)', toc(tim), duration));
        drawnow;
    catch ME
        warning('Fehler: %s', ME.message);
        break;
    end
end

% 6. Landung
if exist('r','var') && isvalid(r) && strcmp(r.State, 'flying')
    land(r);
    pause(1);
end

% 7. Bereinigung
if exist('outputVideo','var'), close(outputVideo); end
if exist('cam','var'), clear cam; end
if exist('r','var'), clear r; end
disp('Aufzeichnung beendet');