function RUN_REVIEW_FIXES()
%RUN_REVIEW_FIXES Verification script for the Dec 2026 MathWorks review fixes.
%   Runs, in order, printing a clear marker after each stage:
%     1. run_all_tests()            (30 tests expected)
%     2. verify_submission()        (before sample run)
%     3. evaluate_models()          (sample fallback -> reports/sample/,
%                                    canonical reports must NOT change)
%     4. verify_submission()        (after sample run — must still PASS)
%     5. demo_realtime()            (realtime_results.csv incl. LogMMSE)
%     6. make_listening_test('NumPairs', 5)  (25 blinded clips)
%   The full 824-file re-evaluation is RUN_FULL_EVAL.m (separate, long).

    rootDir = setup();

    fprintf('\n===== STAGE 1: TESTS =====\n');
    okTests = run_all_tests();
    fprintf('RESULT_TESTS_OK = %d\n', okTests);

    fprintf('\n===== STAGE 2: VERIFY (BEFORE SAMPLE RUN) =====\n');
    okVerify1 = verify_submission();
    fprintf('RESULT_VERIFY_BEFORE_OK = %d\n', okVerify1);

    fprintf('\n===== STAGE 3: SAMPLE EVALUATION (ISOLATION CHECK) =====\n');
    canonFile = fullfile(rootDir, 'reports', 'metrics_summary.csv');
    canonBefore = fileread(canonFile);
    summary = evaluate_models();
    disp(summary);
    canonAfter = fileread(canonFile);
    fprintf('RESULT_CANONICAL_UNCHANGED = %d\n', strcmp(canonBefore, canonAfter));
    sampleFile = fullfile(rootDir, 'reports', 'sample', 'metrics_summary.csv');
    fprintf('RESULT_SAMPLE_WRITTEN = %d\n', isfile(sampleFile));

    fprintf('\n===== STAGE 4: VERIFY (AFTER SAMPLE RUN) =====\n');
    okVerify2 = verify_submission();
    fprintf('RESULT_VERIFY_AFTER_OK = %d\n', okVerify2);

    fprintf('\n===== STAGE 5: REALTIME (INCL. LOGMMSE) =====\n');
    rt = demo_realtime();
    disp(rt);

    fprintf('\n===== STAGE 6: LISTENING TEST PACKAGE =====\n');
    make_listening_test('NumPairs', 5);

    fprintf('\n===== RUN_REVIEW_FIXES DONE =====\n');
    fprintf('SUMMARY tests=%d verifyBefore=%d canonicalUnchanged=%d verifyAfter=%d\n', ...
        okTests, okVerify1, strcmp(canonBefore, canonAfter), okVerify2);
end
