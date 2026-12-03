function w = hannPeriodic(n)
%HANNPERIODIC Periodic Hann window of length n.
%   w = HANNPERIODIC(n) returns the periodic Hann window used by the
%   STFT/ISTFT pair in this project. The body delegates to the Signal
%   Processing Toolbox hann function with the 'periodic' flag
%   (MathWorks review follow-up, Dec 2026): hann(n, 'periodic') is
%   exactly w(k) = 0.5 - 0.5*cos(2*pi*k/n), k = 0..n-1, which is what
%   the previous hand-written implementation computed, including the
%   n == 1 case (hann(1, 'periodic') returns 1). Equivalence with the
%   legacy formula is asserted in tests/testToolboxEquivalence.m.

    w = hann(n, 'periodic');
end
