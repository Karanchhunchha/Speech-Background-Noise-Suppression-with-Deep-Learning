function [S, numFrames] = stftFrames(x, winLen, hop)
%STFTFRAMES Short-time Fourier transform (Signal Processing Toolbox).
%   S = STFTFRAMES(x, winLen, hop) computes the complex STFT of the real
%   signal x using a periodic Hann window of length winLen and the
%   given hop. The signal is padded with winLen/2 zeros on both sides
%   so that the first frame is centred on the first sample;
%   ISTFTFRAMES removes the padding again, so
%   STFTFRAMES/ISTFTFRAMES round-trip exactly.
%
%   The transform itself is computed by the Signal Processing Toolbox
%   stft function (MathWorks review follow-up, Dec 2026). The legacy
%   conventions of this wrapper are preserved exactly:
%     * the winLen/2 zero-padding is applied OUTSIDE the toolbox
%       call, so frame m starts at padded sample (m-1)*hop + 1,
%       exactly as the previous hand-written implementation framed
%       it;
%     * the window is hann(winLen, 'periodic');
%     * the overlap is winLen - hop and the FFT length is winLen;
%     * the toolbox is called with 'FrequencyRange', 'onesided', so
%       for real input it returns exactly winLen/2+1 rows — the
%       one-sided spectrum (DC..Nyquist, interior bins not doubled),
%       with no scaling — the same layout the shipped R1 model was
%       trained on.
%   Equivalence with the legacy hand-written algorithm (max abs diff
%   <= 1e-6) is asserted in tests/testToolboxEquivalence.m, which
%   embeds the legacy algorithm as a reference.
%
%   This function was renamed from stft to stftFrames (MathWorks
%   review, Dec 2026) so the project wrapper no longer shadows the
%   Signal Processing Toolbox stft function on the path.

    if mod(winLen, 2) ~= 0 || winLen < 2
        error('stftFrames:BadWinLen', 'winLen must be a positive even integer.');
    end
    if hop < 1 || hop > winLen
        error('stftFrames:BadHop', 'hop must be between 1 and winLen.');
    end
    x = x(:);
    pad = winLen / 2;
    xp = [zeros(pad, 1); x; zeros(pad, 1)];
    numFrames = floor((numel(xp) - winLen) / hop) + 1;
    full = stft(xp, 'Window', hann(winLen, 'periodic'), ...
        'OverlapLength', winLen - hop, 'FFTLength', winLen, ...
        'FrequencyRange', 'onesided');
    nFramesFound = min(numFrames, size(full, 2));
    S = full(1:winLen / 2 + 1, 1:nFramesFound);
    numFrames = nFramesFound;
end
