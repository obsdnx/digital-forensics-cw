function [suspectID, nblocks] = yCbForensics(videoframe)
    % Input validation
    if ~ischar(videoframe) || ~exist(videoframe, 'file')
        error('Invalid input: videoframe must be a valid file path');
    end

    % 1. Load the image
    try
        [Y, Cb, Cr] = loadRawImage(videoframe, 1080, 1920);
    catch ME
        error('Error loading image: %s', ME.message);
    end

    % Display image dimensions
    fprintf('Loaded image dimensions:\n');
    fprintf('Y: %dx%d, Cb: %dx%d, Cr: %dx%d\n', size(Y), size(Cb), size(Cr));

    % 2. Downsample Y
    methods = {'A', 'B', 'C', 'D'};
    downsampled_Y = cell(1, 4);
    for i = 1:4
        downsampled_Y{i} = downsampleLuma(Y, methods{i});
        fprintf('Downsampled Y_%s: %dx%d\n', methods{i}, size(downsampled_Y{i}));
    end
    
    % 3. Perform Block-based correlation analysis
    block_size = 12;
    suspect_counts = findBestMatch(Cb, downsampled_Y{:}, block_size);

    % 4. Determine suspect
    [suspectID, nblocks] = determineSuspect(suspect_counts);

    % Display results
    displayResults(suspect_counts, suspectID, nblocks);
end

function [Y, Cb, Cr] = loadRawImage(filename, height, width)
    % Calculate dimensions for the chroma components
    chromaHeight = height / 2;
    chromaWidth = width / 2;

    % Open the file for binary reading
    fid = fopen(filename, 'rb');
    if fid == -1
        error('Could not open file: %s', filename);
    end

    % Read the data as uint16
    data = fread(fid, 'uint16');
    fclose(fid);
    
    % Calculate the number of pixels in each component
    numY = height * width;
    numCbCr = chromaHeight * chromaWidth;

    % Check if the data size matches the expected size
    if numel(data) ~= numY + 2*numCbCr
        error('Unexpected data size in file');
    end

    % Reshape into components Y, Cb, Cr and Transpose (MATLAB is column-major)
    Y = reshape(data(1:numY), width, height)';
    Cb = reshape(data(numY + 1:numY + numCbCr), chromaWidth, chromaHeight)';
    Cr = reshape(data(numY + numCbCr + 1:end), chromaWidth, chromaHeight)';

    % Apply median filtering to reduce noise
    Y = medfilt2(Y, [3 3]);
    Cb = medfilt2(Cb, [3 3]);
    Cr = medfilt2(Cr, [3 3]);
end

function downsampled_Y = downsampleLuma(Y, method)
    % Downsamples the luma component according to the specified method.
    %
    % Inputs:
    %   - Y: Full-resolution luma component (height x width matrix).
    %   - method: String indicating the downsampling method ('A', 'B', 'C', or 'D').
    %
    % Output:
    %   - downsampled_Y: Downsampled luma component (height/2 x width/2 matrix).

    % Add input validation
    validateattributes(Y, {'numeric'}, {'2d', 'nonempty'});
    validatestring(method, {'A', 'B', 'C', 'D'});

    [height, width] = size(Y);

    % Initialize the output matrix
    downsampled_Y = zeros(height / 2, width / 2, 'uint16');

    % Iterate through blocks
    for row = 1:2:height
        for col = 1:2:width
            % Extract the 2x2 block
            block = Y(row:min(row+1, height), col:min(col+1, width));
            
            % Apply the specified downsampling method
            if strcmp(method, 'A') % Average
                downsampled_Y(floor(row / 2 + 0.5), floor(col / 2 + 0.5)) = floor(mean(block(:)));
            elseif strcmp(method, 'B') % Average of two left samples
                downsampled_Y(floor(row / 2 + 0.5), floor(col / 2 + 0.5)) = floor(mean(block(:, 1)));
            elseif strcmp(method, 'C') % Average of two right samples
                downsampled_Y(floor(row / 2 + 0.5), floor(col / 2 + 0.5)) = floor(mean(block(:, 2)));
            elseif strcmp(method, 'D') % Top-left sample
                downsampled_Y(floor(row / 2 + 0.5), floor(col / 2 + 0.5)) = block(1, 1);
            end
        end
    end
end

function corr_sq = squareOfCorrelationCoefficient(block1, block2)
    % Calculates the square of the Pearson correlation coefficient
    % between two blocks of pixel data.
    
    % Add input validation
    validateattributes(block1, {'numeric'}, {'2d', 'nonempty'});
    validateattributes(block2, {'numeric'}, {'2d', 'nonempty', 'size', size(block1)});
    
    % Check if blocks are empty
    if isempty(block1) || isempty(block2)
        corr_sq = 0;
        return;
    end

    % Convert to double to avoid integer division errors
    block1 = double(block1(:));
    block2 = double(block2(:));

    % Calculate means
    mean1 = mean(block1);
    mean2 = mean(block2);

    % Calculate numerator
    numerator = sum((block1 - mean1) .* (block2 - mean2));

    % Calculate denominator
    denominator = sqrt(sum((block1 - mean1).^2) * sum((block2 - mean2).^2));

    % Handle division by zero: return 0 if denominator is zero
    if denominator == 0
        corr_sq = 0;
    else
        % Calculate the square of correlation coefficient
        corr_sq = (numerator / denominator) .^ 2;
    end
end

function suspect_counts = findBestMatch(Cb, Y_A, Y_B, Y_C, Y_D, block_size)
    % Performs block-based analysis to determine which downsampling method best matches the chroma component.
    
    % Add input validation
    validateattributes(Cb, {'numeric'}, {'2d', 'nonempty'});
    validateattributes(Y_A, {'numeric'}, {'2d', 'nonempty', 'size', size(Cb)});
    validateattributes(Y_B, {'numeric'}, {'2d', 'nonempty', 'size', size(Cb)});
    validateattributes(Y_C, {'numeric'}, {'2d', 'nonempty', 'size', size(Cb)});
    validateattributes(Y_D, {'numeric'}, {'2d', 'nonempty', 'size', size(Cb)});
    validateattributes(block_size, {'numeric'}, {'scalar', 'positive', 'integer'});

    % Get the size of the Cb component (all the downsampled lumas have the same size)
    [height, width] = size(Cb);
    
    % Initialize counts for each method
    suspect_counts = struct('A', 0, 'B', 0, 'C', 0, 'D', 0);

    % Loop through the blocks in Cb
    for row = 1:block_size:height
        for col = 1:block_size:width
            % Extract the current block
            cb_block = Cb(row:min(row + block_size - 1, height), col:min(col + block_size - 1, width));
            ya_block = Y_A(row:min(row + block_size - 1, height), col:min(col + block_size - 1, width));
            yb_block = Y_B(row:min(row + block_size - 1, height), col:min(col + block_size - 1, width));
            yc_block = Y_C(row:min(row + block_size - 1, height), col:min(col + block_size - 1, width));
            yd_block = Y_D(row:min(row + block_size - 1, height), col:min(col + block_size - 1, width));
           
            % Calculate correlation for each downsampling
            corr_A = squareOfCorrelationCoefficient(cb_block, ya_block);
            corr_B = squareOfCorrelationCoefficient(cb_block, yb_block);
            corr_C = squareOfCorrelationCoefficient(cb_block, yc_block);
            corr_D = squareOfCorrelationCoefficient(cb_block, yd_block);

            % Find the index of the best match
            corrs = [corr_A, corr_B, corr_C, corr_D];
            [~, best_match_index] = max(corrs);
           
            % Increment the count for the best match
            suspect_counts.(char('A' + best_match_index - 1)) = suspect_counts.(char('A' + best_match_index - 1)) + 1;
        end
    end
end

function [suspectID, nblocks] = determineSuspect(suspect_counts)
    counts_array = cell2mat(struct2cell(suspect_counts));
    [max_count, max_index] = max(counts_array);
    suspect_names = fieldnames(suspect_counts);
    suspectID = suspect_names{max_index};
    nblocks = max_count;
end

function displayResults(suspect_counts, suspectID, nblocks)
    fprintf('\nSuspect Counts:\n');
    disp(suspect_counts);
    
    fprintf('\nIdentified Suspect: %s\n', suspectID);
    fprintf('Number of matching blocks: %d\n', nblocks);
    
    total_blocks = sum(cell2mat(struct2cell(suspect_counts)));
    percentage = (nblocks / total_blocks) * 100;
    fprintf('Total blocks analyzed: %d\n', total_blocks);
    fprintf('Percentage of matching blocks: %.2f%%\n', percentage);
    
    if percentage < 30
        warning('Low confidence in result. Consider re-analyzing or checking input data.');
    end
end
