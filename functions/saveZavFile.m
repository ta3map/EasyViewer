function saveZavFile(filepath)
    % saveZavFile - сохраняет zav-файл с текущими глобальными переменными
    % filepath - полный путь к файлу для сохранения

    global spks lfp_file hd zavp chnlGrp lfpVar

    % Raw arrays stay in file order. Session-ordered arrays are converted
    % back to file order before writing to avoid double permutation on load.
    rank = channelFileRank();
    zavOut = struct();
    zavOut.spks = reorderChannelVector(spks, rank);
    zavOut.lfp = lfp_file.lfp;
    zavOut.hd = hd;
    zavOut.zavp = zavp;
    zavOut.chnlGrp = chnlGrp;
    zavOut.lfpVar = reorderChannelDim(lfpVar, rank);
    save(filepath, '-struct', 'zavOut', '-v7.3');
end
