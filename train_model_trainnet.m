function model = train_model_trainnet(varargin)
%TRAIN_MODEL_TRAINNET Train with trainnet (now the TRAIN_MODEL default).
%   Kept as a compatibility wrapper: since 12 Dec 2026 TRAIN_MODEL
%   itself defaults to the trainnet/dlnetwork path (MathWorks review
%   suggestion adopted), so this function simply forwards to
%   TRAIN_MODEL with 'Trainer', 'trainnet'. Its historical default
%   output file (models/denoiseNet_trainnet.mat) is preserved unless
%   'ModelFile' is passed explicitly. The shipped R1 model
%   (models/denoiseNet.mat, trained with the legacy trainNetwork
%   path) is never written by either function by default.

    args = varargin;
    if ~any(strcmpi(args(1:2:end), 'ModelFile'))
        args = [args, {'ModelFile', 'denoiseNet_trainnet.mat'}];
    end
    model = train_model(args{:}, 'Trainer', 'trainnet');
end
