# Amblyo Reader

A vibe-coded Flutter app for dichoptic reading to support foveal fusion practice. The reading format is **RSVP** (Rapid Serial Visual Presentation)—one word at a time, fixed on screen—familiar from speed-reading apps; here it’s **dichoptic RSVP** with a **fusion anchor**: one letter per word is shown to both eyes so you can fuse while the rest of the word is split by color. Use [red/green](https://www.amazon.com/Amblyopia-Training-Rehabilitation-Glasses-Patients/dp/B0CJ7DKSQH/ref=sr_1_9?crid=3AS3U4B9T64F&dib=eyJ2IjoiMSJ9.4OEZICXiVaKMjqBbQHZF_HKjc6gxMwqlZn6ilJO5xOIty5FheiK9O6GM2S5YmRjH_y52f8RjNxmeFqkUSzf9147E6K7hUtECogMqndGQZMorhw2g2fE39IjmYFEknTtpFanwdxVEnLw5zdN_lch1hOg7vIKE0ASkiJx5RD4hxYzxIFwLt8c9vCZNpso8AItprWGYwgfTQG7f8vjSLKkwAq9nFc-mPfG6cSSu5qmxfFLOzUzgWmXJD-Xq-E0yeGu_TV5vs3EAMm3_F6H5ObVLeV4QQUw5-FyIMuUxaph-f3U.8ZNYA6bgPGcZGt7H5uTQ0cdOlc-Ip4G_h5zggQ5COwE&dib_tag=se&keywords=red+green+glasses&qid=1771200567&sprefix=red+green+glasses%2Caps%2C138&sr=8-9) or [red/cyan](https://www.amazon.com/dp/B0D4CFSFKZ?ref=ppx_yo2ov_dt_b_fed_asin_title) glasses. Includes an e-reader mode (paginated, TOC, tap-to-fusion) and EPUB support (very buggy).

## Features

- **Fusion mode**: One word at a time, anchor letter fixed on screen, red/green/cyan colors for each lens
- **Calibration**: Background (gray→white), lens colors (red/green/cyan), brightness and filter strength
- **E-reader**: Page view (content fits on screen), table of contents, tap sides to turn, tap a word to start fusion from there
- **EPUB**: Add books to the app; they appear in the library with samples
- **Settings**: E-reader text size, fusion WPM and font size (persisted)

## Getting started

- **Flutter**: [Install Flutter](https://docs.flutter.dev/get-started/install) then run `flutter pub get` and `flutter run`.
- **Android**: Enable USB debugging (or use Boox App Management → USB Debug Mode). Run `flutter run -d <device_id>`.
- **Calibrate** once (Settings → Calibrate) with your glasses on, then open a passage or EPUB and use fusion mode.

## License

Private / unlicensed unless you add one.
