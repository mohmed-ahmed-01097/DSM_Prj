function updateUI(ui)
% UPDATEUI  Orchestrates: read UI, compute load/price, schedule flex, bill,
% plots, and UI summaries. Returns a struct with last results.
%
% Inputs:
%   ui      : struct of UI handles (from buildUI)

% --- Show loading dialog ---
d = uiprogressdlg(ui.fig, 'Title','Simulation in Progress',...
    'Message','Initializing...', 'Value',0);
drawnow;

try
    % --- Step 1: Read UI parameters ---
    d.Message = 'Reading parameters...'; d.Value = 0.1; drawnow;

    % --- Pull base inputs -------------------------------------------------
    dt_min     = str2double(erase(ui.ddDtTime.Value,'_min'));
    plotRange  = ui.ddPlotRange.Value;
    tariff     = ui.ddTariff.Value;
    season     = ui.ddSeason.Value;
    loadProf   = str2double(ui.ddLoadProf.Value);
    rtpVol     = ui.slRTPvol.Value;
    seed       = ui.slSeed.Value;
    cppStart   = ui.slCPPstart.Value;
    cppDur     = ui.slCPPdur.Value;
    rgdpAmp    = ui.slRGDPamp.Value;

    % Horizon hours
    switch plotRange
        case 'Day',   hours = 24;
        case 'Week',  hours = 24*7;
        case 'Month', hours = 24*30;
        otherwise,    hours = 24;
    end

    % --- Compute base load & tariff (cached) ------------------------------
    d.Message = 'Computing base load & tariff...'; d.Value = 0.2; drawnow;
    persistent cache
    inputs = struct('dt_min',dt_min,'hours',hours,'tariff',tariff, ...
                    'season',season,'loadProf',loadProf);
    cache = computeLoadTariff_cached(inputs, rtpVol, seed, cppStart, cppDur, rgdpAmp, cache);

    L0      = cache.L0;          % base kW
    P_raw   = cache.P;           % price vector (may be NaN for Block)
    N       = cache.N;           % time steps
    t_hours = cache.t_hours;     % hours grid
    metaP   = cache.metaP;       % metadata (TOU bands / CPP mask / notes)

    % --- Build flexible devices list (from table + EV) --------------------
    d.Message = 'Building devices (flex + EV)...'; d.Value = 0.4; drawnow;

    flexOn  = strcmpi(ui.swFlex.Value,'On');
    autoOn  = strcmpi(ui.swAuto.Value,'On');

    % From the UI table
    devices = struct('Name',{},'kWh',{},'Duration_h',{},'Auto',{},'Start',{}, ...
                     'Earliest_h',{},'Latest_h',{},'Power_kW',{});
    
    if flexOn && ~isempty(ui.tblFlex.Data)
        tblData = ui.tblFlex.Data;
        for r = 1:size(tblData,1)
            kWh  = str2double(tblData{r,2});
            durh = str2double(tblData{r,3});
            if isnan(kWh) || kWh<=0 || isnan(durh) || durh<=0, continue; end
            devices(end+1).Name       = string(tblData{r,1}); %#ok<AGROW>
            devices(end).kWh          = kWh;
            devices(end).Duration_h   = durh;        % non-preemptive
            devices(end).Auto         = autoOn && logical(tblData{r,4}); % master Auto switch gates per-device Auto
            devices(end).Start        = string(tblData{r,5});            % used only if Auto=false
            devices(end).Earliest_h   = 0;           % unrestricted by default
            devices(end).Latest_h     = hours;
            devices(end).Power_kW     = kWh/durh;
        end
    end

    % Append EV (if enabled) with tiled windows across horizon
    if strcmpi(ui.swEV.Value,'On')
        EVkWh  = ui.spEVkWh.Value;
        EVpow  = ui.spEVPower.Value;
        EVauto = logical(ui.cbEVauto.Value);
        hArr = parseHHMM(ui.tfEVArrive.Value, 18.5);
        hDep = parseHHMM(ui.tfEVDepart.Value, 7.5);
        if hDep <= hArr, hDep = hDep + 24; end   % overnight window
        dayCount = ceil(hours/24);
        wDur = max(EVkWh / EVpow, dt_min/60);    % runtime (h), non-preemptive
        for dday = 0:dayCount-1
            eH = hArr + 24*dday; lH = hDep + 24*dday;
            if lH <= 0 || eH >= hours, continue; end
            eH = max(0, eH); lH = min(hours, lH);
            devices(end+1) = struct( ...
                'Name',"EV",'kWh',EVkWh,'Duration_h',wDur,'Auto',EVauto, ...
                'Start',hourToHHMM(eH), 'Earliest_h',eH,'Latest_h',lH, 'Power_kW',EVpow); %#ok<AGROW>
        end
        if ~any(strcmpi(string({devices.Name}),'EV'))
            % If no valid tiled window fit the horizon, add a generic one
            devices(end+1) = struct('Name',"EV",'kWh',EVkWh,'Duration_h',wDur,'Auto',EVauto, ...
                'Start',ui.tfEVArrive.Value,'Earliest_h',0,'Latest_h',hours,'Power_kW',EVpow);
        end
    end

    % --- Schedule flex (MILP/Greedy) -------------------------------------
    d.Message = 'Scheduling flexible loads...'; d.Value = 0.6; drawnow;

    capVal = 0; if capVal<=0, capVal = inf; end
    startStepMin = str2double('0');
    optsSched = struct('Pcap_kW',capVal, 'StartStep_min',startStepMin);

    if isempty(devices) || ~flexOn
        flexP = zeros(N,1);
        schedTbl = table();
        usedGreedy = false;
    else
        [flexP, schedTbl, usedGreedy] = schedule_flex_loads(L0, P_raw, dt_min, devices, optsSched);
    end

    % --- Compose total load, compute bill --------------------------------
    d.Message = 'Computing bill, plotting...'; d.Value = 0.8; drawnow;

    L = L0 + flexP; % kW
    [bill, P_plot] = bill_compute(L, P_raw, t_hours, dt_min, tariff); % P_plot used for visualization if needed

    % --- Plots: Load + Price/Bill ----------------------------------------
    plot_time(ui.axLoad, t_hours, L, 'Load (kW)', hours);

    % Price/Bill plot: interval cost + cumulative bill + TOU/CPP shading
    cumBill = plot_price_and_bill(ui.axPrice, t_hours, L, P_raw, tariff, dt_min, metaP);

    % --- Metrics & labels -------------------------------------------------
    E_total_kWh = sum(L)*dt_min/60;
    P_peak_kW   = max(L);
    shFlex_kWh  = sum(flexP)*dt_min/60;

    ui.lblBill.Text    = sprintf('Bill: $%.2f', bill);
    ui.lblEnergy.Text  = sprintf('Energy: %.2f kWh', E_total_kWh);
    ui.lblPeak.Text    = sprintf('Peak: %.2f kW', P_peak_kW);
    ui.lblShifted.Text = sprintf('Shifted Flex kWh: %.2f', shFlex_kWh);
    ui.lblTariff.Text  = sprintf('Tariff: %s', tariff);
    ui.lblNote.Text    = sprintf('Note: %d min resolution, horizon: %d h', dt_min, hours);

    ui.lblBaseInfo.Text = sprintf('Base total: %.2f kWh, Peak: %.2f kW', sum(L0)*dt_min/60, max(L0));
    ui.lblFlexInfo.Text = sprintf('Flex total: %.2f kWh, Peak: %.2f kW', shFlex_kWh, max(flexP));

    % --- Stash for exports ------------------------------------------------
    results = struct();
    results.t_hours   = t_hours;
    results.plotRange = plotRange;
    results.L0        = L0;
    results.flexP     = flexP;
    results.L         = L;
    results.P_raw     = P_raw;
    results.P_plot    = P_plot;
    results.bill      = bill;
    results.cumBill   = cumBill;
    results.dt_min    = dt_min;
    results.tariff    = tariff;
    results.hours     = hours;

    ui.fig.UserData.LastResults = results;
    ui.fig.UserData.Devices     = devices;
    ui.fig.UserData.SchedTbl    = schedTbl;

    d.Message = 'Done'; d.Value = 1;

catch ME
    close(d);
    rethrow(ME);
end

close(d);
end
