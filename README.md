<p align="center">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/banner.png" alt="Sonner: toasts that spring, morph and stack. Material 3 Expressive, for Flutter." width="100%">
</p>

<p align="center">
  <a href="https://pub.dev/packages/sonner"><img src="https://img.shields.io/pub/v/sonner.svg" alt="pub version"></a>
  <a href="https://pub.dev/packages/sonner/score"><img src="https://img.shields.io/pub/points/sonner" alt="pub points"></a>
  <a href="https://pub.dev/packages/sonner/score"><img src="https://img.shields.io/pub/likes/sonner" alt="pub likes"></a>
  <a href="https://github.com/sarbagyastha/sonner/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-BSD--3--Clause-6750A4" alt="BSD 3-Clause license"></a>
</p>

**Beautiful toast notifications for Flutter, served warm.** 🍞

Sonner brings the stacking, swiping toasts of
[Sonner for React](https://github.com/emilkowalski/sonner) to Flutter, redesigned
with Material 3 Expressive shapes, springs and bounce. Use it for notifications,
messages and alerts, wherever a snackbar feels too plain.

<p align="center">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/sonner.gif" alt="Sonner toasts springing open, morphing from loading to success, stacking, and folding into the Sonner logo" width="640">
</p>

## 📦 Install

```sh
flutter pub add sonner
```

Sonner needs Flutter 3.47 or later, and an app built with
[`material_ui`](https://pub.dev/packages/material_ui). Apps that use
`package:flutter/material.dart` are not supported.

## 🚀 Quick start

Two steps: put a `Toaster` in your app's `builder`, then call `toast` from
anywhere.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:sonner/sonner.dart';

void main() => runApp(
  MaterialApp(
    builder: (context, child) => Toaster(child: child!),
    home: Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => toast.success('Changes saved'),
          child: const Text('Save'),
        ),
      ),
    ),
  ),
);
```

That's it, you're toasting! 🎉 Where to next?

| I want to… | Use this |
|---|---|
| Say that something worked, or didn't | [`toast.success`, `toast.error`](#-kinds-of-toast) |
| Offer an "Undo" | [`action`](#add-buttons) |
| Follow an upload or a request | [`toast.wait`](#-follow-a-future) |
| Change or close a toast later | [the returned id](#update-or-dismiss) |
| Match my brand | [`color`, `ToastStyle`, `ToasterThemeData`](#-theming) |
| Show my own widget | [`toast.custom`](#-custom-widgets) |
| Move toasts, or show more of them | [`position`, `maxVisible`](#-configuration) |
| Solve something specific | [Recipes](#-recipes) or the [FAQ](#-faq) |
| Check accessibility or speed | [Accessibility](#-accessibility), [Performance](#-performance) |
| Switch from Sonner for React | [the translation table](#-coming-from-sonner-for-react) |

## ✨ Features

**Expressive motion**

- 🌱 Toasts arrive as a small shape and spring open into a full surface
- 🎭 Each kind has its own Material shape and a short flourish on arrival
- 💡 Badges light up the surface, with a wave of color as a toast lands
- 🦋 Loaders morph into the result when a `Future` completes
- 🧲 Swiping tugs on neighbouring toasts until they let go

**Everything you expect from a toast**

- 🔘 Six kinds, action and cancel buttons, close button, descriptions
- 📚 Collapsed stack that spreads out on hover or tap
- 👋 Swipe to dismiss, with timers that pause while you hover or drag
- 📍 Six positions, several toasters, updates in place, history
- 🔢 Optional duplicate counting, countdown ring and haptics

**Yours to style**

- 🎨 Follows your app's colors, fonts and button themes with no setup
- 🖍️ One `color` derives a whole readable palette
- 🪄 A `ThemeExtension`, and overrides per toaster, per kind and per toast
- 🧸 Any widget as an icon, as content, or as the whole toast

**Solid underneath**

- 🪶 No `BuildContext` needed, and never blocks the app below
- ♿ Screen readers, keyboard, reduced motion, large text and right-to-left
- 🌍 Android, iOS, web, macOS, Windows and Linux, with only `material_ui` added

## 📱 Web demo

<p align="center">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/example.png" alt="The example app on three phones: the kinds of toast, styles in a dark theme, and the playground" width="100%">
</p>

Every feature has a card to tap, with its code one more tap away. The
**Playground** tab lets you tune a `Toaster` and copy the result.

**[Open the web demo](https://sarbagyastha.github.io/sonner/)** in your browser, or
run it yourself:

```sh
git clone https://github.com/sarbagyastha/sonner.git
cd sonner/example
flutter run
```

## 🍞 Kinds of toast

Six flavors, each with its own shape, color and little entrance.

<p align="center">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/kinds_light.png" alt="The six kinds of toast in a light theme" width="49%">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/kinds_dark.png" alt="The six kinds of toast in a dark theme" width="49%">
</p>

| Kind | Good for |
|---|---|
| 🔔 `toast` | Anything worth a mention |
| ✅ `toast.success` | It worked |
| 💡 `toast.info` | Good to know |
| ⚠️ `toast.warning` | Watch out |
| ❌ `toast.error` | It didn't work |
| ⏳ `toast.loading` | Hang on a moment |

```dart
toast('Event created');
toast.success('Changes saved', description: 'Everything is synced');
toast.info('Version 2.0 is out');
toast.warning('Storage almost full');
toast.error('Message not sent');
toast.loading('Connecting…');
```

### Add buttons

Add buttons with `action` and `cancel`:

```dart
toast(
  'Photo deleted',
  action: ToastAction(label: 'Undo', onPressed: () => toast('Restored')),
);
```

### Make it tappable

Make the whole toast tappable with `onTap`. Tapping also closes it:

```dart
toast('New message', description: 'Ana: Dinner at 7?', onTap: openChat);
```

### Update or dismiss

Every call returns an id. Use it to update or dismiss the toast:

```dart
final id = toast.loading('Connecting…');
toast.success('Connected', id: id);

toast.dismiss(id);
toast.dismissAll();
```

An update keeps whatever you leave out. Pass `replace: true` to start afresh, for
example to drop a button that no longer applies:

```dart
final id = toast.loading(
  'Connecting…',
  cancel: ToastAction(label: 'Cancel', onPressed: disconnect),
);
toast.success('Connected', id: id, replace: true);
```

### Invent your own

Add your own kinds with an extension, and they read like built-in ones:

```dart
extension AppToasts on Toast {
  Object promo(String title) => this(
    title,
    options: const ToastOptions(
      color: Colors.pink,
      icon: Icon(Icons.local_offer),
    ),
  );
}
```

## ⏳ Follow a Future

<p align="center">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/wait.gif" alt="A loading toast morphing into a success toast" width="480">
</p>

The star of the show. 🌟 `toast.wait` shows a loader, then turns the same toast into the result. It
returns the future's own value.

```dart
Future<String> upload() async => 'holiday.jpg';

Future<void> save() async {
  final name = await toast.wait(
    upload(),
    loading: 'Uploading photo…',
    success: (name) => ToastMessage('Photo uploaded', description: name),
    error: (error, stackTrace) => const ToastMessage('Upload failed'),
  );
  debugPrint(name);
}
```

If the future fails, awaiting `toast.wait` throws the original error. If you
don't await it, the toast is the only report and nothing is left unhandled.

Add `cancel` or `action` to show a button while it loads. Closing the toast
doesn't stop the future, so stop the work yourself in `onPressed`:

```dart
toast.wait(
  request.send(),
  loading: 'Uploading photo…',
  cancel: ToastAction(label: 'Cancel', onPressed: request.abort),
  success: (_) => const ToastMessage('Photo uploaded'),
);
```

Pass `progress`, a `ValueListenable<double>` from 0 to 1, for a wavy ring
that fills up around the loader.

## 🎨 Theming

Dress your toast. Or don't, it already matches your outfit. 👗

<p align="center">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/styles.png" alt="Toasts with rich colors, inverted colors, a seed color, a gradient, a heart shape and custom content" width="480">
</p>

Toasts use your app's `ColorScheme`, `TextTheme` and button themes, so they
match without any setup. Add `ToasterThemeData` to change them everywhere:

```dart
final theme = ThemeData(
  colorScheme: .fromSeed(seedColor: Colors.teal),
  extensions: [
    ToasterThemeData(
      style: const ToastStyle(radius: .circular(20)),
      successStyle: ToastStyle(badgeShapes: [MaterialShapes.heart]),
      motion: .standard,
    ),
  ],
);
```

Or style a single toast:

```dart
// Surface, text, badge and buttons all derive from one color.
toast('New message', color: Colors.purple);

// Set exact values. Anything left out is still inherited.
toast(
  'Level up!',
  style: const ToastStyle(
    backgroundColor: Color(0xFF1B1B3A),
    badgeColor: Colors.amber,
  ),
);
```

### Who wins?

Each field is resolved on its own. The first of these that sets it wins:

1. The toast's own arguments, then its `options`
2. `Toaster.typeOptions` for its kind
3. `Toaster.toastOptions`
4. `ToasterThemeData`: the kind's style, then `style` and `options`
5. Your app's `ThemeData`

Within one level, `style` wins over `color`, and `color` wins over `richColors`.

## 🧩 Custom widgets

Bring your own toppings: swap a part, add content, or replace the toast entirely:

```dart
toast('Ana sent a photo', icon: const CircleAvatar(child: Text('A')));

toast('Now playing', content: const LinearProgressIndicator(value: 0.4));

toast.custom(
  (context, handle) => Card(
    child: ListTile(
      title: const Text('Anything you like'),
      trailing: IconButton(
        tooltip: 'Close',
        onPressed: handle.dismiss,
        icon: const Icon(Icons.close),
      ),
    ),
  ),
);
```

Custom toasts keep the springs, stacking, swiping and timer. Pass
`surface: true` to put your widget on the standard surface. `handle` can also
`pause` and `resume` the timer.

Your widget is built under the `Toaster`, not under the screen that showed it.
It can't look up a `Navigator` or providers below the `Toaster`, so read those
before you call `toast`.

## 🔧 Configuration

Every knob there is. Open the one you need.

### Toaster

<details>
<summary>Where toasts appear, how they stack, and defaults for all of them</summary>

| Option | Default | What it does |
|---|---|---|
| `position` | bottom end, or bottom centre on narrow layouts | Where toasts appear |
| `maxVisible` | `3` | Toasts visible at once |
| `alwaysExpanded` | `false` | Keeps the stack spread out |
| `expandOnHover` | `true` | Spreads the stack on hover |
| `spacing` | `6` | Gap between expanded toasts |
| `width` | `356` | Toast width on wide layouts |
| `margin`, `compactMargin` | `24`, `16` | Space to the screen edges |
| `compactBreakpoint` | `600` | Below this width, toasts fill the screen |
| `stackPeek`, `stackScaleStep` | `12`, `0.05` | Shape of the collapsed stack |
| `swipeThreshold`, `swipeVelocity` | `45`, `300` | Distance or speed that dismisses |
| `groupDuplicates` | `false` | Counts repeats on the existing toast |
| `toastOptions`, `typeOptions` | none | Defaults for all toasts, or per kind |
| `icons` | built in | Icons per kind |
| `motion` | `.expressive` | How toasts move |
| `theme` | your app's | A different `ThemeData` for toasts |
| `badgeBuilder`, `contentBuilder` | none | Replace the badge, or the text |
| `shortcut` | `Alt+T` | Moves keyboard focus to the toasts |
| `avoidKeyboard` | `true` | Stays above the on-screen keyboard |
| `closeButtonLabel`, `loadingLabel` | localized, `'Loading'` | Labels for screen readers |
| `id`, `controller` | none | Target one toaster, or isolate its toasts |

</details>

### ToastOptions

<details>
<summary>How long a toast stays, and how it behaves</summary>

| Option | Default | What it does |
|---|---|---|
| `duration` | 4 seconds | How long the toast stays |
| `persist` | `false` | Stays until dismissed |
| `dismissible` | `true` | Whether the user can close it. Set it to `true` to allow swiping and a close button on loading toasts |
| `showCloseIcon` | `false` | Adds a close button |
| `richColors` | `false` | Colors the whole surface by kind |
| `invert` | `false` | Uses the inverse surface, as a snackbar does |
| `color` | none | Derives every color from one |
| `icon` | per kind | Replaces the icon |
| `showCountdown` | `false` | Draws the time left around the badge |
| `haptics` | `false` | Gives haptic feedback |
| `groupDuplicates` | the toaster's | Counts repeats of this toast |
| `pauseOnHover` | `true` | Pauses the timer while hovered |
| `swipeDirections` | nearest edges | Directions that dismiss; empty turns swiping off |
| `style` | inherited | Changes the look |

</details>

### ToastStyle

<details>
<summary>Colors, shapes, corners and text</summary>

| Fields | What they change |
|---|---|
| `backgroundColor`, `foregroundColor`, `descriptionColor` | Surface and text colors |
| `badgeColor`, `badgeForegroundColor`, `badgeSize` | The badge behind the icon |
| `badgeShapes` | The shapes the badge morphs through, resting on the last |
| `radius`, `connectedRadius` | Outer corners, and corners between toasts |
| `glow` | How strongly the badge lights the surface, from 0 to 1. Off by default when a type or a single toast sets `backgroundColor` |
| `side`, `elevation`, `shadowColor`, `padding` | The surface |
| `shadows` | Your own `BoxShadow`s, in place of `elevation` and `shadowColor` |
| `decoration` | A gradient or image, clipped to the surface |
| `titleTextStyle`, `descriptionTextStyle` | Text |
| `actionStyle`, `cancelStyle`, `closeStyle` | Buttons |

</details>

### ToastMotion

<details>
<summary>Entrances, bounce and springs</summary>

Start from `.expressive`, `.standard` or `.none`, then adjust with `copyWith`:

```dart
final motion = ToastMotion.expressive.copyWith(
  entrance: .slide,
  arrivals: {.error: .none},
  overshoot: 0.5,
);
```

| Option | Default | What it does |
|---|---|---|
| `entrance` | `.seed` | `.seed`, `.slide`, `.scale` or `.fade` |
| `arrivals` | per kind | `.pop`, `.shake`, `.rock`, `.pulse` or `.none` |
| `overshoot` | `1` | Bounciness, from 0 to 2 |
| `neighborPull` | `0.22` | How far neighbours follow a swipe |
| `morphShapes`, `morphOnPress`, `connectCorners`, `bloom` | `true` | Turn single effects off |
| `spatialSpring`, `fastSpatialSpring`, `effectsSpring` | Material's | The springs themselves |

</details>

## 📖 Recipes

**🔢 Count repeated toasts**

```dart
toast.success(
  'Added to cart',
  options: const ToastOptions(groupDuplicates: true),
);
```

**🕵️ Know why a toast closed**

```dart
toast('Draft deleted', onClosed: (reason) => debugPrint(reason.name));
```

The reason is `timeout`, `swipe`, `tap`, `closeButton`, `action`, `cancel` or
`dismiss`.

**📬 Send a toast to one of several toasters**

```dart
Widget panel(Widget child) => Toaster(id: 'panel', child: child);

void notifyPanel() => toast('Only in the panel', toasterId: 'panel');
```

**👀 Read what is showing**

```dart
final showing = ValueListenableBuilder(
  valueListenable: toast.listenable,
  builder: (context, toasts, child) => Text('${toasts.length} showing'),
);
```

**🧪 Test your app**

Clear toasts and their timers when a test ends:

```dart
void main() => tearDown(ToastController.instance.reset);
```

For full isolation, give a `Toaster` its own `ToastController` and show toasts
through `Toast(controller)`.

## ♿ Accessibility

- Toasts are announced to screen readers, and errors interrupt
- With a screen reader on, toasts you can tap or that have buttons don't time out
- `Alt+T` moves focus to the toasts and `Escape` returns it
- When the system asks for reduced motion, toasts only fade
- Generated colors are tested for a text contrast of at least 4.5:1
- Large text and right-to-left layouts are supported

<p align="center">
  <img src="https://raw.githubusercontent.com/sarbagyastha/sonner/main/doc/images/rtl.png" alt="Toasts in a right-to-left Arabic layout" width="480">
</p>

## ⚡ Performance

Movement only repaints: toasts are not rebuilt or laid out as they spring
around, your app never rebuilds because of a toast, and nothing runs once
toasts are at rest.

Measured in profile mode on an Apple M5 Pro at 120 Hz, where a frame has
8.33 ms:

| Scenario | Build, average / p99 | Raster, average / p99 |
|---|---|---|
| Toasts arriving | 0.40 / 1.28 ms | 1.45 / 2.74 ms |
| `toast.wait` morph | 0.29 / 0.64 ms | 1.23 / 1.98 ms |
| Expanding and collapsing | 0.27 / 0.78 ms | 1.46 / 2.75 ms |
| Swiping | 0.22 / 0.66 ms | 1.42 / 1.97 ms |
| 30 toasts in a burst | 0.45 / 2.07 ms | 1.54 / 2.72 ms |

One of these 2,765 frames went over budget. This is a fast computer, so expect
higher numbers on phones. To measure your own device, run the
[benchmark](https://github.com/sarbagyastha/sonner/blob/main/example/integration_test/performance_test.dart).

## 🧳 Coming from Sonner for React

Welcome! 👋 Most of it will feel familiar.

<details>
<summary>React to Flutter, side by side</summary>

| React | Flutter |
|---|---|
| `toast.promise(promise, …)` | `toast.wait(future, …)` |
| `toast.message('Hi')` | `toast('Hi')` |
| `toast.dismiss()` | `toast.dismissAll()` |
| `toast.getToasts()`, `toast.getHistory()` | `toast.active`, `toast.history` |
| `useSonner()` | `toast.listenable` |
| `onDismiss`, `onAutoClose` | `onClosed` |
| `action.onClick` | `ToastAction.onPressed` |
| `event.preventDefault()` in an action | `dismissOnPressed: false` |
| `duration: Infinity` | `persist: true` |
| `closeButton` | `showCloseIcon` |
| `visibleToasts`, `expand`, `gap` | `maxVisible`, `alwaysExpanded`, `spacing` |
| `offset`, `mobileOffset` | `margin`, `compactMargin` |
| `position="bottom-right"` | `position: .bottomEnd` |
| `hotkey` | `shortcut` |
| `theme="dark"` | follows your app, or `theme: ThemeData.dark()` |
| `className`, `unstyled` | `ToastStyle`, `toast.custom` |

</details>

## 🙋 FAQ

**Why isn't my toast showing?**
There must be a `Toaster` above your pages, usually in `MaterialApp.builder`.
Toasts shown before it exists wait for it. If you pass a `toasterId`, a
`Toaster` with that `id` must exist.

**Do toasts stay above dialogs and new pages?**
Yes, as long as the `Toaster` is in `MaterialApp.builder`. Native platform views
can still cover them.

**A slider in my toast fights with swiping. What can I do?**
Set `swipeDirections: {}` for that toast, or allow only `{.down}`.

**Can I use it with `package:flutter/material.dart`?**
No. Sonner supports [`material_ui`](https://pub.dev/packages/material_ui) apps
only. Import `package:material_ui/material_ui.dart` for your `MaterialApp` and
theme instead.

## 🤝 Contributing

Found a burnt edge? 🔥 Issues and pull requests are welcome on
[GitHub](https://github.com/sarbagyastha/sonner).

The images here are rendered from the package by `tool/render_images.sh`. The
example app's icons come from `tool/render_icons.dart`, and its screenshot from
`example/tool/render_screenshots.dart`; run both with `flutter test`.

## 💜 Credits

Inspired by [Sonner](https://github.com/emilkowalski/sonner) by
[Emil Kowalski](https://emilkowal.ski). This is an independent package and not
affiliated with the original.
