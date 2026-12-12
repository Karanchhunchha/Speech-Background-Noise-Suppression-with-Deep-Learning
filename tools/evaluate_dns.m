function summary = evaluate_dns()
% EVALUATE_DNS Cross-corpus evaluation on the Microsoft DNS Challenge
%   synthetic no-reverb test subset (150 clean/noisy pairs in data_dns/).
%   TEST-ONLY check of the shipped, unchanged models/denoiseNet.mat
%   (IRM CNN trained on VoiceBank-DEMAND) and the repo baselines.
%
%   Pairs are taken from data_dns/pairs_manifest.csv and matched by the
%   fileid suffix. evaluate_models.m cannot take this layout: it is
%   hard-coded to data/voicebank and writes the existing reports, so
%   this driver mirrors its loop, reuses the repo's own enhancement
%   and metric functions, and writes only the new files
%   reports/dns_metrics_per_file.csv and reports/dns_metrics_summary.csv.
%
%   Methods: Noisy, SpectralSubtraction, Wiener, LogMMSE, CNN.
%   Metrics (same definitions as evaluate_models.m): SegSNR via
%   segSnrDb, LSD via lsdDb, and the REPORTED STOI / SI-SDR via the
%   Audio Toolbox functions stoi(processed, reference, fs) and
%   sisnr(processed, reference) (MathWorks review, Dec 2026;
%   Audio Toolbox argument order is processed first, reference
%   second). The project's stoiScore/sisdrDb remain only as
%   cross-check implementations used by the tests. If stoi/sisnr
%   are unavailable this script errors loudly - no silent fallback.

rootDir = setup();
cleanDir = fullfile(rootDir, 'data_dns', 'clean');
noisyDir = fullfile(rootDir, 'data_dns', 'noisy');
manifestFile = fullfile(rootDir, 'data_dns', 'pairs_manifest.csv');
assert(isfolder(cleanDir) && isfolder(noisyDir) && isfile(manifestFile), 'evaluate_dns:MissingData', 'data_dns/clean, data_dns/noisy and data_dns/pairs_manifest.csv are required.');

manifest = readtable(manifestFile);
fileIds = manifest.pair_fileid;
cleanNames = string(manifest.clean_file);
noisyNames = string(manifest.noisy_file);
nPairs = numel(fileIds);
disp(['DNS evaluation: ' num2str(nPairs) ' pairs from data_dns/pairs_manifest.csv']);

pairs = struct('id', {}, 'cleanFile', {}, 'noisyFile', {});
for k = 1:nPairs
    pairs(k).id = sprintf('fileid_%d', fileIds(k));
    pairs(k).cleanFile = fullfile(cleanDir, cleanNames(k));
    pairs(k).noisyFile = fullfile(noisyDir, noisyNames(k));
    assert(isfile(pairs(k).cleanFile), 'evaluate_dns:MissingFile', 'Missing clean file: %s', pairs(k).cleanFile);
    assert(isfile(pairs(k).noisyFile), 'evaluate_dns:MissingFile', 'Missing noisy file: %s', pairs(k).noisyFile);
end

if exist('stoi', 'file') == 0 || exist('sisnr', 'file') == 0
    error('evaluate_dns:AudioToolboxRequired', ...
        ['Audio Toolbox is required: the reported STOI and SI-SDR ' ...
         'metrics are computed with the Audio Toolbox functions ' ...
         'stoi and sisnr (MathWorks review, Dec 2026). There is no ' ...
         'silent fallback to the project cross-check metrics.']);
end

modelFile = fullfile(rootDir, 'models', 'denoiseNet.mat');
assert(isfile(modelFile), 'evaluate_dns:NoModel', 'Shipped model not found: %s', modelFile);
model = loadDenoiseModel(modelFile);

methodNames = {'Noisy', 'SpectralSubtraction', 'Wiener', 'LogMMSE', 'CNN'};
nMethods = numel(methodNames);

seg = zeros(nPairs, nMethods);
lsd = zeros(nPairs, nMethods);
% NOTE: not named "stoi" — a variable of that name would shadow the
% Audio Toolbox stoi() function and turn the call below into indexing.
stoiVals = zeros(nPairs, nMethods);
sisdr = zeros(nPairs, nMethods);
inputSnr = zeros(nPairs, 1);

for i = 1:nPairs
    [clean, fsClean] = readWavRobust(pairs(i).cleanFile);
    [noisy, fsNoisy] = readWavRobust(pairs(i).noisyFile);
    assert(size(clean, 2) == 1, 'evaluate_dns:Mono', '%s is not mono.', pairs(i).cleanFile);
    assert(size(noisy, 2) == 1, 'evaluate_dns:Mono', '%s is not mono.', pairs(i).noisyFile);
    assert(fsClean == fsNoisy, 'evaluate_dns:FsMismatch', 'Sample-rate mismatch in %s.', pairs(i).id);
    fs = fsClean;
    n = min(numel(clean), numel(noisy));
    clean = clean(1:n);
    noisy = noisy(1:n);
    noiseOnly = noisy - clean;
    if sum(noiseOnly.^2) == 0
        inputSnr(i) = Inf;
    else
        inputSnr(i) = 10 * log10(sum(clean.^2) / sum(noiseOnly.^2));
    end

    enhanced = cell(1, nMethods);
    enhanced{1} = noisy;
    enhanced{2} = spectralSubtraction(noisy, fs);
    enhanced{3} = wienerEnhance(noisy, fs);
    enhanced{4} = logMmseEnhance(noisy, fs);
    enhanced{5} = denoiseWithNet(noisy, fs, model);

    for m = 1:nMethods
        seg(i, m) = segSnrDb(clean, enhanced{m});
        lsd(i, m) = lsdDb(clean, enhanced{m});
        % Reported metrics: Audio Toolbox stoi / sisnr (processed
        % signal first, reference second; equal lengths required,
        % so truncate both to the shorter length, column vectors).
        nMet = min(numel(clean), numel(enhanced{m}));
        procVec = enhanced{m}(1:nMet); procVec = procVec(:);
        refVec = clean(1:nMet);        refVec = refVec(:);
        stoiVals(i, m) = stoi(procVec, refVec, fs);
        % sisnr returns SI-SNR in dB; with its default
        % SubtractMean=true it is the scale-invariant metric
        % reported here as SI-SDR (same definition as sisdrDb).
        sisdr(i, m) = sisnr(procVec, refVec);
    end

    if mod(i, 25) == 0
        disp(['  ' num2str(i) '/' num2str(nPairs) ' pairs done']);
    end
end

for m = 1:nMethods
    bad = ~isfinite(seg(:, m)) | ~isfinite(lsd(:, m)) | ~isfinite(stoiVals(:, m));
    if any(bad)
        disp(['  ' num2str(sum(bad)) ' file(s) with non-finite metrics for ' methodNames{m} ' (set to NaN):']);
        disp(string({pairs(bad).id})');
        seg(bad, m) = NaN;
        lsd(bad, m) = NaN;
        stoiVals(bad, m) = NaN;
    end
end

perFile = table(string({pairs.id})', inputSnr, 'VariableNames', {'File', 'InputSNR_dB'});
for m = 1:nMethods
    perFile.(sprintf('SegSNR_%s', methodNames{m})) = seg(:, m);
    perFile.(sprintf('LSD_%s', methodNames{m})) = lsd(:, m);
    perFile.(sprintf('STOI_%s', methodNames{m})) = stoiVals(:, m);
    perFile.(sprintf('SISDR_%s', methodNames{m})) = sisdr(:, m);
end

summary = table(string(methodNames)', ...
    mean(seg, 1, 'omitnan')', std(seg, 0, 1, 'omitnan')', ...
    mean(lsd, 1, 'omitnan')', ...
    mean(stoiVals, 1, 'omitnan')', std(stoiVals, 0, 1, 'omitnan')', ...
    mean(sisdr, 1, 'omitnan')', std(sisdr, 0, 1, 'omitnan')', ...
    'VariableNames', {'Method', 'SegSNR_dB', 'SegSNR_Std', 'LSD_dB', ...
    'STOI', 'STOI_Std', 'SISDR_dB', 'SISDR_Std'});

reportDir = fullfile(rootDir, 'reports');
perFilePath = fullfile(reportDir, 'dns_metrics_per_file.csv');
summaryPath = fullfile(reportDir, 'dns_metrics_summary.csv');
assert(~isfile(perFilePath) && ~isfile(summaryPath), 'evaluate_dns:ReportExists', 'DNS report files already exist; refusing to overwrite.');
writetable(perFile, perFilePath);
writetable(summary, summaryPath);
disp(['Wrote ' perFilePath]);
disp(['Wrote ' summaryPath]);
disp(summary);
end
