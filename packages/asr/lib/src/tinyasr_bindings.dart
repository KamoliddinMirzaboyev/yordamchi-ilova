import 'dart:ffi';

import 'package:ffi/ffi.dart';

/// Hand-written bindings for TinyASR's C API (include/tinyasr.h).
/// Only the functions the app uses; the header is small and stable (API version 9).
class TinyAsrBindings {
  TinyAsrBindings(DynamicLibrary lib)
    : version = lib.lookupFunction<Uint32 Function(), int Function()>(
        'tinyasr_version',
      ),
      load = lib
          .lookupFunction<
            Pointer<Void> Function(
              Pointer<Uint8>,
              Size,
              Pointer<Uint8>,
              Size,
              Pointer<Utf8>,
              Size,
            ),
            Pointer<Void> Function(
              Pointer<Uint8>,
              int,
              Pointer<Uint8>,
              int,
              Pointer<Utf8>,
              int,
            )
          >('tinyasr_load'),
      free = lib
          .lookupFunction<
            Void Function(Pointer<Void>),
            void Function(Pointer<Void>)
          >('tinyasr_free'),
      chunkMs = lib
          .lookupFunction<
            Uint32 Function(Pointer<Void>),
            int Function(Pointer<Void>)
          >('tinyasr_chunk_ms'),
      langCount = lib
          .lookupFunction<
            Uint32 Function(Pointer<Void>),
            int Function(Pointer<Void>)
          >('tinyasr_lang_count'),
      lang = lib
          .lookupFunction<
            Pointer<Utf8> Function(Pointer<Void>, Uint32),
            Pointer<Utf8> Function(Pointer<Void>, int)
          >('tinyasr_lang'),
      setThreads = lib
          .lookupFunction<
            Void Function(Pointer<Void>, Uint32),
            void Function(Pointer<Void>, int)
          >('tinyasr_set_threads'),
      sessionNew = lib
          .lookupFunction<
            Pointer<Void> Function(
              Pointer<Void>,
              Pointer<Utf8>,
              Pointer<Utf8>,
              Pointer<Void>,
              Uint32,
              Int32,
            ),
            Pointer<Void> Function(
              Pointer<Void>,
              Pointer<Utf8>,
              Pointer<Utf8>,
              Pointer<Void>,
              int,
              int,
            )
          >('tinyasr_session_new'),
      sessionPush = lib
          .lookupFunction<
            Pointer<Utf8> Function(Pointer<Void>, Pointer<Float>, Size),
            Pointer<Utf8> Function(Pointer<Void>, Pointer<Float>, int)
          >('tinyasr_session_push'),
      sessionFinish = lib
          .lookupFunction<
            Pointer<Utf8> Function(Pointer<Void>),
            Pointer<Utf8> Function(Pointer<Void>)
          >('tinyasr_session_finish'),
      sessionFree = lib
          .lookupFunction<
            Void Function(Pointer<Void>),
            void Function(Pointer<Void>)
          >('tinyasr_session_free');

  final int Function() version;
  final Pointer<Void> Function(
    Pointer<Uint8>,
    int,
    Pointer<Uint8>,
    int,
    Pointer<Utf8>,
    int,
  )
  load;
  final void Function(Pointer<Void>) free;
  final int Function(Pointer<Void>) chunkMs;
  final int Function(Pointer<Void>) langCount;
  final Pointer<Utf8> Function(Pointer<Void>, int) lang;
  final void Function(Pointer<Void>, int) setThreads;
  final Pointer<Void> Function(
    Pointer<Void>,
    Pointer<Utf8>,
    Pointer<Utf8>,
    Pointer<Void>,
    int,
    int,
  )
  sessionNew;
  final Pointer<Utf8> Function(Pointer<Void>, Pointer<Float>, int) sessionPush;
  final Pointer<Utf8> Function(Pointer<Void>) sessionFinish;
  final void Function(Pointer<Void>) sessionFree;
}
