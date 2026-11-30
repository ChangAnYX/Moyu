# User theme file

Moyu stores theme changes in `theme.json` under Qt's application configuration
directory (`QStandardPaths::AppConfigLocation`). The Appearance dialog shows the
exact path. The packaged `DesignKit/Theme.qml` is never edited at runtime.

The file contains only the selected presets and explicit overrides. Missing
tokens fall back to the selected preset. A minimal example is:

```json
{
  "schemaVersion": 1,
  "styleId": "soft",
  "themeId": "dark",
  "designKit": {
    "colors": { "blue": "#a7c7f5", "background": "#141619" },
    "metrics": { "controlRadius": 10, "fontScalePercent": 110 }
  },
  "app": {
    "colors": { "timelineEventSurface": "#2b3844" },
    "metrics": { "timelineRowHeight": 100 }
  }
}
```

`designKit` controls general-purpose UI colors, spacing, radii, dimensions, and
motion. Its token names are the properties of `DesignKit.Theme`. `app` controls
application-specific semantic styles, currently the event cards and relationship
timeline in `MoyuApp.AppTheme`. Colors must be `#RRGGBB` or `#AARRGGBB`; metric
values must be integers within the supported bounds. Unknown or invalid token
values are ignored. An invalid JSON document or unsupported schema version is
left untouched and reported in the Appearance dialog.

UI changes take effect immediately and are written atomically after a short
debounce. Edit `theme.json` while Moyu is closed, then restart to reload it.
Legacy `Theme` settings are imported once when no JSON file exists.
