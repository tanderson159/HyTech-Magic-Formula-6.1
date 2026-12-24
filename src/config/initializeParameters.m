function ParameterSet = initializeParameters(paths, config)

    % Read initial tire parameters
    ParameterSet = mfeval.readTIR(paths.initialTir);

    % Set nominal pressure
    ParameterSet.NOMPRES = config.nomPres;
    ParameterSet.INFLPRES = config.nomPres;

    % Initialize missing pressure coefficients
    pressureCoeffs = {'PPX1', 'PPX2', 'PPX3', 'PPX4', ...
                      'PPY1', 'PPY2', 'PPY3', 'PPY4', 'PPY5', ...
                      'PPZ1', 'PPZ2'};

    for i = 1:numel(pressureCoeffs)
        name = pressureCoeffs{i};

        if ~isfield(ParameterSet, name)
            ParameterSet.(name) = 0;
        end
    end

    % Apply fixed coefficient overrides
    fixedNames = fieldnames(config.fixed);

    for i = 1:numel(fixedNames)
        name = fixedNames{i};
        ParameterSet.(name) = config.fixed.(name);
    end

    % Apply initial guess overrides
    initialNames = fieldnames(config.initial);

    for i = 1:numel(initialNames)
        name = initialNames{i};
        ParameterSet.(name) = config.initial.(name);
    end
end