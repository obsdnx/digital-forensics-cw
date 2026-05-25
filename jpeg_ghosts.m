function diffImages = jpeg_ghosts(file, b, minQ, maxQ, stepQ)
%JPEG_GHOSTS Computes spatially averaged and normalized difference
%   measure between an image and its JPEG compressed versions.
%

% 1. Load the Original Image
originalImage = imread(file);
originalImage = double(originalImage); % Convert to double for calculations. Important!

% 2. Define Quality Values to Iterate Through
qualityValues = minQ:stepQ:maxQ;
numQualities = length(qualityValues);

% 3. Initialize the Cell Array to Store Difference Images
diffImages = cell(1, numQualities);

% 4. Main Loop: Iterate through Quality Values
for i = 1:numQualities
    Q = qualityValues(i);

    % 5. Compress and Decompress the Image
    %   MATLAB's imwrite function is used to save the JPEG image.

    tempFile = 'temp.jpg';  %Temporary file name

    imwrite(uint8(originalImage), tempFile, 'Quality', Q); %Need uint8 to avoid warning
    compressedImage = imread(tempFile);
    compressedImage = double(compressedImage); %Convert back to double

    delete(tempFile);  %Clean up temporary file

    % 6. Calculate Squared Difference Image
    squaredDiffImage = (originalImage - compressedImage).^2;

    % 7. Average over RGB channels
    % This handles both grayscale and color images correctly
    if (size(squaredDiffImage, 3) > 1)
        squaredDiffImage = mean(squaredDiffImage, 3); % Average across RGB
    end
    % 8. Spatially Average the Difference Image (Equation 3 from Paper)
    averagedDiffImage = conv2(squaredDiffImage, ones(b)/(b*b), 'same');
     %varianceImage = localVariance(averagedDiffImage, b);% This does not break.
    %The purpose of these actions is to:
        %save the image
    diffImages{i} = averagedDiffImage;

    % Debugging lines:
    fprintf('Quality = %d\n', Q);
    fprintf('Min value = %f, Max value = %f\n', min(averagedDiffImage(:)), max(averagedDiffImage(:)));
    fprintf('Std value = %f\n', std(averagedDiffImage(:)));
    %figure; imshow(normalizedDiffImage, []);  % Optionally display the image at each step
    pause(0.1) % slow down execution
end

end