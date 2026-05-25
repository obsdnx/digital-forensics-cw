function main()
    % Main function to compute SPNs and classify test images
    
    % Define camera folders
    cameras = ["SKY/Agfa_CD_504_0", "SKY/Agfa_DC_830i_0", ...
               "SKY/Agfa_Sensor505-x_0", "SKY/Agfa_Sensor530s_0", ...
               "SKY/Canon_Ixus_55_0", "SKY/Canon_Ixus70_0"];

    % Step 1: Compute or Load reference SPNs for all cameras
    if exist('SPN.mat', 'file')
        load('SPN.mat'); % Load precomputed SPN
        disp("Loaded existing SPN data.");
    else
        disp("Computing SPN data...");
        SPN = match_SPN(cameras);
        save('SPN.mat', 'SPN'); % Save SPN for future use
    end

    % Step 2: Define ground truth directly in the script as a table
    groundTruth = table( ...
        ["625619.JPG"; "780228.JPG"; "081126.JPG"; "929386.JPG"; "775713.JPG"; ...
         "486792.JPG"; "435859.JPG"; "446784.JPG"; "306350.JPG"; "508509.JPG"; ...
         "510772.JPG"; "817628.JPG"; "794832.JPG"; "644319.JPG"; "378610.JPG"; ...
         "811581.JPG"; "532826.JPG"; "350728.JPG"; "939002.JPG"; "875943.JPG"; ...
         "550157.JPG"; "622476.JPG"; "587045.JPG"; "207743.JPG"; "301247.JPG"; ...
         "470924.JPG"; "230489.JPG"; "844309.JPG"; "194765.JPG"; "225922.JPG"], ...
        ["AGFA DC-504"; "AGFA DC-504"; "AGFA DC-504"; "AGFA DC-504"; "AGFA DC-504"; ...
         "AGFA DC-830i"; "AGFA DC-830i"; "AGFA DC-830i"; "AGFA DC-830i"; "AGFA DC-830i"; ...
         "AGFA Sensor 505-X"; "AGFA Sensor 505-X"; "AGFA Sensor 505-X"; "AGFA Sensor 505-X"; "AGFA Sensor 505-X"; ...
         "AGFA Sensor 530s"; "AGFA Sensor 530s"; "AGFA Sensor 530s"; "AGFA Sensor 530s"; "AGFA Sensor 530s"; ...
         "Canon IXUS 55"; "Canon IXUS 55"; "Canon IXUS 55"; "Canon IXUS 55"; "Canon IXUS 55"; ...
         "Canon IXUS 70"; "Canon IXUS 70"; "Canon IXUS 70"; "Canon IXUS 70"; "Canon IXUS 70"], ...
        'VariableNames', {'Image', 'True_Camera'});

    % Step 3: Process test images and classify them
    test_folder = "TestRand"; % Change this to the actual test images folder
    identifyCamera(test_folder, SPN, cameras, groundTruth);
end


% -----------------------------------------------------------------------------
% Supporting Function 1: Compute Reference SPNs
% -----------------------------------------------------------------------------
function SPN = match_SPN(cameras)
    SPN = []; % Store reference SPNs

    for i = 1:length(cameras)
        folder = cameras(i);
        sum_noise = 0;
        imageFiles = dir(fullfile(folder, '*.jpg'));

        num_images = min(50, length(imageFiles)); % Avoid division by zero

        for j = 1:num_images
            % Read image
            imgPath = fullfile(folder, imageFiles(j).name);
            image = imread(imgPath);
            gray_image = rgb2gray(image);

            % Crop 800x800 center
            [height, width] = size(gray_image);
            crop_size = 800;
            if height >= crop_size && width >= crop_size
                x_start = floor((width - crop_size) / 2) + 1;
                y_start = floor((height - crop_size) / 2) + 1;
                gray_image = gray_image(y_start:y_start+crop_size-1, x_start:x_start+crop_size-1);
            end

            % Compute noise residual (original - denoised)
            denoised_image = wiener2(gray_image, [3, 3]);
            noise_level = double(gray_image) - double(denoised_image);

            % Sum noise residuals
            sum_noise = sum_noise + noise_level;
        end

        % Compute the average SPN
        average_noise = sum_noise / num_images;
        SPN = cat(3, SPN, average_noise); % Store SPN

        % Save & Display SPN
        saveSPNImages(average_noise, folder);
        figure;
        imshow(average_noise, []);
        title(['Reference SPN for ', folder]);
    end
end

% -----------------------------------------------------------------------------
% Supporting Function 2: Save SPN Images
% -----------------------------------------------------------------------------
function saveSPNImages(SPN, camera_name)
    % Create the SPN folder if it doesn't exist
    if ~exist('SPN', 'dir')
        mkdir('SPN');
    end

    % Normalize and scale for saving as an image
    spn_image = mat2gray(SPN); % Convert to 0-1 range
    camera_name = strrep(camera_name, '/', '_'); % Remove invalid characters

    % Save as PNG
    imwrite(spn_image, fullfile('SPN', camera_name + "_SPN.png"));

    disp(['SPN image saved for ', camera_name, ' in "SPN" folder.']);
end

function identifyCamera(test_folder, SPN, cameras, groundTruth)
    % Get list of test images
    testFiles = dir(fullfile(test_folder, '*.jpg'));
    
    % Initialize results matrix
    numTests = length(testFiles);
    results = cell(numTests, 4); % Columns: Image Name, True Camera, Predicted Camera, Correct (1/0)
    correct_predictions = 0; % Counter for accuracy calculation

    % Create a mapping between 'cameras' and formatted labels
    cameraMapping = containers.Map( ...
        cameras, ...
        {"AGFA DC-504", "AGFA DC-830i", "AGFA Sensor 505-X", ...
         "AGFA Sensor 530s", "Canon IXUS 55", "Canon IXUS 70"} ...
    );

    for i = 1:numTests
        % Read test image
        imgPath = fullfile(test_folder, testFiles(i).name);
        image = imread(imgPath);
        gray_image = rgb2gray(image);

        % Crop 800x800 center
        [height, width] = size(gray_image);
        crop_size = 800;
        if height >= crop_size && width >= crop_size
            x_start = floor((width - crop_size) / 2) + 1;
            y_start = floor((height - crop_size) / 2) + 1;
            gray_image = gray_image(y_start:y_start+crop_size-1, x_start:x_start+crop_size-1);
        end

        % Compute noise residual
        denoised_image = wiener2(gray_image, [3, 3]);
        noise_residual = double(gray_image) - double(denoised_image);

        % Compute correlation with each reference SPN
        correlations = zeros(1, length(cameras));
        for j = 1:length(cameras)
            correlations(j) = corr2(noise_residual, SPN(:, :, j));
        end

        % Identify the best matching camera
        [~, best_match] = max(correlations);
        predicted_camera_raw = cameras(best_match);

        % Convert predicted label into the correct format using the mapping
        if isKey(cameraMapping, predicted_camera_raw)
            predicted_camera = cameraMapping(predicted_camera_raw);
        else
            predicted_camera = "Unknown"; % Handle errors
        end

        % Find the true camera label from the groundTruth table
        idx = strcmp(groundTruth.Image, testFiles(i).name); % Find matching row
        if sum(idx) == 1
            true_camera = groundTruth.True_Camera(idx);
        else
            true_camera = "Unknown"; % Handle missing labels
        end

        % Check if prediction is correct
        is_correct = strcmp(true_camera, predicted_camera);
        if is_correct
            correct_predictions = correct_predictions + 1;
        end

        % Store results in the matrix
        results{i,1} = testFiles(i).name;    % Image Name
        results{i,2} = true_camera;          % True Camera
        results{i,3} = predicted_camera;     % Predicted Camera
        results{i,4} = is_correct;           % Correct (1/0)
        
        % Display result
        disp(['Test Image: ', testFiles(i).name, ' | True Camera: ', true_camera, ...
              ' | Predicted: ', predicted_camera, ' | Correct: ', num2str(is_correct)]);
    end

    % Compute accuracy
    accuracy = (correct_predictions / numTests) * 100;
    disp(['Matching Accuracy: ', num2str(accuracy), '%']);

    % Save results matrix
    save('SPN_Results.mat', 'results');

    % Display results as a table
    resultsTable = cell2table(results, ...
        'VariableNames', {'Image', 'True_Camera', 'Predicted_Camera', 'Correct'});
    disp(resultsTable);
end
