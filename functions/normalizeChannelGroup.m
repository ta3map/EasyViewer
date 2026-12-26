function channelGroup = normalizeChannelGroup(raw, numChannels)
    channelGroup = repmat({''}, 1, numChannels);
    if isempty(raw)
        return
    end
    raw = raw(:);
    n = min(numel(raw), numChannels);
    for i = 1:n
        channelGroup{i} = strtrim(char(string(raw{i})));
    end
end
