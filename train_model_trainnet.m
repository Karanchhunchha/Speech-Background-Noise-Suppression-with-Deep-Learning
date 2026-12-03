function model = train_model_trainnet(varargin)
%TRAIN_MODEL_TRAINNET Train the CNN mask model with trainnet (dlnetwork).
%   model = TRAIN_MODEL_TRAINNET() is the Deep Learning Toolbox
%   trainnet counterpart of TRAIN_MODEL: same patches (built by the
%   same PREPARE_TRAINING_DATA pipeline, with the same reuse rules),
%   same layer graph (BUILDENOISENET) minus the regression output
%   layer, wrapped in a dlnetwork and trained with
%   trainnet(X, Y, net, "mse", options) using the same training
%   options as TRAIN_MODEL (adam, same epochs / batch size / learning
%   rate schedule / shuffle / CPU). The saved artifact has the same
%   struct format as TRAIN_MODEL's, with model.net a dlnetwork;
%   DENOISEWITHNET predicts through both container types (see
%   tests/test_ModelTypeBranch.m).
%
%   This function does NOT replace TRAIN_MODEL: the shipped R1 model
%   (models/denoiseNet.mat) was trained with trainNetwork, and the
%   code that trained the shipped model stays the default path until
%   the trainnet equivalence check
%   (tests/runTrainnetEquivalence.m, report in
%   reports/resubmission/trainnet_equivalence.md) has been run and
%   reviewed. Default output file is
%   models/denoiseNet_trainnet.mat — never the shipped artifact and
%   never TRAIN_MODEL's denoiseNet_retrained.mat.
%
%   Name-value options mirror TRAIN_MODEL: 'Epochs' (16), 'Quick'
%   (false), 'NumUtterances' (1600), 'CropsPerUtterance' (6), 'Seed'
%   (42), 'ExcludeSpeakers' ({'p236','p254'}), 'ModelFile'
%   ('denoiseNet_trainnet.mat').

    p = inputParser;
    addParameter(p, 'Epochs', 16);
    addParameter(p, 'Quick', false);
    addParameter(p, 'NumUtterances', 1600);
    addParameter(p, 'CropsPerUtterance', 6);
    addParameter(p, 'Seed', 42);
    addParameter(p, 'ExcludeSpeakers', {'p236', 'p254'});
    addParameter(p, 'ModelFile', 'denoiseNet_trainnet.mat');
    parse(p, varargin{:});
    excludeSpeakers = sort(cellstr(p.Results.ExcludeSpeakers));

    rootDir = setup();
    patchFile = fullfile(rootDir, 'data', 'training_patches.mat');
    % Same patch-reuse rule as TRAIN_MODEL: reuse only a patch file
    % built with the configuration this run needs.
    if p.Results.Quick
        wantUtt = 60;
        wantCrops = 4;
    else
        wantUtt = p.Results.NumUtterances;
        wantCrops = p.Results.CropsPerUtterance;
    end
    reuse = false;
    if exist(patchFile, 'file')
        info = whos('-file', patchFile, 'patchConfig');
        if ~isempty(info)
            saved = load(patchFile, 'patchConfig');
            if isfield(saved.patchConfig, 'RequestedUtterances')
                savedWant = saved.patchConfig.RequestedUtterances;
            else
                savedWant = saved.patchConfig.NumUtterances;
            end
            savedExclude = {};
            if isfield(saved.patchConfig, 'ExcludeSpeakers')
                savedExclude = sort(cellstr(saved.patchConfig.ExcludeSpeakers));
            end
            reuse = savedWant == wantUtt && ...
                saved.patchConfig.CropsPerUtterance == wantCrops && ...
                isequal(savedExclude, excludeSpeakers);
        end
    end
    if ~reuse
        prepare_training_data('NumUtterances', wantUtt, 'CropsPerUtterance', wantCrops, ...
            'ExcludeSpeakers', excludeSpeakers);
    end
    data = load(patchFile, 'XTrain', 'YTrain', 'mu', 'sigma', 'winLen', 'hop', 'segLen');

    epochs = p.Results.Epochs;
    if p.Results.Quick
        epochs = 3;
    end
    layers = buildDenoiseNet(data.winLen / 2 + 1, data.segLen);
    options = trainingOptions('adam', ...
        'MaxEpochs', epochs, ...
        'MiniBatchSize', 32, ...
        'InitialLearnRate', 1e-3, ...
        'LearnRateSchedule', 'piecewise', ...
        'LearnRateDropPeriod', 8, ...
        'LearnRateDropFactor', 0.5, ...
        'Shuffle', 'every-epoch', ...
        'ExecutionEnvironment', 'cpu', ...
        'Verbose', true, ...
        'Plots', 'none');
    fprintf('Training (trainnet) on %d patches for %d epochs...\n', size(data.XTrain, 4), epochs);
    % Seed before dlnetwork construction (weight initialisation) and
    % again before trainnet (shuffle sequence), mirroring the single
    % rng(Seed) before trainNetwork in TRAIN_MODEL as closely as the
    % two APIs allow. Whether the initialisation draws coincide is
    % measured, not assumed — see tests/runTrainnetEquivalence.m.
    rng(p.Results.Seed);
    dlNet = dlnetwork(layers(1:end - 1));
    rng(p.Results.Seed);
    net = trainnet(data.XTrain, data.YTrain, dlNet, "mse", options);

    model = struct('net', net, 'mu', data.mu, 'sigma', data.sigma, ...
        'winLen', data.winLen, 'hop', data.hop, 'segLen', data.segLen, ...
        'fs', 16000);
    modelDir = fullfile(rootDir, 'models');
    if ~exist(modelDir, 'dir'); mkdir(modelDir); end
    modelPath = fullfile(modelDir, p.Results.ModelFile);
    save(modelPath, 'model', '-v7.3');
    fprintf('Saved trainnet model to %s\n', modelPath);
end
