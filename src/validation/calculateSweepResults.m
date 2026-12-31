function results = calculateSweepResults(s, initial, optimized, mode, analysis)
    % Define curve resolution
    numPoints = 300;

    % Construct measured MFeval inputs
    inputs = [s.fz, s.sl, s.sa, s.ia, s.phit, s.v, s.p];

    % Determine independent variable
    switch analysis
        case {'fy', 'mz'}
            slip = s.sa;
            slipCol = 3;
            xLabel = 'Slip Angle (deg)';
        case {'fx', 'combFx', 'combFy', 'combMz'}
            slip = s.sl;
            slipCol = 2;
            xLabel = 'Slip Ratio';

            % Include measured wheel speed
            inputs(:, 8) = s.n;
        otherwise
            error('Invalid sweep analysis.');
    end

    % Determine measured output
    switch analysis
        case {'fx', 'combFx'}
            measured = s.fx;
            outputCol = 1;
            yLabel = 'Longitudinal Force (N)';
            unit = 'N';
        case {'fy', 'combFy'}
            measured = s.fy;
            outputCol = 2;
            yLabel = 'Lateral Force (N)';
            unit = 'N';
        case {'mz', 'combMz'}
            measured = s.mz;
            outputCol = 6;
            yLabel = 'Aligning Moment (Nm)';
            unit = 'Nm';
    end

    % Calculate representative operating conditions
    reference = median(inputs(:, 1:7), 1, 'omitnan');

    % Generate smooth model inputs
    curveInput = repmat(reference, numPoints, 1);

    curveInput(:, slipCol) = linspace(min(slip), max(slip), numPoints)';

    % Evaluate smooth model curves
    initialCurve = mfeval(initial, curveInput, mode);
    optimizedCurve = mfeval(optimized, curveInput, mode);

    % Evaluate models at measured operating conditions
    initialPrediction = mfeval(initial, inputs, mode);
    optimizedPrediction = mfeval(optimized, inputs, mode);

    % Extract independent variables
    curveSlip = curveInput(:, slipCol);

    % Convert slip angles to degrees
    if slipCol == 3
        slip = rad2deg(slip);
        curveSlip = rad2deg(curveSlip);
    end

    % Store plotting data
    results.xMeasured = slip;
    results.yMeasured = measured;

    results.xCurve = curveSlip;
    results.yInitial = initialCurve(:, outputCol);
    results.yOptimized = optimizedCurve(:, outputCol);

    % Store measured-condition predictions
    results.predInitial = initialPrediction(:, outputCol);
    results.predOptimized = optimizedPrediction(:, outputCol);

    % Store operating conditions
    results.fz = reference(1);
    results.p = reference(7) / 6894.757;
    results.ia = rad2deg(reference(4));
    results.sa = rad2deg(reference(3));
    results.v = reference(6) * 2.23694;

    % Store axis information
    results.xLabel = xLabel;
    results.yLabel = yLabel;
    results.unit = unit;
end