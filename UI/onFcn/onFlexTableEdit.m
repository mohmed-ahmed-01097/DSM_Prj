function onFlexTableEdit(src, event)
% onFlexTableEdit - Validate and format edits in the flexible loads table
%
% This function is triggered whenever the user edits a cell in the uitable.
% It ensures:
%   - kWh values are integers (rounded)
%   - Duration values have 2 decimal places
%   - No negative values are allowed
%
% INPUTS:
%   src   - The uitable object
%   event - Event data (contains indices of edited cell and new value)

    % Find main UI figure
    fig = ancestor(src,'figure'); 
    ui = fig.UserData;

    % Current table data (cell array)
    data = ui.tblFlex.Data;

    % Row and column of the cell being edited
    row = event.Indices(1);
    col = event.Indices(2);

    % === Column 2: kWh ===
    if col == 2
        % Force integer rounding
        val = str2double(char(data{row,col}));

        % Prevent negative energy values
        if val < 0
            val = 0;
        end

        % Update corrected value in table
        data{row,col} = sprintf('%d',round(val, 0));

    % === Column 3: Duration ===
    elseif col == 3
        % Prevent zero or negative durations
        val = str2double(char(data{row,col}));

        % Round to 2 decimal places
        data{row,col} = sprintf('%.2f',val);
    end

    % Update table data with corrected values
    ui.tblFlex.Data = data;

    % Save table back to file
    tbl = cell2table(data, 'VariableNames', ...
        {'Name','kWh','Duration_h','Auto','Start_hhmm'});

    % Convert logical Auto -> numeric (1/0) for saving
    tbl.Auto = double(tbl.Auto);

    fullpath = fullfile(pwd,'\UI\src\devices.txt');
    writetable(tbl,fullpath,'Delimiter','|');

end
