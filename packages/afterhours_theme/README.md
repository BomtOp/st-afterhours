# afterhours_theme

The master brief's design system for Flutter. Screens style themselves only
through this package.

- **Tokens** (`AhColors`, `AhSpace`, `AhRadius`, `AhShadows`,
  `AhMotion`): midnight surfaces #0B1018 / #111A27 / #172333, cyan #52E5E0,
  lime #B6F36B, text #F4F7FA / #96A5B5. 4-point spacing, one radius scale.
  The only gradient is cyan to lime, for the signature moment and progress.
- **Type** (`AhText`): Space Grotesk display, Inter body, tabular figures
  for every number. Fonts are bundled (OFL), so nothing downloads on demo day.
- **Theme** (`buildAhTheme()`): dark Material theme so stray Material
  widgets still match.
- **Components**: `AhButton` (spring press, haptics, disabled while its
  request runs), `AhCard`, `GlassPanel`, `AhPill`, `MetricRow`,
  `SectionHeader`, `ScoreRing`, `ScoreBar`, `RollingNumber` (₹ with Indian
  grouping), `AhSkeleton`, empty / error / success states, `AhAsyncView`
  (loading, error with retry, empty, data), and `AhTabShell` (the five-tab
  Home / Explore / Rides / Wallet / Profile bar).
- **Reduced motion**: every animation checks `AhMotion.reduced` and jumps
  to its end state.

Preview: `test/goldens/gallery.png`. Regenerate with
`flutter test --update-goldens`.
