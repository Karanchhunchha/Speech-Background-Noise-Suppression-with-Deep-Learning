classdef test_ListeningAnalysis < matlab.unittest.TestCase
    %TEST_LISTENINGANALYSIS Regression tests for ANALYZE_LISTENING_TEST.
    %   Added 3 Dec 2026 after the pre-submission audit found that the
    %   analysis tool errored on a genuinely filled rating sheet
    %   (readtable imported the answer key's Method column as cellstr
    %   and the == comparison failed), while the blank-sheet path
    %   returned an empty table and hid the bug. These tests pin both
    %   behaviours: a filled sheet MUST produce the correct MOS
    %   table, and a blank sheet MUST return an empty table (never
    %   invented numbers).
    %
    %   ANALYZE_LISTENING_TEST writes reports/listening_test_results
    %   .csv when ratings exist; each test backs that file up first
    %   and restores it afterwards, so the suite never disturbs the
    %   committed results.

    methods (TestClassSetup)
        function addPaths(~)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            addpath(rootDir);
            addpath(genpath(fullfile(rootDir, 'src')));
            addpath(fullfile(rootDir, 'tools'));
        end
    end

    methods (Test)
        function testFilledSheetProducesMos(testCase)
            % Fixture: clip_01 = CNN rated {4,2} -> MOS 3.0, n = 2;
            %          clip_02 = Wiener rated {5,3} -> MOS 4.0, n = 2.
            restore = backupResultsFile(testCase); %#ok<NASGU>
            results = analyze_listening_test( ...
                'TestDir', fullfile('tests', 'fixtures', 'listening_mini'));
            testCase.verifyEqual(height(results), 2, ...
                'A filled sheet must produce one row per method.');
            isCnn = string(results.Method) == "CNN";
            isWiener = string(results.Method) == "Wiener";
            testCase.verifyTrue(any(isCnn) && any(isWiener));
            testCase.verifyEqual(results.MeanRating(isCnn), 3.0, ...
                'AbsTol', 1e-9);
            testCase.verifyEqual(results.MeanRating(isWiener), 4.0, ...
                'AbsTol', 1e-9);
            testCase.verifyEqual(results.NumRatings(isCnn), 2);
            testCase.verifyEqual(results.NumRatings(isWiener), 2);
        end

        function testBlankSheetReturnsEmpty(testCase)
            % The shipped template sheet (all ratings NaN) must yield
            % an empty results table — explicitly, never filled in.
            restore = backupResultsFile(testCase); %#ok<NASGU>
            results = analyze_listening_test( ...
                'TestDir', fullfile('reports', 'listening_test'));
            testCase.verifyTrue(isempty(results), ...
                'A blank sheet must return an empty table.');
        end
    end
end

function restore = backupResultsFile(~)
    % Back up reports/listening_test_results.csv (if present) and
    % return an onCleanup that restores it byte-for-byte (or removes
    % the file the tool wrote, if none existed before).
    rootDir = fileparts(fileparts(mfilename('fullpath')));
    resultsFile = fullfile(rootDir, 'reports', ...
        'listening_test_results.csv');
    if isfile(resultsFile)
        bytes = fileread(resultsFile);
        restore = onCleanup(@() restoreBytes(resultsFile, bytes));
    else
        restore = onCleanup(@() removeIfExists(resultsFile));
    end
end

function restoreBytes(file, bytes)
    fid = fopen(file, 'w');
    if fid >= 0
        fwrite(fid, bytes);
        fclose(fid);
    end
end

function removeIfExists(file)
    if isfile(file)
        delete(file);
    end
end
