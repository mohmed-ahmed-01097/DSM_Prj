function single_house_DR_app()
% SINGLE_HOUSE_DR_APP
% -------------------------------------------------------------------------
% Interactive single-house demand response (DR) sandbox:
%   • Horizon-aware tariff models (Flat / Block / TOU / RTP / Seasonal / CPP / RGDP)
%   • Synthetic household base load profiles (10 variants)
%   • Flexible devices (non-preemptive) + EV charging with arrival/departure
%   • MILP scheduling via intlinprog (overlap-avoidance, time windows, power cap)
%   • Greedy fallback if Optimization Toolbox is unavailable
%   • Accurate Block billing with daily tier resets across arbitrary horizons
%   • Rigorous visualization: price, per-interval cost, and cumulative bill
%   • Exports: CSV (time-series), PNG (UI), PDF (summary + plots + tables)
%
% RUN:
%   >> single_house_DR_app
%
% Tested with: MATLAB R2023a/R2024a (uses exportgraphics/yyaxis/uifigure/etc.)
%
% Author: (Mohamed Ahmed Abdellah)
% -------------------------------------------------------------------------

%% 0) Build UI and wire listeners
ui = buildUI();

%% 1) Listeners

% --- Tariffs & Time ---
ui.ddTariff.ValueChangedFcn      = @(~,~)updateUI(ui);
ui.ddSeason.ValueChangedFcn      = @(~,~)updateUI(ui);
ui.ddPlotRange.ValueChangedFcn   = @(~,~)updateUI(ui);
ui.ddDtTime.ValueChangedFcn      = @(~,~)updateUI(ui);
ui.ddLoadProf.ValueChangedFcn    = @(~,~)updateUI(ui);

ui.slRTPvol.ValueChangedFcn      = @(~,~)updateUI(ui);
ui.slSeed.ValueChangedFcn        = @(~,~)updateUI(ui);

ui.slCPPstart.ValueChangedFcn    = @(~,~)updateUI(ui);
ui.slCPPdur.ValueChangedFcn      = @(~,~)updateUI(ui);

ui.slRGDPamp.ValueChangedFcn     = @(~,~)updateUI(ui);

% --- Loads tab ---
ui.tblFlex.DisplayDataChangedFcn = @(~,~)updateUI(ui);
ui.swFlex.ValueChangedFcn        = @(~,~)updateUI(ui);
ui.swAuto.ValueChangedFcn        = @(~,~)updateUI(ui);

% --- EV tab ---
ui.swEV.ValueChangedFcn          = @(~,~)updateUI(ui);
ui.swEVauto.ValueChangedFcn      = @(~,~)updateUI(ui);
ui.spEVkWh.ValueChangedFcn       = @(~,~)updateUI(ui);
ui.spEVPower.ValueChangedFcn     = @(~,~)updateUI(ui);
ui.tfEVArrive.ValueChangedFcn    = @(~,~)updateUI(ui);
ui.tfEVDepart.ValueChangedFcn    = @(~,~)updateUI(ui);

% Initial compute/plot
updateUI(ui);

end
