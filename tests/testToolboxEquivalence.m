classdef testToolboxEquivalence < matlab.unittest.TestCase
%TESTTOOLBOXEQUIVALENCE Toolbox-delegating wrappers vs legacy algorithms.
%   Since the Dec 2026 Section 6 adoption, STFTFRAMES, ISTFTFRAMES and
%   HANNPERIODIC delegate to the Signal Processing Toolbox (stft,
%   istft, hann). The shipped R1 model was trained and evaluated with
%   the previous hand-written implementations, so the wrappers must
%   reproduce the legacy numerics: these tests embed the legacy
%   algorithms as local reference functions (copied verbatim from the
%   pre-adoption sources) and assert a max absolute difference of
%   1e-6 on the same inputs.
%
%   RESAMPLEFFT is deliberately NOT delegated (see
%   reports/resubmission/TOOLBOX_USAGE.md): the legacy function is an
%   exact DFT-domain resampler and resample() is a polyphase FIR
%   converter. The last test REPORTS the difference between the two
%   (fprintf only, no assertion) so the effect can be quantified
%   before any future decision.
%
%   When the Signal Processing Toolbox is absent the tests are marked
%   Incomplete — never silently passed.

    methods (TestClassSetup)
        function addPaths(~)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            addpath(rootDir);
            addpath(genpath(fullfile(rootDir, 'src')));
        end
    end

    methods (Test)
        function hannMatchesLegacy(testCase)
            assumeToolbox(testCase);
            for n = [1, 2, 3, 256, 511, 512]
                diff = max(abs(hannPeriodic(n) - legacyHannPeriodic(n)));
                testCase.verifyLessThanOrEqual(diff, 1e-6, ...
                    sprintf('hannPeriodic(%d) differs from the legacy window.', n));
            end
        end

        function stftMatchesLegacyHop256(testCase)
            assumeToolbox(testCase);
            rng(7);
            x = randn(16000, 1);
            ours = stftFrames(x, 512, 256);
            ref = legacyStftFrames(x, 512, 256);
            testCase.verifyEqual(size(ours), size(ref));
            testCase.verifyLessThanOrEqual(max(abs(ours - ref), [], 'all'), 1e-6, ...
                'Toolbox-backed stftFrames differs from the legacy STFT (hop 256).');
        end

        function stftMatchesLegacyHop128(testCase)
            assumeToolbox(testCase);
            rng(8);
            x = randn(12345, 1);
            ours = stftFrames(x, 512, 128);
            ref = legacyStftFrames(x, 512, 128);
            testCase.verifyEqual(size(ours), size(ref));
            testCase.verifyLessThanOrEqual(max(abs(ours - ref), [], 'all'), 1e-6, ...
                'Toolbox-backed stftFrames differs from the legacy STFT (hop 128).');
        end

        function istftMatchesLegacy(testCase)
            assumeToolbox(testCase);
            rng(9);
            x = randn(16000, 1);
            S = legacyStftFrames(x, 512, 256);
            ours = istftFrames(S, 512, 256, numel(x));
            ref = legacyIstftFrames(S, 512, 256, numel(x));
            testCase.verifyEqual(size(ours), size(ref));
            testCase.verifyLessThanOrEqual(max(abs(ours - ref), [], 'all'), 1e-6, ...
                'Toolbox-backed istftFrames differs from the legacy ISTFT.');
        end

        function resampleDifferenceIsReported(testCase)
            % REPORT ONLY — no assertion on the value. Quantifies what
            % swapping resampleFFT for resample() would change, for
            % the documented decision in TOOLBOX_USAGE.md.
            if isempty(which('resample'))
                testCase.assumeTrue(false, ...
                    'Signal Processing Toolbox resample not found; nothing to report.');
            end
            fsIn = 48000; fsOut = 10000;
            t = (0:fsIn - 1)' / fsIn;
            x = sin(2 * pi * 440 * t) + 0.3 * randn(fsIn, 1);
            legacy = resampleFFT(x, fsIn, fsOut);
            g = gcd(fsOut, fsIn);
            theirs = resample(x, fsOut / g, fsIn / g);
            n = min(numel(legacy), numel(theirs));
            diff = max(abs(legacy(1:n) - theirs(1:n)));
            fprintf(['\nresample comparison (report only): legacy length %d, ' ...
                'resample length %d, max abs diff over %d samples = %.6g\n'], ...
                numel(legacy), numel(theirs), n, diff);
            testCase.verifyTrue(isfinite(diff));
        end
    end
end

function assumeToolbox(testCase)
%ASSUMETOOLBOX Mark the test Incomplete when the toolbox stft is absent.
    if isempty(which('stft')) || isempty(which('hann'))
        testCase.assumeTrue(false, ...
            'Signal Processing Toolbox stft/hann not found; equivalence cannot run here.');
    end
end

% ---------------------------------------------------------------------
% Legacy reference implementations, copied verbatim from the
% pre-adoption sources (src/audio at commit 64f99ac). Do not "fix"
% these: they are the ground truth the wrappers must reproduce.
% ---------------------------------------------------------------------

function w = legacyHannPeriodic(n)
    if n == 1
        w = 1;
        return;
    end
    k = (0:n-1)';
    w = 0.5 - 0.5 * cos(2 * pi * k / n);
end

function [S, numFrames] = legacyStftFrames(x, winLen, hop)
    x = x(:);
    win = legacyHannPeriodic(winLen);
    pad = winLen / 2;
    xp = [zeros(pad, 1); x; zeros(pad, 1)];
    numFrames = floor((numel(xp) - winLen) / hop) + 1;
    S = zeros(winLen / 2 + 1, numFrames);
    for m = 1:numFrames
        idx = (m - 1) * hop + (1:winLen);
        frame = xp(idx) .* win;
        F = fft(frame, winLen);
        S(:, m) = F(1:winLen / 2 + 1);
    end
end

function x = legacyIstftFrames(S, winLen, hop, outLen)
    numFrames = size(S, 2);
    win = legacyHannPeriodic(winLen);
    pad = winLen / 2;
    bufLen = (numFrames - 1) * hop + winLen;
    buf = zeros(bufLen, 1);
    env = zeros(bufLen, 1);
    full = zeros(winLen, 1);
    for m = 1:numFrames
        half = S(:, m);
        full(1:winLen / 2 + 1) = half;
        full(winLen / 2 + 2:end) = conj(half(winLen / 2:-1:2));
        frame = real(ifft(full, winLen)) .* win;
        idx = (m - 1) * hop + (1:winLen);
        buf(idx) = buf(idx) + frame;
        env(idx) = env(idx) + win .^ 2;
    end
    nz = env > 1e-12;
    buf(nz) = buf(nz) ./ env(nz);
    x = buf(pad + 1:pad + outLen);
end
