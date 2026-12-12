function ok = verify_submission()
%VERIFY_SUBMISSION One-command reviewer self-check for this repository.
%   ok = VERIFY_SUBMISSION() runs, in order:
%     1. environment report (MATLAB release, products installed vs the
%        project's required-products list),
%     2. the full unit/integration test suite (RUN_ALL_TESTS),
%     3. a quick re-evaluation of the first 8 test files (written
%        to reports/subset/, never over the canonical reports),
%        compared row-by-row against the committed
%        reports/metrics_per_file.csv
%        (tolerances: 0.05 dB SegSNR/LSD/SI-SDR, 0.005 STOI) — proves
%        the shipped model + code reproduce the published numbers,
%     4. README results-table consistency with reports/
%        metrics_summary.csv,
%     5. a scan of the project's .m/.md files for absolute paths,
%     6. a load check of the shipped model artifact, plus a
%        SHA-256 check of models/denoiseNet.mat against the
%        reviewed R1 artifact hash (mismatch = FAIL).
%   Every check prints PASS/FAIL/SKIP with its evidence and the
%   function returns true only if nothing FAILED. The final line
%   is "ALL CHECKS PASSED" only when zero checks were skipped and
%   zero failed; with skips (and no failures) it is "PASSED WITH
%   SKIPS" and lists the skipped checks. Designed to finish
%   in a few minutes on a free cloud session.

    rootDir = setup();
    failures = 0;
    skipped = {};
    fprintf('=== verify_submission: %s ===\n', rootDir);
    fprintf('MATLAB %s (%s)\n', version, version('-release'));

    % 1. Required products -------------------------------------------
    reqFile = fullfile(rootDir, 'reports', 'required_products.txt');
    if exist(reqFile, 'file')
        required = strtrim(string(splitlines(fileread(reqFile))));
        required = required(required ~= "");
        installed = string({ver().Name})';
        for i = 1:numel(required)
            if any(installed == required(i))
                fprintf('PASS  product present: %s\n', required(i));
            else
                fprintf('FAIL  product missing: %s\n', required(i));
                failures = failures + 1;
            end
        end
    else
        fprintf('SKIP  reports/required_products.txt not present.\n');
        skipped{end + 1} = 'required-products check';
    end

    % 2. Test suite ----------------------------------------------------
    if run_all_tests()
        fprintf('PASS  test suite\n');
    else
        fprintf('FAIL  test suite\n');
        failures = failures + 1;
    end

    % 3. Reproduce committed metrics on 8 files ------------------------
    perFileCsv = fullfile(rootDir, 'reports', 'metrics_per_file.csv');
    if exist(perFileCsv, 'file') && ...
            exist(fullfile(rootDir, 'data', 'voicebank', 'clean_test'), 'dir')
        committed = readtable(perFileCsv);
        % The 8-file reproduction is a subset run: evaluate_models
        % writes it to reports/subset/ (explicit 'OutputDir' here so
        % the canonical reports/ files are never overwritten, not
        % even temporarily).
        subsetDir = fullfile(rootDir, 'reports', 'subset');
        try
        evaluate_models('MaxFiles', 8, 'OutputDir', subsetDir);
        fresh = readtable(fullfile(subsetDir, 'metrics_per_file.csv'));
        nCompare = min([8, height(fresh), height(committed)]);
        methodNames = {'Noisy', 'SpectralSubtraction', 'Wiener', 'LogMMSE', 'CNN'};
        worst = 0;
        for m = 1:numel(methodNames)
            for metric = {'SegSNR_', 'LSD_', 'STOI_', 'SISDR_'}
                col = [metric{1} methodNames{m}];
                if any(strcmp(fresh.Properties.VariableNames, col)) && ...
                        any(strcmp(committed.Properties.VariableNames, col))
                    d = max(abs(fresh.(col)(1:nCompare) - committed.(col)(1:nCompare)), [], 'omitnan');
                    if startsWith(metric{1}, 'STOI')
                        worst = max(worst, d / 0.005);
                    else
                        worst = max(worst, d / 0.05);
                    end
                end
            end
        end
        if worst <= 1
            fprintf('PASS  committed metrics reproduced on 8 files (worst %.2f of tolerance)\n', worst);
        else
            fprintf('FAIL  committed metrics NOT reproduced (worst %.2f of tolerance)\n', worst);
            failures = failures + 1;
        end
        catch ME
            % evaluate_models errors loudly when the Audio Toolbox
            % is missing (by design); report that as a FAIL here
            % instead of crashing the whole self-check.
            fprintf('FAIL  metric reproduction errored: %s\n', ME.message);
            failures = failures + 1;
        end
    else
        fprintf('SKIP  metric reproduction (needs the dataset + committed reports).\n');
        skipped{end + 1} = 'metric reproduction';
    end

    % 4. README table consistency --------------------------------------
    readmeFile = fullfile(rootDir, 'README.md');
    if exist(readmeFile, 'file') && contains(fileread(readmeFile), 'RESULTS:BEGIN')
        try
            if update_readme_results('check')
                fprintf('PASS  README results table matches metrics_summary.csv\n');
            else
                fprintf('FAIL  README results table is stale (run update_readme_results()).\n');
                failures = failures + 1;
            end
        catch ME
            fprintf('FAIL  README results check errored: %s\n', ME.message);
            failures = failures + 1;
        end
    else
        fprintf('SKIP  README results markers not found.\n');
        skipped{end + 1} = 'README results-table check';
    end

    % 5. Absolute-path scan --------------------------------------------
    % (patterns are concatenated so this file does not match itself)
    badPatterns = {['/MATLAB' ' Drive'], ['/home' '/'], ...
                   ['C:' '\Users'], ['/Users' '/']};
    offenders = {};
    files = [dir(fullfile(rootDir, '**', '*.m')); dir(fullfile(rootDir, '**', '*.md'))];
    for i = 1:numel(files)
        f = fullfile(files(i).folder, files(i).name);
        if strcmp(files(i).name, 'verify_submission.m')
            continue;
        end
        text = fileread(f);
        for j = 1:numel(badPatterns)
            if contains(text, badPatterns{j})
                offenders{end + 1} = f; %#ok<AGROW>
                break;
            end
        end
    end
    if isempty(offenders)
        fprintf('PASS  no absolute paths in .m/.md files\n');
    else
        fprintf('FAIL  absolute paths found in: %s\n', strjoin(offenders, ', '));
        failures = failures + 1;
    end

    % 6. Model artifact -------------------------------------------------
    % SHA-256 of the reviewed R1 artifact. A different file here
    % (e.g. a stale local model) must fail loudly, not silently
    % produce numbers that do not match the published ones.
    expectedModelSha256 = ...
        'c35c5343b22ca04e079b0547513cf06bf6e80b64321ffc16c760f6e9e41db010';
    modelFile = fullfile(rootDir, 'models', 'denoiseNet.mat');
    try
        actualModelSha256 = sha256OfFile(modelFile);
        if strcmp(actualModelSha256, expectedModelSha256)
            fprintf('PASS  shipped model SHA-256 matches reviewed R1 (%s)\n', ...
                actualModelSha256);
        else
            fprintf(['FAIL  shipped model SHA-256 MISMATCH for %s\n' ...
                     '      expected %s\n      actual   %s\n'], ...
                modelFile, expectedModelSha256, actualModelSha256);
            failures = failures + 1;
        end
    catch ME
        fprintf('FAIL  shipped model SHA-256 could not be computed: %s\n', ME.message);
        failures = failures + 1;
    end
    try
        model = loadDenoiseModel(fullfile(rootDir, 'models', 'denoiseNet.mat'));
        if isfield(model, 'net') && isfield(model, 'mu')
            fprintf('PASS  shipped model loads (denoiseNet.mat)\n');
        else
            fprintf('FAIL  shipped model is missing fields.\n');
            failures = failures + 1;
        end
    catch ME
        fprintf('FAIL  shipped model does not load: %s\n', ME.message);
        failures = failures + 1;
    end

    ok = failures == 0;
    if failures > 0
        fprintf('=== verify_submission: %d CHECK(S) FAILED ===\n', failures);
        if ~isempty(skipped)
            fprintf('    also skipped: %s\n', strjoin(skipped, '; '));
        end
    elseif ~isempty(skipped)
        fprintf('=== verify_submission: PASSED WITH SKIPS (%d skipped: %s) ===\n', ...
            numel(skipped), strjoin(skipped, '; '));
    else
        fprintf('=== verify_submission: ALL CHECKS PASSED ===\n');
    end
end

function hex = sha256OfFile(file)
%SHA256OFFILE SHA-256 of a file via the Java MessageDigest API.
%   Same implementation as download_data.m's local helper.
    md = java.security.MessageDigest.getInstance('SHA-256');
    fid = fopen(file, 'r');
    if fid < 0
        error('verify_submission:ReadFailed', 'Cannot open %s.', file);
    end
    cleaner = onCleanup(@() fclose(fid));
    while ~feof(fid)
        chunk = fread(fid, 1024 * 1024, '*uint8');
        if ~isempty(chunk)
            md.update(chunk);
        end
    end
    digest = typecast(md.digest(), 'uint8');
    hex = lower(reshape(dec2hex(digest, 2)', 1, []));
    clear cleaner;
end

