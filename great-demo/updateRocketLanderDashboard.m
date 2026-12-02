function updateRocketLanderDashboard(x,y,vx,vy,theta,omega,missionBudget,actualGimbal,thrustLevel,thrustDirection,state,result,score,desiredVx,phoneDiagnostic,countdown,controlDiagnostic,reset,enabled,externalForce,forceDiagnostic,catchX,catchVx)
% updateRocketLanderDashboard
%
% Catch Your Spaceship dashboard.
%
% State 0 explicitly reports when MATLAB Mobile sensor data has
% not yet been recognized.
%
% The student can open MATLAB Mobile, enable Orientation, and
% begin streaming after the Simulink model has already started.
%
% Once valid orientation samples arrive:
%
%   Waiting for phone
%       ->
%   Phone calibration
%       ->
%   Control handoff
%       ->
%   Countdown
%       ->
%   Phone steering
%
% VISUAL LANGUAGE
%
%   Blue curved line:
%       Historical vehicle trajectory.
%
%   Gray vehicle:
%       True body attitude.
%
%   Yellow engine:
%       Physical gimbal angle (no visual amplification).
%
%   Cyan straight arrow:
%       True physical thrust vector.

if nargin < 20
    externalForce = 0;
end
if nargin < 21
    forceDiagnostic = zeros(1,3);
end
if nargin < 22
    catchX = 0;
end
if nargin < 23
    catchVx = 0;
end
% result is retained as an explicit mission output in the model interface.
if enabled <= 0.5
    return
end

persistent fig
persistent reconnectButton
persistent restartButton
persistent ax

persistent vehicleBody
persistent vehicleStripe
persistent leftFin
persistent rightFin

persistent engineMount
persistent engineShaft
persistent nozzleBell
persistent exhaustPlume

persistent thrustLine
persistent thrustHead
persistent trajectory
persistent positionMarker
persistent positionLabel

persistent catchCorridor
persistent leftArm
persistent rightArm
persistent catchZoneLabel
persistent catchArmsLabel

persistent telemetryText
persistent stateText
persistent commandText
persistent controllerText
persistent guidanceText

persistent centerMessage
persistent centerSubMessage
persistent resultText

persistent previousState
persistent catchAnimation
persistent activeControlCounter
persistent frameCounter
persistent manualFailureReason
model = rocketActiveModel();
manualMode = false;
movingMode = false;
if bdIsLoaded(model)
    challengeBlock = [model '/Challenge Mode'];
    challengeMode = slResolve(get_param(challengeBlock,'Value'),challengeBlock);
    manualMode = challengeMode == 2 || challengeMode == 3;
    movingMode = challengeMode == 3;
end
if isempty(frameCounter) || reset > 0.5
    frameCounter = 0;
end
frameCounter = frameCounter + 1;
% The preview renders less often; phone, guidance, and dynamics run at 50 Hz.
renderInterval = 10;
if strcmp(rocketActiveModel(),'RocketLanderPreview')
    renderInterval = 20;
end
if mod(frameCounter,renderInterval) ~= 1 && state < 6
    return
end
if reset > 0.5
    manualFailureReason = '';
end
if manualMode && state == 7 && ...
        (isempty(previousState) || previousState ~= 7 || isempty(manualFailureReason))
    manualFailureReason = manualCatchFailure(x,vx,vy,missionBudget,catchX,catchVx,movingMode);
end

%% =========================================================
% STATE TRACKING
% ==========================================================

if isempty(previousState)

    previousState = state;

    catchAnimation = 0;
    activeControlCounter = 0;

elseif state ~= previousState

    previousState = state;

    if state == 4
        activeControlCounter = 13;
        if renderInterval == 20
            activeControlCounter = 7;
        end
    else
        activeControlCounter = 0;
    end

    if state == 6
        catchAnimation = 0;
    end

end

%% =========================================================
% CREATE FIGURE
% ==========================================================

if isempty(fig) || ~isvalid(fig)

    oldDashboard = findall(groot,'Type','figure','Name','Catch Your Spaceship');
    if ~isempty(oldDashboard)
        close(oldDashboard);
    end
    fig = figure( ...
        'Name','Catch Your Spaceship', ...
        'NumberTitle','off', ...
        'Visible','on', ...
        'Color','w', ...
        'Position',[40 40 1450 820]);
    setappdata(fig,'RocketLanderModel',rocketActiveModel());

    restartButton = uicontrol(fig,'Style','pushbutton','Units','normalized', ...
        'Position',[0.705 0.94 0.127 0.042],'String','Restart Mission', ...
        'Tag','RocketRestartButton','UserData',false, ...
        'FontSize',11,'FontWeight','bold','ForegroundColor',[0.1 0.2 0.3], ...
        'BackgroundColor',[0.91 0.95 1.0], ...
        'TooltipString','Start a new mission and recalibrate the existing phone.', ...
        'Callback',@resetRocketLanderDemo);

    reconnectButton = uicontrol(fig,'Style','pushbutton','Units','normalized', ...
        'Position',[0.843 0.94 0.127 0.042],'String','Reconnect Phone', ...
        'FontSize',11,'FontWeight','bold','ForegroundColor',[0.1 0.2 0.3], ...
        'BackgroundColor',[0.91 0.95 1.0], ...
        'TooltipString','Restart the MATLAB Mobile receiver and orientation logging; preserve flight state.', ...
        'Callback',@reconnectRocketPhone);

    ax = axes( ...
        fig, ...
        'Position',[0.055 0.13 0.62 0.79]);

    hold(ax,'on');
    grid(ax,'on');

    axis(ax,[-20 20 -1 34]);
    axis(ax,'manual');
    ax.DataAspectRatio = [1 1 1]; % Preserve physical angle and metre proportions.

    ax.Color = [1 1 1];
    ax.XColor = [0 0 0];
    ax.YColor = [0 0 0];
    ax.GridColor = [0.20 0.32 0.45];
    ax.GridAlpha = 0.28;
    ax.FontSize = 14;

    xlabel( ...
        ax, ...
        'Horizontal Alignment (m)', ...
        'Color','k', ...
        'FontWeight','bold');

    ylabel( ...
        ax, ...
        'Altitude (m)', ...
        'Color','k', ...
        'FontWeight','bold');

    if movingMode
        dashboardTitle = 'MOVING CATCH CHALLENGE';
    elseif manualMode
        dashboardTitle = 'MANUAL CATCH CHALLENGE';
    else
        dashboardTitle = 'CATCH YOUR SPACESHIP';
    end
    title( ...
        ax, ...
        dashboardTitle, ...
        'Color','k', ...
        'FontSize',23, ...
        'FontWeight','bold');

    if manualMode
        physicsCaption = 'Simplified upright model | Lunar gravity | Direct thrust | Ideal clamp capture';
    else
        physicsCaption = 'Cylinder + cone | Lunar gravity | Thrust length scaled | Ideal clamp capture';
    end
    annotation(fig,'textbox',[0.055 0.015 0.62 0.035], ...
        'String',physicsCaption, ...
        'EdgeColor','none','FontSize',10,'Color','k','HorizontalAlignment','center');

    %% Lunar surface

    patch( ...
        ax, ...
        [-20 20 20 -20], ...
        [-1 -1 0 0], ...
        [0.10 0.13 0.18], ...
        'EdgeColor','none');

    plot( ...
        ax, ...
        [-20 20], ...
        [0 0], ...
        'Color',[0.62 0.68 0.74], ...
        'LineWidth',5);

    %% Catch corridor

    catchCorridor = rectangle( ...
        ax, ...
        'Position',[-1.0 1.9 2.0 2.2], ...
        'FaceColor','none', ...
        'EdgeColor',[0.0 0.45 0.20], ...
        'LineStyle','--', ...
        'LineWidth',2.5,'Tag','RocketCatchCorridor');

    catchZoneLabel = text( ...
        ax, ...
        -5.0, ...
        3.0, ...
        'CATCH ZONE', ...
        'HorizontalAlignment','right', ...
        'Color',[0.0 0.45 0.20], ...
        'FontSize',10, ...
        'FontWeight','bold');

    %% Catch mechanism
    %
    % Only catch arms are shown. No tall tower walls are drawn.

    leftArm = plot( ...
        ax, ...
        [-4 -1.65], ...
        [3 3], ...
        'Color',[1.00 0.78 0.12], ...
        'LineWidth',9,'Tag','RocketCatchArmLeft');

    rightArm = plot( ...
        ax, ...
        [4 1.65], ...
        [3 3], ...
        'Color',[1.00 0.78 0.12], ...
        'LineWidth',9,'Tag','RocketCatchArmRight');

    catchArmsLabel = text( ...
        ax, ...
        4.5, ...
        1.6, ...
        'CATCH ARMS', ...
        'HorizontalAlignment','left', ...
        'Color',[0.25 0.25 0.25], ...
        'FontSize',9, ...
        'FontWeight','bold');

    %% Trajectory

    trajectory = animatedline( ...
        ax, ...
        'Color',[0.14 0.62 0.94], ...
        'LineWidth',2.2);

    %% Vehicle body

    vehicleBody = patch( ...
        ax, ...
        'XData',[0 0 0], ...
        'YData',[0 0 0], ...
        'FaceColor',[0.82 0.85 0.88], ...
        'EdgeColor','k', ...
        'LineWidth',2);

    vehicleStripe = plot( ...
        ax, ...
        [0 0], ...
        [0 0], ...
        'Color',[0.08 0.10 0.13], ...
        'LineWidth',4,'Tag','RocketCaptureCollar');

    leftFin = patch( ...
        ax, ...
        'XData',[0 0 0], ...
        'YData',[0 0 0], ...
        'FaceColor',[0.16 0.18 0.22], ...
        'EdgeColor',[0.82 0.87 0.92], ...
        'LineWidth',1.2);

    rightFin = patch( ...
        ax, ...
        'XData',[0 0 0], ...
        'YData',[0 0 0], ...
        'FaceColor',[0.16 0.18 0.22], ...
        'EdgeColor',[0.82 0.87 0.92], ...
        'LineWidth',1.2);

    %% Engine

    engineMount = plot( ...
        ax, ...
        [0 0], ...
        [0 0], ...
        'Color',[0.92 0.95 1.00], ...
        'LineWidth',5);

    engineShaft = plot( ...
        ax, ...
        [0 0], ...
        [0 0], ...
        'Color',[1.00 0.82 0.08], ...
        'LineWidth',6);

    nozzleBell = patch( ...
        ax, ...
        'XData',[0 0 0 0], ...
        'YData',[0 0 0 0], ...
        'FaceColor',[1.00 0.82 0.08], ...
        'EdgeColor',[1.00 0.94 0.40], ...
        'LineWidth',1.4);

    exhaustPlume = patch( ...
        ax, ...
        'XData',[0 0 0], ...
        'YData',[0 0 0], ...
        'FaceColor',[1.00 0.34 0.03], ...
        'EdgeColor',[1.00 0.80 0.14], ...
        'LineWidth',1);

    %% Straight thrust vector

    thrustLine = plot( ...
        ax, ...
        [0 0], ...
        [0 0], ...
        'Color',[0 0.65 0.75], ...
        'LineWidth',4);

    thrustHead = patch( ...
        ax, ...
        'XData',[0 0 0], ...
        'YData',[0 0 0], ...
        'FaceColor',[0 0.65 0.75], ...
        'EdgeColor',[0.80 1.00 1.00], ...
        'LineWidth',1);

    %% Selected horizontal position
    positionMarker = plot(ax,NaN,NaN,'o','MarkerSize',18,'LineWidth',2, ...
        'Color',[0.05 0.25 0.55],'MarkerFaceColor','none','Tag','RocketPositionMarker','Visible','off');
    positionLabel = text(ax,0,0,'DESIRED POSITION','Color',[0.05 0.25 0.55], ...
        'FontWeight','bold','FontSize',10,'HorizontalAlignment','center', ...
        'VerticalAlignment','bottom','BackgroundColor','none', ...
        'Tag','RocketPositionLabel','Visible','off');

    %% Information panels

    telemetryText = annotation( ...
        fig, ...
        'textbox', ...
        [0.705 0.65 0.265 0.27], ...
        'Color','k', ...
        'EdgeColor',[0.25 0.50 0.78], ...
        'BackgroundColor',[1 1 1], ...
        'FontName','FixedWidth', ...
        'FontSize',12, ...
        'FitBoxToText','off');

    stateText = annotation( ...
        fig, ...
        'textbox', ...
        [0.705 0.58 0.265 0.065], ...
        'Color',[0.0 0.45 0.20], ...
        'EdgeColor','none', ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'FontSize',15, ...
        'FontWeight','bold');

    commandText = annotation( ...
        fig, ...
        'textbox', ...
        [0.705 0.42 0.265 0.145], ...
        'Color','k', ...
        'EdgeColor',[1.00 0.25 0.82], ...
        'BackgroundColor',[1 1 1], ...
        'FontName','FixedWidth', ...
        'FontSize',12, ...
        'FontWeight','bold', ...
        'FitBoxToText','off');

    controllerText = annotation( ...
        fig, ...
        'textbox', ...
        [0.705 0.23 0.265 0.165], ...
        'Color','k', ...
        'EdgeColor',[0.0 0.45 0.20], ...
        'BackgroundColor',[1 1 1], ...
        'FontName','FixedWidth', ...
        'FontSize',12, ...
        'FontWeight','bold', ...
        'FitBoxToText','off');

    if manualMode
        controllerText.Visible = 'off';
        initialThrottle = rocketManualThrottle('get',0);
        throttleLabel = uicontrol(fig,'Style','text','Units','normalized', ...
            'Position',[0.705 0.345 0.265 0.035], ...
            'String',sprintf('THROTTLE: %.0f%%  |  HOVER: 66%%',100*initialThrottle), ...
            'FontSize',12,'FontWeight','bold','BackgroundColor','w', ...
            'ForegroundColor',[0.10 0.10 0.10], ...
            'HorizontalAlignment','center','Tag','RocketManualThrottleLabel');
        throttleSlider = uicontrol(fig,'Style','slider','Units','normalized', ...
            'Position',[0.73 0.295 0.215 0.04],'Min',0,'Max',1, ...
            'Value',initialThrottle,'SliderStep',[0.01 0.10], ...
            'BackgroundColor',[0.90 0.92 0.94], ...
            'Tag','RocketManualThrottle', ...
            'TooltipString','0% turns the engine off. Below 66% speeds descent; above 66% slows descent.', ...
            'Callback',@(source,~) updateManualThrottle(source,throttleLabel));
        setappdata(fig,'RocketManualThrottle',throttleSlider);
        uicontrol(fig,'Style','text','Units','normalized', ...
            'Position',[0.705 0.205 0.265 0.085], ...
            'String',{'0%: ENGINE OFF'; '<66%: DESCENT SPEEDS UP'; ...
            '~66%: VERTICAL SPEED HOLDS'; '>66%: DESCENT SLOWS'}, ...
            'FontSize',10,'BackgroundColor','w','ForegroundColor',[0.15 0.15 0.15], ...
            'HorizontalAlignment','center','Tag','RocketManualThrottleHelp');
    end

    guidanceText = annotation( ...
        fig, ...
        'textbox', ...
        [0.705 0.025 0.265 0.175], ...
        'Color','k', ...
        'EdgeColor',[0.40 0.43 0.53], ...
        'BackgroundColor',[1 1 1], ...
        'FontSize',12, ...
        'FontWeight','bold', ...
        'FitBoxToText','off');

    centerMessage = annotation( ...
        fig, ...
        'textbox', ...
        [0.12 0.48 0.48 0.18], ...
        'String','', ...
        'Color','k', ...
        'EdgeColor','none', ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'FontSize',30, ...
        'FontWeight','bold', ...
        'Visible','off');

    centerSubMessage = annotation( ...
        fig, ...
        'textbox', ...
        [0.12 0.37 0.48 0.12], ...
        'String','', ...
        'Color',[0.1 0.15 0.2], ...
        'EdgeColor','none', ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'FontSize',15, ...
        'FontWeight','bold', ...
        'Visible','off');

    resultText = annotation( ...
        fig, ...
        'textbox', ...
        [0.12 0.44 0.48 0.22], ...
        'String','', ...
        'Color','k', ...
        'EdgeColor','none', ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'FontSize',27, ...
        'FontWeight','bold', ...
        'Visible','off','Tag','RocketCatchResult');

end

if isempty(fig) || ~isvalid(fig)
    return;
end

%% =========================================================
% ACTIVE STEERING
% ==========================================================

effectivePosition = controlDiagnostic(1);
updatePositionMarker(positionMarker,positionLabel,effectivePosition,x,y,state);
precisionLock = controlDiagnostic(4) > 0.5;
if reset > 0.5 && ~isempty(trajectory) && isvalid(trajectory)
    clearpoints(trajectory);
    previousState = 0;
    activeControlCounter = 0;
    catchAnimation = 0;
end

%% =========================================================
% VEHICLE GEOMETRY
% ==========================================================

p = rocketParameters();
% Cylinder and pointed nose use the same geometry/COM as the rigid-body model.
bodyX = p.bodyRadius*[-1 1 1 0 -1];
bodyY = [-p.centerOfMass -p.centerOfMass p.bodyLength-p.centerOfMass ...
    p.bodyLength+p.noseHeight-p.centerOfMass p.bodyLength-p.centerOfMass];
stripeX = p.bodyRadius*[-1 1];
stripeY = [0 0]; % Capture collar coincides with center of mass.
% Small decorative details have no separate mass or aerodynamic force model.
leftFinX = p.bodyRadius*[-1 -1.5 -1];
leftFinY = [-0.9 -1.45 -1.45];
rightFinX = -leftFinX;
rightFinY = leftFinY;

[bodyXWorld,bodyYWorld] = ...
    rotatePoints(bodyX,bodyY,x,y,theta);

[stripeXWorld,stripeYWorld] = ...
    rotatePoints(stripeX,stripeY,x,y,theta);

[leftFinXWorld,leftFinYWorld] = ...
    rotatePoints(leftFinX,leftFinY,x,y,theta);

[rightFinXWorld,rightFinYWorld] = ...
    rotatePoints(rightFinX,rightFinY,x,y,theta);

set(vehicleBody,'XData',bodyXWorld,'YData',bodyYWorld);
set(vehicleStripe,'XData',stripeXWorld,'YData',stripeYWorld);
set(leftFin,'XData',leftFinXWorld,'YData',leftFinYWorld);
set(rightFin,'XData',rightFinXWorld,'YData',rightFinYWorld);

%% =========================================================
% ENGINE
% ==========================================================

[engineMountTopX,engineMountTopY] = ...
    rotatePoints(0,-p.lever+0.15,x,y,theta);

[engineBaseX,engineBaseY] = ...
    rotatePoints(0,-p.lever,x,y,theta);

set( ...
    engineMount, ...
    'XData',[engineMountTopX engineBaseX], ...
    'YData',[engineMountTopY engineBaseY]);

visualGimbal = ...
    actualGimbal;

visualEngineAngle = ...
    theta-visualGimbal;

engineLength = p.nozzleLength;

engineEndX = ...
    engineBaseX ...
    - sind(visualEngineAngle)*engineLength;

engineEndY = ...
    engineBaseY ...
    - cosd(visualEngineAngle)*engineLength;

set( ...
    engineShaft, ...
    'XData',[engineBaseX engineEndX], ...
    'YData',[engineBaseY engineEndY]);

downX = ...
    -sind(visualEngineAngle);

downY = ...
    -cosd(visualEngineAngle);

sideX = ...
    cosd(visualEngineAngle);

sideY = ...
    -sind(visualEngineAngle);

bellLength = p.bellLength;

bellBottomX = ...
    engineEndX+bellLength*downX;

bellBottomY = ...
    engineEndY+bellLength*downY;

bellX = [ ...
    engineEndX-0.11*sideX
    bellBottomX-0.27*sideX
    bellBottomX+0.27*sideX
    engineEndX+0.11*sideX];

bellY = [ ...
    engineEndY-0.11*sideY
    bellBottomY-0.27*sideY
    bellBottomY+0.27*sideY
    engineEndY+0.11*sideY];

set(nozzleBell,'XData',bellX,'YData',bellY);

%% Exhaust

if state >= 6 || thrustLevel <= 0.001

    plumeX = [bellBottomX bellBottomX bellBottomX];
    plumeY = [bellBottomY bellBottomY bellBottomY];

else

    plumeLength = ...
        min(0.65+1.35*thrustLevel,max(0,(bellBottomY-0.05)/max(0.2,cosd(visualEngineAngle))));

    plumeWidth = ...
        0.20+0.12*thrustLevel;

    plumeTipX = ...
        bellBottomX+plumeLength*downX;

    plumeTipY = ...
        bellBottomY+plumeLength*downY;

    plumeX = [ ...
        bellBottomX-plumeWidth*sideX
        plumeTipX
        bellBottomX+plumeWidth*sideX];

    plumeY = [ ...
        bellBottomY-plumeWidth*sideY
        plumeTipY
        bellBottomY+plumeWidth*sideY];

end

set(exhaustPlume,'XData',plumeX,'YData',plumeY);

%% =========================================================
% STRAIGHT THRUST VECTOR
% ==========================================================

if state >= 6

    vectorLength = 0;

else

    vectorLength = ...
        4.2*thrustLevel;

end

unitVectorX = ...
    sind(thrustDirection);

unitVectorY = ...
    cosd(thrustDirection);

vectorStartX = engineBaseX;
vectorStartY = engineBaseY;

vectorEndX = ...
    vectorStartX+vectorLength*unitVectorX;

vectorEndY = ...
    vectorStartY+vectorLength*unitVectorY;

set( ...
    thrustLine, ...
    'XData',[vectorStartX vectorEndX], ...
    'YData',[vectorStartY vectorEndY]);

if vectorLength <= 0.001

    headX = [vectorEndX vectorEndX vectorEndX];
    headY = [vectorEndY vectorEndY vectorEndY];

else

    perpendicularX = unitVectorY;
    perpendicularY = -unitVectorX;

    headBaseX = ...
        vectorEndX-0.48*unitVectorX;

    headBaseY = ...
        vectorEndY-0.48*unitVectorY;

    headX = [ ...
        vectorEndX
        headBaseX+0.22*perpendicularX
        headBaseX-0.22*perpendicularX];

    headY = [ ...
        vectorEndY
        headBaseY+0.22*perpendicularY
        headBaseY-0.22*perpendicularY];

end

set(thrustHead,'XData',headX,'YData',headY);

%% Trajectory

addpoints(trajectory,x,y);

%% =========================================================
% CATCH ARMS
% ==========================================================

if state == 6

    catchAnimation = ...
        1;

else

    catchAnimation = 0;

end

leftBase = catchX-1.65;
rightBase = catchX+1.65;
leftTipX = leftBase + catchAnimation*(stripeXWorld(1)-leftBase);

rightTipX = rightBase + catchAnimation*(stripeXWorld(2)-rightBase);

leftTipY = 3 + catchAnimation*(stripeYWorld(1)-3);
rightTipY = 3 + catchAnimation*(stripeYWorld(2)-3);
set(leftArm,'XData',[catchX-4 leftTipX],'YData',[3 leftTipY]);
set(rightArm,'XData',[catchX+4 rightTipX],'YData',[3 rightTipY]);
catchCorridor.Position = [catchX-1.0 1.9 2.0 2.2];
catchZoneLabel.Position = [catchX-5.0 3.0 0];
catchArmsLabel.Position = [catchX+4.5 1.6 0];

%% Catch readiness

catchReady = ...
    abs(x-catchX) <= 1.00 && ...
    abs(vx-catchVx) <= 0.35 && ...
    abs(vy) <= 0.35 && ...
    abs(theta) <= 3.00 && ...
    abs(omega) <= 2.00;

if state == 6
    catchCorridor.Visible = 'off';
else
    catchCorridor.Visible = 'on';
end

if state == 6 || catchReady

    catchCorridor.EdgeColor = ...
        [0.0 0.45 0.20];

    catchCorridor.LineStyle = '-';

else

    catchCorridor.EdgeColor = ...
        [1.00 0.70 0.10];

    catchCorridor.LineStyle = '--';

end

%% =========================================================
% TELEMETRY
% ==========================================================

if state == 4
    phonePositionText = sprintf('PHONE COMMAND  %+5.2f m/s',desiredVx);
else
    phonePositionText = 'PHONE COMMAND         --';
end
telemetryText.String = { ...
    'CATCH TELEMETRY'
    sprintf('ALTITUDE        %5.1f m',y)
    sprintf('VEHICLE POSITION %5.1f m',x)
    phonePositionText
    sprintf('DESIRED POSITION %+5.1f m',effectivePosition)
    'CATCH ZONE        0.0 m'
    sprintf('DESCENT         %5.2f m/s',vy)
    sprintf('SIDEWAYS        %5.2f m/s',vx)
    sprintf('ATTITUDE        %5.1f deg',theta)
    sprintf('MISSION BUDGET  %5.1f percent',missionBudget)
    sprintf('SCORE           %5.0f',score)};

centerMessage.Visible = 'off';
centerSubMessage.Visible = 'off';
resultText.Visible = 'off';

centerMessage.FontSize = 30;
centerMessage.Position = [0.12 0.48 0.48 0.18];
centerSubMessage.Position = [0.12 0.37 0.48 0.12];

%% =========================================================
% STATE 0: WAITING FOR PHONE
% ==========================================================

if state == 0

    stateText.String = { ...
        'MISSION STATE'
        'WAITING FOR PHONE'};

    stateText.Color = ...
        [1.00 0.70 0.10];

    commandText.String = { ...
        'WAITING FOR PHONE DATA'
        ''
        'OPEN MATLAB MOBILE'
        ''
        'AUTOPILOT HOLDING'};

    controllerText.String = { ...
        'FLIGHT CONTROLLER'
        ''
        'POSITION:  AUTOMATIC'
        'TVC:       AUTOMATIC'
        'THRUST:    AUTOMATIC'};

    guidanceText.String = { ...
        'CONNECT PHONE'
        ''
        '1. Open MATLAB Mobile'
        '2. Connect to MATLAB'
        '3. Open Sensors'
        '4. Enable Orientation'
        '5. Start streaming'};

    centerMessage.String = ...
        'WAITING FOR PHONE';

    centerMessage.Color = ...
        [1.00 0.55 0.10];

    centerMessage.Visible = ...
        'on';

    centerSubMessage.String = { ...
        'OPEN MATLAB MOBILE'
        'ENABLE ORIENTATION AND STREAM TO MATLAB'
        'MATLAB RETRIES AUTOMATICALLY'};

    centerSubMessage.Visible = ...
        'on';

%% =========================================================
% STATE 1: CALIBRATION
% ==========================================================

elseif state == 1

    stateText.String = { ...
        'MISSION STATE'
        'PHONE CALIBRATION'};

    stateText.Color = ...
        [0.0 0.4 0.6];

    commandText.String = { ...
        'PHONE CONNECTED'
        ''
        'HOLD IN NEUTRAL POSITION'
        'KEEP PHONE STEADY'
        ''
        'CALIBRATING...'};

    controllerText.String = { ...
        'AUTOPILOT ACTIVE'
        ''
        'POSITION:  AUTOMATIC'
        'TVC:       AUTOMATIC'
        'THRUST:    AUTOMATIC'};

    guidanceText.String = { ...
        'SETUP'
        ''
        'A level phone holds'
        'the selected position.'
        ''
        'Use small tilts afterward.'};

    centerMessage.String = ...
        'PHONE CONNECTED';

    centerMessage.Color = ...
        [0.0 0.45 0.20];

    centerMessage.Visible = ...
        'on';

    centerSubMessage.String = { ...
        'CALIBRATING PHONE'
        'HOLD IN YOUR NEUTRAL POSITION'};

    centerSubMessage.Visible = ...
        'on';

%% =========================================================
% STATE 2: HANDOFF
% ==========================================================

elseif state == 2

    stateText.String = { ...
        'MISSION STATE'
        'CONTROL HANDOFF'};

    stateText.Color = ...
        [1.00 0.80 0.15];

    commandText.String = { ...
        'CALIBRATION COMPLETE'
        ''
        'TILT TO MOVE THE MARKER'
        'LEVEL PHONE TO HOLD IT'};

    controllerText.String = { ...
        'AUTOPILOT ACTIVE'
        ''
        'POSITION:  AUTOMATIC'
        'TVC:       AUTOMATIC'
        'THRUST:    AUTOMATIC'};

    guidanceText.String = { ...
        'GET READY'
        ''
        'Tilt to move the marker.'
        'Level the phone to hold it.'
        'The vehicle follows it.'};

    centerMessage.String = { ...
        'CALIBRATION COMPLETE'
        'TAKE STEERING CONTROL'};

    centerMessage.FontSize = 26;

    centerMessage.Color = ...
        [1.00 0.78 0.12];

    centerMessage.Visible = ...
        'on';

    centerSubMessage.String = ...
        'AUTOPILOT STILL ACTIVE';

    centerSubMessage.Visible = ...
        'on';

%% =========================================================
% STATE 3: COUNTDOWN
% ==========================================================

elseif state == 3

    stateText.String = { ...
        'MISSION STATE'
        'CONTROL HANDOFF'};

    stateText.Color = ...
        [1.00 0.80 0.15];

    commandText.String = { ...
        'CALIBRATION COMPLETE'
        ''
        'LEFT   = MARKER LEFT'
        'RIGHT  = MARKER RIGHT'
        'LEVEL  = HOLD MARKER'};

    controllerText.String = { ...
        'AUTOPILOT ACTIVE'
        ''
        'POSITION: AUTOMATIC'
        'TVC:      AUTOMATIC'
        'READY:    YES'};

    guidanceText.String = { ...
        'GET READY'
        ''
        'Phone steering'
        'is about to transfer.'};

    countValue = ...
        clampValue(round(countdown),1,3);

    centerMessage.String = ...
        num2str(countValue);

    centerMessage.FontSize = 64;

    centerMessage.Color = ...
        [1.00 0.48 0.05];

    centerMessage.Visible = ...
        'on';

    centerSubMessage.String = ...
        'PHONE STEERING IN';

    centerSubMessage.Visible = ...
        'on';

%% =========================================================
% STATES 4 AND 5: ACTIVE FLIGHT
% ==========================================================

elseif state == 4 || state == 5

    if state == 4
        missionLabel = 'PHONE GUIDANCE';
    else
        missionLabel = 'PRECISION CAPTURE ACTIVE';
    end

    stateText.String = { ...
        'MISSION STATE'
        missionLabel};

    stateText.Color = ...
        [0.0 0.45 0.20];

    if phoneDiagnostic(10) > 0.5
        steeringText = 'PHONE SIGNAL LOST';
    elseif phoneDiagnostic(9) > 0.5
        steeringText = 'PHONE DATA DELAYED';
    elseif y <= p.blendAltitude
        steeringText = 'CENTERING ASSIST';
    elseif desiredVx > 0.05
        steeringText = 'MOVING MARKER RIGHT';
    elseif desiredVx < -0.05
        steeringText = 'MOVING MARKER LEFT';
    else
        steeringText = 'MARKER HELD';
    end
    commandText.String = { ...
        'SELECTED POSITION'
        steeringText
        sprintf('DESIRED X: %+5.2f m',effectivePosition)
        sprintf('VEHICLE X: %+5.2f m',x)
        sprintf('OFFSET:    %+5.2f m',effectivePosition-x)};

    controllerText.String = { ...
        'FLIGHT CONTROLLER + TVC'
        ''
        sprintf('SIDEWAYS: %+5.2f m/s',vx)
        sprintf('GIMBAL:   %+5.1f deg',actualGimbal)
        sprintf('THRUST:    %5.0f percent',100*thrustLevel)
        sprintf('ATTITUDE: %+5.1f deg',theta)};

    if state == 4 && activeControlCounter > 0

        centerMessage.String = ...
            'PHONE STEERING ACTIVE';

        centerMessage.Color = ...
            [0.0 0.45 0.20];

        centerMessage.Visible = ...
            'on';

        centerSubMessage.String = { ...
            'TILT TO MOVE THE MARKER'
            'FLIGHT CONTROLLER FOLLOWS'};

        centerSubMessage.Visible = ...
            'on';

        activeControlCounter = ...
            activeControlCounter-1;

    end

    if state == 5

        guidanceText.String = { ...
            'FINAL ALIGNMENT'
            ''
            'CENTER PHONE'
            ''
            'CONTROLLER CENTERS AT'
            'THE CATCH CENTER'};

    elseif y <= p.blendAltitude

        guidanceText.String = { ...
            'CENTERING ASSIST'
            ''
            'GUIDANCE BLENDS TOWARD'
            'THE CATCH ZONE'
            ''
            'USE SMALL CORRECTIONS'};

    elseif abs(desiredVx) > 0.05 && abs(effectivePosition) >= p.steeringLimit-0.01 && ...
            sign(desiredVx) == sign(effectivePosition)

        guidanceText.String = { ...
            'STEERING LIMIT'
            ''
            'TILT TOWARD THE CATCH ZONE'
            ''
            'LEVEL THE PHONE TO HOLD'};

    elseif abs(desiredVx) > 0.05

        guidanceText.String = { ...
            'PHONE STEERING'
            ''
            'TILT TO MOVE THE MARKER'
            ''
            'LEVEL THE PHONE TO HOLD'};

    else

        guidanceText.String = { ...
            'MARKER HELD'
            ''
            'CONTROLLER GUIDES TOWARD IT'
            ''
            'GUIDE IT TO THE CATCH ZONE'};

    end

%% =========================================================
% STATE 6: CAUGHT
% ==========================================================

elseif state == 6

    stateText.String = { ...
        'MISSION STATE'
        'VEHICLE CAUGHT'};

    stateText.Color = ...
        [0.0 0.45 0.20];

    commandText.String = { ...
        'CATCH COMPLETE'
        ''
        sprintf('OFFSET:   %+5.2f m',x)
        sprintf('SIDEWAYS: %+5.2f m/s',vx)
        sprintf('DESCENT:  %+5.2f m/s',vy)};

    controllerText.String = { ...
        'VEHICLE SECURED'
        ''
        sprintf('ATTITUDE: %+5.1f deg',theta)
        sprintf('ROTATION: %+5.1f deg/s',omega)
        sprintf('BUDGET:      %5.1f percent',missionBudget)};

    guidanceText.String = { ...
        'RESULT'
        ''
        'SUCCESSFUL CATCH'
        ''
        sprintf('FINAL SCORE: %.0f',score)};

    resultText.String = { ...
        'CATCH SUCCESSFUL'
        'VEHICLE SECURED'
        sprintf('SCORE: %.0f',score)};

    resultText.Color = ...
        [0.0 0.45 0.20];

    resultText.Visible = ...
        'on';

%% =========================================================
% STATE 7: MISSED
% ==========================================================

else

    stateText.String = { ...
        'MISSION STATE'
        'CATCH MISSED'};

    stateText.Color = ...
        [1.00 0.28 0.18];

    if abs(x) > 1.00

        failureReason = ...
            'OUTSIDE CATCH ZONE';

    elseif abs(vx) > 0.35

        failureReason = ...
            'SIDEWAYS SPEED TOO HIGH';

    elseif abs(vy) > 0.35

        failureReason = ...
            'DESCENT SPEED TOO HIGH';

    elseif abs(theta) > 3.00

        failureReason = ...
            'VEHICLE NOT UPRIGHT';

    else

        failureReason = ...
            'ROTATION TOO HIGH';

    end

    commandText.String = { ...
        'CATCH ATTEMPT COMPLETE'
        ''
        sprintf('OFFSET:   %+5.2f m',x)
        sprintf('SIDEWAYS: %+5.2f m/s',vx)
        sprintf('DESCENT:  %+5.2f m/s',vy)};

    controllerText.String = { ...
        'CATCH CONDITIONS'
        ''
        sprintf('ATTITUDE: %+5.1f deg',theta)
        sprintf('ROTATION: %+5.1f deg/s',omega)
        ''
        failureReason};

    guidanceText.String = { ...
        'RESULT'
        ''
        'CATCH MISSED'
        ''
        failureReason};

    resultText.String = { ...
        'CATCH MISSED'
        failureReason
        sprintf('SCORE: %.0f',score)};

    resultText.Color = ...
        [1.00 0.25 0.15];

    resultText.Visible = ...
        'on';

end

% Force is an actual plant input; instructions refer to its applied direction.
if state == 4 && forceDiagnostic(1) > 0.5 && abs(externalForce) > 1
    if externalForce <= 0
        pushDirection = 'LEFT';
    else
        pushDirection = 'RIGHT';
    end
    centerMessage.Position = [0.12 0.80 0.48 0.09];
    centerMessage.String = ['EXTERNAL FORCE PUSHING ' pushDirection];
    centerMessage.FontSize = 23;
    centerMessage.Color = [0.65 0.15 0.05];
    centerMessage.Visible = 'on';
    centerSubMessage.Visible = 'off';
    guidanceText.String = {'EXTERNAL FORCE'; sprintf('Applied force: %+.0f N',externalForce); ...
        'GUIDE MARKER TO CATCH ZONE'; 'LEVEL PHONE TO HOLD IT'};
end
% Freshness overlays apply even while the stationary phone reports zero.
if state == 1
    commandText.String = {'CALIBRATING PHONE'; 'HOLD PHONE IN NEUTRAL POSITION'; ...
        sprintf('Progress: %.0f percent',100*phoneDiagnostic(4)); ...
        sprintf('Spread: %.1f deg',phoneDiagnostic(5)); ...
        sprintf('Fresh samples: %.0f',phoneDiagnostic(11)); ...
        sprintf('Rejected: %.0f',phoneDiagnostic(12))};
end
if state == 5
    commandText.String = {'CATCH ZONE CENTER'; 'PRECISION CAPTURE ACTIVE'; ...
        sprintf('Position error: %+.2f m',-x); sprintf('Horizontal: %+.2f m/s',vx); ...
        sprintf('Attitude: %+.1f deg',theta); sprintf('Rotation: %+.1f deg/s',omega)};
    if precisionLock
        guidanceText.String = {'CATCH LOCK'; 'CONTROLLED CATCH DESCENT'};
    elseif controlDiagnostic(5) < -0.1
        guidanceText.String = {'ALIGNING'; 'SLOW APPROACH'; 'CONTROLLER CENTERS THE VEHICLE'};
    else
        guidanceText.String = {'ALIGNING'; 'HOLDING ALTITUDE'; 'CONTROLLER CENTERS THE VEHICLE'};
    end
end
if state >= 1 && state <= 5 && phoneDiagnostic(9) > 0.5
    centerMessage.String = 'PHONE DATA DELAYED';
    centerMessage.FontSize = 24;
    centerMessage.Visible = 'on';
    centerSubMessage.String = sprintf('Last fresh sample %.1f s ago',phoneDiagnostic(2));
    centerSubMessage.Visible = 'on';
elseif state >= 4 && state <= 5 && phoneDiagnostic(10) > 0.5
    centerMessage.String = 'PHONE SIGNAL LOST';
    centerMessage.FontSize = 24;
    centerMessage.Visible = 'on';
    centerSubMessage.String = 'SIDEWAYS MOTION WILL SLOW';
    centerSubMessage.Visible = 'on';
end
if state == 0 && phoneDiagnostic(3) > 0 && ~phoneDiagnostic(10)
    centerMessage.String = 'PHONE CONNECTED';
    commandText.String = {'PHONE CONNECTED'; sprintf('Fresh samples: %.0f / 5',phoneDiagnostic(3)); 'AUTOPILOT HOLDING'};
    centerMessage.Color = [0 0.45 0.2];
    centerSubMessage.String = 'WAITING FOR FRESH ORIENTATION SAMPLES';
end
if result < 0 && missionBudget <= 0
    resultText.String = {'CATCH MISSED'; 'MISSION BUDGET EXHAUSTED'};
end

[~,requested,processed,phoneStatus] = rocketMobileConnection('get',[]);
model = rocketActiveModel();
modelLoaded = bdIsLoaded(model);
if modelLoaded
    mode = str2double(get_param([model '/Phone Mode'],'Value'));
    if ~restartButton.UserData
        restartButton.String = 'Restart Mission';
        restartButton.Enable = 'on';
    end
else
    mode = NaN;
    restartButton.String = 'Open model';
    restartButton.Enable = 'off';
end
if state == 0 && mode == 0
    switch phoneStatus
        case 'checking'
            centerMessage.String = 'CHECKING FOR PHONE';
            centerSubMessage.String = 'MATLAB WILL KEEP TRYING';
        case 'in_use'
            centerMessage.String = 'PHONE ALREADY IN USE';
            centerMessage.FontSize = 24;
            centerSubMessage.String = {'RELEASE THE EXISTING MATLAB CONNECTION'; ...
                'THEN PRESS RECONNECT PHONE'};
            guidanceText.String = {'PHONE CONNECTION IN USE'; ''; ...
                'RELEASE THE EXISTING'; 'RECEIVER, THEN RETRY'};
        case 'multiple'
            centerMessage.String = 'MULTIPLE PHONES AVAILABLE';
            centerMessage.FontSize = 23;
            centerSubMessage.String = 'SELECT A PHONE BY NAME IN MATLAB';
            guidanceText.String = {'MORE THAN ONE PHONE'; ''; ...
                'SELECT A PHONE BY NAME'; 'THEN RETRY'};
        case 'error'
            centerMessage.String = 'PHONE CONNECTION ERROR';
            centerMessage.FontSize = 24;
            centerSubMessage.String = {'CHECK SENSOR ACCESS AND STREAMING'; ...
                'MATLAB WILL KEEP TRYING'};
        otherwise
            % The normal waiting and calibration messages remain visible.
    end
end
if requested > processed
    reconnectButton.String = 'Reconnecting...';
    reconnectButton.Enable = 'off';
else
    reconnectButton.String = 'Reconnect Phone';
    reconnectButton.Enable = 'on';
end
if modelLoaded
    if mode == 2
        reconnectButton.String = 'Synthetic preview';
        reconnectButton.Enable = 'off';
    elseif mode ~= 0
        reconnectButton.String = 'Phone input disabled';
        reconnectButton.Enable = 'off';
    elseif state >= 6
        reconnectButton.String = 'Mission finished';
        reconnectButton.Enable = 'off';
    elseif ~strcmp(get_param(model,'SimulationStatus'),'running')
        reconnectButton.String = 'Start model to connect';
        reconnectButton.Enable = 'off';
    end
else
    reconnectButton.String = 'Start model to connect';
    reconnectButton.Enable = 'off';
end
if manualMode
    positionMarker.Visible = 'off';
    positionLabel.Visible = 'off';
    thrustLine.Visible = 'off';
    thrustHead.Visible = 'off';
    controllerText.Visible = 'off';
    manualSideThrust = controlDiagnostic(2);
    if phoneDiagnostic(9) > 0.5 || phoneDiagnostic(10) > 0.5
        manualSideThrust = 0;
    end
    telemetryText.String = { ...
        'MANUAL FLIGHT'
        sprintf('ALTITUDE         %5.1f m',y)
        sprintf('POSITION         %+5.1f m',x)
        sprintf('CATCH ZONE       %+5.1f m',catchX)
        sprintf('VERTICAL SPEED   %+5.2f m/s',vy)
        sprintf('SIDEWAYS SPEED   %+5.2f m/s',vx)
        sprintf('SIDE THRUST      %+5.0f percent',100*manualSideThrust)
        sprintf('MISSION BUDGET   %5.1f percent',missionBudget)
        sprintf('SCORE             %5.0f',score)};
    if movingMode
        lines = telemetryText.String;
        telemetryText.String = [lines(1:6); {sprintf('SPEED VS ARMS    %+5.2f m/s',vx-catchVx)}; lines(7:end)];
    end
    slider = getappdata(fig,'RocketManualThrottle');
    if ~isempty(slider) && isgraphics(slider)
        if state >= 6
            slider.Enable = 'off';
        else
            slider.Enable = 'on';
        end
    end
    if state == 0
        commandText.String = {'MANUAL CHALLENGE'; ''; 'WAITING FOR PHONE DATA'; ...
            ''; 'ROCKET PAUSED BEFORE START'};
        if ~any(strcmp(phoneStatus,{'in_use','multiple','error'}))
            guidanceText.String = {'CONNECT PHONE'; ''; 'OPEN MATLAB MOBILE'; ...
                'ENABLE ORIENTATION'; 'STREAM TO MATLAB'};
        end
    elseif state == 1
        guidanceText.String = {'MANUAL CHALLENGE'; ''; 'HOLD PHONE STEADY'; ...
            'TILT FOR SIDE THRUST'; 'USE SLIDER FOR THROTTLE'};
    elseif state == 2 || state == 3
        stateText.String = {'MISSION STATE'; 'GET READY'};
        commandText.String = {'CALIBRATION COMPLETE'; ''; 'TILT FOR SIDE THRUST'; ...
            'SLIDER CONTROLS THROTTLE'};
        guidanceText.String = {'GET READY'; ''; 'LEVEL PHONE: NO SIDE THRUST'; ...
            'OPPOSITE TILT SLOWS DRIFT'};
        centerSubMessage.String = 'MANUAL FLIGHT STARTS AFTER COUNTDOWN';
    elseif state == 4 || state == 5
        stateText.String = {'MISSION STATE'; 'MANUAL FLIGHT'};
        commandText.String = {'MANUAL CONTROL'; ...
            sprintf('SIDE THRUST: %+5.0f%%',100*manualSideThrust); ...
            sprintf('SIDEWAYS: %+5.2f m/s',vx); ...
            sprintf('VERTICAL: %+5.2f m/s',vy)};
        guidanceText.String = {'CATCH THE ROCKET'; ''; ...
            'TILT TO APPLY SIDE THRUST'; 'LEVEL = NO SIDE THRUST'; ...
            'TILT OPPOSITE TO BRAKE'; 'BOTH SPEEDS BELOW 0.35 m/s'};
        if movingMode
            guidanceText.String = {'CATCH THE MOVING ARMS'; ...
                'TILT TO APPLY SIDE THRUST'; 'LEVEL = NO SIDE THRUST'; ...
                'TILT OPPOSITE TO BRAKE'; 'SIDE SPEED DIFF BELOW 0.35 m/s'; ...
                'VERTICAL SPEED BELOW 0.35 m/s'};
        end
        if phoneDiagnostic(10) > 0.5
            stateText.String = {'MISSION STATE'; 'PHONE SIGNAL LOST'};
            stateText.Color = [0.65 0.28 0];
            commandText.String = {'FLIGHT PAUSED'; ''; 'RECONNECT PHONE'; ...
                'WAITING FOR FRESH DATA'};
            centerMessage.Visible = 'off';
            centerSubMessage.Visible = 'off';
        elseif phoneDiagnostic(9) > 0.5
            stateText.String = {'MISSION STATE'; 'PHONE DATA DELAYED'};
            stateText.Color = [0.65 0.28 0];
            commandText.String = {'MANUAL CONTROL'; ''; 'SIDE THRUST OFF'; ...
                'WAITING FOR FRESH DATA'};
            centerMessage.Visible = 'off';
            centerSubMessage.Visible = 'off';
        else
            centerMessage.Visible = 'off';
            centerSubMessage.Visible = 'off';
        end
    end
    if movingMode && state >= 6
        commandText.String = {'CATCH ATTEMPT COMPLETE'; ''; ...
            sprintf('OFFSET:   %+5.2f m',x-catchX); ...
            sprintf('SIDEWAYS: %+5.2f m/s',vx); ...
            sprintf('VERTICAL: %+5.2f m/s',vy)};
    end
    if state == 7
        guidanceText.String = {'RESULT'; ''; 'CATCH MISSED'; ''; manualFailureReason};
        resultText.String = {'CATCH MISSED'; manualFailureReason; sprintf('SCORE: %.0f',score)};
    end
end
drawnow limitrate;

end

%% ========================================================================
function updateManualThrottle(slider,label)
value = rocketManualThrottle('set',get(slider,'Value'));
if isgraphics(label)
    set(label,'String',sprintf('THROTTLE: %.0f%%  |  HOVER: 66%%',100*value));
end
end

%% ========================================================================
function reason = manualCatchFailure(x,vx,vy,budget,catchX,catchVx,movingMode)
if budget <= 0
    reason = 'BUDGET EXHAUSTED';
else
    ratios = [abs(x-catchX) abs(vx-catchVx)/0.35 abs(vy)/0.35];
    [worst,index] = max(ratios);
    if worst <= 1
        reason = 'CATCH MISSED';
    elseif index == 1
        reason = 'OUTSIDE CATCH ZONE';
    elseif index == 2 && movingMode
        reason = 'SPEED VS ARMS TOO HIGH';
    elseif index == 2
        reason = 'SIDEWAYS SPEED TOO HIGH';
    else
        reason = 'DESCENT TOO FAST';
    end
end
end

%% ========================================================================
function updatePositionMarker(marker,label,reference,x,y,state)
if state >= 4 && state <= 5 && isfinite(reference)
    set(marker,'XData',reference,'YData',y,'Visible','on');
    if reference >= x
        labelX = reference+0.9;
        alignment = 'left';
    else
        labelX = reference-0.9;
        alignment = 'right';
    end
    labelY = clampValue(y+1.3,4.5,32.5);
    set(label,'Position',[labelX labelY 0],'HorizontalAlignment',alignment,'Visible','on');
else
    set(marker,'Visible','off');
    set(label,'Visible','off');
end
end

%% ========================================================================
function [worldX,worldY] = rotatePoints( ...
    localX,localY,centerX,centerY,angleDegrees)

cosAngle = cosd(angleDegrees);
sinAngle = sind(angleDegrees);

worldX = ...
    centerX ...
    + cosAngle.*localX ...
    + sinAngle.*localY;

worldY = ...
    centerY ...
    - sinAngle.*localX ...
    + cosAngle.*localY;

end

%% ========================================================================
function output = clampValue(inputValue,minimumValue,maximumValue)

if inputValue > maximumValue

    output = maximumValue;

elseif inputValue < minimumValue

    output = minimumValue;

else

    output = inputValue;

end

end
