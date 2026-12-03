function x = istftFrames(S, winLen, hop, outLen)
%ISTFTFRAMES Inverse short-time Fourier transform (Signal Processing Toolbox).
%   x = ISTFTFRAMES(S, winLen, hop, outLen) reconstructs a real time
%   signal of length outLen from the one-sided STFT S produced by
%   STFTFRAMES.
%
%   The reconstruction itself is computed by the Signal Processing
%   Toolbox istft function (MathWorks review follow-up, Dec 2026),
%   called with the same periodic Hann window, 'OverlapLength'
%   winLen - hop, 'FFTLength' winLen (framing identical to
%   STFTFRAMES: frame m starts at padded sample (m-1)*hop + 1),
%   'FrequencyRange', 'onesided', 'ConjugateSymmetric', true (the
%   input is the one-sided spectrum; the toolbox rebuilds the full
%   spectrum by conjugate symmetry, as the legacy code did
%   explicitly) and 'Method', 'wola' (weighted overlap-add with
%   squared-window envelope normalisation — the legacy
%   normalisation).
%
%   The legacy wrapper behaviour is preserved outside the call: the
%   reconstructed buffer has length (numFrames-1)*hop + winLen, the
%   winLen/2 centre-padding added by STFTFRAMES is stripped, exactly
%   outLen samples are returned, and an over-long outLen raises
%   istftFrames:BadLength. Equivalence with the legacy hand-written
%   algorithm (max abs diff <= 1e-6) is asserted in
%   tests/testToolboxEquivalence.m, which embeds the legacy algorithm
%   as a reference.
%
%   This function was renamed from istft to istftFrames (MathWorks
%   review, Dec 2026) so the project wrapper no longer shadows the
%   Signal Processing Toolbox istft function on the path.

    if mod(winLen, 2) ~= 0 || winLen < 2
        error('istftFrames:BadWinLen', 'winLen must be a positive even integer.');
    end
    if hop < 1 || hop > winLen
        error('istftFrames:BadHop', 'hop must be between 1 and winLen.');
    end
    numFrames = size(S, 2);
    pad = winLen / 2;
    bufLen = (numFrames - 1) * hop + winLen;
    if pad + outLen > bufLen
        error('istftFrames:BadLength', ...
            'outLen %d exceeds the reconstructed buffer (%d samples).', outLen, bufLen - pad);
    end
    buf = istft(S, 'Window', hann(winLen, 'periodic'), ...
        'OverlapLength', winLen - hop, 'FFTLength', winLen, ...
        'FrequencyRange', 'onesided', 'ConjugateSymmetric', true, ...
        'Method', 'wola');
    buf = buf(:);
    if numel(buf) < bufLen
        error('istftFrames:ShortBuffer', ...
            'Toolbox istft returned %d samples, expected %d.', numel(buf), bufLen);
    end
    % Remove the centre-padding added by STFTFRAMES and restore the length.
    x = buf(pad + 1:pad + outLen);
end
