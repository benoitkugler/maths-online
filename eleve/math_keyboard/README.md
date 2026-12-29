# math_keyboard

`math_keyboard` is the app-specific Flutter math editor used by **eleve**. It provides a typeset math field and an integrated on-screen keyboard, with support for physical keyboard input.

## Features

- Editing through `MathField` and `MathFieldEditingController`.
- Configurable symbol, number, and function keyboard layouts.
- Physical keyboard input, including function shortcuts and editing keys.
- Autofocus and focus traversal between the field and keyboard.
- Portrait and landscape keyboard layouts.
- Hold-to-repeat and large-content support for accessible key interaction.
- Screen-reader labels for the field, keys, functions, and cursor context.
- French and English decimal display and announcements while retaining canonical TeX values.

## Usage

Import the package and provide the keyboard layouts to a `MathField`:

```dart
import 'package:math_keyboard/math_keyboard.dart';
import 'package:material_ui/material_ui.dart';

final symbolKeys = <BasicKeyboardButtonConfig>[
  const BasicKeyboardButtonConfig(
    label: 'x',
    value: '{x}',
    asTex: true,
  ),
];

final numberPageKeys = <List<KeyboardButtonConfig>>[
  [digitButtons[7], digitButtons[8], digitButtons[9]],
  [digitButtons[4], digitButtons[5], digitButtons[6]],
  [
    digitButtons[1],
    digitButtons[2],
    digitButtons[3],
    const BasicKeyboardButtonConfig(
      label: '.',
      value: '.',
      keyboardCharacters: ['.', ','],
    ),
    DeleteButtonConfig(),
  ],
  [
    const PageButtonConfig(),
    digitButtons[0],
    PreviousButtonConfig(),
    NextButtonConfig(),
    SubmitButtonConfig(),
  ],
];

final symbolPageKeys = <List<KeyboardButtonConfig>>[
  [
    const BasicKeyboardButtonConfig(
      label: r'\sqrt{\Box}',
      value: r'\sqrt',
      args: [.braces],
      asTex: true,
    ),
  ],
];

Widget buildMathField(MathFieldEditingController controller) {
  return MathField(
    controller: controller,
    autofocus: true,
    keyboardVariables: const ['x', 'y', 'z'],
    symbolKeys: symbolKeys,
    numberPageKeys: numberPageKeys,
    symbolPageKeys: symbolPageKeys,
    decoration: const InputDecoration(),
    onSubmitted: (value) {
      // value is canonical TeX with a dot decimal separator.
      print(value);
    },
  );
}
```

`BasicKeyboardButtonConfig` describes a key's label, inserted TeX, optional function arguments, and optional physical-key characters. The other configuration classes provide navigation, deletion, page switching, and submission keys. `digitButtons` contains the digit configurations from `0` through `9`.

The keyboard uses fixed internal appearance and screen-reader defaults. Applications customize the field through its controller, layout configuration, and `InputDecoration`, rather than through the removed theme, form-field, view-inset, or standalone parser APIs.

## Controller and values

Create and dispose a controller when the field is owned by the caller:

```dart
final controller = MathFieldEditingController();

// Later:
final tex = controller.currentEditingValue(placeholderWhenEmpty: false);
controller.dispose();
```

`currentEditingValue` temporarily removes the cursor and returns the canonical TeX representation. `updateTree` installs a programmatically constructed `TeXNode` tree and places the cursor at its end. There is no standalone raw-TeX parser in this package; eleve owns the conversion between its expression model and keyboard trees in `expression_texnode.dart`.

## Decimal separators

The app supports French and English locales:

- French displays and announces a decimal comma, such as `1,5`.
- English displays and announces a decimal point, such as `1.5`.
- Other locales fall back to the decimal point.

The value returned by `currentEditingValue` and passed to `onSubmitted` always uses the canonical dot (`1.5`), independently of the display locale. Physical keyboard input accepts both `.` and `,`.

## Dependencies

The package retains `flutter_math_fork` for typesetting, `holding_gesture` for hold-to-repeat, `large_content_viewer` for large-content key previews, and `material_ui` for the field and keyboard widgets. The custom key icon font is included in the package.
