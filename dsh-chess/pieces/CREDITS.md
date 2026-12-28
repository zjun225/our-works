# 3D piece image credits

`pieces/*.webp` are the **Metal** 3D Staunton piece set from lichess
(`lichess-org/lila`, `public/images/staunton/piece/Metal`), rendered by **James Clarke**
(<https://github.com/clarkerubber/Staunton-Pieces>) and released under the **MIT License**
(see <https://github.com/clarkerubber/Staunton-Pieces/blob/master/LICENSE> and lichess's `COPYING.md`,
which lists `public/images/staunton` as MIT).

Changes: resized to 190 px wide and re-encoded as WebP; embedded (base64) in `client.js`.
`*-Flipped.webp` (bishops and knights only) are used when the board is flipped.
Earlier we used the **Wood** set (black pieces there were wood-brown); swapped to Metal so the black side
is dark steel.

Other lichess 3D sets that can be swapped in the same way: Wood, ModernWood, Staunton, ModernJade, Glass,
RedVBlue, Basic, Trimmed, CubesAndPi (AGPL), Experimental.

If you swap sets, replace `pieces/*.webp` and re-embed; the client expects keys like `wK`, `bQ`, `wNf`, `bBf`.
