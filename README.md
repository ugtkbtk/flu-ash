# Flu/ash

Flu/ash is a local-only RSVP reader for PDF documents on iOS 17+. The app ingests PDFs from the system share sheet or the Files picker, extracts text with PDFKit + NaturalLanguage, and presents one token at a time with YouTube-style controls.

## Features
- Library of imported PDFs with automatic cover thumbnails.
- Share extension and in-app picker import into an App Group inbox.
- RSVP player with ORP-highlighted words, punctuation pauses, and gestures:
  - Single tap: play / pause
  - Double tap left: rewind 5 tokens
  - Double tap right: skip 5 tokens
  - Long press: temporary speed boost
- Figure and equation tokens with adjustable dwell time per item.
- Optional AVSpeechSynthesizer read-aloud toggle during playback.
- iOS dictionary lookup via long-press context menu.
- Settings for default WPM, punctuation pauses, and figure/equation dwell defaults.

## Known Limitations
- Equation detection relies on simple heuristics (alignment and symbol frequency) and may misclassify complex layouts.
- Figure extraction currently snapshots entire pages. Precise image segmentation is a planned enhancement.
- Tokens are generated eagerly; very large PDFs may take a moment to parse on first open.
- Share extension silently ignores unsupported file types.

## Privacy
Flu/ash never sends data off-device. PDFs, reading progress, and user settings remain inside the app sandbox and shared App Group container to facilitate the share extension workflow.

## Build Requirements
- Xcode 15+
- iOS 17 SDK
- Swift 5.10+
- Enable the `group.app.fluash` App Group for both the app and share extension targets.
