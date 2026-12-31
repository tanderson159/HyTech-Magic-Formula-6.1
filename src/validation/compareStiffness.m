function [sweepResults, groupConditions] = compareStiffness(sweeps, oldParameterSet, newParameterSet, USE_MODE, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long'});

    % Create a table to hold the stiffness results from each sweep
    sweepResults = table('Size', [numel(sweeps), 8], ...
                        'VariableTypes', repmat({'double'}, 1, 8), ...
                        'VariableNames', {'sweep', 'fz', 'p', 'ia', 'v', ...
                                         'measured', 'old', 'new'});

    for i = 1:numel(sweeps)
        % Extract the sweep
        s = sweeps(i);

        % Create the inputs for MFeval
        MFinput = [s.fz, s.sl, s.sa, s.ia, s.phit, s.v, s.p];

        % Replicate the operating conditions of the selected sweep
        reference = median(MFinput(:, 1:7), 1, 'omitnan');

        if strcmp(flag, 'lat')
            slipMeasured = s.sa;
            forceMeasured = s.fy;
            threshold = deg2rad(1);
            slipCol = 3;
            forceCol = 2;
        elseif strcmp(flag, 'long')
            slipMeasured = s.sl;
            forceMeasured = s.fx;
            threshold = 0.01;
            slipCol = 2;
            forceCol = 1;
        end

        idx = abs(slipMeasured) <= threshold;

        % Isolate the linear region
        slipLinear = slipMeasured(idx);
        forceLinear = forceMeasured(idx);

        % Verify sufficient data for linear regression
        if numel(unique(slipLinear)) < 2
            sweepResults{i, :} = [i, reference(1), reference(7), ...
                reference(4), reference(6), NaN, NaN, NaN];
            continue;
        end

        curveInput = repmat(reference, nnz(idx), 1);
        curveInput(:, slipCol) = slipLinear;

        % Call MFeval with both sets of parameters
        oldCurve = mfeval(oldParameterSet, curveInput, USE_MODE);
        newCurve = mfeval(newParameterSet, curveInput, USE_MODE);

        % Calculate the stiffnesses
        kMeasured = calculateStiffness(slipLinear, forceLinear, flag);
        kOld = calculateStiffness(slipLinear, oldCurve(:, forceCol), flag);
        kNew = calculateStiffness(slipLinear, newCurve(:, forceCol), flag);

        % Update sweep results
        sweepResults{i, :} = [i, reference(1), reference(7), ...
                        reference(4), reference(6), ...
                        kMeasured, kOld, kNew];
    end

    % Calculate signed percentage errors
    kRef = abs(sweepResults.measured);
    kRef(kRef == 0) = NaN;

    sweepResults.biasOld = 100 * (sweepResults.old - sweepResults.measured) ./ kRef;
    sweepResults.biasNew = 100 * (sweepResults.new - sweepResults.measured) ./ kRef;

    % Calculate absolute percentage errors
    sweepResults.pctErrorOld = abs(sweepResults.biasOld);
    sweepResults.pctErrorNew = abs(sweepResults.biasNew);

    % Determine nominal operating conditions
    sweepResults.pNom = round(sweepResults.p / 6894.757);
    sweepResults.iaNom = round(rad2deg(sweepResults.ia));
    sweepResults.vNom = round(sweepResults.v * 2.23694);

    % Identify unique combinations of operating conditions
    conditions = sweepResults(:, {'pNom', 'iaNom', 'vNom'});
    [groupID, groupConditions] = findgroups(conditions);
    sweepResults.groupID = groupID;
end

function stiffness = calculateStiffness(slip, force, flag)
    % Verify that a valid flag is passed
    mustBeMember(flag, {'lat', 'long'});

    coeff = polyfit(slip, force, 1);

    if strcmp(flag, 'lat')
        stiffness = -coeff(1);
    elseif strcmp(flag, 'long')
        stiffness = coeff(1);
    end
end