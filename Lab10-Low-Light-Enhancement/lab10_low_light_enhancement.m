%% Lab 10 - Low-Light Image Enhancement with a Pretrained SID Model
% Md Mohiuddin Mollah - Digital Signal Processing 2026
%
% Simple demo of the "Learning to See in the Dark" pretrained network.
% Goal:
%   Use the pretrained low-light enhancement network WITHOUT
%   downloading the huge SID dataset or doing any training.
% Steps:
%   1) Download pretrained model (small .zip) if needed.
%   2) Load the trained network.
%   3) Simulate a dark + noisy image.
%   4) Run the network and compare results.
%
% Input image: Example_03.png (the image provided with the lab).
% My change:   the lab settings are run first as a baseline, then a second
%              run uses a larger darkFactor and adds imadjust to the output.
clear; clc; close all;
rng(1);   % added: fixed seed, so the noise is the same on every run

%% 1) Download pretrained network (only once)
% Use the same URL as in the MathWorks example.
dataDir = fullfile(tempdir, "Sony2025");   % or use pwd for current folder
if ~exist(dataDir, "dir")
    mkdir(dataDir);
end
modelFile = fullfile(dataDir, "trainedLowLightCameraPipelineNet.mat");
if ~isfile(modelFile)
    fprintf("Downloading pretrained low-light model...\n");
    % URL from the official example
    modelURL = "https://ssd.mathworks.com/supportfiles/" + ...
        "vision/data/trainedLowLightCameraPipelineDlnetwork.zip";
    zipFile = fullfile(dataDir, "trainedLowLightCameraPipelineDlnetwork.zip");
    % Download zip file
    websave(zipFile, modelURL);
    % Unzip to dataDir
    unzip(zipFile, dataDir);
    fprintf("Download complete. Model saved in:\n%s\n", dataDir);
end

%% 2) Load pretrained network
% The MAT file contains a variable called 'netTrained'.
load(modelFile, "netTrained");

%% 3) Read the input image
I = imread("Example_03.png");            % changed from "peppers.png"
if size(I, 3) == 1
    I = repmat(I, 1, 1, 3);              % added: make a grayscale file 3-channel
end
I = im2single(imresize(I, [512 512]));   % Resize to 512x512 and convert to single
fprintf("Input image: mean brightness %.4f, std %.4f (scale 0..1)\n", mean(I(:)), std(I(:)));

%% 4) to 9) Run the pipeline twice: lab settings, then my change
runs = struct( ...
    "name",       {"Baseline (darkFactor 0.03)", "My change (darkFactor 0.30 + imadjust)"}, ...
    "darkFactor", {0.03, 0.30}, ...
    "useAdjust",  {false, true}, ...
    "tag",        {"baseline", "improved"});

for r = 1:numel(runs)

    % 4) Simulate a very dark, noisy low-light image
    darkFactor = runs(r).darkFactor;                           % Make image dark
    I_dark = I * darkFactor;                                   % Reduce brightness
    I_dark_noisy = imnoise(I_dark, "gaussian", 0, 0.002);      % Add noise

    % 5) Build a simple 4-channel "fake RAW" input
    % In the real SID example the RAW Bayer data is split into 4 channels
    % (R, G1, G2, B). Here: convert to grayscale and copy into 4 channels.
    I_gray = rgb2gray(I_dark_noisy);       % H x W
    rawFake = repmat(I_gray, 1, 1, 4);     % H x W x 4

    % 6) Wrap into dlarray with format "SSCB"
    % S = spatial dims (rows, cols), C = channels, B = batch size
    input = dlarray(rawFake, "SSCB");
    % Optional: run on GPU if available
    if canUseGPU
        input = gpuArray(input);
    end

    % 7) Run the pretrained network
    tic;
    out = predict(netTrained, input);      % Output: H x W x 3 x 1 (RGB)
    tRun = toc;

    % 8) Convert back to normal MATLAB image
    out = gather(extractdata(out));        % Remove dlarray and GPU
    out = squeeze(out);                    % Remove batch dimension
    out = im2uint8(out);                   % Convert to uint8 [0,255]

    % My change, part 2: stretch the contrast of the network output
    if runs(r).useAdjust
        out = imadjust(out, stretchlim(out, [0.01 0.99]), []);
    end

    % Numbers for the README (added)
    outS = im2single(out);
    fprintf("%s\n", runs(r).name);
    fprintf("  network input : mean %.4f, std %.4f\n", mean(I_dark_noisy(:)), std(I_dark_noisy(:)));
    fprintf("  output        : size %d x %d x %d, mean %.4f, std %.4f, run time %.2f s\n", ...
        size(out,1), size(out,2), size(out,3), mean(outS(:)), std(outS(:)), tRun);

    % 9) Show original, low-light, and enhanced images side by side
    figure;
    subplot(1,3,1);
    imshow(I);
    title("Original RGB");
    subplot(1,3,2);
    imshow(I_dark_noisy);
    title("Simulated low light + noise");
    subplot(1,3,3);
    imshow(out);
    title("Network output (enhanced)");
    sgtitle(runs(r).name);

    % Save the comparison figure and the enhanced result (added)
    exportgraphics(gcf, "comparison_" + runs(r).tag + ".png", "Resolution", 150);
    imwrite(out, "enhanced_" + runs(r).tag + ".png");
end
