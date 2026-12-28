# Sound credits

All sound recordings in this folder are by **el_boss** on Freesound, from the “Chess Puzzle Blitz” set,
released under **CC0 1.0 (public domain)**:

| file | Freesound | used for |
|---|---|---|
| `slide.mp3` | [Piece Slide](https://freesound.org/people/el_boss/sounds/546118/) | selecting a piece |
| `place.mp3` | [Piece Placement](https://freesound.org/people/el_boss/sounds/546119/) | moving a piece |
| `capture.mp3` | [Piece Capture](https://freesound.org/people/el_boss/sounds/546120/) | captures / check |
| `boardstart.mp3` | [Board Start](https://freesound.org/people/el_boss/sounds/546121/) | new game |

They are embedded (base64) in `client.js` so the plugin needs no network at run time.
Win / lose / draw / promote / check use a few synthesized Web Audio notes on top.
