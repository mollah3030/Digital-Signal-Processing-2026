# LAB 11 – Studded Tire Checkpoint: Image Processing and AI-Based Tire Classification

Md Mohiuddin Mollah – Digital Signal Processing 2026 – Image Processing Final Project

## Objective

A roadside camera should decide whether a passing car has studded or non-studded tires. This study tests, with measurements, whether a classical image-processing pipeline, a deep-learning model (YOLO) or a combination of both can do this when the images suffer from motion blur, low light and noise.

## Files

| File or folder | Content |
|---|---|
| `studded_tire_checkpoint.ipynb` | The notebook with all outputs, built on the course starter notebook |
| `best.pt` | The provided YOLO11n-cls model (not retrained or modified) |
| `data/original/` | The provided dataset, unchanged (500 images in train, val and test) |
| `data/blur/`, `data/lowlight/`, `data/combined/`, `data/restored/` | Degraded and restored test images. The notebook creates these folders when it runs (fixed seeds). They are not stored in the repository because of their size (about 200 MB). |
| `data/results.csv` | Full results table of the robustness experiment |
| `figures/` | Figures used in this report |

**How to run:** open the notebook in Colab, upload `dataset_v2_split.zip` and `best.pt` to `/content`, and run all cells. From a clone of this folder it runs directly (`pip install ultralytics scikit-image opencv-python`). A full run took about 15 minutes on a laptop CPU. All random seeds are fixed (`SEED = 42`).

## Methods

| Part | Method |
|---|---|
| 0 Data audit | Class balance per split, image grid, near-duplicate check with a 256-bit difference hash |
| 1 Classical toolbox | Grayscale, CLAHE, 5×5 Gaussian, Otsu threshold, Canny, opening and closing. Stud candidate detector: CLAHE → white top-hat → threshold → connected components → size filter, tuned on validation |
| 2 Classical classifier | 4 blob statistics + HOG (1768 features) → StandardScaler → RBF SVM, C chosen on validation |
| 3 YOLO baseline | Provided YOLO11n-cls, evaluated on the test set, CPU time per image |
| 4 Degradations | Motion blur with a 1 × L line kernel (L = 5, 15, 25, 35), gamma darkening + Gaussian noise (γ 1.5 / σ 5 and γ 2.5 / σ 15), combined (L 15, γ 2.0, σ 10) |
| 5 Restoration | Own Wiener deconvolution in the frequency domain (K tuned on validation), Wiener with a wrong kernel, low-light restoration (inverse gamma, non-local-means denoising, CLAHE) |
| 6 Robustness | Both classifiers × 8 conditions × no preprocessing / CLAHE / matched restoration, with bootstrap 95 % intervals (1000 resamples) |
| 7 Decision | Threshold for ≥ 95 % precision chosen on validation, precision-recall curve, memo |

## Results

### Data audit

| Split | Images | Studded | Non-studded |
|---|---:|---:|---:|
| train | 350 | 175 | 175 |
| val | 76 | 38 | 38 |
| test | 74 | 37 | 37 |

![Image grid](figures/01_image_grid.png)

The hash check found 26 near-duplicate pairs, 11 of them across different splits and one with conflicting labels. 5 validation and 3 test images have a near-duplicate in another split, so the test numbers are slightly optimistic. The original data was not changed.

### Classical toolbox and stud detector

![Toolbox](figures/02_toolbox.png)

![Blob counts](figures/03_blob_boxplot.png)

**Negative result:** the stud candidate detector does not separate the classes. The best of 54 settings tried on validation has an AUC of 0.548 (0.5 = no separation); the median count is 146 blobs for studded and 153.5 for non-studded tires. The circles land on tread edges, gravel, grass and reflections, not on studs.

![Detector examples](figures/04_detector_examples.png)

### Baselines on the test set (original images)

| Classifier | Accuracy (95 % CI) | Precision | Recall | F1 | ms per image (laptop CPU) |
|---|---|---:|---:|---:|---:|
| Classical (HOG + blobs + SVM, C = 10) | 0.703 (0.595–0.811) | 0.692 | 0.730 | 0.711 | 9.9 |
| YOLO11n-cls | 0.905 (0.838–0.960) | 0.841 | 1.000 | 0.914 | 18.0 |

| | |
|---|---|
| ![Classical](figures/05_confusion_classical.png) | ![YOLO](figures/06_confusion_yolo.png) |

All 7 YOLO errors are false positives: non-studded winter tires with deep tread, often with stones or water drops, predicted as studded.

![YOLO wrong predictions](figures/07_yolo_wrong.png)

### Degradation and restoration (test set, mean values)

![Degradations](figures/08_degradations.png)

| Condition | PSNR before (dB) | SSIM before | PSNR after | SSIM after |
|---|---:|---:|---:|---:|
| blur L = 5 | 23.90 | 0.759 | 27.80 | 0.922 |
| blur L = 15 | 19.73 | 0.461 | 22.32 | 0.740 |
| blur L = 25 | 18.49 | 0.376 | 20.06 | 0.624 |
| blur L = 35 | 17.78 | 0.335 | 18.81 | 0.548 |
| dark γ 1.5, σ 5 | 18.58 | 0.836 | 19.40 | 0.830 |
| dark γ 2.5, σ 15 | 12.19 | 0.420 | 15.34 | 0.580 |
| combined | 12.63 | 0.250 | 12.35 | 0.302 |

The Wiener parameter K = 0.01 gave the highest mean PSNR on validation (22.52 dB, against 20.06 dB without restoration).

**Wrong kernel (true L = 15):**

| Restoration | PSNR (dB) | SSIM |
|---|---:|---:|
| Blurred, not restored | 19.73 | 0.461 |
| Wiener, assumed L = 9 | 18.02 | 0.298 |
| Wiener, assumed L = 15 (correct) | 22.32 | 0.740 |
| Wiener, assumed L = 21 | 16.55 | 0.296 |

With a wrong kernel the result is worse than no restoration, with ghost edges and ripples.

![Wiener](figures/09_wiener.png)

### Robustness (test accuracy)

| Condition | YOLO, none | YOLO, CLAHE | YOLO, restored | Classical, none | Classical, CLAHE | Classical, restored |
|---|---:|---:|---:|---:|---:|---:|
| original | 0.905 | 0.878 | – | 0.703 | 0.649 | – |
| blur L = 5 | 0.905 | 0.851 | 0.932 | 0.662 | 0.649 | 0.649 |
| blur L = 15 | 0.703 | 0.676 | 0.865 | 0.608 | 0.608 | 0.649 |
| blur L = 25 | 0.595 | 0.595 | 0.743 | 0.541 | 0.581 | 0.608 |
| blur L = 35 | 0.568 | 0.595 | 0.662 | 0.527 | 0.554 | 0.608 |
| dark γ 1.5, σ 5 | 0.865 | 0.851 | 0.811 | 0.662 | 0.608 | 0.649 |
| dark γ 2.5, σ 15 | 0.770 | 0.878 | 0.757 | 0.635 | 0.622 | 0.635 |
| combined | 0.662 | 0.581 | 0.662 | 0.595 | 0.608 | 0.635 |

Precision, recall, F1 and the confidence intervals for every row are in `data/results.csv` and in the notebook.

![Accuracy versus blur length](figures/10_accuracy_vs_blur.png)

What is meaningful (intervals do not overlap): YOLO is better than the classical classifier on original images, and a blur of 15 pixels or more clearly hurts YOLO. Wiener restoration with the known kernel helps YOLO at L = 15 (0.703 → 0.865) and L = 25 (0.595 → 0.743), with slightly overlapping intervals. CLAHE before YOLO gives no meaningful change, and nothing improved the combined condition.

### Decision threshold

The threshold for at least 95 % precision on validation is 0.476. On the test set it gives precision 0.841 and recall 1.000, so the target was not reached on test: the validation set is too small to fix a threshold reliably.

![Precision-recall](figures/11_precision_recall.png)

## Memo to the city council

**1. Recommendation.** I recommend the deep-learning model (YOLO11n-cls), used as a screening tool with a human check, and not as an automatic fining system. On clear test images it is correct in 90.5 % of cases (95 % interval 83.8 to 96.0 %), against 70.3 % (59.5 to 81.1 %) for the classical HOG + SVM classifier. The classical stud detector I built does not separate the classes at all (AUC 0.548 on validation). A hybrid adds value in one case only: when the blur length is known, Wiener deblurring before YOLO raises accuracy at a 15-pixel blur from 70.3 % to 86.5 %. General contrast enhancement (CLAHE) gave no measurable gain.

**2. Which error is worse.** A false positive is worse: it fines a driver who did nothing wrong, and it damages public trust in the system. A missed studded tire only costs a small amount of road wear. All 7 errors of YOLO on the test set are false positives. They are winter tires without studs, often with stones or water drops in the tread. Precision is 84.1 %, so about one in six flagged cars would be innocent. I chose the decision threshold on the validation set for at least 95 % precision; this gave 0.476. On the test set that threshold still gives 84.1 % precision, so the target was not reached: the validation set of 76 images is too small to set a threshold reliably. The precision-recall curve on the test images shows that a stricter threshold could reach almost 100 % precision at about 78 % recall, but that has to be confirmed on new data before use. Until then, every positive must be confirmed by a person.

**3. Limits of reliability.** A 5-pixel motion blur has no effect (90.5 %). At 15 pixels accuracy falls to 70.3 % and half of the studded tires are missed. At 25 and 35 pixels it is 59.5 % and 56.8 %, which cannot be distinguished from guessing. Low light with noise reduces accuracy to 86.5 % (mild) and 77.0 % (strong). Here the model still finds every studded tire but precision falls to 68.5 %, so false fines increase. With blur, darkness and noise together, accuracy is 66.2 % and none of my restoration methods improved it. The system should therefore be used with a short exposure time and lighting, so that blur stays under about 5 pixels, and it should not be used for night-time enforcement.

**4. Speed.** YOLO needs about 18 ms per image on a laptop CPU, roughly 55 images per second. The classical pipeline needs about 10 ms. This was measured on my computer, not on Colab or on an embedded device. A small edge computer is slower, but one decision per passing car needs far less than this, so speed is not the limiting factor. Wiener deblurring adds only one FFT per image.

**5. Data to collect next.** (a) Real roadside images from the actual camera, including moving cars, night, rain and snow, in place of web photos with simulated blur. (b) Many more non-studded winter tires, because these cause all the false positives. (c) A larger and cleaner validation and test set: 74 test images give intervals 12 to 20 points wide, and the data audit found 11 near-duplicate pairs across the splits and one pair with conflicting labels. (d) The exposure time and vehicle speed for each image, so the blur length is known and deblurring can be used.

## Limitations

- The test set has only 74 images, so all intervals are wide.
- Blur, darkness and noise are simulated on web photos, not recorded with the real camera.
- Timing was measured on a laptop CPU, not on Colab or an edge device.
- The detector parameters were chosen from 54 settings on 76 validation images, which can fit chance.

## AI usage

AI was used for learning.
