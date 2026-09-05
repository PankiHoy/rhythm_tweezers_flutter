# Changelog

All notable changes to Rhythm Tweezers are documented here. Releases follow
[Semantic Versioning](https://semver.org/), with an independent monotonically
increasing Flutter build number after `+`.

## 0.1.0 - 2026-09-05

### Added

- Data-driven Rhythm Tweezers gameplay backed by packed C00/RIQ charts.
- Sample-accurate SoLoud scheduling for music, cues, and section sounds.
- Normal and curly hair interactions, judgement, scoring, pause/resume, and
  automatic lifecycle pausing.
- Sprite-based onion, hair, tweezers, reaction, and Remember-cover rendering.
- Feature-first MVVM architecture with domain, application, presentation, and
  infrastructure boundaries prepared for levels, library, and settings.
- Precomputed Remember-cover eligibility and performance-focused frame loop.
- Automated analysis and test workflow.

### Changed

- Reorganized the MVP into production-oriented feature modules with explicit
  dependency injection and narrow listener ownership.
- Tightened gameplay timing, visual placement, audio synchronization, and
  malformed-level validation.

