# Coin counter: what each function does and why

The program takes a photo of euro coins on a white A4 sheet, finds each coin, measures it in mm, and adds up the values.

**Main idea:** a photo has no scale, because a small coin close to the camera looks like a big coin far away. An A4 sheet is always 210 x 297 mm, so we use the sheet as a ruler.

## Overview

`test.m` calls `recognizeCoins`, which runs the steps in this order:

| Step | Function | Input → output | Why we need it |
|---|---|---|---|
| 0 | `rectifyPage` | photo → flat A4 page | Removes the tilt and gives the scale in px/mm |
| 1 | `normalizePaper` | page → page with pure white paper | Removes shadows and the bluish colour |
| 2 | `smoothImage` | page → less noisy page | Avoids false detections |
| 3 | `segmentCoins` | page → black/white mask | Says which pixels are coin |
| 4 | `separateCoins` | mask → numbered coins | Splits coins that touch |
| 5 | `identifyCoins` | numbered coins → size and colour | Measures each coin |
| 6 | `classifyCoins` | size and colour → value | Gives 1c ... 2€ |

Other files: `validateCoins` and `syntheticPhoto` test the program. `estimateScale` is old and no longer used.

Two words used everywhere:

- **Mask**: a black/white image, where white (true) means "this pixel belongs to the object".
- **`k`**: the scale in px/mm. Here `k = 10`, so 10 pixels = 1 mm.

---

## `recognizeCoins`: the full pipeline

**What:** calls steps 0 to 6 in order. It returns `coins` (a table with one row per coin) and `stages` (the result of every step, used for the figures).

**Why a separate function:** `test.m` and `validateCoins.m` both use it, so we test exactly the same code that we show.

---

## Step 0: `rectifyPage`

**What:** finds the sheet in the photo and transforms it into a flat view from above, 2100 x 2970 px.

![Detected page, paper mask and rectified page](doc_figures/image_top2_page.png)

**How:**

1. **Paper mask.** Compute `V - S` (brightness minus saturation). Paper is bright and has no colour, so its value is high. Wood and coins have a low value. Otsu's method then chooses the threshold from the histogram.
2. **Keep the sheet.** Remove the blobs that touch the image border, keep the biggest one, and fill its holes (the coins).
3. **Rough corners.** Take the outline of the sheet, and find the 4 points that give the biggest 4-sided polygon.
4. **Exact corners.** Fit a straight line on each side of the sheet. The corners are where the lines cross.
5. **Portrait or landscape.** Try both formats and keep the one that is possible for a real camera.
6. **Homography.** Compute the matrix that sends the 4 corners to the corners of an A4 rectangle, and warp the image with it.

**Why:**

- **Why a homography?** In a tilted photo, the far side of the sheet looks smaller, so the scale is different everywhere. A homography is the transformation between two views of the same plane, so it corrects this. It has 8 unknowns, and each corner gives 2 equations (x and y), so 4 corners are enough.
- **Why fit lines instead of using the corner pixels?** One corner pixel can easily be wrong. A line uses hundreds of points, so it is more precise. Points far from the line (for example glare on the table) are removed, and the fit is repeated up to 5 times.
- **Why not compare side lengths to find portrait or landscape?** With a low camera, the long side of the sheet can look shorter than the short side. Instead we use the geometry: once the focal length is removed, the first two columns of the homography must have the same length. With the wrong format, they differ by a factor of about 2. The focal length is only a guess (0.75 x image size, typical for a phone), but that is enough to choose between two formats.

---

## Step 1: `normalizePaper`

**What:** makes the paper exactly white (`[1 1 1]`) everywhere.

**How:**

1. Model the paper colour with a smooth surface, for each of the R, G, B channels:
   `c(x,y) = c1 + c2*x + c3*y + c4*x² + c5*x*y + c6*y²`
2. Find `c1 ... c6` with least squares on a 10x smaller image.
3. Remove the pixels that are far from the surface (the coins), and fit again, 15 times.
4. Divide the image by this surface.

**Why:**

- **Why do it?** Paper in a photo is bluish, and darker on one side. Without correction, a shadow could look like a silver coin. After the division, "different from white" means "not paper".
- **Why divide and not subtract?** Light multiplies the colour of an object: half the light gives half the value. Dividing cancels this.
- **Why repeat the fit?** The first fit also includes the coins, so it is a bit wrong. Each time, more coin pixels are removed and the fit gets closer to the real paper.
- **Why a small image?** It is faster, and averaging the pixels removes noise.

The small function `surfaceTerms`, in the same file, builds the matrix with the columns `1, x, y, x², xy, y²`.

---

## Step 2: `smoothImage`

**What:** reduces noise and paper texture with a bilateral filter.

**Why bilateral and not Gaussian?** A Gaussian blur averages all neighbours, so it also blurs the edges of the coins, and we need these edges to measure the diameter. A bilateral filter only averages neighbours with a *similar colour*, so the edges stay sharp.

**Why measure the noise?** The filter strength is `2 x variance` of the top-left 50 x 50 px (5 x 5 mm of paper). A noisy photo is smoothed more than a clean one. This corner must be empty paper: do not put a coin there.

---

## Step 3: `segmentCoins`

**What:** makes the mask: coin = white, paper = black.

**How:**

1. **Colour distance.** For each pixel, compute ΔE, the distance to white in the L\*a\*b\* colour space:
   `ΔE = sqrt((L-100)² + a² + b²)`
2. **Local threshold.** A pixel is coin if its ΔE is more than half of the highest ΔE within 2 mm, and more than 10.
3. **Clean the mask**, in this order:

| Operation | What it does | Size |
|---|---|---|
| `imclearborder` | Removes strips of table at the page border | - |
| `imclose` | Closes small gaps in the coin outlines | radius 1.2 mm |
| `imfill` | Fills the outlines to get full discs | - |
| `imopen` | Removes thin things (folds, shadows) | radius 3 mm |
| `bwareaopen` | Removes small blobs | below a 14 mm disc |

**Why:**

- **Why L\*a\*b\*?** Distances in this space are close to the differences that a person sees. It uses both brightness and colour: silver is mostly darker than paper, copper mostly more coloured.
- **Why a local threshold and not Otsu?** Copper has a strong contrast with paper and silver a weak one. One threshold for the whole image is too high for silver and too low for copper. With "half of the local maximum", each coin gets its own threshold, and the edge is placed in the middle of the transition.
- **Why clear the border *before* filling?** A strip of table all around the page is a closed frame. Filling it would turn the whole page into one big "coin".
- **Why 14 mm?** The smallest euro coin (1c) is 16.25 mm, so anything smaller is not a coin.
- **Why sizes in mm?** They are multiplied by `k`, so they stay correct if we change the resolution.

---

## Step 4: `separateCoins`

**What:** gives a different number to each coin, even if two coins touch.

**How:**

1. **Distance transform.** Each coin pixel gets its distance to the nearest paper pixel. The centre of a coin becomes a peak.
2. **Seeds.** Keep only the pixels above 60 % of the highest peak of the blob. Two touching coins give two separate seeds.
3. **Watershed.** Turn the peaks into valleys and fill them with water from the seeds. Where the water of two valleys meets, we draw a line: this is the border between the two coins.
4. **Numbering.** Each region gets a number: 1, 2, 3...

**Why:**

- **Why seeds?** A watershed without seeds makes one region per small local peak, so one coin could be cut into many pieces. With seeds we get one region per seed.
- **Why 60 %?** The peak height of a coin is its radius. If a 1c (8.1 mm) touches a 2€ (12.9 mm), the small peak is only 63 % of the big one. With the function's default of 80 %, the 1c would get no seed and would be lost. This is why `recognizeCoins` passes 0.6.

---

## Step 5: `identifyCoins`

**What:** measures the size and colour of each coin, and returns a table:

| Column | Meaning |
|---|---|
| `diamMm` | Smallest width of the coin, used as its diameter |
| `lengthMm` | Largest width, only for comparison |
| `hue` | Colour angle: copper about 60°, gold about 90° |
| `ringRatio` | Colour strength of the ring / colour strength of the centre |
| `cx`, `cy` | Centre of the coin in pixels |

**How it measures the size:** it takes the convex hull of the blob (like a rubber band around it), then the smallest distance between two parallel lines that touch it (the minimum Feret diameter). Divided by `k`, this gives mm.

**How it measures the colour:** it compares the centre (inside 50 % of the radius) with the ring (78 to 92 % of the radius). The colour strength is `sqrt(a² + b²)`: near 0 for grey, high for a strong colour.

**Why:**

- **Why the smallest width?** The homography only flattens the *paper*. A coin is about 2 mm thick, so from the side we see its top *and* its edge, and the blob gets longer in the viewing direction. The width in the other direction does not change. On the 21 coins of the three working photos, the average error is **0.30 mm** with the smallest width and **1.01 mm** with the largest.
- **Why the convex hull?** Glare can look like paper and make a "bite" in the mask. A coin has no real bites, so the hull repairs them.
- **Why the ring ratio?** It finds the two-metal coins without needing the size:
  - 2€: silver ring, gold centre → ratio well below 1
  - 1€: gold ring, silver centre → ratio well above 1
  - all others: one metal → ratio about 1
- **Why the median?** A few very bright or dark pixels (glare, engraving) do not change it, but they would change a mean.

---

## Step 6: `classifyCoins`

**What:** gives each coin its value. First the colour gives the metal, then the diameter gives the coin.

| Test, in this order | Metal | Possible coins (diameter in mm) |
|---|---|---|
| `ringRatio < 0.65` | silver ring | 2€ (25.75) |
| `ringRatio > 1.75` | gold ring | 1€ (23.25) |
| `hue < 76°` | copper | 1c (16.25), 2c (18.75), 5c (21.25) |
| otherwise | gold | 10c (19.75), 20c (22.25), 50c (24.25) |

It then takes the nearest diameter in that group. If the error is more than 1.25 mm, the coin is `?` and counts as 0 €.

**Why colour first?** Between all 8 coins, some diameters differ by only 1 mm (for example 2c and 10c). Inside one metal group, the difference is at least 2 mm, so a small measuring error does not matter.

**Why these limits?** They lie between the values measured on our photos:

| Measure | One group | Other group | Limit |
|---|---|---|---|
| `ringRatio` | 2€: 0.29 to 0.44 | one metal: 0.90 to 1.28 | 0.65 |
| `hue` | copper: 50 to 67° | gold: 85 to 95° | 76° |

The limit of 1.75 for the 1€ is only checked with synthetic images, because we have no photo of a 1€.

**Why a `?`** If the size and the colour do not fit together, it is better to say "unknown" than to guess.

---

## The other files

### `test.m`: the demo

Runs the program on one photo (change the name on line 2), shows the figures of every step, and prints the table and the total. If a result is wrong, look at the figures in order: the first one that looks wrong is the step that failed.

### `validateCoins.m`: the automatic test

Runs the program on photos where we know the coins, and prints `OK` or `WRONG`. It tests 3 photos in 5 rotations, and 18 synthetic images. It takes about 8 minutes.

Its inner function `report` compares the two lists. It removes each coin from the list once it is matched, so that one coin cannot be counted twice.

### `syntheticPhoto.m`: drawn test images

Draws coins on an A4 sheet, seen by a virtual camera, with light, blur and noise. **Why:** we can test all 8 coins, touching coins and exact camera angles without taking photos. The coins are drawn with a thickness, because this is what makes side views difficult. The inner function `paint` fills one shape with one colour.

### `estimateScale.m`: not used any more

Tries 1500 scales and keeps the one where the diameters best fit euro coins. **Why we stopped using it:** it can find a scale that fits the *wrong* coins. The A4 sheet gives the scale directly.

---

## Results (17 December 2026)

| Test | Result |
|---|---|
| `image_top2.jpeg` (from above) | 8 / 8, total 7.20 € |
| `image_side.jpeg` (from the side) | 8 / 8, total 7.20 € |
| `full_page.jpeg` (tilted) | 5 / 5, total 2.25 € |
| The same 3 photos, rotated by 45, 90, 180 and 250° | all correct |
| Synthetic, camera tilt 0 to 50° | all correct (15 images) |
| Synthetic, camera tilt 60° | 1 of 3 images correct, one coin is missed in the other two |
| `image_top.jpeg` (no corners visible) | **0 / 8**, total 2.00 € instead of 4.64 € |

## Limits

- **The 4 corners of the sheet must be visible**, on a table that is not white.
- **There is no warning if the sheet is not found.** `image_top.jpeg` gives a wrong total without any error message. Always check the "Detected page" figure.
- **The camera should not be too low.** Problems start at a tilt of about 60°.
- **Only 4 coins are tested on real photos**: 5c, 10c, 50c and 2€. The 1c, 2c, 20c and 1€ are only tested on synthetic images.
- **20c and 50c are the easiest to confuse**, because they differ by only 2 mm. The limit between them is 23.25 mm, and one real 50c was measured at 23.7 mm.
- **The limits were checked on the same photos that we test with.** New photos are needed to know how well the program works in general.
