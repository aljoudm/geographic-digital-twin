# Changelog

Ours, not in the MathWorks guide. The format follows "Keep a Changelog"; versions follow semantic versioning
(a change of a function name or of a result field is a major change once the version is 1.0.0 or higher).
Versions and release dates are added by the owners when a release is made.

## Unreleased

### Added
- `Contrast="strong"` and `ContrastLimits=[lo hi]` for `sitetwin.addImagery` and `sitetwin.imagery`: a display step that stretches the
  luminance of the picture between its 1st and 99th percentile and keeps the colour ratios. The default `"natural"` gives the same picture as before.
  The credit line says "Contrast enhanced for display." and `site.imagery.contrast` stores the mode, the limits and the share of limited pixels.
- Checklist of the MathWorks toolbox guide (`docs/BEST_PRACTICES.md`) and the plan for the folder structure (`docs/PLAN_STRUCTURE.md`).

### Changed
- Nothing that changes a result. The numbers in `NUMBERS.md` were recomputed and are the same.
