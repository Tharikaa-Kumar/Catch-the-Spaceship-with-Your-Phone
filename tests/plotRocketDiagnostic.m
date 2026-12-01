function fig = plotRocketDiagnostic(t, values, seriesNames, chartTitle, units, file)
% plotRocketDiagnostic Export wide, readable stakeholder plots from numeric logs.
fig = figure('Color','w','Position',[30 50 1500 500],'Visible','off');
ax = axes(fig,'Position',[0.08 0.22 0.89 0.64]);
hold(ax,'on');
ax.Color = [1 1 1];
colors = [0.07 0.20 0.29; 0 0.447 0.741; 0.72 0.46 0.086];
lines = gobjects(1,size(values,2));
for k = 1:size(values,2)
    lines(k) = plot(ax,t,values(:,k),'Color',colors(k,:),'LineWidth',3);
end
ax.FontSize = 16;
ax.XGrid = 'off';
ax.YGrid = 'on';
ax.GridColor = [0.8 0.8 0.8];
ax.XColor = [0.35 0.35 0.35];
ax.YColor = [0.35 0.35 0.35];
xlabel(ax,'Time (s)','FontWeight','bold','Color','k','FontSize',18);
ylabel(ax,units,'FontWeight','bold','Color','k','FontSize',18);
title(ax,chartTitle,'FontWeight','bold','Color','k','FontSize',24);
legend(ax,lines,seriesNames,'Orientation','horizontal','Location','southoutside', ...
    'Box','off','FontSize',15,'TextColor','k','Color','w','AutoUpdate','off');
xlim(ax,[t(1) t(end)]);
finite = values(isfinite(values));
if ~isempty(finite)
    limits = [min(finite) max(finite)];
    margin = max(0.05,0.18*diff(limits));
    ylim(ax,[limits(1)-margin limits(2)+margin]);
end
% Dense traces label their largest absolute excursion and last finite value.
labels = gobjects(0);
for k = 1:size(values,2)
    finiteIndices = find(isfinite(values(:,k)));
    if isempty(finiteIndices)
        continue
    end
    [~,peak] = max(abs(values(finiteIndices,k)));
    indices = [finiteIndices(peak) finiteIndices(end)];
    names = ["Peak" "Final"];
    for j = 1:2
        index = indices(j);
        v = values(index,k);
        if j == 2 && abs(v-values(indices(1),k)) <= max(1e-9,abs(v)*1e-6)
            continue
        end
        displayValue = v;
        if abs(displayValue) < 0.005
            displayValue = 0; % Suppress negative zero only in the rounded label.
        end
        labelText = sprintf('%s: %.2f',names(j),displayValue);
        duplicate = false;
        for other = labels
            anchor = other.UserData;
            duplicate = duplicate || (strcmp(other.String,labelText) && ...
                abs(t(index)-anchor(1)) <= 0.005*diff(ax.XLim) && ...
                abs(v-anchor(2)) <= max(0.005,0.002*diff(ax.YLim)));
        end
        if duplicate
            continue
        end
        plot(ax,t(index),v,'o','MarkerFaceColor',colors(k,:),'MarkerEdgeColor',colors(k,:), ...
            'MarkerSize',8,'HandleVisibility','off');
        label = placeLabel(ax,t(index),v,labelText,labels);
        labels(end+1) = label; %#ok<AGROW>
    end
end
exportgraphics(fig,file,'Resolution',100);
end

function label = placeLabel(ax,time,value,labelText,existing)
% Keep labels inside the axes and separate labels from adjacent series.
x = (time-ax.XLim(1))/diff(ax.XLim);
y = (value-ax.YLim(1))/diff(ax.YLim);
x = min(0.99,max(0.01,x));
alignment = 'left';
if x > 0.5
    alignment = 'right';
end
label = text(ax,x,y,labelText,'Units','normalized','Color','k','FontSize',15, ...
    'HorizontalAlignment',alignment,'VerticalAlignment','middle','UserData',[time value]);
offsets = [0.05 -0.05 0.12 -0.12 0.19 -0.19 0.26 -0.26 0.33 -0.33];
if value < 0
    offsets = -offsets;
end
for offset = offsets
    label.Position = [x min(0.95,max(0.05,y+offset)) 0];
    drawnow;
    extent = label.Extent;
    overlaps = false;
    for other = existing
        otherExtent = other.Extent;
        overlaps = overlaps || (extent(1) < otherExtent(1)+otherExtent(3) && ...
            extent(1)+extent(3) > otherExtent(1) && ...
            extent(2) < otherExtent(2)+otherExtent(4) && extent(2)+extent(4) > otherExtent(2));
    end
    if ~overlaps
        break
    end
end
end
