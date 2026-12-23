function residual = modelResidual(ParameterSet, inputs, measured, outputCols, USE_MODE)
    % Evaluate tire model
    output = mfeval(ParameterSet, inputs, USE_MODE);

    % Extract predicted channels
    predicted = output(:, outputCols);

    % Calculate residuals
    residual = measured - predicted;
end