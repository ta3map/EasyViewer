function fileIdx = sessionToFileChannel(sessionIdx)
%SESSIONTOFILECHANNEL Map session channel indices to raw file columns.
%   Preserves the shape of the input and leaves invalid/NaN entries untouched.

    global channelFileOrder
    fileIdx = sessionIdx;
    n = numel(channelFileOrder);
    if n < 1 || isempty(sessionIdx)
        return
    end
    mask = isfinite(sessionIdx) & sessionIdx >= 1 & sessionIdx <= n;
    if ~any(mask(:))
        return
    end
    mapped = sessionIdx;
    mapped(mask) = channelFileOrder(round(sessionIdx(mask)));
    fileIdx = reshape(mapped, size(sessionIdx));
end
