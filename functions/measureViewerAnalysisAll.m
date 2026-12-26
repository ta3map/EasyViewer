function results = measureViewerAnalysisAll(source)
    global stims events

    centers = stims;
    if strcmp(source, 'events')
        centers = events;
    end
    opts = viewerAnalysisOpts(centers(1), source);
    opts.centers = centers(:);
    results = autoMeasureSlopeRanges(opts);
    for i = 1:numel(results)
        results(i).metadata.rel_shift = centers(i);
        results(i).metadata.selectedCenter = source;
        results(i).metadata.stim_inx = NaN;
        results(i).metadata.event_inx = NaN;
        results(i).metadata.stim_time = NaN;
        if strcmp(source, 'stimulus')
            results(i).metadata.stim_inx = i;
            results(i).metadata.stim_time = centers(i);
        else
            results(i).metadata.event_inx = i;
        end
    end
end
