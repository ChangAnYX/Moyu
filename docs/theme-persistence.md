# User theme file

Moyu stores theme changes in `theme.json` under Qt's application configuration
directory (`QStandardPaths::AppConfigLocation`). The Appearance dialog shows the
exact path. The packaged `DesignKit/Theme.qml` is never edited at runtime.

The file contains the selected palette, a numeric corner radius, and explicit
overrides. Missing tokens fall back to the default palette. A minimal example is:

```json
{
  "schemaVersion": 2,
  "cornerRadius": 8,
  "themeId": "dark",
  "designKit": {
    "colors": { "blue": "#a7c7f5" },
    "metrics": { "fontScalePercent": 110 }
  },
  "app": {
    "colors": { "background": "#141619", "timelineEventSurface": "#2b3844" },
    "metrics": { "sectionSpacing": 12, "timelineRowHeight": 100 }
  }
}
```

`designKit` controls reusable component colors, dimensions, and motion. Its
token names are the properties of `DesignKit.Theme`. `app` controls Moyu-specific
page colors and layout metrics in `MoyuApp.AppTheme`. `cornerRadius` is an integer
from 0 to 32 and applies to both modules. Colors must be `#RRGGBB` or `#AARRGGBB`; metric
values must be integers within the supported bounds. Unknown or invalid token
values are ignored. An invalid JSON document or unsupported schema version is
left untouched and reported in the Appearance dialog.

UI changes take effect immediately and are written atomically after a short
debounce. Edit `theme.json` while Moyu is closed, then restart to reload it.
Version 1 theme files and legacy `Theme` settings are migrated automatically.
