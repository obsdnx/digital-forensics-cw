function A = blockMatch(I, t)
% BLOCKMATCH implements the Block Match algorithm in the spatial domain to
% detect copied and pasted regions in an image.
%
%   A = BLOCKMATCH(I, T)
%   I is the input image (grayscale or RGB). It's converted to grayscale
%   if it's RGB.
%   T is the similarity threshold.
%   A is the binary mask depicting the detected copied/pasted regions.

    try
        % Convert image to grayscale if it's RGB
        if size(I, 3) == 3
            I = rgb2gray(I);
        end

        % Convert image to double for precision and normalization
        I = im2double(I);  % Normalizing pixel values to [0, 1] is crucial
    catch ME
        disp(['Error processing image: ' ME.message]);
        A = []; % Return empty matrix on failure
        return;
    end

    [M, N] = size(I);

    % Define block matching parameters
    blockSize = 16;  % Block size (square window)
    blockStep = 1;   % Step size (how many pixels to slide the window)

    % Initialize data structures
    numRows = M - blockSize + 1; % Number of possible row starts
    numCols = N - blockSize + 1; % Number of possible column starts
    numBlocks = numRows * numCols;

    table = zeros(numBlocks, blockSize * blockSize); % Pre-allocate for speed
    positions = zeros(numBlocks, 2); % Pre-allocate for speed

    % Extract blocks and store their vectors and positions
    blockIndex = 1;  % Use a separate index for blocks
    for i = 1:blockStep:M - blockSize + 1
        for j = 1:blockStep:N - blockSize + 1
            % Extract current block
            block = I(i:i+blockSize - 1, j:j+blockSize - 1);

            % Convert to vector
            blockVector = reshape(block, 1, blockSize * blockSize);

            % Store block and position
            table(blockIndex, :) = blockVector;
            positions(blockIndex, :) = [i, j];

            blockIndex = blockIndex + 1; % Increment block index
        end
    end

    % Sort the table lexicographically
    [tableSorted, sortIndices] = sortrows(table);  % Store sorting indices
    positionsSorted = positions(sortIndices, :);   % Apply sorting to positions

    % Perform comparison of consecutive blocks
    for i = 1:numBlocks - 1
        % Compute average absolute difference
        differenceVector = abs(tableSorted(i, :) - tableSorted(i+1, :));
        avgDifference = mean(differenceVector);

        % Compare average difference to threshold
        if avgDifference < t
            % Get block positions
            pos1 = positionsSorted(i, :);
            pos2 = positionsSorted(i+1, :);

            % Mark blocks in the binary mask (Check overlap to avoid too-close proximity)
            distBlocks = sqrt(sum((pos1 - pos2).^2));  %Euclidean distance
            if distBlocks >= blockSize %Check overlap
                A(pos1(1):pos1(1)+blockSize-1, pos1(2):pos1(2)+blockSize-1) = 1;
                A(pos2(1):pos2(1)+blockSize-1, pos2(2):pos2(2)+blockSize-1) = 1;
            end
        end
    end

    % Post-processing: Remove small isolated detections.  Smaller for precision.
    A = bwareaopen(A, 2 * (blockSize^2));

     % Post-Processing (Morphological Operations)
    se = strel('disk', 3); % Adjust disk size.  Smaller disk for better localization.
    A = imerode(A, se);
    A = imdilate(A, se);

end