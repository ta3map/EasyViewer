function results = runEasyViewerTests()
    testsDir = fileparts(mfilename('fullpath'));
    EasyViewerTestHelper.addProjectPath();
    results = runtests(testsDir);
    disp(results);
end
