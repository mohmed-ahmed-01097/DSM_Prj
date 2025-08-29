function updateControlVisibility(ui)
    isRTP      = strcmp(ui.ddTariff.Value,'RTP');
    isCPP      = strcmp(ui.ddTariff.Value,'CPP');
    isSeasonal = strcmp(ui.ddTariff.Value,'Seasonal');
    isRGDP     = strcmp(ui.ddTariff.Value,'RGDP');

    set([ui.lblRTPvol, ui.slRTPvol, ui.lblSeed, ui.slSeed], 'Visible', onoff(isRTP));
    set([ui.lblCPPdur, ui.slCPPdur, ui.lblCPPstart, ui.slCPPstart], 'Visible', onoff(isCPP));
    set([ui.lblSeason, ui.ddSeason], 'Visible', onoff(isSeasonal));
    set([ui.lblRGDPamp, ui.slRGDPamp], 'Visible', onoff(isRGDP));
end

function v = onoff(tf)
    v = matlab.lang.OnOffSwitchState(tf); % returns 'on' or 'off'
end
