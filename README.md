# Easy Viewer

[English](README.md) | [Русский](README_RU.md)

Easy Viewer is a MATLAB application for viewing electrophysiological recordings, finding events, measuring responses, and building average waveforms.

Start the program with:

```matlab
SignalViewer
```

or open a file directly:

```matlab
SignalViewer('path/to/recording.mat')
```

## Open a recording and look at the traces

Open **File > Open...** and choose a ZAV `.mat` file. Recent files are listed under **File > Open Recent**. After the file loads, the plot shows the channels, and the right panel shows the current stimuli or events.

![Main window after opening a recording](readme/01_overview.png)

The left panel switches **Overview** and **Response analysis**. The center is the plot. The right panel holds **Channels**, **Events**, **Stimuli**, and **Measurements**. The bottom panel moves through the recording.

## Move to the needed time, event, or stimulus

To inspect another part of the recording, open **Free navigation** and drag the slider. **Relative time** keeps the window around the current point. **Before** and **After** set how much time is visible. **Units** switches `s`, `ms`, and `min`. **Fs** is the processing sample rate.

![Free navigation slider](readme/05_free_navigation_slider.png)

To jump from one stimulus or event to the next, open the **Events** or **Stimuli** tab at the bottom, or use the arrow keys.

## Show, hide, or rescale channels

Open the **Channels** tab on the right. Turn **Enabled** off for traces you do not need. Change **Scale**, **Color**, and **Line Width** for the remaining channels. The same table also marks averaging, CSD, filtering, and baseline subtraction.

![Channels tab and channel table](readme/02_channels.png)

After you change the table, the plot updates to the selected channels and scales.

## Check or edit stimulus times

Open the **Stimuli** tab. The table lists stimulus times. Use **Add**, **Delete**, **Clear**, **Load**, **Save**, **Shift**, and **Auto** to edit the list. **Average** builds the mean stimulus waveform.

![Stimuli tab and stimulus table](readme/03_stimuli.png)

Select a row to center the plot on that stimulus.

## Load events or inspect detected events

Open the **Events** tab. Load an `.ev` file with **Load** or **File > Load events...**. The table shows time, comment, amplitude, and channel. Select a row to center the plot on that event. **Average** builds the mean event waveform.

![Events tab and event table](readme/04_events.png)

If the recording has no events yet, detect them first.

## Detect events in the recording

Open **Analysis > Autodetection...**. Set **Mode** to **Negative** or **Positive**, choose the channel, and set **Threshold**, **Amplitude at least**, and **Baseline before event**. Press **Refresh** and check the preview: the found events are marked on the trace. Press **Apply** to write them to the **Events** table.

![Auto Event Detection with found events](readme/11_autodetect.png)

After Apply, the events appear in the **Events** table and on the plot.

## Show the CSD map

Go to the stimulus. To see the current source density of the response, turn on **CSD** in the left **Overview** panel. The map is drawn under the traces.

![CSD view](readme/24_csd_view_v3.png)

If the map needs other channels, contrast, or smoothing, open **CSD settings**, mark the channels, set **Contrast Coef** and **Smooth Coef**, then press **Apply**.

![CSD Displaying Settings](readme/13_csd_settings.png)

CSD needs at least four consecutive channels.

## Show MUA on the plot

Go to the stimulus. To overlay the multiunit activity of the response, turn on **MUA** in the left **Overview** panel. The layer is drawn under the traces.

![MUA view](readme/26_mua_view.png)

If the overlay needs another threshold, render mode, or color, open **MUA Settings**, enable **Show MUA**, set **MUA coef**, **Render mode**, **Bin size**, **Mask alpha**, and color, then press **Apply**.

![MUA Settings](readme/14_mua_settings.png)

The MUA layer appears when the recording contains spike data.

## Measure an evoked response

Open **Response analysis**. In **Manual**, choose the channel, set **Source** to **Stimuli**, set **Polarity** to **Negative** for a downward response, and set the baseline and response windows. The plot shows the current stimulus with baseline, peak, onset, and slope marks. The **Measurements** tab on the right stores the results: **Add** saves the current measurement, **Measure all** measures every stimulus, and **Save...** exports the table. Current values are above the table, averages below it.

![Measure a stimulus response and store it](readme/06_measure_stimulus_response_v2.png)

When the marks sit on the stimulus response, press **Add** or **Measure all**, then **Save...**.

## Detect events and measure them in one pass

Open **Response analysis** and switch to **Automatic**. Press **Detect events...**, check the detector preview, apply the events, and the same measurement settings are used for the applied events.

![Automatic response analysis](readme/08_analysis_automatic.png)

The results go to the **Measurements** table.

## Filter or smooth the traces

Open **Option > Filtering...**. Mark the channels, set filter type, frequencies, order, and smoothing. Press **Check Filtration** to compare the spectrum, then **Apply**.

## Subtract the average of selected channels

Open **Option > Average subtraction...**. Enable the channels whose mean should be removed, then press **Apply**.

## Build a mean event or stimulus waveform

Open **Option > Mean Events...**, or press **Average** on the **Events** or **Stimuli** tab. Choose the source, optional **CSD** or **MUA**, the index range, and the mean window. Press **Calculate**.

![Mean Parameters](readme/10_mean_events.png)

The result window shows the average traces for the selected events or stimuli.

![Mean event waveforms](readme/25_mean_events_result.png)

Use **LFP gap** and **Profile** in that window if you need a different channel spacing or a profile slice.

## Convert a recording or keep the results

**File > Convert** imports ABF, Neuralynx, and Open Ephys recordings into ZAV. Channel settings are stored next to the recording as `*_channelSettings.stn`. Events are stored as `.ev` files.

## License

See [LICENSE.md](LICENSE.md).
