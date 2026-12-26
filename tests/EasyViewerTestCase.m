classdef EasyViewerTestCase < matlab.unittest.TestCase
    methods (TestMethodSetup)
        function setupEasyViewer(testCase)
            EasyViewerTestHelper.addProjectPath();
            loadGlobalSettings();
            clearZavSession();
            testCase.addTeardown(@EasyViewerTestHelper.closeWaitbars);
            testCase.addTeardown(@clearZavSession);
        end
    end
end
