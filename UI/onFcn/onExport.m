function onExport(src,~)
% onExport - Export current time-series simulation to CSV
%
% Saves demand, price, and load data into a CSV file and shows
% the final bill in an alert box.
%
% INPUTS:
%   src   - The UI component (button) that triggered the callback

    % Find main UI figure
    fig = ancestor(src,'figure'); 
    ui = fig.UserData;

    % === Get settings values from UI ===
    tariff   = ui.ddTariff.Value;
    PlotRange= ui.ddPlotRange.Value;
    season   = ui.ddSeason.Value;
    rtpVol   = ui.slRTPvol.Value;
    seed     = ui.slSeed.Value;
    cppStart = ui.slCPPstart.Value;
    cppDur   = ui.slCPPdur.Value;
    rgdpAmp  = ui.slRGDPamp.Value;

    % === Build file name dynamically ===
    fname = sprintf('UI_%s_%s_%s_RTP%.1f_Seed%d_CPP%d_Dur%d_RGDP%.1f.png', ...
        tariff, PlotRange, season, rtpVol, seed, cppStart, cppDur, rgdpAmp);

    % Clean up file name (remove spaces and special chars)
    fname = regexprep(fname,'[^a-zA-Z0-9_.-]','_');


    if ~exist([pwd '\Result\csv'], 'dir')
        mkdir([pwd '\Result\csv']);
    end

    % === Build export table ===
    results = ui.LastResults;
    T = table(results.t_hours, results.L0, results.flexP, results.L, results.P_raw, results.P_plot, ...
        'VariableNames', {'Hour','Base_kW','Flex_kW','Total_kW','Price_$/kWh','Price_$'});

    % === Write to CSV ===
    fullpath = fullfile(pwd,['\Result\csv\' fname '.csv']);
    writetable(T, fullpath);

end