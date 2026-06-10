function data = matReaderBinData(filePath)    % Lade die .mat-Datei
    loadedData = load(C:\Users\abdel\Downloads\Pflanze);

    % Prüfe, ob alle erforderlichen Felder existieren
    if isfield(loadedData, 'imageFile') && isfield(loadedData, 'boxes') && ...
       isfield(loadedData, 'masks') && isfield(loadedData, 'labels')

        % Lade das zugehörige Bild
        imageData = imread(loadedData.imageFile);

        % Gib die Daten als cell array zurück
        data = {imageData, loadedData.boxes, categorical(loadedData.labels), loadedData.masks};
    else
        error("Die Datei enthält nicht alle erforderlichen Felder (imageFile, boxes, masks, labels).");
    end
end