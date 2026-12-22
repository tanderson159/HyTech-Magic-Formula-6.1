function [latSweeps, longSweeps, combSweeps] = prepareTireData(LatTireData, LongTireData)
    % Separate longitudinal and combined slip data
    sa = -deg2rad(LongTireData.SA);
    saThreshold = deg2rad(1);

    longIdx = abs(sa) < saThreshold;
    combIdx = abs(sa) >= saThreshold;

    CombTireData = LongTireData;

    fieldNames = fieldnames(LongTireData);
    numSamples = numel(sa);

    for i = 1:numel(fieldNames)
        field = fieldNames{i};
        data = LongTireData.(field);

        if isnumeric(data) && isvector(data) && numel(data) == numSamples
            LongTireData.(field) = data(longIdx);
            CombTireData.(field) = data(combIdx);
        end
    end

    % Isolate individual sweeps
    latSweeps = sweepIsolation(LatTireData, 20, 'lat');
    longSweeps = sweepIsolation(LongTireData, 5, 'long');
    combSweeps = sweepIsolation(CombTireData, 5, 'comb');
end