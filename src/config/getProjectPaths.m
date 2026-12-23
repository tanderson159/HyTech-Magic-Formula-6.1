function paths = getProjectPaths()
    % Determine project root directory
    configDir = fileparts(mfilename('fullpath'));
    srcDir = fileparts(configDir);
    projectDir = fileparts(srcDir);

    % === DIRECTORIES ===

    paths.root = projectDir;

    paths.rawData = fullfile(projectDir, 'data', 'raw');
    paths.tirData = fullfile(projectDir, 'data', 'tir');

    paths.models = fullfile(projectDir, 'models');

    paths.figures = fullfile(projectDir, 'results', 'figures');
    paths.metrics = fullfile(projectDir, 'results', 'metrics');

    % === EXPERIMENTAL DATA ===

    paths.latData = fullfile(paths.rawData, ...
        'B1965run16.mat');

    paths.longData = fullfile(paths.rawData, ...
        'B1654run36.mat');

    % === TIRE MODELS ===

    paths.initialTir = fullfile(paths.tirData, ...
        'HyTech_Hoosier_LC0_8in_8psi_MF52.tir');

    paths.templateTir = fullfile(paths.tirData, ...
        'MF61_template.tir');

    paths.optimizedTir = fullfile(paths.models, ...
        'HyTech_Hoosier_LC0_8in_8psi_MF61.tir');

    % === RESULTS ===

    paths.fitResults = fullfile(paths.metrics, ...
        'FitResults.mat');

    paths.cvResults = fullfile(paths.metrics, ...
        'CrossValidationResults.mat');
end