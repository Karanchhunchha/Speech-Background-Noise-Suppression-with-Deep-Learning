function [y, fs] = readWavRobust(filename, varargin)
%READWAVROBUST Read a WAV file, surviving flaky audioread failures.
%   [y, fs] = READWAVROBUST(filename) behaves exactly like
%   [y, fs] = audioread(filename): y is double in [-1, 1], one
%   column per channel, fs is the sample rate in Hz.
%
%   Why this wrapper exists (12 Dec 2026): in MATLAB Online,
%   audioread intermittently failed mid-session with "The file type
%   is not supported" on committed sample WAVs that are valid RIFF
%   PCM 16 kHz files (headers and sizes verified byte for byte, git
%   unmodified). The same files read fine immediately afterwards —
%   reverse-order re-reads passed 16/16 twice and a 20x repeat of a
%   previously failing file passed 20/20 — and the same session
%   showed other instability (git "Bus error"). That took down
%   main() through test_DataSample even though nothing was wrong
%   with the data or the code under test.
%
%   Strategy: try audioread up to 3 times with a brief pause
%   between attempts. If it still fails, fall back to a manual
%   RIFF/WAVE parser (PCM integer 8/16/24/32-bit and IEEE float
%   32/64-bit, mono or multi-channel) that reproduces audioread's
%   scaling exactly: int16 samples are divided by 32768, int24 by
%   8388608, int32 by 2147483648, uint8 mapped by (x-128)/128, and
%   float samples passed through unchanged. If the fallback also
%   fails, the original audioread error is rethrown so genuinely
%   unreadable files still fail loudly with MATLAB's own message.
%
%   [y, fs] = READWAVROBUST(filename, 'ForceFallback', true) skips
%   audioread and uses the manual parser directly; this exists so
%   tests can verify the fallback deterministically.

    p = inputParser;
    addParameter(p, 'ForceFallback', false, ...
        @(v) islogical(v) && isscalar(v));
    parse(p, varargin{:});

    if p.Results.ForceFallback
        [y, fs] = parseWavPcm(filename);
        return;
    end

    lastErr = [];
    for attempt = 1:3
        try
            [y, fs] = audioread(filename);
            return;
        catch err
            lastErr = err;
            if attempt < 3
                pause(0.2 * attempt);
            end
        end
    end

    try
        [y, fs] = parseWavPcm(filename);
        warning('readWavRobust:FallbackUsed', ...
            ['audioread failed 3 times on %s (%s); read it with ' ...
             'the manual RIFF parser instead.'], ...
            filename, lastErr.message);
    catch
        rethrow(lastErr);
    end
end

function [y, fs] = parseWavPcm(filename)
%PARSEWAVPCM Manual RIFF/WAVE parser matching audioread scaling.
%   Supports uncompressed PCM integer (8/16/24/32-bit) and IEEE
%   float (32/64-bit), any channel count, WAVE_FORMAT_EXTENSIBLE
%   wrappers around those formats, and chunks in any order (the
%   fmt and data chunk locations are collected in a first pass).

    fid = fopen(filename, 'r', 'ieee-le');
    if fid < 0
        error('readWavRobust:CannotOpen', ...
            'Cannot open file "%s".', filename);
    end
    cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>

    riff = fread(fid, 4, '*char')';
    if ~strcmp(riff, 'RIFF')
        error('readWavRobust:NotRiff', ...
            '"%s" does not start with a RIFF header.', filename);
    end
    fread(fid, 1, 'uint32');            % RIFF chunk size (unused)
    wave = fread(fid, 4, '*char')';
    if ~strcmp(wave, 'WAVE')
        error('readWavRobust:NotWave', ...
            '"%s" is RIFF but not WAVE.', filename);
    end

    fmt = [];
    dataOffset = -1;
    dataBytes = 0;
    while true
        chunkId = fread(fid, 4, '*char')';
        if numel(chunkId) < 4
            break;
        end
        chunkSize = fread(fid, 1, 'uint32');
        if isempty(chunkSize)
            break;
        end
        chunkStart = ftell(fid);
        if strcmp(chunkId, 'fmt ')
            fmt = readFmtChunk(fid, chunkSize);
        elseif strcmp(chunkId, 'data')
            dataOffset = chunkStart;
            dataBytes = chunkSize;
        end
        % Chunks are word-aligned: odd sizes carry one pad byte.
        fseek(fid, chunkStart + chunkSize + mod(chunkSize, 2), 'bof');
    end

    if isempty(fmt)
        error('readWavRobust:NoFmt', ...
            '"%s" has no fmt chunk.', filename);
    end
    if dataOffset < 0
        error('readWavRobust:NoData', ...
            '"%s" has no data chunk.', filename);
    end

    fs = fmt.sampleRate;
    bytesPerSample = fmt.bitsPerSample / 8;
    frameBytes = bytesPerSample * fmt.numChannels;
    numFrames = floor(dataBytes / frameBytes);

    fseek(fid, dataOffset, 'bof');
    raw = fread(fid, numFrames * frameBytes, '*uint8');
    if numel(raw) < numFrames * frameBytes
        numFrames = floor(numel(raw) / frameBytes);
        raw = raw(1:numFrames * frameBytes);
    end

    samples = decodeSamples(raw, fmt);
    y = reshape(samples, fmt.numChannels, numFrames)';
end

function fmt = readFmtChunk(fid, chunkSize)
    fmt.audioFormat   = fread(fid, 1, 'uint16');
    fmt.numChannels   = fread(fid, 1, 'uint16');
    fmt.sampleRate    = fread(fid, 1, 'uint32');
    fread(fid, 1, 'uint32');            % byte rate (unused)
    fread(fid, 1, 'uint16');            % block align (unused)
    fmt.bitsPerSample = fread(fid, 1, 'uint16');
    if fmt.audioFormat == 65534 && chunkSize >= 40
        % WAVE_FORMAT_EXTENSIBLE: the real format tag is the first
        % two bytes of the SubFormat GUID, 24 bytes into the chunk.
        fread(fid, 2, 'uint16');        % cbSize + valid bits
        fread(fid, 1, 'uint32');        % channel mask
        fmt.audioFormat = fread(fid, 1, 'uint16');
    end
end

function samples = decodeSamples(raw, fmt)
%DECODEsamples Raw little-endian bytes -> double, audioread scaling.
    switch fmt.audioFormat
        case 1  % PCM integer
            switch fmt.bitsPerSample
                case 8
                    samples = (double(raw) - 128) / 128;
                case 16
                    samples = double(typecast(raw, 'int16')) / 32768;
                case 24
                    b = reshape(raw, 3, []);
                    v = double(b(1, :)) + 256 * double(b(2, :)) ...
                        + 65536 * double(b(3, :));
                    v(v >= 8388608) = v(v >= 8388608) - 16777216;
                    samples = (v / 8388608)';
                case 32
                    samples = double(typecast(raw, 'int32')) ...
                        / 2147483648;
                otherwise
                    error('readWavRobust:UnsupportedBits', ...
                        'Unsupported PCM bit depth %d.', ...
                        fmt.bitsPerSample);
            end
        case 3  % IEEE float, passed through like audioread
            switch fmt.bitsPerSample
                case 32
                    samples = double(typecast(raw, 'single'));
                case 64
                    samples = typecast(raw, 'double');
                otherwise
                    error('readWavRobust:UnsupportedBits', ...
                        'Unsupported float bit depth %d.', ...
                        fmt.bitsPerSample);
            end
        otherwise
            error('readWavRobust:UnsupportedFormat', ...
                ['Unsupported WAVE format tag %d ' ...
                 '(only PCM integer and IEEE float).'], ...
                fmt.audioFormat);
    end
    samples = samples(:);
end
