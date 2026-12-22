function writeFittedTIR(templateFile, outputFile, ParameterSet)
    lines = readlines(templateFile);
    commentCol = 50;

    pattern = ['^\s*(?<key>[A-Za-z]\w*)\s*=\s*' ...
               '(?<value>''[^'']*''|[^\s$]+)\s*(?<comment>\$.*)?$'];

    for i = 1:numel(lines)
        line = char(lines(i));
        part = regexp(line, pattern, 'names', 'once');

        if isempty(part)
            continue;
        end
        
        valueText = part.value;

        if isfield(ParameterSet, part.key) && ~startsWith(valueText, "'")
            value = ParameterSet.(part.key);

            if isnumeric(value) && isscalar(value)
                oldValue = str2double(regexprep(valueText, '[dD]', 'e'));
                if oldValue ~= value
                    valueText = sprintf('%.10g', value);
                end
            end
        end

        row = sprintf('%-26s= %s', part.key, valueText);

        if ~isempty(part.comment)
            gap = max(1, commentCol - 1 - length(row));
            row = [row, repmat(' ', 1, gap), part.comment];
        end

        lines(i) = string(row);
    end

    writelines(lines, outputFile);
end