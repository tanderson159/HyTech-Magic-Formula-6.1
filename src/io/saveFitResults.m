function saveFitResults(fit, paths)
    % Extract optimization exit flags
    names = {'fy', 'fx', 'mz', 'comb', 'combMz'};

    flags = cellfun(@(key) fit.results.(key).exitflag, names);

    % Save fitting results
    save(paths.fitResults, '-struct', 'fit', 'results', 'config', ...
        'InitialParameterSet', 'OptimParameterSet');
    
    % Identify unsuccesful fitting stages
    failed = ~isfinite(flags) | flags <= 0;

    if any(failed)
        warning('MF61:FitFailed', ...
            'TIR export skipped. Failed stages: %s.', ...
            strjoin(names(failed), ', '));
        return;
    end

    % Export optimized TIR file
    writeFittedTIR(paths.templateTir, paths.optimizedTir, fit.OptimParameterSet);
end