# Preview screenshots

The screenshots under `docs/screenshots/` are real renders of the Flutter UI
running against the deterministic `FakeRootBackend` in `test/support/`. All
device data in them is demo data — no physical phone was read.

They are intentionally **not** part of the default `flutter test` run.

## Regenerate

1. Download the two open-source Noto variable fonts (SIL OFL):

   ```bash
   mkdir -p tool/screenshots/fonts
   curl -L -o tool/screenshots/fonts/NotoSansSC-VF.ttf \
     'https://raw.githubusercontent.com/google/fonts/main/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf'
   curl -L -o tool/screenshots/fonts/NotoSansMono-VF.ttf \
     'https://raw.githubusercontent.com/google/fonts/main/ofl/notosansmono/NotoSansMono%5Bwdth%2Cwght%5D.ttf'
   ```

   For local convenience the test also looks in `../.toolchain/fonts/` and
   `.toolchain/fonts/`.

2. Run the preview test:

   ```bash
   flutter test tool/screenshots/screenshot_test.dart
   ```

3. The `docs/screenshots/*.png` files are rewritten. The test uses a
   390 × 844 logical viewport at 2× pixel ratio, a simulated 28 dp status bar
   and 20 dp gesture inset, light and dark system themes, and the app's real
   animation widgets (Reveal, glass sheen, live CPU ring/sparkline).

The screenshots cover the root-request screen, all five tabs, kernel-config
search, partition details, a completed backup and dark-mode variants.
