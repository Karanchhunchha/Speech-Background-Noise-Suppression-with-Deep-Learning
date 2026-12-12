function results = analyze_listening_test(varargin)
%ANALYZE_LISTENING_TEST Summarise collected listening-test ratings.
%   results = ANALYZE_LISTENING_TEST() reads the filled rating sheet
%   and the answer key in 'TestDir' (default 'listening_test', as
%   produced by MAKE_LISTENING_TEST) and reports, per method, the mean
%   rating and an approximate 95% confidence interval (normal
%   approximation, 1.96 * SE — no Statistics Toolbox required).
%
%   If no ratings have been collected yet, it says so plainly and
%   returns an empty table — ratings are never invented by this tool.
%   When ratings exist, the summary is also written to
%   reports/listening_test_results.csv (the file the MathWorks
%   review asks to commit alongside the filled sheet and key).

    p = inputParser;
    p.addParameter('TestDir', 'listening_test', @ischar);
    p.parse(varargin{:});
    rootDir = setup();
    testDir = fullfile(rootDir, p.Results.TestDir);
    sheetFile = fullfile(testDir, 'rating_sheet.csv');
    keyFile = fullfile(testDir, 'answer_key.csv');
    if ~exist(sheetFile, 'file') || ~exist(keyFile, 'file')
        error('analyze_listening_test:MissingFiles', ...
            'Run make_listening_test() first (missing sheet or key in %s).', testDir);
    end
    % Explicit import options: a blank rating sheet (every Listener
    % and Rating_1_to_5 field empty) makes readtable's delimiter
    % auto-detection collapse the trailing empty fields, returning
    % variables {'clip','x01_wav__'} and no Rating_1_to_5 column
    % (fresh-clone main() failure, MathWorks re-review 12 Dec 2026).
    % Pinning the delimiter, variable names and types makes blank
    % and filled sheets import identically.
    sheetOpts = detectImportOptions(sheetFile, 'Delimiter', ',');
    sheetOpts.VariableNamingRule = 'preserve';
    sheetOpts = setvartype(sheetOpts, ...
        {'Clip', 'Listener'}, 'char');
    sheetOpts = setvartype(sheetOpts, 'Rating_1_to_5', 'double');
    sheet = readtable(sheetFile, sheetOpts);
    keyOpts = detectImportOptions(keyFile, 'Delimiter', ',');
    keyOpts.VariableNamingRule = 'preserve';
    key = readtable(keyFile, keyOpts);
    rated = sheet(~isnan(sheet.Rating_1_to_5), :);
    if isempty(rated)
        fprintf('No ratings collected yet — the results table is empty by design.\n');
        results = table();
        return;
    end
    joined = innerjoin(rated, key, 'Keys', 'Clip');
    methods = unique(joined.Method, 'stable');
    rows = {};
    for m = 1:numel(methods)
        % readtable may import Method as string or as cellstr depending
        % on the file; compare as strings so both work (a cellstr ==
        % comparison errors, which hid behind the empty-sheet path
        % until real ratings were analysed — audit 3 Dec 2026).
        r = joined.Rating_1_to_5(string(joined.Method) == string(methods(m)));
        n = numel(r);
        mu = mean(r);
        if n > 1
            half = 1.96 * std(r) / sqrt(n);
        else
            half = NaN;
        end
        rows(end + 1, :) = {methods(m), n, mu, mu - half, mu + half}; %#ok<AGROW>
    end
    results = cell2table(rows, 'VariableNames', ...
        {'Method', 'NumRatings', 'MeanRating', 'CI95_Low', 'CI95_High'});
    disp(results);
    reportDir = fullfile(rootDir, 'reports');
    if ~exist(reportDir, 'dir'); mkdir(reportDir); end
    outFile = fullfile(reportDir, 'listening_test_results.csv');
    writetable(results, outFile);
    fprintf('Wrote %s\n', outFile);
end
