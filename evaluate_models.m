function summary = evaluate_models(varargin)
%EVALUATE_MODELS Objective evaluation of all enhancers on the test set.
%   summary = EVALUATE_MODELS() evaluates the noisy reference, spectral
%   subtraction, the decision-directed Wiener filter, the log-MMSE
%   estimator and (when a trained model exists in
%   models/denoiseNet.mat) the CNN mask model
%   on the VoiceBank-DEMAND test pairs in data/voicebank (falling back
%   to the committed sample in data/sample when the full test set has
%   not been downloaded). Metrics per file: segmental SNR (dB),
%   log-spectral distance (dB), STOI and SI-SDR (dB); the measured
%   input mixture SNR of each file is recorded as well and drives the
%   per-SNR breakdown in reports/metrics_by_snr.csv. Results are
%   written to reports/metrics_per_file.csv,
%   reports/metrics_summary.csv and reports/EVALUATION.md, and the
%   summary table is returned.
%
%   Reported STOI and SI-SDR come from the Audio Toolbox functions
%   STOI and SISNR (MathWorks review, Dec 2026): stoi(enhanced,
%   reference, fs) and sisnr(enhanced, reference) — Audio Toolbox
%   argument order is processed-signal first, reference second.
%   The project's own stoiScore/sisdrDb are kept only as cross-check
%   implementations exercised by the tests; they are NOT the
%   reported metrics. If stoi/sisnr are unavailable this function
%   errors loudly — it never silently falls back.
%
%   When the full test set has not been downloaded and the code
%   falls back to the committed 8-file sample (data/sample), all
%   outputs are written to reports/sample/ instead of the canonical
%   reports/ files, so a sample run can never overwrite the
%   committed 824-file reports (MathWorks review, Dec 2026).
%   Likewise, a subset run ('MaxFiles'/'StartIndex' covering fewer
%   than all available pairs) writes to reports/subset/ instead of
%   the canonical reports/ files, so e.g. evaluate_models(
%   'MaxFiles', 8) can never replace the 824-file metrics with
%   8-file numbers. Only a run covering every available pair (or an
%   explicit 'OutputDir') writes to reports/.
%
%   Optional Audio Toolbox extras (MathWorks review follow-up,
%   Dec 2026) — both are strictly additive: when they are disabled or
%   unavailable, every output of this function is exactly what it was
%   before they were added.
%     * VISQOL: when the Audio Toolbox visqol function is available,
%       a VISQOL_<Method> column is added to metrics_per_file.csv for
%       the first 'VisqolFiles' pairs (visqol is a perceptual score,
%       reported alongside — never instead of — STOI / SI-SDR).
%     * enhanceSpeech: the Audio Toolbox pretrained speech enhancer
%       is added as an extra summary row, EnhanceSpeechPretrained —
%       a pretrained REFERENCE, not a project method. It is probed
%       once before the loop; if the function is absent or errors
%       (e.g. its pretrained support package is not installed), the
%       blocker is written to toolbox_status.txt in the output folder
%       and the evaluation continues without the row.
%
%   Name-value options:
%     'MaxFiles'    evaluate at most this many pairs (default: all)
%     'StartIndex'  start at this pair index (default 1); together with
%                   'MaxFiles' this allows chunked evaluation
%     'OutputDir'   write metrics_per_file.csv, metrics_summary.csv,
%                   metrics_by_snr.csv and EVALUATION.md to this
%                   folder instead of the default reports folder
%                   (sample fallback: reports/sample; subset run:
%                   reports/subset; full run: reports)
%     'SaveEnhancedDir' if non-empty, also write the clean reference
%                   and every method's enhanced .wav for the evaluated
%                   files into this folder (used by the offline
%                   PESQ/DNSMOS script in tools/)
%     'VisqolFiles' number of leading pairs to also score with
%                   visqol when it is available (default 100;
%                   0 disables visqol scoring)

    p = inputParser;
    addParameter(p, 'MaxFiles', Inf);
    addParameter(p, 'StartIndex', 1);
    addParameter(p, 'OutputDir', '');
    addParameter(p, 'SaveEnhancedDir', '');
    addParameter(p, 'VisqolFiles', 100);
    parse(p, varargin{:});
    saveEnhancedDir = p.Results.SaveEnhancedDir;
    if ~isempty(saveEnhancedDir) && ~exist(saveEnhancedDir, 'dir')
        mkdir(saveEnhancedDir);
    end
    if ~(isscalar(p.Results.StartIndex) && p.Results.StartIndex >= 1 && ...
            p.Results.StartIndex == floor(p.Results.StartIndex))
        error('evaluate_models:BadStartIndex', 'StartIndex must be a positive integer.');
    end
    if ~(isscalar(p.Results.MaxFiles) && p.Results.MaxFiles >= 1)
        error('evaluate_models:BadMaxFiles', 'MaxFiles must be at least 1 (or Inf).');
    end

    rootDir = setup();
    testClean = fullfile(rootDir, 'data', 'voicebank', 'clean_test');
    testNoisy = fullfile(rootDir, 'data', 'voicebank', 'noisy_test');
    pairs = listPairs(testClean, testNoisy);
    dataNote = 'VoiceBank-DEMAND standard test set (data/voicebank)';
    usingSample = false;
    if isempty(pairs)
        pairs = listPairs(fullfile(rootDir, 'data', 'sample', 'clean'), ...
                          fullfile(rootDir, 'data', 'sample', 'noisy'));
        dataNote = 'committed sample only (data/sample) - run download_data() for the full test set';
        usingSample = true;
    end
    if isempty(pairs)
        error('evaluate_models:NoData', 'No test pairs found.');
    end
    if exist('stoi', 'file') == 0 || exist('sisnr', 'file') == 0
        error('evaluate_models:AudioToolboxRequired', ...
            ['Audio Toolbox is required: the reported STOI and SI-SDR ' ...
             'metrics are computed with the Audio Toolbox functions ' ...
             'stoi and sisnr (MathWorks review, Dec 2026). Install / ' ...
             'license the Audio Toolbox and re-run; there is no ' ...
             'silent fallback to the project cross-check metrics.']);
    end
    totalPairs = numel(pairs);
    firstIdx = min(p.Results.StartIndex, totalPairs);
    lastIdx = min(totalPairs, firstIdx + p.Results.MaxFiles - 1);
    pairs = pairs(firstIdx:lastIdx);
    % A run covering fewer than all available pairs is a subset:
    % its outputs must not overwrite the canonical full-set reports.
    isSubset = numel(pairs) < totalPairs;
    fprintf('Evaluating %d pairs from %s\n', numel(pairs), dataNote);
    if isSubset && ~usingSample && isempty(p.Results.OutputDir)
        fprintf(['Subset run (%d of %d pairs): writing outputs to ' ...
            'reports/subset/ (canonical reports/ files are ' ...
            'untouched).\n'], numel(pairs), totalPairs);
    end

    % Optional pretrained reference baseline (Audio Toolbox
    % enhanceSpeech): probe ONCE on a one-second segment of the first
    % pair. If the function is absent or the probe errors (e.g. the
    % pretrained support package is not installed), the blocker text
    % is kept in enhanceSpeechNote, written to toolbox_status.txt in
    % the output folder below, and the evaluation continues without
    % the extra row — the canonical outputs are then unchanged.
    useEnhanceSpeech = false;
    enhanceSpeechNote = '';
    if exist('enhanceSpeech', 'file') == 0
        enhanceSpeechNote = ['enhanceSpeech not found on the path ' ...
            '(Audio Toolbox function unavailable); pretrained ' ...
            'reference row skipped.'];
    else
        try
            [probeSig, probeFs] = readWavRobust(pairs(1).noisyFile);
            probeSig = probeSig(1:min(numel(probeSig), probeFs), 1);
            enhanceSpeech(probeSig, probeFs);
            useEnhanceSpeech = true;
        catch ME
            enhanceSpeechNote = sprintf(['enhanceSpeech probe failed ' ...
                '(%s); pretrained reference row skipped.'], ME.message);
        end
    end
    % Optional visqol scoring (Audio Toolbox): enabled only when the
    % function exists and 'VisqolFiles' is positive.
    visqolEnabled = exist('visqol', 'file') ~= 0 && p.Results.VisqolFiles > 0;
    numVisqolPairs = min(p.Results.VisqolFiles, numel(pairs));

    modelFile = fullfile(rootDir, 'models', 'denoiseNet.mat');
    haveModel = exist(modelFile, 'file') == 2;
    if haveModel
        model = loadDenoiseModel(modelFile);
        methodNames = {'Noisy', 'SpectralSubtraction', 'Wiener', 'LogMMSE', 'CNN'};
    else
        methodNames = {'Noisy', 'SpectralSubtraction', 'Wiener', 'LogMMSE'};
        fprintf('No trained model found; skipping the CNN method.\n');
    end
    if useEnhanceSpeech
        % Labelled as what it is: a pretrained reference supplied by
        % the toolbox, not a method of this project.
        methodNames = [methodNames, {'EnhanceSpeechPretrained'}]; %#ok<AGROW>
    end
    numMethods = numel(methodNames);
    if visqolEnabled
        visqolVals = NaN(numel(pairs), numMethods);
    end

    seg = zeros(numel(pairs), numMethods);
    lsd = zeros(numel(pairs), numMethods);
    % NOTE: this accumulator must NOT be named "stoi" — a variable of
    % that name would shadow the Audio Toolbox stoi() function in
    % this workspace, and the stoi(...) call in the loop below would
    % silently become array indexing instead of a function call.
    stoiVals = zeros(numel(pairs), numMethods);
    sisdr = zeros(numel(pairs), numMethods);
    inputSnr = zeros(numel(pairs), 1);
    for i = 1:numel(pairs)
        [clean, fs] = readWavRobust(pairs(i).cleanFile);
        [noisy, fsNoisy] = readWavRobust(pairs(i).noisyFile);
        if size(clean, 2) > 1 || size(noisy, 2) > 1
            error('evaluate_models:StereoNotSupported', ...
                'Pair %s has more than one channel; this project expects mono audio.', pairs(i).id);
        end
        if fsNoisy ~= fs
            error('evaluate_models:RateMismatch', ...
                'Pair %s: clean is %d Hz but noisy is %d Hz.', pairs(i).id, fs, fsNoisy);
        end
        n = min(numel(clean), numel(noisy));
        clean = clean(1:n);
        noisy = noisy(1:n);
        noiseOnly = noisy - clean;
        if sum(noiseOnly .^ 2) > 0
            inputSnr(i) = 10 * log10(sum(clean .^ 2) / sum(noiseOnly .^ 2));
        else
            inputSnr(i) = Inf;
        end
        enhanced = cell(1, numMethods);
        enhanced{1} = noisy;
        enhanced{2} = spectralSubtraction(noisy, fs);
        enhanced{3} = wienerEnhance(noisy, fs);
        enhanced{4} = logMmseEnhance(noisy, fs);
        if haveModel
            enhanced{5} = denoiseWithNet(noisy, fs, model);
        end
        esFailed = false;
        if useEnhanceSpeech
            try
                enhanced{numMethods} = enhanceSpeech(noisy, fs);
            catch ME
                % Per-file failure after a successful probe: this
                % file's row is NaN (reported and omitted from the
                % summary by the non-finite handling below) — never
                % substituted with another method's output.
                esFailed = true;
                enhanced{numMethods} = noisy;
                fprintf('  enhanceSpeech failed on %s (%s); row left NaN.\n', ...
                    pairs(i).id, ME.message);
            end
        end
        for m = 1:numMethods
            if esFailed && m == numMethods
                seg(i, m) = NaN;
                lsd(i, m) = NaN;
                stoiVals(i, m) = NaN;
                sisdr(i, m) = NaN;
                continue;
            end
            seg(i, m) = segSnrDb(clean, enhanced{m});
            lsd(i, m) = lsdDb(clean, enhanced{m});
            % Reported metrics: Audio Toolbox stoi / sisnr.
            % Argument order (Audio Toolbox): processed signal FIRST,
            % reference (clean) SECOND. Both functions require equal
            % lengths, so both signals are truncated to the shorter
            % length and forced to column vectors.
            nMet = min(numel(clean), numel(enhanced{m}));
            procVec = enhanced{m}(1:nMet); procVec = procVec(:);
            refVec = clean(1:nMet);        refVec = refVec(:);
            stoiVals(i, m) = stoi(procVec, refVec, fs);
            % sisnr returns SI-SNR in dB. With its default
            % SubtractMean=true this is the scale-invariant metric
            % reported here as SI-SDR (the same definition the
            % project's cross-check sisdrDb implements: both signals
            % are mean-removed before the projection).
            sisdr(i, m) = sisnr(procVec, refVec);
            if visqolEnabled && i <= numVisqolPairs
                % Optional perceptual score (Audio Toolbox visqol),
                % reported as an extra per-file column only.
                % Argument order confirmed against `help visqol` on
                % MATLAB Online R2026b (2 Dec 2026): the signature is
                % visqol(degraded, reference, fs) — processed first.
                % (An earlier version of this call had the two signals
                % swapped; fixed 2 Dec 2026, see TOOLBOX_USAGE.md.)
                visqolVals(i, m) = visqol(procVec, refVec, fs);
            end
        end
        if ~isempty(saveEnhancedDir)
            audiowrite(fullfile(saveEnhancedDir, [pairs(i).id '_clean.wav']), clean, fs);
            for m = 1:numMethods
                audiowrite(fullfile(saveEnhancedDir, ...
                    [pairs(i).id '_' lower(methodNames{m}) '.wav']), enhanced{m}, fs);
            end
        end
        if mod(i, 100) == 0 || i == numel(pairs)
            fprintf('  %d / %d files\n', i, numel(pairs));
        end
    end

    % A file whose metric is not finite (e.g. STOI is undefined for a
    % file too short to fill one 30-frame segment) must not silently
    % poison the summary: report it and average over the rest.
    badFiles = {};
    for m = 1:numMethods
        bad = ~isfinite(seg(:, m)) | ~isfinite(lsd(:, m)) | ~isfinite(stoiVals(:, m));
        if any(bad)
            badFiles = [badFiles, {pairs(bad).id}]; %#ok<AGROW>
        end
    end
    if ~isempty(badFiles)
        badUnique = unique(string(badFiles));
        warning('evaluate_models:NonFiniteMetrics', ...
            'Non-finite metrics for %d file(s) (%s); summary statistics omit them.', ...
            numel(badUnique), strjoin(badUnique, ', '));
    end

    % Output folder: an explicit 'OutputDir' wins; the sample
    % fallback writes to reports/sample/ and a subset run to
    % reports/subset/, so neither can overwrite the canonical
    % 824-file reports; only a full run keeps reports/ unchanged.
    if ~isempty(p.Results.OutputDir)
        reportDir = p.Results.OutputDir;
        if ~isAbsolutePath(reportDir)
            reportDir = fullfile(rootDir, reportDir);
        end
    elseif usingSample
        reportDir = fullfile(rootDir, 'reports', 'sample');
    elseif isSubset
        reportDir = fullfile(rootDir, 'reports', 'subset');
    else
        reportDir = fullfile(rootDir, 'reports');
    end
    if ~exist(reportDir, 'dir'); mkdir(reportDir); end
    if usingSample
        fprintf(['Sample fallback: writing sample outputs to %s ' ...
            '(canonical reports/ files are untouched).\n'], reportDir);
    elseif isSubset && isempty(p.Results.OutputDir)
        fprintf(['Subset run: writing subset outputs to %s ' ...
            '(canonical reports/ files are untouched).\n'], reportDir);
    end
    if ~isempty(enhanceSpeechNote)
        % The enhanceSpeech blocker is a status note, never a silent
        % omission: record it next to the outputs and echo it.
        noteFid = fopen(fullfile(reportDir, 'toolbox_status.txt'), 'a');
        noteCleanup = onCleanup(@() fclose(noteFid));
        fprintf(noteFid, 'evaluate_models: %s\n', enhanceSpeechNote);
        clear noteCleanup;
        fprintf('Note: %s\n', enhanceSpeechNote);
    end

    perFile = table();
    perFile.File = string({pairs.id})';
    perFile.InputSNR_dB = inputSnr;
    for m = 1:numMethods
        perFile.(['SegSNR_' methodNames{m}]) = seg(:, m);
        perFile.(['LSD_' methodNames{m}]) = lsd(:, m);
        perFile.(['STOI_' methodNames{m}]) = stoiVals(:, m);
        perFile.(['SISDR_' methodNames{m}]) = sisdr(:, m);
        if visqolEnabled
            % Extra column only when visqol scoring ran; NaN beyond
            % the first 'VisqolFiles' pairs.
            perFile.(['VISQOL_' methodNames{m}]) = visqolVals(:, m);
        end
    end
    writetable(perFile, fullfile(reportDir, 'metrics_per_file.csv'));
    writeBySnrTable(reportDir, perFile, methodNames);

    summary = table();
    summary.Method = string(methodNames)';
    summary.SegSNR_dB = mean(seg, 1, 'omitnan')';
    summary.SegSNR_Std = std(seg, 0, 1, 'omitnan')';
    summary.LSD_dB = mean(lsd, 1, 'omitnan')';
    summary.STOI = mean(stoiVals, 1, 'omitnan')';
    summary.STOI_Std = std(stoiVals, 0, 1, 'omitnan')';
    summary.SISDR_dB = mean(sisdr, 1, 'omitnan')';
    summary.SISDR_Std = std(sisdr, 0, 1, 'omitnan')';
    writetable(summary, fullfile(reportDir, 'metrics_summary.csv'));

    fid = fopen(fullfile(reportDir, 'EVALUATION.md'), 'w');
    fidCleanup = onCleanup(@() fclose(fid));
    if usingSample
        fprintf(fid, '# Objective evaluation - SAMPLE (8 committed files, not the full test set)\n\n');
    elseif isSubset
        fprintf(fid, '# Objective evaluation - SUBSET (%d of %d files, not the full test set)\n\n', ...
            numel(pairs), totalPairs);
    else
        fprintf(fid, '# Objective evaluation\n\n');
    end
    fprintf(fid, 'Data: %s. Files evaluated: %d. Metrics are means over files ', dataNote, numel(pairs));
    fprintf(fid, '(segmental SNR and STOI: higher is better; LSD: lower is better).\n\n');
    fprintf(fid, '| Method | Segmental SNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |\n');
    fprintf(fid, '|---|---|---|---|---|\n');
    for m = 1:numMethods
        fprintf(fid, '| %s | %.2f | %.2f | %.3f | %.2f |\n', methodNames{m}, ...
            summary.SegSNR_dB(m), summary.LSD_dB(m), summary.STOI(m), ...
            summary.SISDR_dB(m));
    end
    fprintf(fid, '\nPer-SNR breakdown: `metrics_by_snr.csv`. ');
    fprintf(fid, 'Per-noise-type breakdown is not reported: the distributed corpus files carry no per-file noise-type label, and none is inferred.\n');
    if haveModel
        cnnIdx = find(strcmp(methodNames, 'CNN'), 1);
        fprintf(fid, '\nSegmental-SNR improvement of the CNN over the noisy input: %.2f dB.\n', ...
            summary.SegSNR_dB(cnnIdx) - summary.SegSNR_dB(1));
    end
    clear fidCleanup;

    disp(summary);
end

function tf = isAbsolutePath(pathStr)
%ISABSOLUTEPATH True for an absolute path on this platform.
    tf = startsWith(pathStr, '/') || ...
        (numel(pathStr) >= 2 && pathStr(2) == ':') || ...
        startsWith(pathStr, [filesep filesep]);
end
