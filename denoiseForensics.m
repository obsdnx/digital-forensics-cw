function filtered_img = denoiseForensics(img, filter_type, D0, peakLocations, varargin)
    % denoiseForensics Applies a filter to an image.
    %   Allows selection of Ideal, Butterworth, or Gaussian lowpass/highpass.
    
        [M, N] = size(img);
        % Create frequency domain meshgrid
        u = 0:(M-1);
        v = 0:(N-1);
        idx = find(u > M/2);
        u(idx) = u(idx) - M;
        idy = find(v > N/2);
        v(idy) = v(idy) - N;
        [V, U] = meshgrid(v, u);
        D = sqrt(U.^2 + V.^2);  % Distance from center of frequency domain
    
        F = fft2(double(img));
    
        % Display Magnitude Spectrum Before Shifting
        magnitude_spectrum_unshifted = log(1 + abs(F));
        figure;
        imshow(magnitude_spectrum_unshifted, []);
        title('Unshifted Magnitude Spectrum');
    
        F = fftshift(F); % Shift the zero-frequency component to the center
    
        % Display Magnitude Spectrum After Shifting
        magnitude_spectrum_shifted = log(1 + abs(F));
        figure;
        imshow(magnitude_spectrum_shifted, []);
        title('Shifted Magnitude Spectrum');
    
        H = ones(M, N);  % Initialize filter
    
        % Default filter type if not specified
        filter_subtype = 'ideal'; % Default: Ideal
        if ~isempty(varargin)
            filter_subtype = varargin{1}; % Get subtype from varargin
        end
    
        switch lower(filter_type)
            case 'gaussian'
                % Apply Gaussian Filter (for halftone removal)
                for p = 1:size(peakLocations, 1)
                  D_peak = sqrt((U - peakLocations(p,1)).^2 + (V - peakLocations(p,2)).^2);
                  H = H.* (1 - exp(-(D_peak.^2)./(2*(D0^2))));
                end
    
            case 'lowpass'
                % Apply Lowpass Filter
                switch lower(filter_subtype)
                    case 'ideal'
                        H = double(D <= D0); % Ideal lowpass filter
                    case 'butterworth'
                        n = 2; % Order of the Butterworth filter (adjust as needed)
                        H = 1 ./ (1 + (D./D0).^(2*n)); % Butterworth lowpass
                    case 'gaussian'
                        H = exp(-(D.^2) ./ (2*(D0^2))); % Gaussian lowpass
                    otherwise
                        error('Invalid lowpass filter type. Choose "ideal", "butterworth", or "gaussian".');
                end
            case 'highpass'
                % Apply Highpass Filter
                switch lower(filter_subtype)
                    case 'ideal'
                        H = double(D > D0); % Ideal highpass filter
                    case 'butterworth'
                        n = 2; % Order of the Butterworth filter (adjust as needed)
                        H = 1 ./ (1 + (D0./D).^(2*n)); % Butterworth highpass
                    case 'gaussian'
                        H = 1 - exp(-(D.^2) ./ (2*(D0^2))); % Gaussian highpass
                    otherwise
                        error('Invalid highpass filter type. Choose "ideal", "butterworth", or "gaussian".');
                end
    
            otherwise
                error('Invalid filter type.');
        end
    
        G = H .* F;
        G = ifftshift(G); % Shift back
        g = ifft2(G);
    
        filtered_img = uint8(real(g)); % Convert back to image format
    
    end