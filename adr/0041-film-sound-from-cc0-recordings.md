# 0041: The film's sound is cut from CC0 recordings

- Status: accepted
- Date: 2026-12-30
- Decided by: the film's author, within the brief's rule that sound is original or licensed for this use

## Context

The film needs music with hits on the beat and effects on visible actions, and its sources live in a public MIT repository. HyperFrames' music catalogue needs an account. Whoever builds the film can measure sound but not hear it.

## Decision

All music and effects come from recordings on Freesound marked CC0. The music is four versions of one 120 bpm loop by josefpres, cut on the beat: quiet before the card lands, with drums while the app works, muffled while the clock drains, open again at midnight. A heartbeat opens and closes the film. `film/tools/make-audio.sh` rebuilds every file, and `film/README.md` names each recording and author, though CC0 doesn't require it.

## Options considered

- **Music written in code.** Fully our own and exact on the beat, but nobody could judge by ear whether it was any good.
- **The effects bundled with HyperFrames.** Free to use in a film, but the Pixabay licence restricts passing the files on by themselves, which a public repository does.
- **A catalogue track after signing in.** Better known quality, but an account and further terms.

## Consequences

- Anyone may rebuild, change and share the film and its sound.
- The timing of the film is tied to 120 bpm; other music means moving every cut.
- The sources are Freesound's compressed previews, not the original files.
- The same loop may turn up elsewhere, and a CC0 mark is only as good as the uploader's word.
- The mix was measured (-14 LUFS) but still needs a person to listen to it.
