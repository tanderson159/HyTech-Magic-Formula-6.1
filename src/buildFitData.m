function data = buildFitData(sweeps, flag)
    mustBeMember(flag, {'lat', 'long', 'comb'});

    % Concatenate input channels
    fz = vertcat(sweeps.fz);
    sl = vertcat(sweeps.sl);
    sa = vertcat(sweeps.sa);
    ia = vertcat(sweeps.ia);
    phit = vertcat(sweeps.phit);
    v = vertcat(sweeps.v);
    p = vertcat(sweeps.p);

    % Create MFeval input matrix
    data.inputs = [fz sl sa ia phit v p];

    % Include measured wheel speed where applicable
    if ~strcmp(flag, 'lat')
        data.inputs(:, 8) = vertcat(sweeps.n);
    end

    % Concatenate measured outputs
    data.fx = vertcat(sweeps.fx);
    data.fy = vertcat(sweeps.fy);
    data.mz = vertcat(sweeps.mz);
end