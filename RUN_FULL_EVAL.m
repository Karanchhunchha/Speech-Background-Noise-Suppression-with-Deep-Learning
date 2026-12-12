function RUN_FULL_EVAL()
%RUN_FULL_EVAL Full 824-file re-evaluation with Audio Toolbox stoi/sisnr.
%   Downloads the VoiceBank-DEMAND corpus (download_data), then evaluates
%   in chunks of 100 files. Each chunk is a subset run, so
%   evaluate_models writes it to reports/subset/ (never over the
%   canonical reports); the per-file CSV is then renamed
%   to reports/metrics_partNN.csv so a later chunk (or a later session)
%   never overwrites it; chunks that already exist are SKIPPED, so this
%   script is safe to re-run and resumes where it stopped. When all
%   chunks exist it merges them (merge_evaluation), regenerates the
%   README table (update_readme_results) and the results chart
%   (make_results_chart), and prints the final summary table.

    rootDir = setup();
    reportDir = fullfile(rootDir, 'reports');

    fprintf('\n===== FULL EVAL: DOWNLOAD DATA =====\n');
    download_data();

    totalFiles = 824;
    chunkSize = 100;
    starts = 1:chunkSize:totalFiles;
    for c = 1:numel(starts)
        s = starts(c);
        partFile = fullfile(reportDir, sprintf('metrics_part%02d.csv', c));
        if isfile(partFile)
            fprintf('CHUNK %d (files %d+) already done — skipping.\n', c, s);
            continue;
        end
        n = min(chunkSize, totalFiles - s + 1);
        fprintf('\n===== CHUNK %d: files %d..%d =====\n', c, s, s + n - 1);
        evaluate_models('StartIndex', s, 'MaxFiles', n);
        movefile(fullfile(reportDir, 'subset', 'metrics_per_file.csv'), partFile);
        fprintf('CHUNK %d DONE -> %s\n', c, partFile);
    end

    fprintf('\n===== FULL EVAL: MERGE =====\n');
    summary = merge_evaluation();
    disp(summary);

    fprintf('\n===== FULL EVAL: README + CHART =====\n');
    update_readme_results();
    make_results_chart();

    fprintf('\n===== RUN_FULL_EVAL DONE =====\n');
end
