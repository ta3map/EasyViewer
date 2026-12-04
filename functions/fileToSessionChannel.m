function sessionIdx = fileToSessionChannel(fileIdx)
%FILETOSESSIONCHANNEL Map raw file columns to session channel positions.
%   Preserves the shape of the input and leaves invalid/NaN entries untouched.

    global channelFileOrder
    sessionIdx = fileIdx;
    n = numel(channelFileOrder);
    if n < 1 || isempty(fileIdx)
        return
    end
    rank = zeros(1, n);
    rank(channelFileOrder) = 1:n;
    mask = isfinite(fileIdx) & fileIdx >= 1 & fileIdx <= n;
    if ~any(mask(:))
        return
    end
    mapped = fileIdx;
    mapped(mask) = rank(round(fileIdx(mask)));
    sessionIdx = reshape(mapped, size(fileIdx));
end
