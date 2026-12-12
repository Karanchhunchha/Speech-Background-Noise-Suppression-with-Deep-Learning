classdef StreamingDenoiser < handle
%STREAMINGDENOISER Frame-by-frame streaming CNN enhancement.
%   obj = STREAMINGDENOISER(model) builds a stateful streaming
%   enhancer around the CNN mask model (see LOADDENOISEMODEL):
%   audio is fed hop-by-hop through a DSP System Toolbox dsp.STFT
%   object (periodic Hann, window model.winLen, overlap
%   winLen-hop, FFTLength winLen, 'onesided'), frames accumulate
%   into one model.segLen-frame segment, the CNN predicts that
%   segment's ideal-ratio mask (same floor/exponent operating point
%   as DENOISEWITHNET), and the masked frames are synthesised
%   hop-by-hop through a stateful dsp.ISTFT object
%   ('ConjugateSymmetricInput', true, 'WeightedOverlapAdd', false —
%   the periodic Hann at 50% overlap is COLA for plain overlap-add,
%   so no synthesis window is applied, matching the analysis).
%   Both objects keep their internal state between calls, replacing
%   the zero-padded per-chunk spectrograms the demo used before
%   (MathWorks review suggestion, adopted 12 Dec 2026).
%
%   out = obj.step(chunk) consumes a chunk of any length (the demo
%   feeds 4096-sample chunks from a dsp.AsyncBuffer) and returns
%   however many enhanced samples are ready — possibly none, while
%   the first segment fills. Algorithmic latency is one segment
%   (segLen frames) plus one hop of STFT/ISTFT delay; it is
%   reported by the demo, not hidden. Segments are non-overlapping
%   here (the offline DENOISEWITHNET averages masks over 50%
%   segment overlap; a streaming system cannot average a mask with
%   a segment it has not received yet without doubling latency).
%   tail = obj.flush() zero-pads the final partial segment and the
%   ISTFT state and returns the remaining samples.
%
%   If dsp.STFT/dsp.ISTFT are unavailable (DSP System Toolbox
%   missing), UsingDsp is false and step() falls back to the
%   offline DENOISEWITHNET per chunk — callers must check UsingDsp
%   and must not claim streaming-object timings for the fallback.

    properties (SetAccess = private)
        UsingDsp = false
        Model
        MaskFloor = 0.10
        MaskExponent = 0.7
    end

    properties (Access = private)
        StftObj
        IstftObj
        FrameBuffer      % winLen/2+1 x segLen accumulated frames
        FrameCount = 0
        SampleBuffer = zeros(0, 1)  % unconsumed input samples
    end

    methods
        function obj = StreamingDenoiser(model, varargin)
            p = inputParser;
            p.addParameter('MaskFloor', 0.10);
            p.addParameter('MaskExponent', 0.7);
            p.parse(varargin{:});
            obj.Model = model;
            obj.MaskFloor = p.Results.MaskFloor;
            obj.MaskExponent = p.Results.MaskExponent;
            obj.FrameBuffer = zeros(model.winLen / 2 + 1, model.segLen);
            win = hann(model.winLen, 'periodic');
            try
                obj.StftObj = dsp.STFT('Window', win, ...
                    'OverlapLength', model.winLen - model.hop, ...
                    'FFTLength', model.winLen, ...
                    'FrequencyRange', 'onesided');
                obj.IstftObj = dsp.ISTFT('Window', win, ...
                    'OverlapLength', model.winLen - model.hop, ...
                    'ConjugateSymmetricInput', true, ...
                    'WeightedOverlapAdd', false, ...
                    'FrequencyRange', 'onesided');
                obj.UsingDsp = true;
            catch
                obj.StftObj = [];
                obj.IstftObj = [];
                obj.UsingDsp = false;
            end
        end

        function out = step(obj, chunk)
            chunk = chunk(:);
            if ~obj.UsingDsp
                out = denoiseWithNet(chunk, 16000, obj.Model, ...
                    'MaskFloor', obj.MaskFloor, ...
                    'MaskExponent', obj.MaskExponent);
                return;
            end
            obj.SampleBuffer = [obj.SampleBuffer; chunk]; %#ok<AGROW>
            out = zeros(0, 1);
            hop = obj.Model.hop;
            while numel(obj.SampleBuffer) >= hop
                frameIn = obj.SampleBuffer(1:hop);
                obj.SampleBuffer = obj.SampleBuffer(hop + 1:end);
                frame = obj.StftObj(frameIn);
                if isempty(frame)
                    continue;
                end
                obj.FrameCount = obj.FrameCount + 1;
                obj.FrameBuffer(:, obj.FrameCount) = frame(:, 1);
                if obj.FrameCount == obj.Model.segLen
                    out = [out; obj.synthesiseSegment()]; %#ok<AGROW>
                    obj.FrameCount = 0;
                end
            end
        end

        function tail = flush(obj)
            tail = zeros(0, 1);
            if ~obj.UsingDsp
                return;
            end
            % Pad input to a hop boundary, then zero frames until
            % the partial segment completes and the ISTFT delay
            % (one hop) has drained.
            pad = mod(-numel(obj.SampleBuffer), obj.Model.hop);
            if pad > 0
                tail = [tail; obj.step(zeros(pad, 1))];
            end
            guard = 0;
            while obj.FrameCount > 0 && guard <= obj.Model.segLen + 2
                tail = [tail; obj.step(zeros(obj.Model.hop, 1))]; %#ok<AGROW>
                guard = guard + 1;
            end
            % One extra zero segment drains the ISTFT overlap tail.
            for k = 1:obj.Model.segLen
                tail = [tail; obj.step(zeros(obj.Model.hop, 1))]; %#ok<AGROW>
            end
        end
    end

    methods (Access = private)
        function out = synthesiseSegment(obj)
            S = obj.FrameBuffer;
            mag = abs(S);
            phase = angle(S);
            patch = (log1p(mag) - obj.Model.mu) / obj.Model.sigma;
            pred = predictMask(obj.Model.net, ...
                reshape(single(patch), [size(patch, 1), size(patch, 2), 1, 1]));
            mask = double(reshape(pred, size(patch)));
            mask = min(max(mask, 0), 1);
            if obj.MaskExponent ~= 1
                mask = mask .^ obj.MaskExponent;
            end
            if obj.MaskFloor > 0
                mask = max(mask, obj.MaskFloor);
            end
            masked = (mask .* mag) .* exp(1i * phase);
            out = zeros(0, 1);
            for f = 1:size(masked, 2)
                y = obj.IstftObj(masked(:, f));
                out = [out; real(y(:))]; %#ok<AGROW>
            end
        end
    end
end

function pred = predictMask(net, patch)
%PREDICTMASK Same container branch as DENOISEWITHNET (kept local so
%   the offline R1 inference path stays untouched).
    if isa(net, 'dlnetwork')
        pred = extractdata(predict(net, dlarray(single(patch), 'SSCB')));
    else
        pred = predict(net, patch);
    end
end
