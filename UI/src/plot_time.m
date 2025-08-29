function plot_time(ax, t, y, ttl, xmax)
%PLOT_TIME Plot a time-series on a given UIAxes
%
%   plot_time(ax, t, y, ttl, xmax)
%
%   Inputs:
%       ax   - target UIAxes handle for plotting
%       t    - time vector (x-axis, usually in hours)
%       y    - data vector (y-axis values)
%       ttl  - plot title (string)
%       xmax - maximum x-axis limit (e.g., 24 for daily plot)
%
%   This function:
%       - Plots the time series with a defined line width
%       - Sets X and Y labels
%       - Keeps the existing unit suffix in the Y label (last 5 chars)
%       - Applies title, axis limits, and grid

    % Plot time series data
    plot(ax, t, y, 'LineWidth', 1.8);

    % X-axis label is always "Hour of day"
    xlabel(ax, 'Hour of day');

    % Keep only the unit suffix from existing Y-axis label (last 5 characters)
    % Example: if YLabel was "Power [kW]", it keeps "[kW]"
    ylabel(ax, ax.Title.String(end-4:end));

    % Set the plot title
    title(ax, ttl);

    % Set x-axis range from 0 to xmax
    xlim(ax, [0 xmax]);

    % Turn grid on for readability
    grid(ax, 'on');
end