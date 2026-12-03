classdef test_ToolboxCrossCheck < matlab.unittest.TestCase
%TEST_TOOLBOXCROSSCHECK Wrapper STFT vs a direct Signal Processing Toolbox call.
%   Since the Dec 2026 Section 6 adoption, stftFrames DELEGATES to the
%   toolbox stft() (it was hand-written before that; the rename from
%   stft/istft to stftFrames/istftFrames in the same month stopped the
%   project shadowing the toolbox functions). This test therefore no
%   longer compares two independent transforms: it verifies that the
%   wrapper's framing/scaling adaptation (own zero-padding outside
%   the call, 'Centered', false, one-sided slice) reproduces a direct
%   toolbox call under matched settings. Equivalence with the LEGACY
%   hand-written algorithm is asserted separately in
%   testToolboxEquivalence. When the toolbox is absent the tests are
%   marked Incomplete — never silently passed.

    methods (Test)
        function stftMatchesToolbox(testCase)
            toolboxStft = findToolboxStft(testCase);
            rng(7);
            x = randn(16000, 1);
            ours = stftFrames(x, 512, 256);
            % Compare transform MATH, not padding conventions: our
            % stftFrames centres the first frame by zero-padding winLen/2
            % on both sides. The toolbox's own 'Centered' mode pads
            % differently (a first comparison on the raw signal
            % disagreed by >1.5x purely from frame alignment), so
            % here the toolbox is given the SAME pre-padded signal
            % with 'Centered', false — frame m then starts at sample
            % (m-1)*hop+1 of the padded signal in both
            % implementations, and any remaining difference is a
            % genuine math difference. (The toolbox parser also
            % rejects 'Centered' together with 'FrequencyRange', so
            % the range stays at its default and a two-sided result
            % is sliced to one-sided.)
            xp = [zeros(256, 1); x; zeros(256, 1)];
            theirs = toolboxStft(xp, 'Window', hann(512, 'periodic'), ...
                'OverlapLength', 256, 'FFTLength', 512, ...
                'Centered', false);
            if size(theirs, 1) == 512
                theirs = theirs(1:257, :);
            end
            testCase.verifyEqual(size(theirs, 2), size(ours, 2), ...
                'Wrapper and toolbox produced different frame counts.');
            nFrames = min(size(ours, 2), size(theirs, 2));
            testCase.verifyEqual(size(theirs, 1), size(ours, 1));
            diff = max(abs(ours(:, 1:nFrames) - theirs(:, 1:nFrames)), [], 'all');
            scale = max(abs(ours), [], 'all');
            testCase.verifyLessThan(diff / scale, 1e-6, ...
                'stftFrames disagrees with the Signal Processing Toolbox stft.');
        end
    end
end

function fh = findToolboxStft(testCase)
%FINDTOOLBOXSTFT Handle to the toolbox stft, or an Incomplete verdict.
    candidates = which('stft', '-all');
    if ischar(candidates)
        candidates = {candidates};
    end
    fh = [];
    for i = 1:numel(candidates)
        if contains(candidates{i}, 'toolbox') && contains(candidates{i}, 'signal')
            % Invoke the toolbox implementation via its own folder
            % (the current folder outranks the path, so the toolbox
            % stft shadows this project's hand-written one there).
            fh = @(varargin) toolboxStftImpl(candidates{i}, varargin{:});
            return;
        end
    end
    testCase.assumeTrue(false, ...
        'Signal Processing Toolbox stft not found; cross-check cannot run here.');
end

function S = toolboxStftImpl(file, varargin)
%TOOLBOXSTFTIMPL Invoke the toolbox stft file (distinct from stftFrames).
    currentDir = pwd;
    cleanup = onCleanup(@() cd(currentDir));
    cd(fileparts(file));
    S = stft(varargin{:});  % toolbox stft: cd'd into the Signal Processing Toolbox folder above, so this resolves to the toolbox function, NOT the project-local stftFrames
    clear cleanup;
end
