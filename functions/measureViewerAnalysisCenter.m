function result = measureViewerAnalysisCenter()
    [center, source, index] = viewerAnalysisCenter();
    opts = viewerAnalysisOpts(center, source);
    results = autoMeasureSlopeRanges(opts);
    result = results(1);
    result.metadata.stim_inx = NaN;
    result.metadata.event_inx = NaN;
    if strcmp(source, 'stimulus')
        result.metadata.stim_inx = index;
        result.metadata.stim_time = center;
    elseif strcmp(source, 'events')
        result.metadata.event_inx = index;
    end
    result.metadata.rel_shift = center;
    result.metadata.selectedCenter = source;
end
