# Обычное окно macOS для игры в Highball

Статус: режим добавлен в локальный `main` и проверен на Bloody Hell.

В **Game settings → Window mode** доступны **Game default**, **macOS window** и **macOS window with free cursor**. После смены режима нужно перезапустить игру и выбрать в ней оконный режим. Настройка действует на конкретный EXE, сохраняется в реестре бутылки и доступна на движке с поддержкой `nativeGameWindow`. По умолчанию остаётся режим игры.

Bloody Hell создаёт главное окно `UnityWndClass` со стилем `0x14ca0000`, без владельца и `WS_THICKFRAME`. До патча macOS видела `AXStandardWindow` без кнопки fullscreen, AeroSpace считал его диалогом. [Патч Wine](../experiments/native-macos/patches/native-game-window.patch) даёт подходящему окну стиль, который AppKit использует для системного fullscreen. Режим со свободным курсором отменяет удержание в оконном режиме. При полноэкранном режиме игра сама решает, захватывать ли курсор.

## Приёмка

- Bloody Hell через Play в Highball: AeroSpace `dialog → window`, рабочий стол `G`, macOS видит все три кнопки. Пользователь подтвердил полноэкранный режим и возврат, сворачивание, закрытие и свободный курсор.
- 2026-11-14, macOS 27.2, локальная сборка `fae3124`: Bloody Hell запущена через Play в Highball, переведена из Windowed в системный fullscreen зелёной кнопкой. В оверлее macOS Game Mode включён. В журнале `gamepolicyd`: `09:35:46 Game mode status is now on` и `09:35:55 Game mode status is now off`. На этом сценарии [upstream #338](https://github.com/gauthierpiarrette/highball/issues/338) не воспроизводится.
- Проверить следующую игру с обычной рамкой, переключение рабочих столов и возвращение управления после выхода из fullscreen. У окон без заголовка, закрытия и сворачивания поведение Wine пока штатное.
- Регрессию в реестре ловит `NativeGameWindowTests`. Тесты запуска Steam, Play Link и настройки окна: 35 прошли. Полный набор не запускался.

[Контекст эксперимента и сборки движка](../context.md).
