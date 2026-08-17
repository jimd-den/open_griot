# GRIOT

A notebook that behaves like a terminal. You write raw text into a buffer,
then pipe that buffer through a language model on OpenRouter and get back a
list of atomic concepts you can work with.

```
┌─────────────────┐     ┌──────────────────────┐     ┌──────────────────────┐
│  SOURCE BUFFER  │ ──▶ │    API EXTRACTION    │ ──▶ │  EXTRACTED ATOMS     │
│ (raw text/note) │     │  (@vendor via API)   │     │  (structured list)   │
└─────────────────┘     └──────────────────────┘     └──────────────────────┘
     01:SOURCE               02:API PIPE                   [AST]
```

Stage `03:SCHEME` — an embedded Lisp REPL running over the extracted atoms —
is visible in the interface but not yet built. It is shown deliberately, so
the shape of the finished machine is legible from the first screen.

## Getting it running

```bash
flutter pub get
flutter run
```

Then tap **API KEY** on the home screen and paste a key from
[openrouter.ai](https://openrouter.ai/keys). Any model id from
`openrouter.ai/models` works; the default is `google/gemini-2.0-flash-001`.

The key is stored in this device's own preferences and is sent nowhere except
to OpenRouter.

The **SETTINGS** tab at the top holds the colour theme: ten built-in schemes
(GRIOT's own FAMICOM look, four single-hue phosphor terminals generated live
from the same colour engine, and five well-known "designer" palettes —
Solarized, Dracula, Nord, Gruvbox, Monokai), plus a hue slider that drives the
generator directly — drag it and the whole app repaints, live, in every
screen at once.

## How the code is arranged

The top level of `lib/` names what the app *is about*, not what the files
*are*. You can tell what this program does by reading the directory listing:

```
lib/
  note_keeping/    folders and buffers — the notebook
  llm_piping/      sending a buffer through a model, getting atoms back
  artifact_import/ filling a buffer from a text file on the device
  api_credentials/ the key and the model id
  theme_settings/  the colour scheme engine and the presets built from it
  terminal_ui/     the 1980s monochrome look, shared by every screen — now a
                   runtime-swappable theme rather than fixed constants
  foundation/      the few types every layer speaks: Result, Failure, UseCase
  app/             the composition root: wiring, navigation, the top-level
                   WORKSPACE / SETTINGS tab shell
```

Each of the five real features is cut into the same three layers, and the
dependencies only ever point inward:

| Layer | Holds | Knows about |
| --- | --- | --- |
| `domain/` | entities, the promises (repository interfaces), use cases | nothing outside itself |
| `data/` | on-disk and on-the-wire shapes, the implementations | the domain |
| `presentation/` | blocs and widgets | the domain |

Two rules make it work:

1. **Nothing in `domain/` imports Flutter, Dio or shared_preferences.** It is
   plain Dart describing the product. That is why the pipeline's rules can be
   tested against a three-line fake — see `test/`.
2. **Concrete choices are made in exactly one file**, `lib/app/injection.dart`.
   Swapping OpenRouter for another provider, or preferences for a real
   database, is a one-line change there.

### How a colour actually reaches the screen

`theme_settings/domain` describes a scheme as nine plain integers — it does
not import Flutter, so it cannot know what a `Color` is. Its colour engine
(`generate_scheme_from_hue.dart`) turns one hue into all nine, by hand-rolled
HSL math, with no `dart:ui` involved either. Only in `theme_settings/presentation`
does a scheme become a `terminal_ui/GriotScheme` — a Flutter `ThemeExtension`
carried inside `ThemeData` — which is what every widget in the app actually
reads via `context.scheme.danger`, `GriotType.entry(context)`, and so on.
Choosing a new scheme in the settings tab rebuilds that one `ThemeData` at
the root, which is why every screen repaints at once, live, without any
screen knowing a theme system exists.

## Reading the source

Every file opens with a short note explaining *why* it exists — what problem
it solves and what would go wrong without it. The code says what happens; the
comments say why anyone chose it. They are written to be readable by someone
who does not write software.

## Tests

```bash
flutter test
```

Thirty-four tests, all instant, in two kinds:

Unit tests, against fakes — no network, no key, no device:

- `atom_transcript_test.dart` — the parser that survives a chatty model.
- `run_extraction_pipeline_test.dart` — the rules about when a run may start.
- `artifact_import_test.dart` — cancelled pickers, empty files, huge files,
  and a file with a bad byte in it.
- `generate_scheme_from_hue_test.dart` — the colour engine: danger always
  stays alarm-red, white always stays white, every role gets steadily
  brighter, the same hue always regenerates the same scheme.

And two that drive the real app end to end, catching the mistakes that live
*between* the layers:

- `workspace_flow_test.dart` — create a folder, step into it, start a buffer,
  type into it, watch it autosave, read the conduit rack, and prove a saved
  key survives a round trip to storage.
- `theme_settings_flow_test.dart` — pick a preset and prove the *live widget
  tree's* theme actually changed (not just the cubit's state), switch tabs
  and back without losing it, close and reopen the app and prove it
  persisted, and drag the hue slider to prove the engine generates on
  contact.
