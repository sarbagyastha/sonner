## 0.1.3
**December 31, 2026**

- Show the `progress` of loading toasts as a Material 3 Expressive wavy ring
  around the loader, which barely showed it before

## 0.1.2
**December 30, 2026**

- Keep the default glow when `ToasterThemeData.style` sets `backgroundColor`

## 0.1.1
**December 30, 2026**

- Add `ToastStyle.shadows` to replace the default shadow with your own

## 0.1.0
**December 30, 2026**

First release.

- Default, success, info, warning, error, loading and custom toasts
- `toast.wait` to follow a `Future`, with optional buttons while it loads
- `onTap` to make a whole toast tappable
- Updates in place by id, merging or with `replace: true`
- Spring-driven stack with swipe to dismiss, hover to expand and six positions
- Material 3 Expressive shape morphing and arrival flourishes
- Surfaces lit by their badge, with a wave of color on arrival
- Theming inherited from the app, with `ToasterThemeData` and `ToastStyle`
- Optional duplicate counting, countdown ring and haptics
