classdef test_ReadWavRobust < matlab.unittest.TestCase
    %TEST_READWAVROBUST Manual RIFF fallback matches audioread.
    %   READWAVROBUST exists because MATLAB Online's audioread
    %   intermittently failed ("The file type is not supported")
    %   on valid committed sample WAVs on 12 Dec 2026. These tests
    %   pin the fallback parser to audioread: same sample rate,
    %   same length, same scaled samples, on the committed sample
    %   data and on a synthetic stereo file written with audiowrite.

    methods (TestClassSetup)
        function addPaths(~)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            addpath(rootDir);
            addpath(genpath(fullfile(rootDir, 'src')));
        end
    end

    methods (Test)
        function fallbackMatchesAudioreadOnSample(testCase)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            pairs = listPairs(fullfile(rootDir, 'data', 'sample', 'clean'), ...
                              fullfile(rootDir, 'data', 'sample', 'noisy'));
            testCase.verifyNotEmpty(pairs);
            for i = 1:numel(pairs)
                for f = {pairs(i).cleanFile, pairs(i).noisyFile}
                    [ref, fsRef] = readWavRobust(f{1});
                    [got, fsGot] = readWavRobust(f{1}, ...
                        'ForceFallback', true);
                    testCase.verifyEqual(fsGot, fsRef);
                    testCase.verifyEqual(fsGot, 16000);
                    testCase.verifyEqual(size(got), size(ref));
                    % int16 / 32768 in both paths: bit-exact.
                    testCase.verifyEqual(got, ref);
                end
            end
        end

        function fallbackReadsStereoAudiowriteFile(testCase)
            fs = 16000;
            t = (0:fs-1)' / fs;
            x = [0.5 * sin(2 * pi * 440 * t), ...
                 0.25 * cos(2 * pi * 220 * t)];
            tmpFile = [tempname, '.wav'];
            cleaner = onCleanup(@() deleteIfExists(tmpFile)); %#ok<NASGU>
            audiowrite(tmpFile, x, fs);   % 16-bit PCM by default
            [got, fsGot] = readWavRobust(tmpFile, ...
                'ForceFallback', true);
            testCase.verifyEqual(fsGot, fs);
            testCase.verifyEqual(size(got), size(x));
            % One int16 quantization step of slack.
            testCase.verifyLessThan(max(abs(got - x), [], 'all'), ...
                1 / 32768 + eps);
        end

        function missingFileStillErrors(testCase)
            % A genuinely missing file must fail loudly (the
            % original audioread error is rethrown), never return
            % empty audio silently.
            threw = false;
            try
                readWavRobust(fullfile(tempdir, ...
                    'readWavRobust_no_such_file.wav'));
            catch
                threw = true;
            end
            testCase.verifyTrue(threw);
        end
    end
end

function deleteIfExists(f)
    if isfile(f)
        delete(f);
    end
end
