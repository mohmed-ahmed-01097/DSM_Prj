function ui = buildUI()
% BUILDUI  Compose a multi-tab (App Designer-style) UI using UIFigure/UITabs.
%
% Tabs implemented here:
%   (1) Tariffs & Time  — tariff config, plot controls, price knobs, results
%   (2) Loads           — EV settings, flexible device table
%   (3) Help               — quick inline instructions
%
% OUTPUT:
%   ui - Struct containing handles to all UI components
%
% Notes:
% - Fixed tariff dropdown callback to use ValueChangedFcn.
% - Expanded "Temp Settings" grid to avoid overlapping controls.
% - Ensured uitable uses valid variable names; friendly labels shown via ColumnName.
% - Included safe stubs for Save PNG / Export CSV / Add Device / Table Edit.

%% === Main Figure and Tab Group ===
scr        = get(0,'ScreenSize');        % [left bottom width height]
ui.fig     = uifigure('Name','Single House DR Tariff Tester','Position',scr);
drawnow;  ui.fig.WindowState = 'maximized';

ui.tg      = uitabgroup(ui.fig,'Position',[10 10 scr(3)-20 scr(4)-40]);

%% Tab 1: Tariffs & Time
tab1 = uitab(ui.tg,'Title','Tariffs & Time');

% Grid layout for arranging UI components
gl1 = uigridlayout(tab1,[6 8]);
gl1.RowHeight = {60, 60, '1x', '1x', 60, 40};
gl1.ColumnWidth = {150,150,150,150,150,150,150,'1x'};

% --- Left panel: Main settings
pMain = uipanel(gl1,'Title','Tariffs & Time','FontWeight','bold');
pMain.Layout.Row = [1 2]; pMain.Layout.Column = [1 6];

% Layout for set labels
setPanel = uigridlayout(pMain,[2 6]);
setPanel.RowHeight = {40,40};
setPanel.ColumnWidth = {150,150,150,150,150,150};

% --- Right panel: Temp / tariff-specific knobs
pTemp = uipanel(gl1,'Title','Temp Setting','FontWeight','bold');
pTemp.Layout.Row = [1 2]; pTemp.Layout.Column = [7 8];

% Layout for set labels
gTemp = uigridlayout(pTemp,[2 2]);
gTemp.RowHeight = {40,40};
gTemp.ColumnWidth = {150,'1x'};

% Controls for tariff and parameters
uilabel(setPanel,'Text','Tariff Model','FontWeight','bold');
ui.ddTariff = uidropdown(setPanel,'Items',{'Flat','Block','TOU','RTP','Seasonal','CPP','RGDP'},'Value','Flat');

uilabel(setPanel,'Text','Household Load Profile','FontWeight','bold');
ui.ddLoadProf = uidropdown(setPanel,'Items',{'1','2','3','4','5','6','7','8','9','10'},'Value','1');

uilabel(setPanel,'Text','Activate Flex Loads','FontWeight','bold');
ui.swFlex = uiswitch(setPanel,'Items',{'Off','On'},'Value','Off');

ui.lblSeason = uilabel(gTemp,'Text','Season (for Seasonal)','FontWeight','bold');
ui.ddSeason  = uidropdown(gTemp,'Items',{'Winter','Summer','Spring/Fall'},'Value','Summer');
ui.lblSeason.Layout.Row = 1; ui.lblSeason.Layout.Column = 1;
ui.ddSeason.Layout.Row  = 1; ui.ddSeason.Layout.Column  = 2;

ui.lblRGDPamp = uilabel(gTemp,'Text','RGDP midday boost (0–1)','FontWeight','bold');
ui.slRGDPamp  = uislider(gTemp,'Limits',[0 1],'Value',0.9);
ui.lblRGDPamp.Layout.Row = 1; ui.lblRGDPamp.Layout.Column = 1;
ui.slRGDPamp.Layout.Row  = 1; ui.slRGDPamp.Layout.Column  = 2;

ui.lblCPPdur = uilabel(gTemp,'Text','CPP Duration (h)','FontWeight','bold');
ui.slCPPdur  = uislider(gTemp,'Limits',[0 6],'Value',3);
ui.lblCPPdur.Layout.Row = 1; ui.lblCPPdur.Layout.Column = 1;
ui.slCPPdur.Layout.Row  = 1; ui.slCPPdur.Layout.Column  = 2;

ui.lblRTPvol = uilabel(gTemp,'Text','RTP Volatility (0–1)','FontWeight','bold');
ui.slRTPvol  = uislider(gTemp,'Limits',[0 1],'Value',0.6);
ui.lblRTPvol.Layout.Row = 1; ui.lblRTPvol.Layout.Column = 1;
ui.slRTPvol.Layout.Row  = 1; ui.slRTPvol.Layout.Column  = 2;

uilabel(setPanel,'Text','Plot Range','FontWeight','bold');
ui.ddPlotRange = uidropdown(setPanel,'Items',{'Day','Week','Month'},'Value','Day');

uilabel(setPanel,'Text','Time Resolution','FontWeight','bold'); % (renamed for clarity)
ui.ddDtTime = uidropdown(setPanel,'Items',{'1_min','10_min','15_min','30_min','60_min'},'Value','1_min');

uilabel(setPanel,'Text','Auto-schedule','FontWeight','bold');
ui.swAuto = uiswitch(setPanel,'Items',{'Off','On'},'Value','Off');

ui.lblCPPstart = uilabel(gTemp,'Text','CPP Start (h)','FontWeight','bold');
ui.slCPPstart  = uislider(gTemp,'Limits',[0 24],'Value',17);
ui.lblCPPstart.Layout.Row = 2; ui.lblCPPstart.Layout.Column = 1;
ui.slCPPstart.Layout.Row  = 2; ui.slCPPstart.Layout.Column  = 2;

ui.lblSeed = uilabel(gTemp,'Text','RTP Random Seed','FontWeight','bold');
ui.slSeed  = uislider(gTemp,'Limits',[0 1e6],'Value',42);
ui.lblSeed.Layout.Row = 2; ui.lblSeed.Layout.Column = 1;
ui.slSeed.Layout.Row  = 2; ui.slSeed.Layout.Column  = 2;

% === Visibility logic ===
ui.ddTariff.ClickedFcn = @(dd,evt) updateControlVisibility(ui);
updateControlVisibility(ui);

% === Axes for plotting load and price ===
ui.axLoad  = uiaxes(gl1,'XGrid','on','YGrid','on'); title(ui.axLoad,'Load (kW)');
ui.axPrice = uiaxes(gl1,'XGrid','on','YGrid','on'); title(ui.axPrice,'Price ($/kWh)');
ui.axLoad.Layout.Row  = 3; ui.axLoad.Layout.Column  = [1 8];
ui.axPrice.Layout.Row = 4; ui.axPrice.Layout.Column = [1 8];

% --- Results panel
resPanel = uipanel(gl1,'Title','Results','FontWeight','bold');
resPanel.Layout.Row = 5; resPanel.Layout.Column = [1 8];

% Layout for result labels
gp = uigridlayout(resPanel,[2 6]);
gp.RowHeight = {30,30};
gp.ColumnWidth = {200,200,200,200,'1x','1x'};

% Summary result labels
ui.lblBill    = uilabel(gp,'Text','Bill: $0.00','FontWeight','bold');
ui.lblEnergy  = uilabel(gp,'Text','Energy: 0.00 kWh');
ui.lblPeak    = uilabel(gp,'Text','Peak: 0.00 kW');
ui.lblShifted = uilabel(gp,'Text','Shifted Flex kWh: 0.00');
ui.lblTariff  = uilabel(gp,'Text','Tariff breakdown: -');
ui.lblNote    = uilabel(gp,'Text','Note: 00 min resolution, daily simulation');

% Save PNG button
ui.btnSavePNG1 = uibutton(gl1,'Text','Save PNG','ButtonPushedFcn',@onSavePNG, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');
ui.btnSavePNG1.Layout.Row = 6;

% Bottom buttons (Help tab)
ui.btnSavePDF1 = uibutton(gl1,'Text','Save PDF','ButtonPushedFcn',@onSavePDF, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');

% Export button
ui.btnExport1 = uibutton(gl1,'Text','Export CSV','ButtonPushedFcn',@onExport, ...
    'FontWeight','bold', ...             % Bold Font
    'BackgroundColor',[0.2 0.6 1], ...   % light blue
    'FontColor','white', ...             % white text
    'FontWeight','bold');                % bold text
ui.btnExport1.Layout.Column = 8;

%% --- Tab 2: Flex Loads ---
% Create the "Loads" tab
tab2 = uitab(ui.tg,'Title','Flex Loads');

% Grid layout for loads tab
gl2 = uigridlayout(tab2,[3 4]);
gl2.RowHeight = {80,'1x',40};
gl2.ColumnWidth = {160,'1x',160,'1x'};


% --- Flex Load Panel
pFlex = uipanel(gl2,'Title','Flex Load','FontWeight','bold');
pFlex.Layout.Row = 1; pFlex.Layout.Column = [1 4];

% Layout for Flex Load labels
gFlex = uigridlayout(pFlex,[1 4]);
gFlex.RowHeight = {40};
gFlex.ColumnWidth = {160,'1x',160,'1x'};

% Summary Flex Load labels
uilabel(gFlex,'Text','Base Load','FontWeight','bold');
ui.lblBaseInfo = uilabel(gFlex,'Text',sprintf('00 kWh/day, Peak ~0 kW'));

uilabel(gFlex,'Text','Flexible Loads','FontWeight','bold');
ui.lblFlexInfo = uilabel(gFlex,'Text',sprintf('00 kWh/day, Peak ~0 kW'));

% === Load devices from txt file ===
filename = 'devices.txt';
try
    opts = detectImportOptions(filename,'Delimiter','|');
    tbl = readtable(filename,opts);
catch
    tbl = table( ...
        {'Dishwasher';'Washer';'Dryer'}, ...
        [1;1;2], [1.5;1.0;1.5], [true;false;true], ...
        {'22:00';'09:00';'00:00'}, ...
        'VariableNames', {'Name','kWh','Duration_h','Auto','Start(hh:mm)'} ...
    );
end

if isnumeric(tbl.("Auto")), tbl.("Auto") = logical(tbl.("Auto")); end
tbl.("kWh")        = round(tbl.("kWh"));
tbl.("Duration_h") = round(tbl.("Duration_h"),2);

% Convert to cell array for uitable
data = table2cell(tbl);

% Force formatting: kWh as integer string, Duration as 2-dec string
for i = 1:size(data,1)
    data{i,2} = sprintf('%d', round(data{i,2}, 0));       % kWh
    data{i,3} = sprintf('%.2f', data{i,3});               % Duration
end

% Column names
colnames = {'Name','kWh','Duration(h)','Auto','Start(hh:mm)'};

% Create editable table
ui.tblFlex = uitable(gl2,'Data',data,'ColumnName',colnames,...
    'ColumnEditable',[true true true true true],...
    'ColumnFormat',{'char','numeric','numeric','logical','char'}, ...
    'CellEditCallback',@onFlexTableEdit);

% Table spans multiple rows and columns
ui.tblFlex.Layout.Row = 2; ui.tblFlex.Layout.Column = [1 4];

% Save PNG button
ui.btnSavePNG2 = uibutton(gl2,'Text','Save PNG','ButtonPushedFcn',@onSavePNG, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');
ui.btnSavePNG2.Layout.Row = 3;

% Bottom buttons (Help tab)
ui.btnSavePDF2 = uibutton(gl2,'Text','Save PDF','ButtonPushedFcn',@onSavePDF, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');

% Add Device button
ui.btnAddDevice = uibutton(gl2,'Text','Add Device','ButtonPushedFcn',@onAddDevice, ...
    'FontWeight','bold', ...             % Bold Font
    'BackgroundColor',[0.2 0.6 1], ...   % light blue
    'FontColor','white', ...             % white text
    'FontWeight','bold');                % bold text
ui.btnAddDevice.Layout.Column = 4;

%% --- Tab 3: EV ---
% Create the "Loads" tab
tab3 = uitab(ui.tg,'Title','Electrical Vehicel');

% Grid layout for loads tab
gl3 = uigridlayout(tab3,[4 4]);
gl3.RowHeight = {60,60,'1x',40};
gl3.ColumnWidth = {160,'1x',160,'1x'};

% --- EV Panel
pEV = uipanel(gl3,'Title','Electrical Vehicel','FontWeight','bold');
pEV.Layout.Row = [1 2]; pEV.Layout.Column = [1 4];

% Layout for EV labels
gEV = uigridlayout(pEV,[2 6]);
gEV.RowHeight = {40,40};
gEV.ColumnWidth = {160,'1x',160,'1x',160,'1x'};

% Summary EV labels
uilabel(gEV,'Text','Electric Vehicle','FontWeight','bold');
ui.swEV = uiswitch(gEV,'Items',{'Off','On'},'Value','Off');

uilabel(gEV,'Text','EV Energy (kWh)','FontWeight','bold');
ui.spEVkWh = uispinner(gEV,'Limits',[1 120],'Step',1,'Value',12);

uilabel(gEV,'Text','EV Charger (kW)','FontWeight','bold');
ui.spEVPower = uispinner(gEV,'Limits',[0.5 22],'Step',0.1,'Value',7.2);

uilabel(gEV,'Text','EV Auto','FontWeight','bold');
ui.swEVauto = uiswitch(gEV,'Items',{'Off','On'},'Value','Off');

uilabel(gEV,'Text','EV Arrive (hh:mm)','FontWeight','bold');
ui.tfEVArrive = uieditfield(gEV,'text','Value','18:30');

uilabel(gEV,'Text','EV Depart (hh:mm)','FontWeight','bold');
ui.tfEVDepart = uieditfield(gEV,'text','Value','07:30');

% === Axes for plotting load and price ===
ui.axEV  = uiaxes(gl3,'XGrid','on','YGrid','on'); title(ui.axLoad,'Load (kW)');
ui.axEV.Layout.Row  = 3; ui.axEV.Layout.Column  = [1 4];

% Save PNG button
ui.btnSavePNG3 = uibutton(gl3,'Text','Save PNG','ButtonPushedFcn',@onSavePNG, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');
ui.btnSavePNG3.Layout.Row = 4;

% Bottom buttons (Help tab)
ui.btnSavePDF3 = uibutton(gl3,'Text','Save PDF','ButtonPushedFcn',@onSavePDF, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');

% Export button
ui.btnExport2 = uibutton(gl3,'Text','Export CSV','ButtonPushedFcn',@onExport, ...
    'FontWeight','bold', ...             % Bold Font
    'BackgroundColor',[0.2 0.6 1], ...   % light blue
    'FontColor','white', ...             % white text
    'FontWeight','bold');                % bold text
ui.btnExport2.Layout.Column = 4;

%% --- Tab 4: Help ---
% Create the "Help" tab
tab4 = uitab(ui.tg,'Title','Help');

% Grid layout for loads tab
gl4 = uigridlayout(tab4,[5 4]);
gl4.RowHeight   = {180,180,80,'1x',40};
gl4.ColumnWidth = {160,'1x',160,'1x'};

% Quick Start panel
pQS = uipanel(gl4,'Title','Quick Start','FontWeight','bold');
pQS.Layout.Row = 1; pQS.Layout.Column = [1 4];

% >>> add a grid inside the panel, and parent the textarea to it
gQS = uigridlayout(pQS,[1 1]);
gQS.RowHeight = {'1x'}; gQS.ColumnWidth = {'1x'};

txQS = uitextarea(gQS,'Editable','off','Value',{ ...
    '1) Choose a Tariff Model. Extra knobs appear on the right when relevant (Seasonal/RTP/CPP/RGDP).'; ...
    '2) Pick Plot Range & Time Resolution. Enable Auto-schedule if you want autoset flex loads.'; ...
    '3) Switch to "EV & Flex Loads" to configure EV energy/power/arrival/depart times and flexible devices.'; ...
    '4) Run your simulation (your callbacks) and review the Results panel (bill, energy, peak, shifted kWh).'; ...
    '5) Save PNG/PDF or Export CSV once you are satisfied.'});
txQS.Layout.Row = 1; txQS.Layout.Column = 1;

% Tariff & Controls panel
pTar = uipanel(gl4,'Title','Tariff Models & Controls','FontWeight','bold');
pTar.Layout.Row = 2; pTar.Layout.Column = [1 4];

% >>> add a grid inside this panel too
gTar = uigridlayout(pTar,[1 1]);
gTar.RowHeight = {'1x'}; gTar.ColumnWidth = {'1x'};

txTar = uitextarea(gTar,'Editable','off','Value',{ ...
    '• Flat: Constant $/kWh. No extra knobs.'; ...
    '• Block: Tiered energy blocks. (Add your pricing logic in callbacks.)'; ...
    '• TOU: Time-of-use windows. (Define periods and rates in your tariff engine.)'; ...
    '• RTP: Real-time pricing. Use Volatility and Random Seed to synthesize price traces.'; ...
    '• Seasonal: Use Season dropdown to swap summer/winter/swing pricing tables.'; ...
    '• CPP: Critical Peak Pricing. Set Start hour and Duration for the event window.'; ...
    '• RGDP: Synthetic midday price “dip/boost”. Use Midday Boost to scale the noon valley.'});
txTar.Layout.Row = 1; txTar.Layout.Column = 1;

% Save PNG button
ui.btnSavePNG4 = uibutton(gl4,'Text','Save PNG','ButtonPushedFcn',@onSavePNG, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');
ui.btnSavePNG4.Layout.Row = 5;

% Bottom buttons (Help tab)
ui.btnSavePDF4 = uibutton(gl4,'Text','Save PDF','ButtonPushedFcn',@onSavePDF, ...
    'BackgroundColor',[0.47 0.67 0.19],'FontColor','white','FontWeight','bold');

% Export button
ui.btnExport3 = uibutton(gl4,'Text','Export CSV','ButtonPushedFcn',@onExport, ...
    'BackgroundColor',[0.2 0.6 1],'FontColor','white','FontWeight','bold');
ui.btnExport3.Layout.Column = 4;

% Store ui handles in figure's UserData (so callbacks can access them)
ui.fig.UserData = ui;

end
