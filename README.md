# Yordamchi

Offline Uzbek voice assistant for drivers (Flutter, Android).

Layout: `app/` (UI), `packages/{nlu,asr,llm,voice,actions}` (pub workspace), `native/` (Rust FFI, step 3).

```bash
flutter pub get
flutter analyze
for p in packages/*; do (cd $p && dart test); done
```

Licensing note: TinyASR is GPL-3.0, so the distributed app must be GPL-compatible unless the ASR engine is swapped.
