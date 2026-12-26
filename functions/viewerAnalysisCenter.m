function [center, source, index] = viewerAnalysisCenter()
    global selectedCenter stims stim_inx stims_exist events event_inx events_exist chosen_time_interval

    source = selectedCenter;
    index = 1;
    center = chosen_time_interval(1);

    switch selectedCenter
        case 'stimulus'
            index = min(max(stim_inx, 1), numel(stims));
            center = stims(index);
        case 'events'
            index = min(max(event_inx, 1), numel(events));
            center = events(index);
        otherwise
            source = 'continuous';
            if isscalar(stims_exist) && stims_exist && ~isempty(stims)
                source = 'stimulus';
                index = min(max(stim_inx, 1), numel(stims));
                center = stims(index);
            elseif isscalar(events_exist) && events_exist && ~isempty(events)
                source = 'events';
                index = min(max(event_inx, 1), numel(events));
                center = events(index);
            end
    end
end
