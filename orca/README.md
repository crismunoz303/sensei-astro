# ORCA AstroLab

Native iPhone astrophotography processing app, developed for iPhone 16 Pro and
Seestar S30 Pro first. Offline-first and conventional/non-generative. Source
files are copied into app-managed storage; imports never overwrite originals.

## Alpha 0.1 scope

- Native SwiftUI app with a dark/red interface.
- Import and inspect finished still images: JPEG, PNG, HEIC and TIFF.
- Import and inspect original videos: MOV, MP4 and M4V.
- Report source dimensions, available bit-depth metadata, duration and file size.
- Deterministic Swift core with normalized cross-correlation translation
  registration, parabolic subpixel refinement, a basic frame sharpness
  diagnostic and weighted-mean integration for pre-registered frames.
- Automated core tests and unsigned iPhone IPA packaging through GitHub Actions.

## Separate processing pipelines

1. Original video/individual frames: future stages include timestamp-aware
   decoding, frame-quality ranking, adaptive local alignment, frame selection,
   local registration, rejection and integration.
2. Finished Seestar stacks: compatibility analysis, global/local registration,
   region-level quality checks and conservative integration.

The two pipelines must remain separate. Finished JPEG stacks are not treated as
original frames. Converting an 8-bit image to a higher-bit-depth container does
not restore discarded source information.

## Precision policy

The current translation registrar is an initial global prototype, not a
production lunar alignment engine. Its correlation score does not prove
physical feature correspondence. Adaptive local registration, rotation/scale
estimation, distortion constraints, residual maps, seam detection and strict
quality gates are not yet implemented. No universal pixel tolerance is claimed
until controlled ground-truth and real Seestar data validate it.

The first alpha exposes these limitations rather than presenting an unvalidated
stack as successful. Future alignment thresholds must be calibrated at source
resolution using known subpixel shifts, rotations, distortions, noise levels and
real lunar captures.

## Build

GitHub Actions runs the Swift tests, generates the Xcode project with XcodeGen,
builds an unsigned iPhone Release app on macOS and packages an IPA artifact.
The IPA must be signed by the user's own iOS signing workflow before
installation. CI success does not establish physical-device performance,
thermal behavior or installation success.

## Milestones

- Alpha 0.1: import, inspect and tested global translation core.
- Alpha 0.2: frame extraction and quality-ranked video sampling.
- Alpha 0.3: robust global registration with rotation and scale.
- Alpha 0.4: adaptive local alignment mesh and confidence maps.
- Alpha 0.5: separate video-frame and finished-stack integration pipelines.
- Alpha 0.6: rejection maps, seam/ghosting validation and source comparison.
- Alpha 0.7: traditional sharpening, denoise and export laboratory.
