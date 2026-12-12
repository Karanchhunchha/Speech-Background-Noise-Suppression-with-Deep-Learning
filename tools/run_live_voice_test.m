function results = run_live_voice_test(testDir)
%RUN_LIVE_VOICE_TEST  Denoise a fresh, unseen voice set and score it.
%   results = run_live_voice_test(testDir) reads clean references
%   from fullfile(testDir,'clean') and noisy mixtures from
%   fullfile(testDir,'noisy') (names: <base>_snr<0|5|10>.wav),
%   enhances every mixture with the shipped CNN model and the
%   three classical baselines, and scores all outputs against the
%   clean references with the Audio Toolbox stoi/sisnr plus the
%   project segSNR/LSD metrics. The per-file table is written to
%   reports/live_voice_test_results.csv and a per-method, per-SNR
%   summary is printed. This set was generated AFTER the model
%   shipped (a synthetic voice the model never saw in training),
%   so it is an out-of-sample live test, not a re-score of the
%   VoiceBank-DEMAND test split.
%
%   The shipped model file is only read, never written.

    arguments
        testDir (1,1) string
    end
    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(genpath(fullfile(root, 'src')));
    if ~exist('stoi', 'file')
        error('run_live_voice_test:NoAudioToolbox', ...
            'Audio Toolbox stoi() is required for the reported STOI.');
    end
    model = loadDenoiseModel(fullfile(root, 'models', 'denoiseNet.mat'));
    methods = {'Noisy','SpectralSubtraction','Wiener','LogMMSE','CNN'};
    cleanDir = fullfile(testDir, 'clean');
    noisyDir = fullfile(testDir, 'noisy');
    files = dir(fullfile(noisyDir, '*_snr*.wav'));
    assert(~isempty(files), 'No noisy mixtures found in %s', noisyDir);
    rows = {};
    for i = 1:numel(files)
        tok = regexp(files(i).name, '^(.*)_snr(\d+)\.wav$', 'tokens', 'once');
        base = tok{1}; snrDb = str2double(tok{2});
        [noisy, fs] = readWavRobust(fullfile(noisyDir, files(i).name));
        [clean, ~]  = readWavRobust(fullfile(cleanDir, base + ".wav"));
        noisy = noisy(:,1); clean = clean(:,1);
        L = min(numel(noisy), numel(clean));
        noisy = noisy(1:L); clean = clean(1:L);
        enh = cell(1, numel(methods));
        enh{1} = noisy;
        enh{2} = spectralSubtraction(noisy, fs);
        enh{3} = wienerEnhance(noisy, fs);
        enh{4} = logMmseEnhance(noisy, fs);
        enh{5} = denoiseWithNet(noisy, fs, model);
        for m = 1:numel(methods)
            e = enh{m}(:,1); e = e(1:L);
            rows(end+1, :) = {string(base), snrDb, string(methods{m}), ...
                segSnrDb(clean, e), lsdDb(clean, e), ...
                stoi(e, clean, fs), sisnr(e, clean)}; %#ok<AGROW>
        end
        fprintf('done %s (SNR %d)\n', base, snrDb);
    end
    results = cell2table(rows, 'VariableNames', ...
        {'File','TargetSNR_dB','Method','SegSNR_dB','LSD_dB','STOI','SISDR_dB'});
    outCsv = fullfile(root, 'reports', 'live_voice_test_results.csv');
    writetable(results, outCsv);
    fprintf('\nWrote %s (%d rows)\n', outCsv, height(results));
    for s = [0 5 10]
        fprintf('\n--- Target SNR %d dB ---\n', s);
        sub = results(results.TargetSNR_dB == s, :);
        for m = 1:numel(methods)
            r = sub(sub.Method == methods{m}, :);
            fprintf('%-20s SegSNR %5.2f | LSD %5.2f | STOI %.3f | SI-SDR %5.2f\n', ...
                methods{m}, mean(r.SegSNR_dB), mean(r.LSD_dB), ...
                mean(r.STOI), mean(r.SISDR_dB));
        end
    end
end
