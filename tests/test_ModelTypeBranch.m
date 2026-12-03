classdef test_ModelTypeBranch < matlab.unittest.TestCase
%TEST_MODELTYPEBRANCH SeriesNetwork and dlnetwork give identical output.
%   DENOISEWITHNET predicts through a type branch (predictMask):
%   SeriesNetwork artifacts (shipped R1, trainNetwork) use the plain
%   predict call; dlnetwork artifacts (trainnet path, v3 model) use a
%   dlarray. This test builds BOTH container types from the same
%   layer objects — so the weights are identical by construction —
%   and requires the enhanced waveforms to agree to 1e-5. It runs on
%   an untrained network (deterministically initialised parameters,
%   see populateParameters): what is being verified is that the two
%   inference paths execute the same math, not model quality.

    methods (TestClassSetup)
        function addPaths(~)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            addpath(rootDir);
            addpath(genpath(fullfile(rootDir, 'src')));
        end
    end

    methods (Test)
        function seriesAndDlnetworkAgree(testCase)
            rng(21);
            layers = buildDenoiseNet(257, 64);
            % Populate every learnable parameter with a deterministic
            % value BEFORE assembling. Freshly constructed layer
            % objects carry empty Weights/Bias, and on current
            % MATLAB (R2026b, final battery 2 Dec 2026)
            % assembleNetwork left conv3, conv4 and mask
            % uninitialised and errored with "Invalid network".
            % Setting the parameters here removes that
            % version-dependent behaviour; the values themselves
            % are arbitrary — what matters is that both containers
            % below are built from these same layer objects, so
            % their weights are identical by construction.
            layers = populateParameters(layers);
            % Assemble first: the weights live in the returned layer
            % objects, so the dlnetwork built from the same objects
            % (minus the regression output layer) holds exactly the
            % same parameters as the SeriesNetwork.
            seriesNet = assembleNetwork(layers);
            dlNet = dlnetwork(seriesNet.Layers(1:end - 1));

            base = struct('mu', 0, 'sigma', 1, 'winLen', 512, ...
                'hop', 256, 'segLen', 64, 'fs', 16000, 'kind', 'irm');
            modelS = base; modelS.net = seriesNet;
            modelD = base; modelD.net = dlNet;

            rng(22);
            x = randn(16000, 1);
            yS = denoiseWithNet(x, 16000, modelS, ...
                'MaskFloor', 0, 'MaskExponent', 1);
            yD = denoiseWithNet(x, 16000, modelD, ...
                'MaskFloor', 0, 'MaskExponent', 1);
            testCase.verifyEqual(size(yD), size(yS));
            testCase.verifyLessThanOrEqual(max(abs(yD - yS)), 1e-5, ...
                'dlnetwork and SeriesNetwork inference disagree for identical weights.');
        end
    end
end

function layers = populateParameters(layers)
%POPULATEPARAMETERS Deterministic non-empty values for all learnables.
%   Walks the layer array tracking the channel count through the
%   architecture (the input layer passes 1 channel; each convolution
%   sets the channel count for the following layers to its
%   NumFilters). Batch normalisation gets TrainedMean 0 and
%   TrainedVariance 1 — the statistics both containers use at
%   inference time — so the normalisation evaluates identically in
%   the SeriesNetwork and the dlnetwork. Values are drawn from the
%   caller's rng stream (seeded in the test) and stored single, the
%   precision a trained artifact of this network carries.
    numChannels = 1;
    for i = 1:numel(layers)
        layer = layers(i);
        if isa(layer, 'nnet.cnn.layer.Convolution2DLayer')
            numFilters = layer.NumFilters;
            layer.Weights = single(0.1 * randn( ...
                [layer.FilterSize, numChannels, numFilters]));
            layer.Bias = single(0.1 * randn(1, 1, numFilters));
            numChannels = numFilters;
        elseif isa(layer, 'nnet.cnn.layer.BatchNormalizationLayer')
            layer.Offset = single(0.1 * randn(1, 1, numChannels));
            layer.Scale = single(1 + 0.1 * randn(1, 1, numChannels));
            layer.TrainedMean = zeros(1, 1, numChannels, 'single');
            layer.TrainedVariance = ones(1, 1, numChannels, 'single');
        end
        layers(i) = layer;
    end
end
