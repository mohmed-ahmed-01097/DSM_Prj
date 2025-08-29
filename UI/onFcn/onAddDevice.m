function onAddDevice(src, ~)
% onAddDevice - Callback for "Add Device" button
% onAddDevice - Open popup to insert new device data and save to file
%
% INPUTS:
%   src   - The UI component (button) that triggered the callback

    % Get main UI handles
    fig = ancestor(src,'figure');  
    ui = fig.UserData;

    % === Create popup dialog ===
    d = uifigure('Name','Add New Device','Position',[500 400 300 300], ...
                 'WindowStyle','modal'); % modal blocks main UI

    gl = uigridlayout(d,[6 2]);
    gl.RowHeight = {30,30,30,30,30,40};
    gl.ColumnWidth = {100,'1x'};

    % Input fields
    uilabel(gl,'Text','Name'); 
    edtName = uieditfield(gl,'text');

    uilabel(gl,'Text','kWh'); 
    edtKWh = uieditfield(gl,'numeric','Limits',[0 Inf],'Value',1.0);

    uilabel(gl,'Text','Duration (h)'); 
    edtDur = uieditfield(gl,'numeric','Limits',[0.1 24],'Value',1.0);

    uilabel(gl,'Text','Auto?'); 
    ddAuto = uidropdown(gl,'Items',{'Yes','No'},'Value','Yes');

    uilabel(gl,'Text','Start (hh:mm)'); 
    edtStart = uieditfield(gl,'text','Value','12:00');

    % OK button
    btnOK = uibutton(gl,'Text','OK','FontWeight','bold', ...
        'BackgroundColor',[0.2 0.6 1],'FontColor','white', ...
        'ButtonPushedFcn',@(btn,event) onConfirm());

    % === Nested confirm function ===
    function onConfirm()
        % Collect user input
        newRow = { ...
            edtName.Value, ...
            sprintf('%d', round(edtKWh.Value, 0)), ...
            sprintf('%.2f', edtDur.Value), ...
            strcmp(ddAuto.Value,'Yes'), ...
            edtStart.Value ...
        };

        % Add to table
        ui.tblFlex.Data = [ui.tblFlex.Data; newRow];

        % Save table back to file
        data = ui.tblFlex.Data;
        tbl = cell2table(data, 'VariableNames', ...
            {'Name','kWh','Duration_h','Auto','Start_hhmm'});

        % Convert logical Auto -> numeric (1/0) for saving
        tbl.Auto = double(tbl.Auto);

        fullpath = fullfile(pwd,'\UI\src\devices.txt');
        writetable(tbl,fullpath,'Delimiter','|');

        % Close dialog
        close(d);
    end

end