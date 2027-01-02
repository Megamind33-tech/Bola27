# The Rocketbox men as footballers

Measured on 2 January 2027 on top of 0.73.0; later merged with 0.75.0, where the packing was run again. The numbers below are from before that merge. Everything here was drawn without a graphics chip, so **no frame rate on a phone is known**.

## What was there (audit)

| | near / middle / far triangles | pictures | verdict |
|---|---|---|---|
| Kit body (Sports_Male_03), one for everybody | 4,988 / 2,792 / 1,496 | 1024 colour, 1024 relief (the source has 2048) | angular outline, builds only scaled: **reshaped** |
| Keeper body | 7,721 / 4,151 / 1,947 | the same | the same, and the short sleeve stood out through the long one: **reshaped** |
| 24 heads m001 to m301 | 2,928 to 3,774 / 1,610 to 2,074 / 760 to 980 | 1024 colour, 512 relief each | good likeness: **kept**, made uneven |
| 16 heads n24 to n39 | 2,928 to 3,236 / 1,610 to 1,778 / 760 to 840 | 1024 colour, 512 relief each | **kept**, made uneven |
| 13 heads of hair | 186 to 772 | one sheet, 3072 x 2048 | **kept** |
| Street clothes m019, m022, m027 | 3,880 to 4,024 / 2,171 to 2,252 / 1,164 to 1,207 | 1024 each | **kept**, they only share the new cloth and light |

All use one skeleton of 68 joints, at most four weights to a corner. A face has four movements: blink, joy, grin, fierce. Rocketbox's specular pictures were not used at all. Fingernails were dyed like the shirt. No man has to be replaced.

## What changed

- **Bodies** (`training/art/athlete.py` makes `athlete.glb`): every surface rounded, then shoulders, chest, back, arms, thighs, knees and calves shaped. 10,500 / 4,200 / 1,700 triangles, keeper 12,500 / 5,000 / 2,000. Four more shapes beside the standard one (lean, strong, compact, tall), muscle by muscle, up to 6.9 mm from it; the old scaling is smaller.
- **Faces:** nose, jaw, brow, mouth and ears up to 2 mm uneven, his own for each man.
- **Skin and cloth** (`man.gdshader`): kit pictures at 2048. Gloss comes from the specular picture turned into roughness; nothing is metallic. Weave, ribbed socks, seams and pores are in the relief, and are only looked up when a man is large in the picture. White and yellow cloth keep their folds in the sun.
- **Kit:** round collar that lies on the neck, cuffs, hems with double stitching, nails in the colour of skin. The stripes over the shoulders are gone.
- **Skeleton, weights, movements, rules of play:** untouched.

## Pictures, before and after

![body](7_body.jpg)
![near](7_detail.jpg)
![face](7_face.jpg)
![running](7_run.jpg)
![dribbling](7_dribble.jpg)
![shooting](7_shot.jpg)
![a second man](0_body.jpg)
![his face](0_face.jpg)

Five builds, then keeper and street clothes (before above after):

![builds](shapes.jpg)

Left before, right after; the match camera in the stadium, and a court at night:

![play](play.jpg)

[Eight seconds of a match, before above after](match.mp4)

## Measurements

| | before | after |
|---|---|---|
| Triangles in a match picture, stadium | 120,000 | 121,000 |
| Draw calls | 111 | 111 |
| Memory for pictures | 156 MB | 164 MB |
| Memory for shapes | 63 MB | 72 MB |
| One picture drawn by the processor here, two runs | 311, 335 ms | 279, 277 ms (the gap is no larger than runs differ: no slower, not proven faster) |
| Making one man, all parts | 30 ms | 39 ms |
| Movement work for a man | not told apart | not told apart (`tools/cost.gd` gives the same 1150 us for everything here) |
| Worst stretch of cloth or skin | 13.8 cm | 10.3 cm |
| Worst squeeze | to 77 % | to 80 % |
| Men against the ground, stadium (an earlier state of the shader) | 73.3 | 75.2 |
| `tools/check.sh` | all pass | all pass |

Again with `tools/weigh.gd`, `tools/load.gd`, `tools/compare.gd`, `tools/shapes.gd` and `tools/check.sh`.

## Not done, or not good enough

- **From the match camera the difference is small.** Men are 50 to 100 dots tall there, in their far body. It shows in close views: celebrations, line-ups, menus, replays.
- **Faces** are still Rocketbox faces: no new scans, no new movements, no light passing through skin (the phone renderer has none; the shader only imitates it).
- **Movement** is as it was: motion capture that was already in the game. None was added.
- **Cloth** has no simulation, folds are in the relief.
- **Keeper:** a step at the upper sleeve and dark blotches on the chest remain, both smaller. They come from the original body.
- **Boots and street clothes** have their old shape.
- **The five builds** differ by millimetres; side by side it is subtle.
- Portraits in the menus still show the old collar (`tools/photo.gd`, `art/photos.py`).
- No app was built: there is no Android SDK here. The phone still has to be tried.

## The checks after merging with 0.75.0

Two of `tools/check.sh` failed, everything else passed:

- `universe1` stopped at its limit of 150 s. Alone it needs 167 s here and passes; without this work 170 s.
- `back2` crashed once as the game started ("The caller thread can't call propagate_notification() on /root"). Three runs again and 90 starts each, with and without this work, did not repeat it. **Cause unknown.**
