classdef test_StreamingStft < matlab.unittest.TestCase
    %TEST_STREAMINGSTFT dsp.STFT/dsp.ISTFT streaming round-trip.
    %   The streaming CNN path (STREAMINGDENOISER, demo_realtime)
    %   relies on the DSP System Toolbox objects reconstructing
    %   exactly when the spectrum is unmodified. These tests feed a
    %   signal hop-by-hop (state carried between calls, as in the
    %   demo) and require interior reconstruction to numerical
    %   precision; window-edge samples carry the zero-state
    %   transient and are excluded.

    methods (TestClassSetup)
        function addPaths(~)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            addpath(rootDir);
            addpath(genpath(fullfile(rootDir, 'src')));
        end
    end

    methods (Test)
        function testStreamingRoundTripInterior(testCase)
            testCase.assumeTrue( ...
                ~isempty(which('dsp.STFT')) || exist('dsp.STFT', 'class') == 8, ...
                'DSP System Toolbox unavailable.');
            rng(11);
            x = randn(16000, 1);
            y = streamingStftRoundtrip(x, 512, 256);
            testCase.verifyEqual(numel(y), numel(x));
            interior = 1025:(numel(x) - 1024);
            testCase.verifyLessThan(max(abs(y(interior) - x(interior))), 1e-10);
        end

        function testStreamingDenoiserConstructs(testCase)
            % Construction must never error: with DSP System Toolbox
            % it reports UsingDsp true; without it, false and step()
            % falls back. Either way the object is usable.
            layers = buildDenoiseNet(257, 64, 'IncludeOutputLayer', false);
            model = struct('net', dlnetwork(layers), 'mu', 0, 'sigma', 1, ...
                'winLen', 512, 'hop', 256, 'segLen', 64, 'fs', 16000);
            streamer = StreamingDenoiser(model);
            testCase.verifyClass(streamer.UsingDsp, 'logical');
            out = streamer.step(randn(4096, 1));
            testCase.verifyTrue(all(isfinite(out)));
            tail = streamer.flush();
            testCase.verifyTrue(all(isfinite(tail)));
        end
    end
end
