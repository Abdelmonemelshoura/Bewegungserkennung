function out = matReaderBinData(filename)
% matReaderBinData: Liest Annotationen aus einer .mat-Datei

    datasetRoot = 'C:\Users\abdel\Downloads\wasserkocher'; % Hier Pfad anpassen!
    
    data = load(filename);

    if ~isfield(data, 'imageFile')
        error("Fehlendes Feld 'imageFile' in Datei: %s", filename);
    end

    imagePath = fullfile(datasetRoot, data.imageFile);

    if ~isfile(imagePath)
        error("Bilddatei nicht gefunden: %s", imagePath);
    end

    im = imread(imagePath);

    if ~isfield(data, 'boxes')
        error("Fehlendes Feld 'boxes' in Datei: %s", filename);
    end

    numObjects = size(data.boxes, 1);

    if ~isfield(data, 'masks')
        error("Fehlendes Feld 'masks' in Datei: %s", filename);
    end

    out{1} = im;
    out{2} = data.boxes;  
    out{3} = repmat(categorical("wass"), [numObjects 1]);  
    out{4} = data.masks;  

end
