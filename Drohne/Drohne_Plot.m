%% Drohnen-Flug mit Echtzeit-Datenerfassung und Visualisierung
% Steuert eine Ryze Tello Drohne im Quadratmuster und zeichnet Sensordaten auf

%% Initialisierung
clear; close all; clc;

% Hilfsfunktion für Statusprüfung
function flying = checkFlying(drone)
    try
        readOrientation(drone);  % Test ob Kommunikation möglich
        flying = true;
    catch
        flying = false;
    end
end

% Drohne verbinden
try
    r = ryze();
    disp('Drohne erfolgreich verbunden');
catch ME
    error('Keine Drohne gefunden: %s', ME.message);
end

%% Echtzeit-Visualisierung vorbereiten
% Orientierungsplot
f1 = figure('Name', 'Orientierung', 'NumberTitle', 'off', 'Position', [100 200 800 600]);
subplot(3,1,1);
hRoll = animatedline('Color', 'r', 'LineWidth', 1.5, 'DisplayName', 'Roll');
title('Roll (X-Achse)');
ylabel('Grad');
grid on;

subplot(3,1,2);
hPitch = animatedline('Color', 'g', 'LineWidth', 1.5, 'DisplayName', 'Pitch');
title('Pitch (Y-Achse)');
ylabel('Grad');
grid on;

subplot(3,1,3);
hYaw = animatedline('Color', 'b', 'LineWidth', 1.5, 'DisplayName', 'Yaw');
title('Yaw (Z-Achse)');
xlabel('Zeit (s)');
ylabel('Grad');
grid on;

% Höhenplot
f2 = figure('Name', 'Flugdaten', 'NumberTitle', 'off', 'Position', [950 200 800 600]);
subplot(2,1,1);
hHeight = animatedline('Color', 'm', 'LineWidth', 1.5);
title('Höhe');
ylabel('cm');
grid on;

subplot(2,1,2);
hSpeed = animatedline('Color', 'c', 'LineWidth', 1.5);
title('Geschwindigkeit');
xlabel('Zeit (s)');
ylabel('m/s');
grid on;

%% Startprozedur
try
    takeoff(r);
    disp('Start erfolgreich');
    pause(2);  % Stabilisierung
    
    % Initiale Kalibrierungsdrehung
    turn(r, deg2rad(30));
    disp('Kalibrierung abgeschlossen');
catch ME
    warning('Startfehler: %s', ME.message);
    land(r);
    return;
end

%% Hauptflugroutine
tObj = tic;  % Startzeitmessung
flightData = struct('time', [], 'orientation', [], 'height', [], 'speed', []);
waypoints = 4;  % Quadratflug
sideLength = 1.0;  % in Metern
cruiseSpeed = 0.8;  % in m/s

for wp = 1:waypoints
    % Prüfe Drohnenstatus
    if ~checkFlying(r)
        warning('Drohne nicht mehr im Flug!');
        break;
    end
    
    %% Bewegungsphase
    try
        moveforward(r, 'Distance', sideLength, 'Speed', cruiseSpeed);
    catch ME
        warning('Bewegungsfehler: %s', ME.message);
        break;
    end
    
    %% Datenerfassung während der Bewegung
    samplesPerMove = 10;
    for k = 1:samplesPerMove
        try
            % Sensordaten lesen
            t = toc(tObj);
            ori = rad2deg(readOrientation(r));
            h = readHeight(r);
            spd = norm(readSpeed(r));
            
            % Daten speichern
            flightData.time(end+1) = t;
            flightData.orientation(end+1,:) = ori;
            flightData.height(end+1) = h;
            flightData.speed(end+1) = spd;
            
            % Live-Plotting
            figure(f1);
            addpoints(hRoll, t, ori(1));
            addpoints(hPitch, t, ori(2));
            addpoints(hYaw, t, ori(3));
            
            figure(f2);
            addpoints(hHeight, t, h);
            addpoints(hSpeed, t, spd);
            
            drawnow limitrate;
            pause(0.15);  % Abtastrate ~6.67 Hz
        catch ME
            warning('Sensorfehler: %s', ME.message);
        end
    end
    
    %% Drehung für nächste Wegpunkt
    if wp < waypoints
        try
            turn(r, deg2rad(90));
            pause(0.3);  % Stabilisierung nach Drehung
            disp(['Drehung #' num2str(wp) ' abgeschlossen']);
        catch ME
            warning('Drehfehler: %s', ME.message);
            break;
        end
    end
end

%% Landung
try
    if checkFlying(r)
        land(r);
        pause(1);
        disp('Erfolgreich gelandet');
    end
catch ME
    warning('Landefehler: %s', ME.message);
end

%% Datenanalyse
% Flugstatistik
flightDuration = toc(tObj);
disp(['Gesamtflugzeit: ' num2str(flightDuration) ' Sekunden']);

% Datenexport
save('flightData_6.mat', '-struct', 'flightData');
saveas(f1, 'orientation_plot_6.fig');
saveas(f2, 'flight_parameters_6.fig');

% Zusätzlicher Geschwindigkeitsplot
figure('Name', '3D-Geschwindigkeit', 'Position', [500 100 800 400]);
plot(flightData.time, flightData.speed, 'LineWidth', 2);
title('Geschwindigkeitsverlauf');
xlabel('Zeit (s)');
ylabel('Geschwindigkeit (m/s)');
grid on;
saveas(gcf, 'speed_profile_6.png');

%% Aufräumen
clear r;
disp('Flugmission abgeschlossen');