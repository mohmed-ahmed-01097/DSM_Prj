function onSavePNG(src,~)
% onSavePNG - Save current UI as PNG image
%
% INPUTS:
%   src   - The UI component (button) that triggered the callback

    % Find main UI figure
    fig = ancestor(src,'figure'); 
    ui = fig.UserData;

    % === Get settings values from UI ===
    tap      = ui.tg;
    tariff   = ui.ddTariff.Value;
    PlotRange= ui.ddPlotRange.Value;
    season   = ui.ddSeason.Value;
    rtpVol   = ui.slRTPvol.Value;
    seed     = ui.slSeed.Value;
    cppStart = ui.slCPPstart.Value;
    cppDur   = ui.slCPPdur.Value;
    rgdpAmp  = ui.slRGDPamp.Value;

    % === Build file name dynamically ===
    fname = sprintf('UI_%s_%s_%s_RTP%.1f_Seed%d_CPP%d_Dur%d_RGDP%.1f_%s.png', ...
        tariff, PlotRange, season, rtpVol, seed, cppStart, cppDur, rgdpAmp, tap.SelectedTab.Title);

    % Clean up file name (remove spaces and special chars)
    fname = regexprep(fname,'[^a-zA-Z0-9_.-]','_');

    % Save in current folder
    fullpath = fullfile(pwd,['\Result\img\' fname]);

    if ~exist([pwd '\Result\img'], 'dir')
        mkdir([pwd '\Result\img']);
    end

    % === Capture figure on screen ===
    drawnow; pause(0.1); % ensure UI is fully rendered

    % Figure position in screen pixels
    figPos = getpixelposition(fig,true);  % [x y w h]
    screenSize = java.awt.Toolkit.getDefaultToolkit().getScreenSize();
    robot = java.awt.Robot();

    % Java rectangle: note Y origin at top of screen
    rect = java.awt.Rectangle(figPos(1), ...
        screenSize.height - figPos(2) - figPos(4), ...
        figPos(3), figPos(4));

    jimg = robot.createScreenCapture(rect);

    % === Save directly with Java ===
    javax.imageio.ImageIO.write(jimg,'png',java.io.File(fullpath));

    
end