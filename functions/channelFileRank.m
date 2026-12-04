function rank = channelFileRank()
%CHANNELFILERANK Inverse of channelFileOrder (file order <- session order).
%   channelFileOrder(i) is the raw file column shown at session position i.
%   To turn a session-ordered channel array into file order, index it with rank.

    global channelFileOrder
    n = numel(channelFileOrder);
    rank = 1:n;
    if n < 1
        return
    end
    valid = channelFileOrder >= 1 & channelFileOrder <= n;
    if all(valid) && numel(unique(channelFileOrder)) == n
        rank = zeros(1, n);
        rank(channelFileOrder) = 1:n;
    end
end
