classdef test_ListPairsDatastore < matlab.unittest.TestCase
%TEST_LISTPAIRSDATASTORE audioDatastore listing equals the old dir listing.
%   LISTPAIRS lists folders with the Audio Toolbox audioDatastore
%   since the Dec 2026 Section 6 adoption. This test asserts that the
%   datastore-based listing returns exactly the pairs the previous
%   dir-based listing returned — same count, same sorted order, same
%   ids and file paths — on the committed sample data, and that a
%   missing folder still yields an empty list. The dir-based listing
%   is embedded below as the reference. When audioDatastore is absent
%   the test is marked Incomplete — never silently passed.

    methods (TestClassSetup)
        function addPaths(~)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            addpath(rootDir);
            addpath(genpath(fullfile(rootDir, 'src')));
        end
    end

    methods (Test)
        function sampleListingMatchesDirListing(testCase)
            if isempty(which('audioDatastore'))
                testCase.assumeTrue(false, ...
                    'Audio Toolbox audioDatastore not found; listing check cannot run here.');
            end
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            cleanDir = fullfile(rootDir, 'data', 'sample', 'clean');
            noisyDir = fullfile(rootDir, 'data', 'sample', 'noisy');
            ours = listPairs(cleanDir, noisyDir);
            ref = dirBasedListPairs(cleanDir, noisyDir);
            testCase.verifyNotEmpty(ours);
            testCase.verifyEqual(numel(ours), numel(ref), ...
                'Datastore listing returned a different pair count than the dir listing.');
            testCase.verifyEqual({ours.id}, {ref.id}, ...
                'Datastore listing order/ids differ from the dir listing.');
            testCase.verifyEqual({ours.cleanFile}, {ref.cleanFile});
            testCase.verifyEqual({ours.noisyFile}, {ref.noisyFile});
        end

        function missingFolderYieldsEmpty(testCase)
            rootDir = fileparts(fileparts(mfilename('fullpath')));
            pairs = listPairs(fullfile(rootDir, 'data', 'no_such_folder'), ...
                              fullfile(rootDir, 'data', 'sample', 'noisy'));
            testCase.verifyTrue(isempty(pairs));
        end
    end
end

function pairs = dirBasedListPairs(cleanDir, noisyDir)
%DIRBASEDLISTPAIRS The pre-adoption dir-based listing (reference).
    cleanListing = dir(fullfile(cleanDir, '*.wav'));
    cleanNames = {cleanListing.name};
    noisyNames = {dir(fullfile(noisyDir, '*.wav')).name};
    matched = cleanNames(ismember(cleanNames, noisyNames));
    pairs = struct('id', cell(1, numel(matched)), ...
                   'cleanFile', cell(1, numel(matched)), ...
                   'noisyFile', cell(1, numel(matched)));
    for i = 1:numel(matched)
        pairs(i).id = matched{i}(1:end - 4);
        pairs(i).cleanFile = fullfile(cleanDir, matched{i});
        pairs(i).noisyFile = fullfile(noisyDir, matched{i});
    end
end
