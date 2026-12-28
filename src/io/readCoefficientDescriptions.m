function descriptions = readCoefficientDescriptions(templateFile)
    % Initialize description structure
    descriptions = struct();

    % Read template TIR file
    lines = readlines(templateFile);

    % Define coefficient pattern
    pattern = '^\s*(?<name>[A-Za-z]\w*)\s*=[^$]*\$\s*(?<description>.+)$';

    for j = 1:numel(lines)
        % Extract coefficient name and description
        part = regexp(char(lines(j)), pattern, 'names', 'once');

        if isempty(part)
            continue;
        end

        % Store coefficient description
        descriptions.(part.name) = strtrim(part.description);
    end
end