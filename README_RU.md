# Easy Viewer

[English](README.md) | [Русский](README_RU.md)

Easy Viewer — программа MATLAB для просмотра электрофизиологических записей, навигации по стимулам и событиям и измерения вызванных ответов.

Запуск:

```matlab
SignalViewer
```

или сразу с файлом:

```matlab
SignalViewer('path/to/recording.mat')
```

## Главное окно

В окне четыре рабочие области:

- левая панель: **Overview** и **Response analysis**
- центр: многоканальный график или одноканальный график анализа
- правая панель: **Channels**, **Events**, **Stimuli** и **Measurements**
- нижняя панель: **Free navigation**, **Events** и **Stimuli**

![Overview](readme/01_overview.png)

Запись открывается через **File > Open...**. Недавние файлы собраны в **File > Open Recent**.

## Навигация

Нижние вкладки задают способ перемещения по записи.

- **Free navigation** двигает окно по времени. **Relative time** оставляет окно вокруг текущей опорной точки.
- **Events** и **Stimuli** переходят от одного элемента к следующему.
- **Before** и **After** задают видимое окно. **Units** переключает `s`, `ms` и `min`. **Fs** — частота обработки.

![Free navigation](readme/05_free_navigation.png)

Стрелки клавиатуры переходят к предыдущему или следующему окну, событию или стимулу.

## Каналы, события и стимулы

Вкладка **Channels** управляет видимостью, масштабом, цветом, толщиной линии, усреднением, CSD, фильтрацией и вычитанием базовой линии.

![Channels](readme/02_channels.png)

Вкладка **Stimuli** показывает времена стимулов. Кнопки **Add**, **Delete**, **Clear**, **Average**, **Load**, **Save**, **Shift** и **Auto** работают с текущей таблицей.

![Stimuli](readme/03_stimuli.png)

Вкладка **Events** показывает загруженные или найденные события. Файл `.ev` открывается через **File > Load events...** или кнопку **Load**.

![Events](readme/04_events.png)

**Option > Import events from stimuli...** создаёт события по пикам стимулов.

![Import events from stimuli](readme/17_import_stimuli.png)

## Слои отображения

На вкладке **Overview**:

- **Stimuli**, **Events**, **CSD** и **MUA** включают и выключают слои графика
- **CSD settings** и **MUA Settings** открывают соответствующие диалоги
- **Y parameters** задают расстояние между каналами и вертикальные пределы

![CSD view](readme/24_csd_view.png)

![CSD settings](readme/13_csd_settings.png)

![MUA settings](readme/14_mua_settings.png)

## Анализ ответа

**Analysis > Response analysis...** или левая вкладка **Response analysis** открывает рабочую область измерений.

Режим **Manual** выбирает канал, полярность, сглаживание, окна baseline и ответа, процент slope и источник. На графике видны текущий стимул или событие и отметки baseline, пика, onset и slope.

![Response analysis](readme/06_response_analysis.png)

Таблица **Measurements** хранит результаты. Текущие значения стоят над таблицей, средние — под ней.

- **Add** сохраняет текущее измерение
- **Measure all** измеряет все стимулы или события выбранного источника
- **Delete**, **Clear** и **Save...** правят или выгружают таблицу

![Measurements](readme/07_measurements.png)

Режим **Automatic** запускает детекцию событий и затем измеряет применённые события с теми же настройками.

![Automatic analysis](readme/08_analysis_automatic.png)

## Обработка и средние

- **Option > Filtering...** включает частотную фильтрацию и сглаживание
- **Option > Average subtraction...** вычитает среднее выбранных каналов
- **Option > Mean Events...** строит средние формы для событий или стимулов

![Filtering](readme/09_filtering.png)

![Average subtraction](readme/19_average_subtraction.png)

![Mean Events](readme/10_mean_events.png)

## Файлы

Easy Viewer открывает записи ZAV в формате `.mat`. Настройки каналов хранятся рядом с записью в `*_channelSettings.stn`. События хранятся в файлах `.ev`.

**File > Convert** импортирует записи ABF, Neuralynx и Open Ephys в ZAV.

## Лицензия

См. [LICENSE.md](LICENSE.md).
