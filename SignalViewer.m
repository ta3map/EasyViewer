function SignalViewer(filePath)
    initEasyViewer();
    if nargin < 1
        filePath = [];
    end
    signalViewerGUI(filePath);
end
