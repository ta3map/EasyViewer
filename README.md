# Easy Viewer

[English](README.md) | [Русский](README_RU.md)

Easy Viewer is a MATLAB application for viewing electrophysiological recordings, navigating stimuli and events, and measuring evoked responses.

Start the program with:

```matlab
SignalViewer
```

or open a file directly:

```matlab
SignalViewer('path/to/recording.mat')
```

## Main window

The viewer has four working areas:

- left panel: **Overview** and **Response analysis**
- center: multichannel plot, or a single-channel analysis plot
- right panel: **Channels**, **Events**, **Stimuli**, and **Measurements**
- bottom panel: **Free navigation**, **Events**, and **Stimuli**

![Overview](readme/01_overview.png)

Open a recording with **File > Open...**. Recent files are listed under **File > Open Recent**.

## Navigation

Use the bottom tabs to move through the recording.

- **Free navigation** moves by time. **Relative time** keeps the window around the current reference point.
- **Events** and **Stimuli** jump from one item to the next.
- **Before** and **After** set the visible window. **Units** switches `s`, `ms`, and `min`. **Fs** is the processing sample rate.

![Free navigation](readme/05_free_navigation.png)

Arrow keys move to the previous or next window, event, or stimulus.

## Channels, events, and stimuli

The **Channels** tab controls visibility, scale, color, line width, averaging, CSD, filtering, and baseline subtraction.

![Channels](readme/02_channels.png)

The **Stimuli** tab lists stimulus times. **Add**, **Delete**, **Clear**, **Average**, **Load**, **Save**, **Shift**, and **Auto** work on the current table.

![Stimuli](readme/03_stimuli.png)

The **Events** tab lists detected or loaded events. Load an `.ev` file with **File > Load events...** or the **Load** button.

![Events](readme/04_events.png)

**Option > Import events from stimuli...** creates events from stimulus peaks.

![Import events from stimuli](readme/17_import_stimuli.png)

## Display layers

On **Overview**:

- **Stimuli**, **Events**, **CSD**, and **MUA** turn plot layers on or off
- **CSD settings** and **MUA Settings** open the corresponding dialogs
- **Y parameters** set channel spacing and vertical limits

![CSD view](readme/24_csd_view.png)

![CSD settings](readme/13_csd_settings.png)

![MUA settings](readme/14_mua_settings.png)

## Response analysis

**Analysis > Response analysis...** or the left **Response analysis** tab opens the measurement workspace.

**Manual** mode selects the channel, polarity, smoothing, baseline and response windows, slope percent, and source. The plot shows the current stimulus or event with baseline, peak, onset, and slope marks.

![Response analysis](readme/06_response_analysis.png)

The **Measurements** table stores results. Current values appear above the table, averages below it.

- **Add** stores the current measurement
- **Measure all** measures every stimulus or event from the selected source
- **Delete**, **Clear**, and **Save...** edit or export the table

![Measurements](readme/07_measurements.png)

**Automatic** runs event detection and then measures the applied events with the same settings.

![Automatic analysis](readme/08_analysis_automatic.png)

## Processing and averages

- **Option > Filtering...** applies frequency filtering and smoothing
- **Option > Average subtraction...** subtracts the mean of selected channels
- **Option > Mean Events...** builds average waveforms for events or stimuli

![Filtering](readme/09_filtering.png)

![Average subtraction](readme/19_average_subtraction.png)

![Mean Events](readme/10_mean_events.png)

## Files

Easy Viewer opens ZAV `.mat` recordings. Channel settings are stored next to the recording as `*_channelSettings.stn`. Events are stored as `.ev` files.

**File > Convert** imports ABF, Neuralynx, and Open Ephys recordings into ZAV.

## License

See [LICENSE.md](LICENSE.md).
