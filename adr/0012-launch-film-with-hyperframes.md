# 0012: Make the launch film with HyperFrames

- **Status:** Accepted. The rule about real footage is a project default, open to change.
- **Date:** 30 December 2026
- **Decided by:** Owner (HyperFrames); project (real footage in the final cut)

## Context

The README and website open with a short film, as transfuse's README does. The project had first proposed [Bloodshot](https://github.com/anomalyco/bloodshot), a film studio written in Blood. The owner chose [HyperFrames](https://github.com/heygen-com/hyperframes) instead. No reason was recorded.

HyperFrames turns HTML, CSS and JavaScript into video, frame by frame.

## Decision

Make the film with HyperFrames and keep its source in `film/`. The finished video and its poster go in `docs/media/`, where the website and README expect them.

An early cut may use drawings of the app. The final cut uses frames made by the real app ([0013](0013-pictures-rendered-by-the-app.md)).

A preview with a drawn app is in draft pull request [#7](https://github.com/bharathvaj-ganesan/bloodnote/pull/7), with records of its own from 0040 on.

## Options considered

- **Bloodshot:** the same language as the app. It is at 0.1.0 and targets Blood 0.0.23, not our 0.0.25, so it might have needed a second toolchain.
- **A screen recording cut in a video editor:** quick, but hard to repeat after the app changes, and recording wasn't possible on the build Mac.

## Consequences

- The film is text in the repository, so it can be reviewed and rendered again.
- It needs Node.js and HyperFrames' own tools, which nothing else in the project uses, and a network connection while building.
- HyperFrames is a separate project that changes quickly. The version used should be written down, or a later render may look different.
- Its agent instructions include a usage note sent to its maker. The project skips that.
- The final cut has to wait for frames from the app. If the interface changes afterwards, the film is out of date until somebody renders it again.
- Video files stay in Git's history for good, so each new cut makes the repository larger.
