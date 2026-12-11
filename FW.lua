local TweenService=game:GetService("TweenService")
local UserInputService=game:GetService("UserInputService")
local FlowLib={}

-- 1. VENTANA PRINCIPAL (COMPACTADA)
function FlowLib.CreateWindow(parent,titleText)
	local Window=Instance.new("Frame");Window.Name="MainWindow";Window.Size=UDim2.fromOffset(520,340);Window.Position=UDim2.fromScale(0.5,0.5);Window.AnchorPoint=Vector2.new(0.5,0.5);Window.BackgroundColor3=Color3.fromRGB(12,12,12);Window.BorderSizePixel=0;Window.ClipsDescendants=false;Window.Parent=parent
	Instance.new("UICorner",Window).CornerRadius=UDim.new(0,8)

	local BottomBorder=Instance.new("Frame");BottomBorder.Name="BottomOutline";BottomBorder.Size=UDim2.new(1,0,0,2);BottomBorder.Position=UDim2.new(0,0,1,-2);BottomBorder.BackgroundColor3=Color3.fromRGB(255,255,255);BottomBorder.BorderSizePixel=0;BottomBorder.ZIndex=5;BottomBorder.Parent=Window

	local OuterBar=Instance.new("Frame");OuterBar.Name="OuterHandleBar";OuterBar.Size=UDim2.fromOffset(140,4);OuterBar.Position=UDim2.new(0.5,0,0,-10);OuterBar.AnchorPoint=Vector2.new(0.5,0.5);OuterBar.BackgroundColor3=Color3.fromRGB(235,235,235);OuterBar.BorderSizePixel=0;OuterBar.ZIndex=6;OuterBar.Parent=Window
	Instance.new("UICorner",OuterBar).CornerRadius=UDim.new(1,0)
	OuterBar.MouseEnter:Connect(function() TweenService:Create(OuterBar,TweenInfo.new(0.15,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(172,4)}):Play() end)
	OuterBar.MouseLeave:Connect(function() TweenService:Create(OuterBar,TweenInfo.new(0.15,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(140,4)}):Play() end)

	local TitleLabel=Instance.new("TextLabel");TitleLabel.Name="TitleLabel";TitleLabel.Size=UDim2.new(1,-24,0,20);TitleLabel.Position=UDim2.fromOffset(12,6);TitleLabel.BackgroundTransparency=1;TitleLabel.TextColor3=Color3.fromRGB(240,240,240);TitleLabel.TextXAlignment=Enum.TextXAlignment.Left;TitleLabel.Font=Enum.Font.GothamBold;TitleLabel.TextSize=13;TitleLabel.Text=titleText or "FlowLib";TitleLabel.Parent=Window

	local dragging,dragOffset=false,Vector2.zero
	local function beginDrag(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
			dragging=true
			local m=Vector2.new(input.Position.X,input.Position.Y)
			dragOffset=m-(Window.AbsolutePosition+Window.AbsoluteSize*Window.AnchorPoint)
		end
	end
	Window.InputBegan:Connect(beginDrag);OuterBar.InputBegan:Connect(beginDrag)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
			local p=Vector2.new(input.Position.X,input.Position.Y)-dragOffset
			Window.Position=UDim2.fromOffset(p.X,p.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end
	end)

	local TabBar=Instance.new("Frame");TabBar.Name="TabBar";TabBar.Size=UDim2.new(1,-24,0,34);TabBar.Position=UDim2.fromOffset(12,30);TabBar.BackgroundTransparency=1;TabBar.Parent=Window
	local TabLayout=Instance.new("UIListLayout");TabLayout.FillDirection=Enum.FillDirection.Horizontal;TabLayout.Padding=UDim.new(0,8);TabLayout.Parent=TabBar

	local ContentArea=Instance.new("ScrollingFrame");ContentArea.Name="ContentArea";ContentArea.Size=UDim2.new(1,-24,1,-78);ContentArea.Position=UDim2.fromOffset(12,70);ContentArea.BackgroundTransparency=1;ContentArea.ScrollBarThickness=3;ContentArea.CanvasSize=UDim2.fromOffset(0,0);ContentArea.AutomaticCanvasSize=Enum.AutomaticSize.Y;ContentArea.Parent=Window
	local ContentLayout=Instance.new("UIListLayout");ContentLayout.Padding=UDim.new(0,10);ContentLayout.Parent=ContentArea

	return {Root=Window,TabBar=TabBar,ContentArea=ContentArea,OuterBar=OuterBar}
end

-- ============================================================================
-- 2. COMPONENTES (LIMPIEZA LIGERA)
-- ============================================================================

local function createWhiteKnobWithShadow(parent)
	local Shadow = Instance.new("Frame")
	Shadow.Name = "KnobShadow"; Shadow.Size = UDim2.fromOffset(18, 18); Shadow.Position = UDim2.new(0, 0, 0.5, 2)
	Shadow.AnchorPoint = Vector2.new(0, 0.5); Shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	Shadow.BackgroundTransparency = 0.45; Shadow.BorderSizePixel = 0; Shadow.ZIndex = 3; Shadow.Parent = parent
	Instance.new("UICorner", Shadow).CornerRadius = UDim.new(1, 0)

	local Knob = Instance.new("Frame")
	Knob.Name = "WhiteKnob"; Knob.Size = UDim2.fromOffset(18, 18); Knob.Position = UDim2.new(0, 0, 0.5, 0)
	Knob.AnchorPoint = Vector2.new(0, 0.5); Knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Knob.BorderSizePixel = 0; Knob.ZIndex = 4; Knob.Parent = parent
	Instance.new("UICorner", Knob).CornerRadius = UDim.new(1, 0)

	return Knob, Shadow
end

function FlowLib.CreateTabButton(tabBar, text, onClick)
	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.fromOffset(110, 32); Btn.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
	Btn.BackgroundTransparency = 0; Btn.TextColor3 = Color3.fromRGB(255, 255, 255); Btn.Text = text
	Btn.Font = Enum.Font.GothamMedium; Btn.TextSize = 13; Btn.BorderSizePixel = 0; Btn.Parent = tabBar
	Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 6)

	local BottomLine = Instance.new("Frame")
	BottomLine.Size = UDim2.new(1, -12, 0, 2); BottomLine.Position = UDim2.new(0, 6, 1, -2)
	BottomLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255); BottomLine.BorderSizePixel = 0; BottomLine.Parent = Btn

	local LeftCorner = Instance.new("Frame")
	LeftCorner.Size = UDim2.fromOffset(6, 6); LeftCorner.Position = UDim2.new(0, 0, 1, -6)
	LeftCorner.BackgroundColor3 = Color3.fromRGB(255, 255, 255); LeftCorner.BorderSizePixel = 0; LeftCorner.Parent = Btn
	Instance.new("UICorner", LeftCorner).CornerRadius = UDim.new(0, 6)

	local RightCorner = Instance.new("Frame")
	RightCorner.Size = UDim2.fromOffset(6, 6); RightCorner.Position = UDim2.new(1, -6, 1, -6)
	RightCorner.BackgroundColor3 = Color3.fromRGB(255, 255, 255); RightCorner.BorderSizePixel = 0; RightCorner.Parent = Btn
	Instance.new("UICorner", RightCorner).CornerRadius = UDim.new(0, 6)

	Btn.MouseButton1Click:Connect(function() if onClick then onClick() end end)
	return Btn
end

function FlowLib.CreateToggle(container, labelText, defaultState, callback)
	local state = defaultState or false

	local Row = Instance.new("Frame")
	Row.Size = UDim2.new(1, 0, 0, 36); Row.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	Row.BorderSizePixel = 0; Row.Parent = container
	Instance.new("UICorner", Row).CornerRadius = UDim.new(0, 6)

	local Label = Instance.new("TextLabel")
	Label.Size = UDim2.new(1, -70, 1, 0); Label.Position = UDim2.fromOffset(12, 0); Label.BackgroundTransparency = 1
	Label.TextColor3 = Color3.fromRGB(240, 240, 240); Label.TextXAlignment = Enum.TextXAlignment.Left
	Label.Font = Enum.Font.Gotham; Label.TextSize = 13; Label.Text = labelText; Label.Parent = Row

	local Switch = Instance.new("TextButton")
	Switch.Size = UDim2.fromOffset(44, 22); Switch.Position = UDim2.new(1, -54, 0.5, 0); Switch.AnchorPoint = Vector2.new(0, 0.5)
	Switch.Text = ""; Switch.AutoButtonColor = false
	Switch.BackgroundColor3 = state and Color3.fromRGB(85, 85, 85) or Color3.fromRGB(35, 35, 35)
	Switch.BackgroundTransparency = 0.25; Switch.BorderSizePixel = 0; Switch.Parent = Row
	Instance.new("UICorner", Switch).CornerRadius = UDim.new(1, 0)

	local Stroke = Instance.new("UIStroke")
	Stroke.Color = Color3.fromRGB(255, 255, 255); Stroke.Thickness = 1.2; Stroke.Transparency = 0.25; Stroke.Parent = Switch

	local Knob, Shadow = createWhiteKnobWithShadow(Switch)

	local function refreshVisual(instant)
		local targetX = state and 24 or 2
		local targetColor = state and Color3.fromRGB(85, 85, 85) or Color3.fromRGB(35, 35, 35)
		local info = instant and TweenInfo.new(0) or TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		TweenService:Create(Knob, info, { Position = UDim2.new(0, targetX, 0.5, 0) }):Play()
		TweenService:Create(Shadow, info, { Position = UDim2.new(0, targetX, 0.5, 2) }):Play()
		TweenService:Create(Switch, info, { BackgroundColor3 = targetColor, BackgroundTransparency = 0.25 }):Play()
		TweenService:Create(Stroke, info, { Transparency = 0.25 }):Play()
	end

	refreshVisual(true)
	Switch.MouseButton1Click:Connect(function()
		state = not state
		refreshVisual(false)
		if callback then callback(state) end
	end)
	return Switch
end

function FlowLib.CreateSlider(container, labelText, minVal, maxVal, defaultVal, callback)
	minVal = minVal or 0; maxVal = maxVal or 100
	local value = math.clamp(defaultVal or minVal, minVal, maxVal)

	local Box = Instance.new("Frame")
	Box.Size = UDim2.new(1, 0, 0, 52); Box.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	Box.BorderSizePixel = 0; Box.Parent = container
	Instance.new("UICorner", Box).CornerRadius = UDim.new(0, 6)

	local Title = Instance.new("TextLabel")
	Title.Size = UDim2.new(1, -64, 0, 20); Title.Position = UDim2.fromOffset(12, 6); Title.BackgroundTransparency = 1
	Title.TextColor3 = Color3.fromRGB(240, 240, 240); Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Font = Enum.Font.Gotham; Title.TextSize = 13; Title.Text = labelText; Title.Parent = Box

	local ValueLbl = Instance.new("TextLabel")
	ValueLbl.Size = UDim2.fromOffset(44, 20); ValueLbl.Position = UDim2.new(1, -54, 0, 6); ValueLbl.BackgroundTransparency = 1
	ValueLbl.TextColor3 = Color3.fromRGB(200, 200, 200); ValueLbl.TextXAlignment = Enum.TextXAlignment.Right
	ValueLbl.Font = Enum.Font.GothamMedium; ValueLbl.TextSize = 12; ValueLbl.Text = tostring(value); ValueLbl.Parent = Box

	local Track = Instance.new("Frame")
	Track.Size = UDim2.new(1, -24, 0, 8); Track.Position = UDim2.new(0, 12, 1, -16)
	Track.BackgroundColor3 = Color3.fromRGB(0, 0, 0); Track.BorderSizePixel = 0; Track.Parent = Box
	Instance.new("UICorner", Track).CornerRadius = UDim.new(1, 0)

	local Fill = Instance.new("Frame")
	Fill.Size = UDim2.new(0, 0, 1, 0); Fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Fill.BorderSizePixel = 0; Fill.ZIndex = 2; Fill.Parent = Track
	Instance.new("UICorner", Fill).CornerRadius = UDim.new(1, 0)

	local Gradient = Instance.new("UIGradient")
	Gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255))
	})
	Gradient.Parent = Fill

	local Knob, Shadow = createWhiteKnobWithShadow(Track)

	local function setAlpha(alpha)
		alpha = math.clamp(alpha, 0, 1)
		value = math.floor((minVal + (maxVal - minVal) * alpha) + 0.5)
		ValueLbl.Text = tostring(value)
		local xPos = alpha * math.max(Track.AbsoluteSize.X, 1)
		Fill.Size = UDim2.new(alpha, 0, 1, 0)
		Knob.Position = UDim2.new(0, xPos, 0.5, 0)
		Shadow.Position = UDim2.new(0, xPos, 0.5, 2)
		if callback then callback(value) end
	end

	local sliding = false
	Track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			setAlpha((input.Position.X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1))
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setAlpha((input.Position.X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1))
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = false end
	end)

	task.defer(function() setAlpha((value - minVal) / math.max((maxVal - minVal), 1)) end)
	return Box
end

return FlowLib
