% Load the RGB image using Tiff reader
I = read(Tiff('peppers_RGB_tiled.tif', 'r')); % Load the image from file

% Display the original RGB image and its channels (R, G, B)
figure;

% Display the original RGB image
subplot(2, 2, 1); % Create a 2x2 grid, use the first subplot
imshow(I); % Display the RGB image
title('Original RGB Image'); % Add title

% Display the Red channel
subplot(2, 2, 2); % Move to the second subplot
imshow(I(:, :, 1), []); % Extract and display the Red channel
colormap gray; % Use grayscale colormap
title('Red Channel'); % Add title

% Display the Green channel
subplot(2, 2, 3); % Move to the third subplot
imshow(I(:, :, 2), []); % Extract and display the Green channel
colormap gray; % Use grayszcale colormap
title('Green Channel'); % Add title

% Display the Blue channel
subplot(2, 2, 4); % Move to the fourth subplot
imshow(I(:, :, 3), []); % Extract and display the Blue channel
colormap gray; % Use grayscale colormap
title('Blue Channel'); % Add title

% ------------------- Convert to Y'CbCr -------------------
% Convert the image to double precision for calculations
I_double = im2double(I);

% Define the Y'CbCr transformation matrix and offset vector
T = [0.2990, 0.5870, 0.1140;     % Y' transformation coefficients
    -0.1687, -0.3313, 0.5000;    % Cb transformation coefficients
     0.5000, -0.4187, -0.0813];  % Cr transformation coefficients
offset = [0; 128; 128];          % Offset vector to center Cb and Cr in [0, 255]

% Get the size of the image
[rows, cols, ~] = size(I_double);

% Reshape the image into an N x 3 matrix where N = rows * cols
% Each row corresponds to one pixel in the RGB space
I_reshaped = reshape(I_double, [], 3); % Convert to N x 3 matrix

% Apply the transformation using matrix multiplication
YCbCr = (T * I_reshaped')' + offset'; % Apply the transformation (matrix-vector multiplication)

% Reshape the transformed data back to image dimensions
YCbCr_image = reshape(YCbCr, rows, cols, 3); % Convert back to [rows x cols x 3]

% Extract the Y', Cb, and Cr components
Y_channel = YCbCr_image(:, :, 1); % Luminance (Y')
Cb_channel = YCbCr_image(:, :, 2); % Chrominance (Cb)
Cr_channel = YCbCr_image(:, :, 3); % Chrominance (Cr)

% ------------------- Display Y'CbCr Components -------------------
% Create a new figure to display Y', Cb, Cr components
figure;

% Display Y' (Luminance) channel
subplot(1, 3, 1); % 1 row, 3 columns, first position
imshow(Y_channel, []); % Display Y' in grayscale
title('Y'' Channel'); % Add title
colormap gray; % Use grayscale colormap

% Display Cb (Chroma-Blue) channel
subplot(1, 3, 2); % 1 row, 3 columns, second position
imshow(Cb_channel, []); % Display Cb in grayscale
title('Cb Channel'); % Add title
colormap gray; % Use grayscale colormap

% Display Cr (Chroma-Red) channel
subplot(1, 3, 3); % 1 row, 3 columns, third position
imshow(Cr_channel, []); % Display Cr in grayscale
title('Cr Channel'); % Add title
colormap gray; % Use grayscale colormap
