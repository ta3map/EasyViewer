function alignStimChannels()
    global stims stim_channels

    n = numel(stims);
    stim_channels = reshape(double(stim_channels), [], 1);
    keep = min(numel(stim_channels), n);
    aligned = zeros(n, 1);
    aligned(1:keep) = stim_channels(1:keep);
    stim_channels = aligned;
end
