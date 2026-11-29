function ok = audioToolboxCrossCheck()
%AUDIOTOOLBOXCROSSCHECK Optional Audio Toolbox I/O cross-check.
%   OK = AUDIOTOOLBOXCROSSCHECK() verifies, ONLY when the Audio Toolbox
%   is installed and licensed, that audioDatastore reads the sample
%   clips identically to base MATLAB audioread. The project's DSP core
%   never calls the Audio Toolbox; this check exists so that a reviewer
%   with the toolbox can confirm I/O equivalence. When the toolbox is
%   absent the check SKIPS cleanly and returns true — it is not part of
%   the required verification path (see verify_submission).
%
%   Returns true when the check passes or is skipped, false only when
%   the toolbox is present AND a real mismatch is found.

ok = true;

hasToolbox = license('test', 'Audio_Toolbox') && ...
    exist('audioDatastore', 'file') == 2;
if ~hasToolbox
    fprintf(['audioToolboxCrossCheck: Audio Toolbox not available ' ...
        '— SKIPPED (not required by this project).\n']);
    return;
end

repoRoot = fileparts(fileparts(mfilename('fullpath')));
sampleDir = fullfile(repoRoot, 'data', 'sample');
files = dir(fullfile(sampleDir, '*.wav'));
if isempty(files)
    fprintf(['audioToolboxCrossCheck: no sample WAVs found — ' ...
        'SKIPPED.\n']);
    return;
end

f = fullfile(sampleDir, files(1).name);
ads = audioDatastore(sampleDir, 'IncludeSubfolders', false, ...
    'FileExtensions', '.wav');
fromStore = read(ads);
[fromBase, fs] = audioread(f);

same = isequal(size(fromStore), size(fromBase)) && ...
    max(abs(fromStore(:) - fromBase(:))) < 1e-12;
if same
    fprintf(['audioToolboxCrossCheck: PASS — audioDatastore matches ' ...
        'audioread on %s (%d samples, %d Hz).\n'], ...
        files(1).name, numel(fromBase), fs);
else
    fprintf(['audioToolboxCrossCheck: FAIL — audioDatastore output ' ...
        'differs from audioread on %s.\n'], files(1).name);
    ok = false;
end
end
