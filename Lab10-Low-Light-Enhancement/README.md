# Lab 10 – Low-Light Image Enhancement with a Pretrained SID Model

Md Mohiuddin Mollah – Digital Signal Processing 2026

A pretrained "Learning to See in the Dark" (SID) network is used to enhance a dark image. No training is done and the SID dataset is not downloaded; the script only downloads the small pretrained model from MathWorks.

## Files

| File | Content |
|---|---|
| `lab10_low_light_enhancement.m` | The lab script with my input image and my change |
| `Example_03.png` | Input image (the dark image provided with the lab, 331 × 331) |
| `enhanced_baseline.png` | Network output with the lab settings |
| `enhanced_improved.png` | Network output with my change (the enhanced result) |
| `comparison_baseline.png`, `comparison_improved.png` | Original, simulated low light and enhanced image side by side |

Run `lab10_low_light_enhancement.m` in MATLAB (R2026b; Image Processing Toolbox and Deep Learning Toolbox) with `Example_03.png` in the same folder. The first run downloads the model.

## What the script does

1. Downloads and loads the pretrained network `netTrained`.
2. Reads the image, resizes it to 512 × 512 and converts it to `single`.
3. Makes it darker (`I * darkFactor`) and adds Gaussian noise (variance 0.002).
4. Converts the result to grayscale and copies it into four channels as a simple stand-in for RAW Bayer data.
5. Runs the network (`predict`) and converts the output to an 8-bit RGB image. The output is 1024 × 1024 × 3, twice the input size.
6. Shows the original, the simulated low-light image and the network output.

Edits to the lab script: the input line is `imread("Example_03.png")`, a fixed random seed is set, and the pipeline runs twice in a loop so the lab settings and my change can be compared in one run.

## My change

`Example_03.png` is already a dark image: its mean brightness is 0.046 on a 0–1 scale. The lab script was written for a normal, bright image (`peppers.png`) and darkens it by a factor of 0.03.

I made one change with two parts:

1. **`darkFactor` 0.03 → 0.30**, so the already dark image is not darkened as much.
2. **`imadjust` on the network output**, with limits from `stretchlim(out, [0.01 0.99])`, to stretch the contrast of the result.

## Results

```
Input image: mean brightness 0.0459, std 0.0710 (scale 0..1)
Baseline (darkFactor 0.03)
  network input : mean 0.0186, std 0.0267
  output        : size 1024 x 1024 x 3, mean 0.0886, std 0.0241, run time 12.03 s
My change (darkFactor 0.30 + imadjust)
  network input : mean 0.0269, std 0.0350
  output        : size 1024 x 1024 x 3, mean 0.2965, std 0.2019, run time 9.87 s
```

| Run | Output mean brightness | Output contrast (std) |
|---|---:|---:|
| Baseline, `darkFactor = 0.03` | 0.089 | 0.024 |
| My change, `darkFactor = 0.30` + `imadjust` | 0.297 | 0.202 |

### Baseline (lab settings)

![Baseline](comparison_baseline.png)

The enhanced image is a flat, brownish noise texture. The sign and the door edges of the original are gone. The reason is the signal level: after multiplying by 0.03 the image has a mean of about 0.0014, while the added noise has a standard deviation of about 0.045. The network input is almost only noise (its mean of 0.019 comes from the noise, because negative values are clipped to zero), so the network has nothing left to recover.

### My change

![My change](comparison_improved.png)

With `darkFactor = 0.30` the image content stays above the noise, and the network output shows the scene again: the sign with its text, the vertical door edges and the bright light spot are all visible. `imadjust` then spreads the output over the full brightness range, which raises the contrast (std) from 0.024 to 0.202. The enhanced image is clearly brighter and more readable than both the input and the baseline.

The result is still grainy. The noise that was added is amplified together with the image, and `imadjust` stretches it further. The colours are also not meaningful: the network expects four real RAW colour channels, and here it gets the same grayscale image four times.

## What I learned

- A low-light enhancer can only amplify what is still in the signal. When the image is darkened below the noise level, the result is amplified noise.
- A simple classical step after the network (`imadjust`) improves the visible contrast a lot, but it cannot remove noise; it makes the noise more visible.
- A possible next step is a mild denoising filter (for example `imgaussfilt` or `imnlmfilt`) before `imadjust`, or a lower noise variance in the simulation.

## AI usage

AI was used for learning.
