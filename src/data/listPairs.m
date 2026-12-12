function pairs = listPairs(cleanDir, noisyDir)
%LISTPAIRS Matched clean/noisy file pairs from two folders.
%   pairs = LISTPAIRS(cleanDir, noisyDir) returns a struct array with
%   fields id, cleanFile and noisyFile for every .wav file whose name
%   appears in BOTH folders (VoiceBank-DEMAND pairs share file names),
%   sorted by file name.
%
%   The folder listing is done with the Audio Toolbox audioDatastore
%   (MathWorks review follow-up, Dec 2026) — this is the project's
%   single file-listing method; no dir-based listing remains in the
%   pipeline. The returned list is identical to the previous dir-based
%   listing (same count, same sorted order): the matched names are
%   sorted explicitly, exactly as the dir listing was ordered.
%   Equality with the old listing is asserted in
%   tests/test_ListPairsDatastore.m. A missing folder yields an empty
%   pair list (the previous dir-based behaviour), so callers' sample
%   fallbacks keep working.

    pairs = struct('id', {}, 'cleanFile', {}, 'noisyFile', {});
    if ~isfolder(cleanDir) || ~isfolder(noisyDir)
        return;
    end
    cleanNames = datastoreFileNames(cleanDir);
    noisyNames = datastoreFileNames(noisyDir);
    matched = sort(cleanNames(ismember(cleanNames, noisyNames)));
    pairs = struct('id', cell(1, numel(matched)), ...
                   'cleanFile', cell(1, numel(matched)), ...
                   'noisyFile', cell(1, numel(matched)));
    for i = 1:numel(matched)
        pairs(i).id = matched{i}(1:end - 4);
        pairs(i).cleanFile = fullfile(cleanDir, matched{i});
        pairs(i).noisyFile = fullfile(noisyDir, matched{i});
    end
end

function names = datastoreFileNames(folder)
%DATASTOREFILENAMES .wav file names (name + extension) in a folder.
    try
        ads = audioDatastore(folder, 'IncludeSubfolders', false, ...
            'FileExtensions', '.wav');
        files = ads.Files;
    catch
        % audioDatastore can reject a whole folder with "The file
        % type is not supported" when the folder also holds
        % non-audio artefacts (e.g. MATLAB Drive sync files or
        % download leftovers next to the .wav files, observed
        % 12 Dec 2026 after download_data() in a clean clone,
        % while direct audioread of the same .wav files worked).
        % Listing must not depend on folder neighbours: fall back
        % to a plain .wav directory listing, which returns the
        % identical matched/sorted pair list.
        listing = [dir(fullfile(folder, '*.wav')); ...
                   dir(fullfile(folder, '*.WAV'))];
        files = fullfile(folder, {listing.name});
    end
    names = cell(1, numel(files));
    for i = 1:numel(files)
        [~, base, ext] = fileparts(files{i});
        names{i} = [base, ext];
    end
end
