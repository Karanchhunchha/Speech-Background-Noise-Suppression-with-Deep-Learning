function y = streamingStftRoundtrip(x, winLen, hop)
%STREAMINGSTFTROUNDTRIP dsp.STFT -> dsp.ISTFT identity streaming.
%   y = STREAMINGSTFTROUNDTRIP(x, winLen, hop) feeds x hop-by-hop
%   through stateful DSP System Toolbox dsp.STFT / dsp.ISTFT objects
%   (periodic Hann, 'onesided', conjugate-symmetric input, plain
%   overlap-add — COLA at 50% overlap) with no spectral modification
%   and returns the reconstructed signal, delay-compensated to the
%   input length. Used by tests/test_StreamingStft.m to prove the
%   streaming objects used by STREAMINGDENOISER reconstruct exactly
%   (interior samples; the first/last window edges carry the usual
%   zero-state transient). Errors if DSP System Toolbox is absent —
%   callers that can fall back must check availability first.

    x = x(:);
    win = hann(winLen, 'periodic');
    stf = dsp.STFT('Window', win, 'OverlapLength', winLen - hop, ...
        'FFTLength', winLen, 'FrequencyRange', 'onesided');
    istf = dsp.ISTFT('Window', win, 'OverlapLength', winLen - hop, ...
        'ConjugateSymmetricInput', true, 'WeightedOverlapAdd', false, ...
        'FrequencyRange', 'onesided');

    % Pad to a hop boundary plus one window of zeros to drain the
    % objects' internal state at the end.
    nPad = mod(-numel(x), hop) + winLen;
    xp = [x; zeros(nPad, 1)];
    out = zeros(0, 1);
    for start = 1:hop:numel(xp)
        frame = stf(xp(start:start + hop - 1));
        if isempty(frame)
            continue;
        end
        yFrame = istf(frame(:, 1));
        out = [out; real(yFrame(:))]; %#ok<AGROW>
    end
    % The object pair delays the signal by one hop (the first output
    % hop reconstructs the zero initial state); drop it and trim.
    if numel(out) > hop
        out = out(hop + 1:end);
    end
    if numel(out) < numel(x)
        out = [out; zeros(numel(x) - numel(out), 1)];
    end
    y = out(1:numel(x));
end
