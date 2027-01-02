-- Aiove HUB 源码（本地开发用，带批注）
-- 发布：sh tools/publish.sh "标题" "描述" "图标"
-- 发布时只对副本去注释/改名/加密，本文件保持可读
do
	local G = _G
	local function def(n, f)
		if G[n] == nil then
			G[n] = f
		end
	end
	def("getgenv", function()
		return G
	end)
	def("setclipboard", function(s)
		s = tostring(s or "")
		if type(G.toclipboard) == "function" then
			pcall(G.toclipboard, s)
			return
		end
		if type(G.writefile) == "function" then
			pcall(G.writefile, "Aiove_clip.txt", s)
		end
		pcall(function()
			print("[Aiove·剪贴板] " .. string.sub(s, 1, 200))
		end)
	end)
	def("toclipboard", function(s)
		if type(G.setclipboard) == "function" then
			pcall(G.setclipboard, s)
		end
	end)
	def("identifyexecutor", function()
		return "Unknown", "0"
	end)
	def("getexecutorname", function()
		return "Unknown"
	end)
	def("getrawmetatable", function(o)
		local ok, mt = pcall(function()
			return debug.getmetatable(o)
		end)
		if ok then
			return mt
		end
		return nil
	end)
	def("setreadonly", function()
		return true
	end)
	def("isreadonly", function()
		return false
	end)
	def("newcclosure", function(f)
		return f
	end)
	def("getnamecallmethod", function()
		local ok, n = pcall(function()
			return debug.info(2, "n")
		end)
		if ok then
			return n
		end
		return nil
	end)
	def("hookmetamethod", function(obj, method, hook)
		local mt = nil
		pcall(function()
			mt = debug.getmetatable(obj)
		end)
		if mt and type(mt[method]) == "function" then
			return mt[method]
		end
		return function() end
	end)
	def("hookfunction", function(old, new)
		return old
	end)
	def("checkcaller", function()
		return false
	end)
	def("setthreadidentity", function() end)
	def("getscriptbytecode", function()
		return ""
	end)
	def("queue_on_teleport", function(s) end)
	def("firetouchinterest", function() end)
	def("fireclickdetector", function() end)
	def("getconnections", function()
		return {}
	end)
	def("getcustomasset", function(p)
		return p
	end)
	def("gethui", function()
		local ok, cg = pcall(function()
			return game:GetService("CoreGui")
		end)
		if ok then
			return cg
		end
		return nil
	end)
	def("request", function(o)
		return { StatusCode = 0, Body = "", Success = false }
	end)
	def("http_request", function(o)
		return { StatusCode = 0, Body = "", Success = false }
	end)
end
print("[Aiove] 载入开始（如果你的控制台看不到这行，说明执行器没跑起来）")
local M = {}
M.VERSION = "2.5.2"
M.bootQuiet = true
        M.Players = game:GetService("Players")
        M.ReplicatedStorage = game:GetService("ReplicatedStorage")
        M.RunService = game:GetService("RunService")
        M.UserInputService = game:GetService("UserInputService")
        M.GuiService = game:GetService("GuiService")
        M.ContextActionService = game:GetService("ContextActionService")
        M.HttpService = game:GetService("HttpService")
        M.Workspace = game:GetService("Workspace")
        M.TeleportService = game:GetService("TeleportService")
        M.LocalPlayer = M.Players.LocalPlayer
if not M.LocalPlayer then
	M.Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	M.LocalPlayer = M.Players.LocalPlayer
end
        M.BOOT_LOG = "AioveBoot.log"
        M.BOOT_T0 = os.clock()
        function M.bootLog(tag)
	pcall(function()
		local line = string.format("%s +%.2fs %s\n", os.date("%H:%M:%S"), os.clock() - M.BOOT_T0, tag)
		if type(appendfile) == "function" then
			appendfile(M.BOOT_LOG, line)
		else
			local old = ""
			pcall(function() old = readfile(M.BOOT_LOG) or "" end)
			writefile(M.BOOT_LOG, old .. line)
		end
	end)
end
        function M.resolveGuiParent()
	local parent
	pcall(function()
		parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	end)
	if parent then
		return parent
	end
	pcall(function()
		parent = M.LocalPlayer:WaitForChild("PlayerGui", 3)
	end)
	if parent then
		return parent
	end
	pcall(function()
		parent = game:FindService("CoreGui")
	end)
	if parent then
		return parent
	end
	pcall(function()
		if type(gethui) == "function" then
			parent = gethui()
		end
	end)
	return parent
end
        pcall(function() writefile(M.BOOT_LOG, "") end)
        M.bootLog("脚本开始执行 " .. tostring(M.VERSION))
        pcall(function()
        	local old = getgenv and getgenv().AioveCleanup
        	if type(old) == "function" then old() end
        end)
        M.registerCleanup = function()
        	pcall(function()
        		local function sweep(parent)
        			if not parent then return end
        			for _, g in ipairs(parent:GetChildren()) do
        				if g:IsA("ScreenGui") and string.find(g.Name, "Aiove", 1, true) then
        					pcall(function() g:Destroy() end)
        				end
        			end
        		end
        		sweep(M.LocalPlayer:FindFirstChildOfClass("PlayerGui"))
        		pcall(function() sweep(game:GetService("CoreGui")) end)
        	end)
        end
        pcall(function()
        	if getgenv then getgenv().AioveCleanup = M.registerCleanup end
        end)
        M.UI_PARENT = M.resolveGuiParent()
	M.Splash = { gui = nil, bar = nil, pct = nil, tip = nil, sub = nil, done = false, step = 0 }
	function M.splashShow()
		pcall(function()
			if M.Splash.gui and M.Splash.gui.Parent then return end
			local function resolveParent()
				local p
				pcall(function() p = gethui and gethui() end)
				if not p then pcall(function() p = game:GetService("CoreGui") end) end
				if not p then pcall(function() p = M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui") end) end
				if not p then pcall(function() p = M.UI_PARENT end) end
				return p
			end
			local parent
			for i = 1, 10 do
				parent = resolveParent()
				if parent then break end
				task.wait(0.02)
			end
			if not parent then
				if M.bootLog then M.bootLog("引导页: 没有可用父级") end
				return
			end
			local g = Instance.new("ScreenGui")
			g.Name = M.randName("AioveSplash_")
			g.DisplayOrder = 2147483000
			g.IgnoreGuiInset = true
			g.ResetOnSpawn = false
			g.Parent = parent
			local dim = Instance.new("Frame")
			dim.Size = UDim2.fromScale(1, 1)
			dim.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
			dim.BackgroundTransparency = 0.55
			dim.Active = false
			dim.BorderSizePixel = 0
			dim.Parent = g
			local card = Instance.new("Frame")
			card.AnchorPoint = Vector2.new(0.5, 0.5)
			card.Position = UDim2.fromScale(0.5, 0.5)
			card.Size = UDim2.fromOffset(300, 276)
			card.BackgroundColor3 = Color3.fromRGB(24, 30, 42)
			card.BackgroundTransparency = 0.12
			card.BorderSizePixel = 0
			card.Parent = g
			local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 20); cc.Parent = card
			local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(120, 160, 200); stroke.Transparency = 0.6; stroke.Thickness = 1; stroke.Parent = card
			local logoUri = (M.logoAsset and M.logoAsset()) or nil
			if logoUri then
				local logo = Instance.new("ImageLabel")
				logo.Name = "AioveLogo"
				logo.AnchorPoint = Vector2.new(0.5, 0)
				logo.Position = UDim2.new(0.5, 0, 0, 20)
				logo.Size = UDim2.fromOffset(240, 100)
				logo.BackgroundTransparency = 1
				logo.BorderSizePixel = 0
				logo.Image = logoUri
				logo.ScaleType = Enum.ScaleType.Fit
				logo.Parent = card
			else
				local ring = Instance.new("Frame")
				ring.AnchorPoint = Vector2.new(0.5, 0)
				ring.Position = UDim2.new(0.5, 0, 0, 22)
				ring.Size = UDim2.fromOffset(84, 84)
				ring.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
				ring.BackgroundTransparency = 0.1
				ring.BorderSizePixel = 0
				ring.Parent = card
				local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(1, 0); rc.Parent = ring
				local rs = Instance.new("UIStroke"); rs.Color = Color3.fromRGB(150, 200, 240); rs.Transparency = 0.45; rs.Thickness = 2; rs.Parent = ring
				local mono = Instance.new("TextLabel")
				mono.Size = UDim2.fromScale(1, 1)
				mono.BackgroundTransparency = 1
				mono.Font = Enum.Font.GothamBlack
				mono.TextSize = 26
				mono.TextColor3 = Color3.fromRGB(235, 245, 255)
				mono.Text = "AVH"
				mono.Parent = ring
			end
			local title = Instance.new("TextLabel")
			title.Size = UDim2.new(1, 0, 0, 30)
			title.Position = UDim2.fromOffset(0, 126)
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.GothamBlack
			title.TextSize = 20
			title.TextColor3 = Color3.fromRGB(240, 245, 250)
			title.Text = "Aiove HUB"
			title.Parent = card
			local sub = Instance.new("TextLabel")
			sub.Size = UDim2.new(1, -32, 0, 34)
			sub.Position = UDim2.fromOffset(16, 156)
			sub.BackgroundColor3 = Color3.fromRGB(32, 38, 50)
			sub.BackgroundTransparency = 0.35
			sub.Font = Enum.Font.Gotham
			sub.TextSize = 11
			sub.TextColor3 = Color3.fromRGB(190, 205, 220)
			sub.Text = "加载中  /  正在加载 UI 库，第 1/5 次"
			sub.Parent = card
			local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 16); sc.Parent = sub
			local track = Instance.new("Frame")
			track.Size = UDim2.new(1, -86, 0, 6)
			track.Position = UDim2.new(0, 16, 0, 204)
			track.BackgroundColor3 = Color3.fromRGB(60, 68, 84)
			track.BorderSizePixel = 0
			track.Parent = card
			Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
			local bar = Instance.new("Frame")
			bar.Size = UDim2.fromScale(0.05, 1)
			bar.BackgroundColor3 = Color3.fromRGB(120, 205, 255)
			bar.BorderSizePixel = 0
			bar.Parent = track
			Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
			local pct = Instance.new("TextLabel")
			pct.Size = UDim2.fromOffset(60, 18)
			pct.Position = UDim2.new(1, -74, 0, 198)
			pct.BackgroundTransparency = 1
			pct.Font = Enum.Font.GothamBold
			pct.TextSize = 12
			pct.TextXAlignment = Enum.TextXAlignment.Right
			pct.TextColor3 = Color3.fromRGB(225, 232, 240)
			pct.Text = "5%"
			pct.Parent = card
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.fromOffset(150, 30)
			btn.Position = UDim2.new(0.5, -75, 0, 224)
			btn.BackgroundColor3 = Color3.fromRGB(40, 50, 66)
			btn.BackgroundTransparency = 0.25
			btn.BorderSizePixel = 0
			btn.Font = Enum.Font.Gotham
			btn.TextSize = 11
			btn.TextColor3 = Color3.fromRGB(170, 190, 210)
			btn.Text = "加载中"
			btn.AutoButtonColor = false
			btn.Parent = card
			Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 15)
			M.Splash.gui, M.Splash.bar, M.Splash.pct, M.Splash.sub = g, bar, pct, sub
			local closeBtn = Instance.new("TextButton")
			closeBtn.Size = UDim2.fromOffset(26, 26)
			closeBtn.Position = UDim2.new(1, -30, 0, 8)
			closeBtn.BackgroundColor3 = Color3.fromRGB(46, 52, 66)
			closeBtn.BackgroundTransparency = 0.25
			closeBtn.BorderSizePixel = 0
			closeBtn.Font = Enum.Font.GothamBold
			closeBtn.TextSize = 13
			closeBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
			closeBtn.Text = "X"
			closeBtn.Parent = card
			local quitBtn = Instance.new("TextButton")
			quitBtn.Size = UDim2.fromOffset(74, 24)
			quitBtn.Position = UDim2.new(0, 8, 0, 8)
			quitBtn.BackgroundColor3 = Color3.fromRGB(120, 40, 46)
			quitBtn.BackgroundTransparency = 0.15
			quitBtn.BorderSizePixel = 0
			quitBtn.Font = Enum.Font.GothamBold
			quitBtn.TextSize = 11
			quitBtn.TextColor3 = Color3.fromRGB(255, 226, 226)
			quitBtn.Text = "关闭脚本"
			quitBtn.ZIndex = 60
			quitBtn.Parent = card
			Instance.new("UICorner", quitBtn).CornerRadius = UDim.new(1, 0)
			quitBtn.MouseButton1Click:Connect(function()
				pcall(M.fullShutdown)
			end)
			Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(1, 0)
			closeBtn.MouseButton1Click:Connect(function()
				pcall(function()
					M.splashHide()
					M.healthHudStart()
					M.topRightStart()
				end)
			end)
		end)
	end
	function M.splashStep(percent, text)
		pcall(function()
			if M.Splash.done then return end
			if not M.Splash.gui then M.splashShow() end
			local p = math.clamp(percent, 0, 100)
			if text then
				local stage = math.clamp(math.ceil(p / 20), 1, 5)
				if p >= 100 then stage = 5 end
				M.Splash.step = stage
				if M.Splash.sub then
					M.Splash.sub.Text = "加载中  /  " .. tostring(text) .. "，第 " .. stage .. "/5 次"
				end
			end
			if M.Splash.bar then
				M.Splash.bar:TweenSize(UDim2.fromScale(p / 100, 1), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.25, true)
			end
			if M.Splash.pct then M.Splash.pct.Text = math.floor(p) .. "%" end
		end)
	end
	function M.splashFadeOut()
		pcall(function()
			local g = M.Splash.gui
			if not g then return end
			for _, d in ipairs(g:GetDescendants()) do
				if d:IsA("Frame") or d:IsA("TextLabel") or d:IsA("TextButton") then
					pcall(function()
						if d:IsA("TextLabel") or d:IsA("TextButton") then
							d.TextTransparency = 1
						else
							d.BackgroundTransparency = 1
						end
					end)
				end
			end
		end)
	end
	function M.splashHide()
		M.Splash.done = true
		local g = M.Splash.gui
		M.Splash.gui = nil
		pcall(function() if g then g:Destroy() end end)
	end
	M.SafeMode = false
	function M.askStartMode()
		local result = "normal"
		local parent = M.UI_PARENT
		if not (parent and parent.Parent ~= nil) then
			pcall(function() parent = gethui and gethui() end)
			if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
			if not parent then pcall(function() parent = M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui") end) end
		end
		if not parent then return "normal" end
		local g = Instance.new("ScreenGui")
		g.Name = M.randName("AioveStart_")
		g.DisplayOrder = 2147483001
		g.IgnoreGuiInset = true
		g.ResetOnSpawn = false
		g.Parent = parent
		local dim = Instance.new("Frame")
		dim.Size = UDim2.fromScale(1, 1)
		dim.BackgroundColor3 = Color3.fromRGB(8, 12, 20)
		dim.BackgroundTransparency = 0.4
		dim.BorderSizePixel = 0
		dim.Active = false
		dim.Parent = g
		local card = Instance.new("Frame")
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = UDim2.fromScale(0.5, 0.5)
		card.Size = UDim2.fromOffset(340, 272)
		card.BackgroundColor3 = Color3.fromRGB(24, 30, 42)
		card.BackgroundTransparency = 0.06
		card.BorderSizePixel = 0
		card.Parent = g
		local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 20); cc.Parent = card
		local cs = Instance.new("UIStroke"); cs.Color = Color3.fromRGB(120, 160, 200); cs.Transparency = 0.55; cs.Thickness = 1; cs.Parent = card
		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, 0, 0, 32)
		title.Position = UDim2.fromOffset(0, 20)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.TextSize = 22
		title.TextColor3 = Color3.fromRGB(240, 245, 250)
		title.Text = "Aiove HUB"
		title.Parent = card
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -32, 0, 22)
		sub.Position = UDim2.fromOffset(16, 56)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 12
		sub.TextColor3 = Color3.fromRGB(170, 190, 210)
		sub.Text = "请选择启动模式（先确认，再进入加载引导）"
		sub.Parent = card
		local tip = Instance.new("TextLabel")
		tip.Size = UDim2.new(1, -32, 0, 40)
		tip.Position = UDim2.fromOffset(16, 86)
		tip.BackgroundColor3 = Color3.fromRGB(32, 38, 50)
		tip.BackgroundTransparency = 0.25
		tip.Font = Enum.Font.Gotham
		tip.TextSize = 11
		tip.TextWrapped = true
		tip.TextColor3 = Color3.fromRGB(190, 205, 220)
		tip.Text = "安全模式：不加载主界面 UI，启动更快；\n正常加载：加载完整 Aiove HUB 界面。"
		tip.Parent = card
		local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0, 12); tc.Parent = tip
		local function makeButton(text, y, color, callback)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -32, 0, 44)
			b.Position = UDim2.fromOffset(16, y)
			b.BackgroundColor3 = color
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamBold
			b.TextSize = 15
			b.TextColor3 = Color3.fromRGB(245, 250, 255)
			b.Text = text
			b.AutoButtonColor = false
			b.Parent = card
			local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 14); c.Parent = b
			b.MouseButton1Click:Connect(callback)
			return b
		end
		local finished = false
		local function finish(mode)
			if finished then return end
			finished = true
			result = mode
			pcall(function() g:Destroy() end)
		end
		makeButton("正常加载", 142, Color3.fromRGB(36, 120, 70), function() finish("normal") end)
		makeButton("进入安全模式（不加载 UI）", 198, Color3.fromRGB(150, 96, 36), function() finish("safe") end)
		local timeout = 0
		while not finished do
			task.wait(0.05)
			timeout = timeout + 1
			if timeout > 12000 then finish("normal") end
		end
		return result
	end
	function M.utf8Sub(str, maxChars)
		str = tostring(str or "")
		local out, n = {}, 0
		for _, code in utf8.codes(str) do
			n = n + 1
			if n > maxChars then break end
			table.insert(out, utf8.char(code))
		end
		return table.concat(out)
	end
	function M.allOff()
		pcall(function()
			if M.stopPlayerFly then M.stopPlayerFly() end
			if M.stopAntiFly then M.stopAntiFly() end
			if M.stopWalkLoop then M.stopWalkLoop() end
			if M.stopNoclip then M.stopNoclip() end
			if M.stopJumpHandler then M.stopJumpHandler() end
			if M.God then M.God.enabled = false; if M.God.Stop then M.God.Stop() end end
			if M.Ultra then M.Ultra.enabled = false; if M.Ultra.Stop then M.Ultra.Stop() end end
			if M.GeneralPull then M.GeneralPull.enabled = false; if M.GeneralPull.Stop then M.GeneralPull.Stop() end end
			if M.NpcESP then M.NpcESP.enabled = false end
			if M.AutoAtk then M.AutoAtk.enabled = false end
			if M.stopAirWalk then M.stopAirWalk() end
		end)
		pcall(function()
			if M.ESP then
				M.ESP.enabled = false
				for pl in pairs(M.ESP.trackers or {}) do
					pcall(function() M.removeESP(pl) end)
				end
			end
		end)
		pcall(function()
			M.PlayerConfig.flyEnabled = false
			M.PlayerConfig.walkEnabled = false
			M.PlayerConfig.noclip = false
			M.PlayerConfig.infiniteJump = false
			M.PlayerConfig.flyAntiEnabled = false
		end)
		pcall(function()
			M.settings.autoRun = false
			M.settings.autoStand = false
			M.settings.autoGrab = false
			M.settings.firstPerson = false
			M.settings.forceThirdPerson = false
			if M.stopForceThirdPerson then pcall(M.stopForceThirdPerson) end
			M.settings.doubleJump = false
			M.settings.wallClimb = false
			M.settings.camWall = false
			M.settings.generalPull = false
			M.settings.fullBright = false
			M.settings.radar = false
			M.settings.itemSearchOn = false
			M.settings.skipCutscene = false
			if M.fullBrightSet then pcall(M.fullBrightSet, false) end
			if M.radarStop then pcall(M.radarStop) end
			if M.itemSearchStop then pcall(M.itemSearchStop) end
			if M.skipCutsceneStop then pcall(M.skipCutsceneStop) end
		end)
		M.ActiveFeatures = {}
		pcall(function()
			if M.WindUI and M.WindUI.Notify then
				M.WindUI:Notify({Title = "全部关闭", Content = "所有功能已归零", Duration = 3})
			end
		end)
	end
	function M.fullShutdown()
		M.shutdown = true
		pcall(M.teardownUI)
		pcall(M.allOff)
		pcall(function()
			-- 停止所有持续运行的开关/循环
			if M.stopAntiFlyPro then M.stopAntiFlyPro() end
			if M.stopAntiFlyUltra then M.stopAntiFlyUltra() end
			if M.stopVehicleFly then M.stopVehicleFly() end
			if M.stopSpectate then M.stopSpectate() end
			if M.stopForceThirdPerson then M.stopForceThirdPerson() end
			if M.stopStickFollow then M.stopStickFollow() end
			if M.stopTeleportLoop then M.stopTeleportLoop() end
			if M.aioveStopWaypointLoop then M.aioveStopWaypointLoop() end
			if M.aioveDestroyWaypointTool then M.aioveDestroyWaypointTool() end
			if M.autoTapStop then M.autoTapStop() end
			if M.chestEspStop then M.chestEspStop() end
			if M.hideTagsStop then M.hideTagsStop() end
			if M.minimapStop then M.minimapStop() end
			if M.destroyAimQuick then M.destroyAimQuick() end
			if M.WalkGuard and M.WalkGuard.stop then M.WalkGuard.stop() end
			if M.AntiRagdoll and M.AntiRagdoll.stop then M.AntiRagdoll.stop() end
			if M.hideTagsStop then M.hideTagsStop() end
			if M.autoTapStop then M.autoTapStop() end
			if M.destroyAimQuick then M.destroyAimQuick() end
			if M.destroyUniPanel then M.destroyUniPanel() end
			if M.destroyAntiFlyPanel then M.destroyAntiFlyPanel() end
			if M.destroyV3Quick then M.destroyV3Quick() end
			if M.destroyVehicleQuick then M.destroyVehicleQuick() end
			if M.destroyPlayerQuick then M.destroyPlayerQuick() end
			if M.destroyNoclipQuick then M.destroyNoclipQuick() end
			if M.setFastInteract then pcall(M.setFastInteract, false) end
			if M.Quality and M.Quality.saved then pcall(M.lowQuality, false) end
			if M.NpcESP then M.NpcESP.enabled = false end
			if M.AutoAtk then M.AutoAtk.enabled = false end
			if M.AimConfig then M.AimConfig.enabled = false end
			if M.SilentAim then M.SilentAim.enabled = false end
			if M.HitboxConfig then M.HitboxConfig.active = false end
			if M.AirWalk and M.AirWalk.enabled then M.stopAirWalk() end
			if M.SwordGuard then M.SwordGuard.enabled = false end
			if M.KickGuard then M.KickGuard.enabled = false end
			if M.DataGuard and M.DataGuard.Stop then M.DataGuard.Stop() end
			if M.AC then
				M.AC.enabled = false
				if M.AC.StopExtra then M.AC.StopExtra() end
				if M.AC.HideGuis then pcall(M.AC.HideGuis, false) end
				if M.AC.SetDemon then pcall(M.AC.SetDemon, false) end
			end
			if M.God and M.God.Stop then pcall(M.God.Stop) end
			if M.Guard and M.Guard.Stop then M.Guard.Stop() end
			if M.GameGuard then M.GameGuard.enabled = false end
			if M.PlayerConfig then
				M.PlayerConfig.flyEnabled = false
				M.PlayerConfig.flyAntiEnabled = false
				M.PlayerConfig.flyProEnabled = false
				M.PlayerConfig.flyUltraEnabled = false
				M.PlayerConfig.walkEnabled = false
				M.PlayerConfig.noclip = false
				M.PlayerConfig.infiniteJump = false
				M.PlayerConfig.jumpEnabled = false
			end
			if M.settings then
				M.settings.autoRun = false
				M.settings.autoStand = false
				M.settings.autoGrab = false
				M.settings.firstPerson = false
				M.settings.forceThirdPerson = false
				M.settings.doubleJump = false
				M.settings.wallClimb = false
				M.settings.camWall = false
				M.settings.generalPull = false
				M.settings.passiveOnly = false
			end
		end)
		pcall(function()
			if M.stopWalkLoop then M.stopWalkLoop() end
			if M.stopPlayerFly then M.stopPlayerFly() end
			if M.stopAntiFly then M.stopAntiFly() end
			if M.stopNoclip then M.stopNoclip() end
			if M.stopJumpHandler then M.stopJumpHandler() end
			if M.stopVehicleFly then M.stopVehicleFly() end
			if M.ESP then
				M.ESP.enabled = false
				for pl in pairs(M.ESP.trackers or {}) do pcall(function() M.removeESP(pl) end) end
			end
		end)
		pcall(function()
			if M.registerCleanup then M.registerCleanup() end
		end)
		pcall(function()
			if type(getgenv) == "function" then
				local env = getgenv()
				if env then
					env.AioveCleanup = nil
					env.AioveProfile = nil
					env.AioveRunning = nil
				end
			end
		end)
		pcall(M.teardownUI)
	end
	function M.teardownUI()
		pcall(function() if M.splashHide then M.splashHide() end end)
		local function scrub(parent)
			if not parent then return end
			pcall(function()
				for _, d in ipairs(parent:GetChildren()) do
					if d:IsA("ScreenGui") then
						local nm = tostring(d.Name)
						if nm:find("Aiove", 1, true) or nm:find("WindUI", 1, true) then
							pcall(function() d:Destroy() end)
						end
					end
				end
			end)
		end
		pcall(function() scrub(M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
		pcall(function() if type(gethui) == "function" then scrub(gethui()) end end)
		pcall(function() scrub(M.UI_PARENT) end)
		pcall(function() scrub(game:GetService("CoreGui")) end)
		M.mainWindow = nil
		M.espBoxGui = nil
		if M.Capsule then M.Capsule.dot = nil end
		pcall(function() if M.WindUI then
			for _, k in ipairs({"ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui"}) do
				local g = M.WindUI[k]
				if g and g.Destroy then pcall(function() g:Destroy() end) end
			end
		end end)
	end
	function M.getRemoteVersion()
		local urls = {
			"https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/Aiove.version?t=" .. tostring(os.time()),
			"https://cdn.jsdelivr.net/gh/AioveCN/RobloxScriptsAiove@main/Aiove.version",
			"https://gh-proxy.com/https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/Aiove.version",
		}
		local lastWhy = "网络不通"
		for _, u in ipairs(urls) do
			local ok, body = pcall(function() return game:HttpGet(u) end)
			if ok and type(body) == "string" and body:gsub("%s", "") ~= "" then
				local v = body:match("%d+%.%d+%.%d+") or body:match("[%d%.]+")
				if v and v ~= "" then return v end
				lastWhy = "线上版本文件格式异常（内容：" .. body:sub(1, 24) .. "）"
			end
		end
		return nil, lastWhy
	end

	function M.versionCompare(a, b)
		local function parts(x)
			local t = {}
			for n in tostring(x or ""):gmatch("%d+") do table.insert(t, tonumber(n)) end
			return t
		end
		local A, B = parts(a), parts(b)
		for i = 1, math.max(#A, #B) do
			local x, y = A[i] or 0, B[i] or 0
			if x > y then return 1 elseif x < y then return -1 end
		end
		return 0
	end
function M.applyLowRisk(on)
	if on then
		pcall(function()
			M.PlayerConfig.flySpeed = math.min(tonumber(M.PlayerConfig.flySpeed) or 30, 120)
			M.PlayerConfig.flyAntiSpeed = math.min(tonumber(M.PlayerConfig.flyAntiSpeed) or 30, 120)
			M.PlayerConfig.walkSpeed = math.min(tonumber(M.PlayerConfig.walkSpeed) or 200, 120)
			if M.stopAntiFlyPro then M.stopAntiFlyPro() end
			if M.stopAntiFly then M.stopAntiFly() end
			if M.stopStickFollow then M.stopStickFollow() end
			if M.stopPlayerFly then M.stopPlayerFly() end
			if M.stopWalkLoop then M.stopWalkLoop() end
			if M.AutoAtk then M.AutoAtk.enabled = false end
			if M.HitboxConfig then M.HitboxConfig.active = false end
			if M.AimConfig then M.AimConfig.enabled = false end
			pcall(function()
				local _, hum = M.GetCharacter(M.LocalPlayer)
				if hum then hum.AutoRotate = true end
			end)
			if M.God then M.God.enabled = false end
			if M.Ultra then M.Ultra.enabled = false end
			if M.GeneralPull then M.GeneralPull.enabled = false end
			M.settings.lowRisk = true
		end)
		pcall(function()
			M.WindUI:Notify({
				Title = "低风险模式",
				Content = "已关闭飞行/防回拉/传送吸引/自瞄/锁血/碰撞箱，速度压到 120 内；只保留透视。",
				Duration = 6,
			})
		end)
	else
		M.settings.lowRisk = false
		pcall(function() M.WindUI:Notify({Title="低风险模式", Content="已关闭", Duration=3}) end)
	end
	pcall(M.saveProfile)
end
function M.checkUpdate()
		local cur = tostring(M.VERSION or "?")
		local remote, why = M.getRemoteVersion()
		if not remote then
			pcall(function() M.WindUI:Notify({Title="更新", Content="检查失败：" .. tostring(why), Duration=5}) end)
			return
		end
		local cmp = M.versionCompare(cur, remote)
		local msg
		if cmp == 0 then
			msg = "当前：" .. cur .. "\n线上：" .. remote .. "\n状态：已是最新版"
		elseif cmp < 0 then
			msg = "当前：" .. cur .. "\n线上：" .. remote .. "\n状态：有新版本，可以更新"
		else
			msg = "当前：" .. cur .. "\n线上：" .. remote .. "\n状态：你用的是更新的版本（线上还没发）"
		end
		pcall(function() M.WindUI:Notify({Title="更新检查", Content=msg, Duration=8}) end)
	end
	-- ===== 作者本机启动自动更新（只对作者账号生效） =====
	M.AuthorAutoUpdate = { enabled = true, accounts = { ["LFG_Aiove"] = true }, lastCheck = 0, running = false }
	function M.isAuthorAccount()
		local ok, isAuthor = pcall(function()
			local lp = M.LocalPlayer
			if not lp then return false end
			if lp.Name == "LFG_Aiove" then return true end
			return M.AuthorAutoUpdate.accounts[lp.Name] == true
		end)
		return ok and isAuthor == true
	end
	function M.fetchLatestScript()
		local urls = {
			"https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/Aiove.lua?t=" .. tostring(os.time()),
			"https://cdn.jsdelivr.net/gh/AioveCN/RobloxScriptsAiove@main/Aiove.lua",
			"https://gh-proxy.com/https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/Aiove.lua",
		}
		local lastWhy = "网络不通"
		for _, u in ipairs(urls) do
			local ok, body = pcall(function() return game:HttpGet(u) end)
			if ok and type(body) == "string" and #body > 1000 then return body end
			if ok and type(body) == "string" then lastWhy = "内容异常（长度 " .. tostring(#body) .. "）" end
		end
		return nil, lastWhy
	end
	function M.authorAutoUpdate()
		if not (M.AuthorAutoUpdate.enabled and M.settings and M.settings.authorAutoUpdate ~= false) then return end
		if not M.isAuthorAccount() then return end
		if M.AuthorAutoUpdate.running then return end
		M.AuthorAutoUpdate.running = true
		task.spawn(function()
			local ok, err = pcall(function()
				local cur = tostring(M.VERSION or "?")
				local remote, why = M.getRemoteVersion()
				if not remote then return end
				if M.versionCompare(remote, cur) <= 0 then return end
				local body, bodyWhy = M.fetchLatestScript()
				if not body then
					pcall(function()
						if M.WindUI and M.WindUI.Notify then
							M.WindUI:Notify({Title="自动更新", Content="拉取新版本失败：" .. tostring(bodyWhy), Duration=4})
						end
					end)
					return
				end
				local fn, compileErr = loadstring(body, "=AioveGitHubLatest")
				if not fn then
					pcall(function()
						if M.WindUI and M.WindUI.Notify then
							M.WindUI:Notify({Title="自动更新", Content="新版本编译失败：" .. tostring(compileErr), Duration=4})
						end
					end)
					return
				end
				pcall(function()
					if M.WindUI and M.WindUI.Notify then
						M.WindUI:Notify({Title="自动更新", Content="已发现 " .. tostring(remote) .. "，正在切换…", Duration=3})
					end
				end)
				pcall(function() if M.fullShutdown then M.fullShutdown() end end)
				task.wait(0.3)
				pcall(fn)
			end)
			if not ok and M.logErr then pcall(M.logErr, "自动更新", err, 2) end
			M.AuthorAutoUpdate.running = false
		end)
	end
	function M.hideAllHud()
		pcall(function() if M.HealthHud and M.HealthHud.gui then M.HealthHud.gui.Enabled = false end end)
		pcall(function() if M.TopRight and M.TopRight.gui then M.TopRight.gui.Enabled = false end end)
		pcall(function() if M.AccCard then M.AccCard.Enabled = false end end)
		M.settings.hudHidden = true
		pcall(M.saveProfile)
	end
	function M.showAllHud()
		pcall(function() if M.HealthHud and M.HealthHud.gui then M.HealthHud.gui.Enabled = true end end)
		pcall(function() if M.TopRight and M.TopRight.gui then M.TopRight.gui.Enabled = true end end)
		pcall(function() if M.AccCard then M.AccCard.Enabled = true end end)
		M.settings.hudHidden = false
		pcall(M.saveProfile)
	end
	function M.closeUIOnly()
		-- 仅关闭脚本界面：主窗口收成悬浮球，HUD 与快捷悬浮窗一并隐藏，所有功能逻辑保持运行
		pcall(function()
			if M.HealthHud and M.HealthHud.gui then M.HealthHud.gui.Enabled = false end
			if M.TopRight and M.TopRight.gui then M.TopRight.gui.Enabled = false end
			if M.AccCard then M.AccCard.Enabled = false end
		end)
		for _, fn in ipairs({ "destroyAimQuick", "destroyUniPanel", "destroyAntiFlyPanel", "destroyV3Quick", "destroyVehicleQuick", "destroyNoclipQuick" }) do
			pcall(function() if M[fn] then M[fn]() end end)
		end
		M.isWindowOpen = false
		pcall(function()
			if M.mainWindow and M.mainWindow.Close then M.mainWindow:Close() end
		end)
	end
	M.Capsule = { dot = nil, hidden = false }
	function M.showCapsuleDot()
		pcall(function()
			if M.Capsule.dot and M.Capsule.dot.Parent then
				M.Capsule.dot.Visible = true
				return
			end
			local parent = (gethui and gethui()) or M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = M.randName("AioveDot_")
			g.ResetOnSpawn = false
			g.DisplayOrder = 950
			g.Parent = parent
			local dot = Instance.new("TextButton")
			dot.Name = "AioveDot"
			dot.AnchorPoint = Vector2.new(1, 0.5)
			dot.Position = UDim2.new(1, -14, 0.5, 0)
			dot.Size = UDim2.fromOffset(16, 16)
			dot.BackgroundColor3 = Color3.fromRGB(120, 255, 160)
			dot.BackgroundTransparency = 0.25
			dot.Text = ""
			dot.BorderSizePixel = 0
			dot.AutoButtonColor = false
			dot.Parent = g
			Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 1.5
			stroke.Color = Color3.fromRGB(0, 160, 90)
			stroke.Parent = dot
			local dragStart, startPos, dragged
			local dragConn, endConn
			local uis = game:GetService("UserInputService")
			local function stopDotDrag()
				if dragConn then pcall(function() dragConn:Disconnect() end); dragConn = nil end
				if endConn then pcall(function() endConn:Disconnect() end); endConn = nil end
				dragStart = nil
			end
			dot.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					stopDotDrag()
					dragStart = input.Position
					startPos = dot.Position
					dragged = false
					dragConn = uis.InputChanged:Connect(function(m)
						if not dragStart then return end
						if m.UserInputType == Enum.UserInputType.MouseMovement or m.UserInputType == Enum.UserInputType.Touch then
							local d = m.Position - dragStart
							if math.abs(d.X) > 4 or math.abs(d.Y) > 4 then dragged = true end
							dot.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
						end
					end)
					endConn = uis.InputEnded:Connect(function(m)
						if m.UserInputType == Enum.UserInputType.MouseButton1 or m.UserInputType == Enum.UserInputType.Touch then
							stopDotDrag()
						end
					end)
				end
			end)
			dot.InputEnded:Connect(function()
				task.defer(stopDotDrag)
			end)
			dot.MouseButton1Click:Connect(function()
				if dragged then dragged = false return end
				pcall(function()
					if M.mainWindow and M.mainWindow.Open then
						M.mainWindow:Open()
					end
				end)
			end)
			M.Capsule.dot = dot
		end)
	end
	function M.hideCapsule()
		pcall(function()
			if M.mainWindow then
				pcall(function() M.mainWindow.IsOpenButtonEnabled = false end)
				pcall(function()
					local ob = M.mainWindow.OpenButtonMain
					if ob and type(ob.Visible) == "function" then ob:Visible(false) end
				end)
			end
		end)
		M.Capsule.hidden = true
		pcall(M.closeUIOnly)
		M.showCapsuleDot()
		pcall(function()
			if M.WindUI and M.WindUI.Notify then
				M.WindUI:Notify({Title = "胶囊", Content = "悬浮胶囊已关闭，点小圆点可重新打开界面", Duration = 3})
			end
		end)
	end
	function M.restoreCapsule()
		M.Capsule.hidden = false
		pcall(function()
			if M.Capsule.dot then
				local g = M.Capsule.dot.Parent
				M.Capsule.dot = nil
				if g then g:Destroy() end
			end
		end)
		pcall(function()
			if M.mainWindow then
				M.mainWindow.IsOpenButtonEnabled = true
				local ob = M.mainWindow.OpenButtonMain
				if ob and type(ob.Visible) == "function" then ob:Visible(true) end
			end
		end)
		pcall(function()
			if M.WindUI and M.WindUI.Notify then
				M.WindUI:Notify({Title = "胶囊", Content = "悬浮胶囊已恢复", Duration = 3})
			end
		end)
	end
	function M.accountCard()
		pcall(function()
			if M.AccCard and M.AccCard.Parent then return end
			local parent = gethui and gethui() or M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = M.randName("AioveAccount_")
			g.ResetOnSpawn = false
			g.DisplayOrder = 899
			g.Parent = parent
			local card = Instance.new("Frame")
			card.AnchorPoint = Vector2.new(0, 1)
			card.Position = UDim2.new(0, 10, 1, -12)
			card.Size = UDim2.fromOffset(128, 38)
			card.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
			card.BackgroundTransparency = 0.2
			card.BorderSizePixel = 0
			card.Parent = g
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
			local av = Instance.new("ImageLabel")
			av.Size = UDim2.fromOffset(28, 28)
			av.Position = UDim2.new(0, 5, 0.5, -14)
			av.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
			av.BorderSizePixel = 0
			local uid = tostring(M.LocalPlayer.UserId)
			av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. uid .. "&w=150&h=150&format=Png"
			task.delay(3, function()
				pcall(function()
					if av and av.Parent and not av.IsLoaded then
						av.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. uid .. "&width=150&height=150&format=png"
					end
				end)
			end)
			av.Parent = card
			Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
			local nm = Instance.new("TextLabel")
			nm.Size = UDim2.new(1, -40, 0, 14)
			nm.Position = UDim2.fromOffset(38, 4)
			nm.BackgroundTransparency = 1
			nm.Font = Enum.Font.GothamBold
			nm.TextSize = 11
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.TextColor3 = Color3.fromRGB(235, 240, 245)
			nm.Text = M.LocalPlayer.DisplayName
			nm.Parent = card
			local un = Instance.new("TextLabel")
			un.Size = UDim2.new(1, -40, 0, 14)
			un.Position = UDim2.fromOffset(38, 19)
			un.BackgroundTransparency = 1
			un.Font = Enum.Font.Gotham
			un.TextSize = 10
			un.TextXAlignment = Enum.TextXAlignment.Left
			un.TextColor3 = Color3.fromRGB(140, 200, 240)
			un.Text = "@" .. M.LocalPlayer.Name
			un.Parent = card
			M.AccCard = g
		end)
	end
        M.bootLog("UI 父级就绪: " .. tostring(M.UI_PARENT))
M.AC = {
	enabled = false,
	hooked = false,
	blocked = 0,
	guis = {},
	keywords = {
		"anticheat", "anti_cheat", "anti-cheat", "ac_", "flag", "detect",
		"violation", "exploit", "suspicious", "reportcheat", "kickme",
	},
}
function M.enableSafeDrag(frame)
	if not frame then return end
	local dragging, dragStart, startPos, activeInput = false, nil, nil, nil
	local function stopDrag()
		dragging = false
		dragStart = nil
		activeInput = nil
	end
	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			activeInput = input
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					stopDrag()
				end
			end)
		end
	end)
	M.UserInputService.InputChanged:Connect(function(input)
		if not dragging or input ~= activeInput then return end
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
	M.UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then stopDrag() end
	end)
	frame.Draggable = false
	return frame
end
function M.makeNumberRow(section, title, min, max, def, step, cb, inputMax)
	local inMax = tonumber(inputMax) or max
	local value = math.clamp(tonumber(def) or min, min, max)
	local slider, input
	local syncing = false
	local function apply(v)
		value = math.clamp(tonumber(v) or value, min, max)
		if title == "移动速度" then
			M.PlayerConfig.walkEnabled = true
			M.PlayerConfig.walkSpeed = value
			M.startWalkLoop()
		end
		pcall(cb, value)
	end
	slider = section:Slider({
		Title = title,
		Value = { Min = min, Max = max, Default = value },
		Step = step,
		Callback = function(v)
			if syncing then return end
			syncing = true
			apply(v)
			pcall(function()
				local box = input and input.InputFrame and input.InputFrame.UIElements and input.InputFrame.UIElements.Main and input.InputFrame.UIElements.Main.Frame and input.InputFrame.UIElements.Main.Frame.Frame and input.InputFrame.UIElements.Main.Frame.Frame.TextBox
				if box then box.PlaceholderText = tostring(value) end
				if input and input.SetPlaceholder then input:SetPlaceholder(tostring(value)) end
			end)
			syncing = false
		end
	})
	local shown = tostring(math.floor(value * 100 + 0.5) / 100)
	input = section:Input({
		Title = title .. " · 手动输入",
		Desc = "输入范围 " .. tostring(min) .. " ~ " .. tostring(inMax),
		Placeholder = shown,
		Value = "",
		Callback = function(text)
			if syncing then return end
			local n = tonumber(text)
			if not n then return end
			local nv = math.clamp(n, min, inMax)
			syncing = true
			apply(nv)
			pcall(function()
				if slider and slider.Set then slider:Set(math.clamp(nv, min, max)) end
			end)
			pcall(function()
				local box = input and input.InputFrame and input.InputFrame.UIElements and input.InputFrame.UIElements.Main and input.InputFrame.UIElements.Main.Frame and input.InputFrame.UIElements.Main.Frame.Frame and input.InputFrame.UIElements.Main.Frame.Frame.TextBox
				if box then box.PlaceholderText = tostring(math.floor(nv * 100 + 0.5) / 100) end
				if input and input.SetPlaceholder then input:SetPlaceholder(tostring(math.floor(nv * 100 + 0.5) / 100)) end
			end)
			syncing = false
		end
	})
	return slider, input
end
function M.AC.RandomName()
	local pool = { "Part", "Frame", "Folder", "Module", "Config", "Handler", "Data", "Util", "Worker" }
	return pool[math.random(1, #pool)] .. tostring(math.random(1000, 9999))
end
function M.AC.InstallHook()
	if M.AC.hooked then return true end
	local ok = pcall(function()
		local mt = getrawmetatable(game)
		local old = mt.__namecall
		setreadonly(mt, false)
		mt.__namecall = newcclosure(function(self, ...)
			if M.AC.enabled then
				local method = getnamecallmethod()
				if method == "FireServer" or method == "InvokeServer" then
					local text = tostring(self):lower()
					if M.AC.extra and M.AC.flags and M.AC.flags.muteTelemetry then
						local lowName = text
						for _, kw in ipairs(M.AC.telemetryKeywords or {}) do
							if string.find(lowName, kw, 1, true) then
								M.AC.blocked = M.AC.blocked + 1
								return nil
							end
						end
					end
					local args = { ... }
					for _, a in ipairs(args) do
						if type(a) == "string" then
							text = text .. " " .. a:lower()
						end
					end
					local kwList = M.AC.keywords
					if M.AC.extra and M.AC.flags and M.AC.flags.antiKick then
						for _, kw in ipairs({ "kick", "ban", "removeplayer", "kickplayer" }) do
							if string.find(text, kw, 1, true) then
								M.AC.blocked = M.AC.blocked + 1
								return nil
							end
						end
					end
					for _, kw in ipairs(kwList) do
						if string.find(text, kw, 1, true) then
							M.AC.blocked = M.AC.blocked + 1
							return nil
						end
					end
				end
			end
			return old(self, ...)
		end)
		setreadonly(mt, true)
	end)
	M.AC.hooked = ok
	return ok
end
function M.AC.DisableLocalChecks()
	if M.settings and M.settings.stealthScan then
		pcall(function()
			local keywords = { "anticheat", "anti_cheat", "anti-cheat", "acguard", "guard", "detector", "detect", "protect", "hackcheck" }
			for _, obj in ipairs(game:GetDescendants()) do
				if obj:IsA("LocalScript") or obj:IsA("Script") then
					local nm = string.lower(obj.Name)
					for _, kw in ipairs(keywords) do
						if string.find(nm, kw, 1, true) then
							pcall(function() obj.Disabled = true end)
							if not M.GameGuard.enabled then
								pcall(function() obj:Destroy() end)
							end
							break
						end
					end
				end
			end
		end)
	end
	pcall(function()
		local ps = M.LocalPlayer:FindFirstChild("PlayerScripts")
		if not ps then return end
		for _, d in ipairs(ps:GetDescendants()) do
			if d:IsA("LocalScript") or d:IsA("Script") then
				local n = d.Name:lower()
				if n:find("anticheat") or n:find("anti_cheat") or n:find("anti-cheat")
					or n:find("guard") or n:find("ac_") then
					pcall(function() d.Disabled = true end)
					if not M.GameGuard.enabled then
						pcall(function() d:Destroy() end)
					end
				end
			end
		end
	end)
end
function M.AC.CollectGuis()
	M.AC.guis = {}
	pcall(function()
		local pg = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		for _, g in ipairs(pg:GetChildren()) do
			local keep = g.Name == "AioveHUB_Compat" or g.Name == "WindUI"
			local okName = (not keep) and g:IsA("ScreenGui") and (
				string.find(g.Name, "Aiove") or string.find(g.Name, "PlayerFly") or string.find(g.Name, "Noclip")
			)
			if okName then
				table.insert(M.AC.guis, g)
			end
		end
	end)
end
function M.AC.HideGuis(on)
	M.AC.CollectGuis()
	local dest
	if on then
		pcall(function()
			if type(gethui) == "function" then dest = gethui() end
		end)
		if not dest then dest = M.UI_PARENT end
	end
	for _, g in ipairs(M.AC.guis) do
		pcall(function()
			if on then
				g.Parent = dest or g.Parent
			else
				g.Parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			end
		end)
	end
end
M.SwordGuard = { enabled = false, maxRange = 12, clampRate = true, clamped = 0, hookDone = false }
local SG_HIT = { "hit", "attack", "damage", "slash", "swing", "strike", "combo", "punch", "melee", "deal", "sword" }
function M.SwordGuard.IsHitRemote(name)
	if type(name) ~= "string" then return false end
	local low = string.lower(name)
	for _, k in ipairs(SG_HIT) do
		if string.find(low, k, 1, true) then return true end
	end
	return false
end
function M.SwordGuard.Install()
	if M.SwordGuard.hookDone then return end
	M.SwordGuard.hookDone = true
	pcall(function()
		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
		local old
		old = hookmetamethod(game, "__namecall", function(self, ...)
			if M.SwordGuard.enabled and M.SwordGuard.maxRange > 0 then
				local ok, m = pcall(getnamecallmethod)
				if ok and (m == "FireServer" or m == "InvokeServer") then
					local okName, nm = pcall(function() return self.Name end)
					if okName and M.SwordGuard.IsHitRemote(tostring(nm)) then
						local args = { ... }
						local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
						if myRoot then
							local changed = false
							for i = 1, select("#", ...) do
								local v = args[i]
								if typeof(v) == "Vector3" then
									local d = (v - myRoot.Position).Magnitude
									if d > M.SwordGuard.maxRange then
										args[i] = myRoot.Position + (v - myRoot.Position).Unit * M.SwordGuard.maxRange
										changed = true
										M.SwordGuard.clamped = M.SwordGuard.clamped + 1
									end
								end
							end
							if changed then
								return old(self, table.unpack(args, 1, select("#", ...)))
							end
						end
					end
				end
			end
			return old(self, ...)
		end)
	end)
end
function M.SwordGuard.Start()
	if not M.SwordGuard.enabled then return end
	if M.AC and M.AC.IsSafeMode and M.AC.IsSafeMode() then
		M.SwordGuard.skipped = true
		return
	end
	M.SwordGuard.Install()
end
M.KickGuard = { enabled = true, blocked = 0, hookDone = false }
local KG_NAMES = { "kick", "ban", "banplayer", "removeplayer", "removeplayerfromgame",
	"punish", "blockplayer", "deny", "forbid", "reportplayer", "autoban", "banhammer" }
function M.KickGuard.Match(text)
	if type(text) ~= "string" then return false end
	local low = string.lower(text)
	for _, k in ipairs(KG_NAMES) do
		if string.find(low, k, 1, true) then return true end
	end
	return false
end
function M.KickGuard.Install()
	if M.KickGuard.hookDone then return end
	M.KickGuard.hookDone = true
	pcall(function()
		if type(hookfunction) == "function" and M.LocalPlayer then
			local oldKick = M.LocalPlayer.Kick
			hookfunction(oldKick, function() end)
		end
	end)
	pcall(function()
		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
		local old
		old = hookmetamethod(game, "__namecall", function(self, ...)
			if M.KickGuard.enabled then
				local ok, m = pcall(getnamecallmethod)
				if ok and (m == "FireServer" or m == "InvokeServer") then
					local ok2, nm = pcall(function() return self.Name end)
					if ok2 and M.KickGuard.Match(tostring(nm)) then
						M.KickGuard.blocked = M.KickGuard.blocked + 1
						return nil
					end
				end
			end
			return old(self, ...)
		end)
	end)
end
function M.KickGuard.Start()
	if not M.KickGuard.enabled then return end
	if M.AC and M.AC.IsSafeMode and M.AC.IsSafeMode() then
		M.KickGuard.skipped = true
		return
	end
	M.KickGuard.Install()
end
M.DataGuard = { enabled = true, conn = nil, lastRun = 0, cleaned = 0 }
local DG_PATTERN = { "anticheat", "anti_cheat", "anti-cheat", "cheat", "detect", "flag", "report", "hackcheck", "acflag", "acdata", "ac_data" }
function M.DataGuard.IsSuspect(name)
	local low = string.lower(tostring(name or ""))
	for _, k in ipairs(DG_PATTERN) do
		if string.find(low, k, 1, true) then return true end
	end
	return false
end
function M.DataGuard.Sweep()
	if not M.DataGuard.enabled then return end
	local targets = { M.LocalPlayer }
	local ch = M.LocalPlayer.Character
	if ch then table.insert(targets, ch) end
	pcall(function()
		local pg = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then table.insert(targets, pg) end
	end)
	for _, obj in ipairs(targets) do
		pcall(function()
			local attrs = obj:GetAttributes()
			for key in pairs(attrs) do
				if M.DataGuard.IsSuspect(key) then
					obj:SetAttribute(key, nil)
					M.DataGuard.cleaned = M.DataGuard.cleaned + 1
				end
			end
		end)
		pcall(function()
			for _, child in ipairs(obj:GetChildren()) do
				local nm = child.Name
				if M.DataGuard.IsSuspect(nm) and not string.find(nm, "Aiove", 1, true) then
					child:Destroy()
					M.DataGuard.cleaned = M.DataGuard.cleaned + 1
				end
			end
		end)
	end
end
function M.DataGuard.Start()
	M.DataGuard.Stop()
	M.DataGuard.enabled = (M.settings.dataGuard ~= false)
	if not M.DataGuard.enabled then return end
	if M.AC and M.AC.IsSafeMode and M.AC.IsSafeMode() then
		M.DataGuard.skipped = true
		return
	end
	task.spawn(function()
		while M.DataGuard.enabled do
			task.wait(2)
			pcall(M.DataGuard.Sweep)
		end
	end)
end
function M.DataGuard.Stop()
	M.DataGuard.enabled = false
end
M.GameGuard = { enabled = true, orig = {}, teleports = {} }
function M.GameGuard.Remember(key, value)
	if M.GameGuard.orig[key] == nil then
		M.GameGuard.orig[key] = value
	end
end
function M.GameGuard.RestoreAll()
	if not M.GameGuard.enabled then return end
	pcall(function()
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum then
			local w = M.GameGuard.orig.walk
			if w then hum.WalkSpeed = w end
			local j = M.GameGuard.orig.jump
			if j then hum.JumpPower = j end
		end
		if M.GameGuard.orig.gravity then
			pcall(function() M.Workspace.Gravity = M.GameGuard.orig.gravity end)
		end
	end)
end
function M.GameGuard.AllowTeleport()
	if not M.GameGuard.enabled then return true end
	local now = math.floor(os.clock())
	local c = M.GameGuard.teleports[now] or 0
	if c >= 30 then return false end
	M.GameGuard.teleports[now] = c + 1
	for k in pairs(M.GameGuard.teleports) do
		if k ~= now then M.GameGuard.teleports[k] = nil end
	end
	return true
end
M.GeneralPull = { enabled = false, conn = nil, baseWalk = nil, baseJump = nil, fixes = 0 }
function M.GeneralPull.Start()
	M.GeneralPull.Stop()
	if not M.GeneralPull.enabled then return end
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum then
		M.GeneralPull.baseWalk = hum.WalkSpeed
		M.GeneralPull.baseJump = hum.JumpPower
	end
	M.GeneralPull.conn = M.RunService.Heartbeat:Connect(function()
		if not M.GeneralPull.enabled then return end
		local _, h, root = M.GetCharacter(M.LocalPlayer)
		if not h or not root then return end
		if M.GeneralPull.baseWalk and not (M.PlayerConfig and M.PlayerConfig.walkEnabled) then
			if math.abs(h.WalkSpeed - M.GeneralPull.baseWalk) > 1 then
				h.WalkSpeed = M.GeneralPull.baseWalk
				M.GeneralPull.fixes = M.GeneralPull.fixes + 1
			end
		end
		if M.GeneralPull.baseJump then
			if math.abs(h.JumpPower - M.GeneralPull.baseJump) > 1 then
				h.JumpPower = M.GeneralPull.baseJump
				M.GeneralPull.fixes = M.GeneralPull.fixes + 1
			end
		end
		pcall(function() root:SetNetworkOwner(M.LocalPlayer) end)
	end)
end
function M.GeneralPull.Stop()
	if M.GeneralPull.conn then pcall(function() M.GeneralPull.conn:Disconnect() end); M.GeneralPull.conn = nil end
end
M.God = { enabled = false, conn = nil, charConn = nil, acc = 0, hideAcc = 0 }
function M.God.StealthApply()
	local char = M.LocalPlayer and M.LocalPlayer.Character
	if not char then return end
	pcall(function()
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") then
				pcall(function() d.CanQuery = false end)
				pcall(function() d.CanTouch = false end)
			end
		end
	end)
end
function M.God.InstallHooks()
	if M.God.__hooked then return end
	M.God.__hooked = true
	pcall(function()
		local hm = hookmetamethod
		local gnm = getnamecallmethod
		if type(hm) ~= "function" then return end
		local oldNamecall
		oldNamecall = hm(game, "__namecall", newcclosure(function(self, ...)
			if M.God.enabled and type(gnm) == "function" and gnm() == "TakeDamage" then
				local char = M.LocalPlayer and M.LocalPlayer.Character
				if char and (self == char or (typeof(self) == "Instance" and self:IsA("Humanoid") and self.Parent == char)) then
					return
				end
			end
			return oldNamecall(self, ...)
		end))
		local oldIndex
		oldIndex = hm(game, "__newindex", newcclosure(function(self, prop, val)
			if M.God.enabled and prop == "Health" and typeof(self) == "Instance" and self:IsA("Humanoid") then
				local char = M.LocalPlayer and M.LocalPlayer.Character
				if char and self.Parent == char then
					local cur = tonumber(self.Health)
					if cur and type(val) == "number" and val < cur then return end
				end
			end
			return oldIndex(self, prop, val)
		end))
	end)
end
function M.God.Apply()
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if not hum then return end
	M.God.StealthApply()
	pcall(function()
		if not M.God.baseMax or M.God.baseMax > 1000 then M.God.baseMax = 100 end
		hum.MaxHealth = 9e9
		hum.Health = 9e9
		hum.RequiresNeck = false
		hum.BreakJointsOnDeath = true
	end)
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end)
	M.God.StealthApply()
end
function M.God.Stop()
	if M.God.conn then pcall(function() M.God.conn:Disconnect() end); M.God.conn = nil end
	if M.God.charConn then pcall(function() M.God.charConn:Disconnect() end); M.God.charConn = nil end
	pcall(function()
		local char = M.LocalPlayer and M.LocalPlayer.Character
		if char then
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then
					pcall(function() d.CanQuery = true end)
					pcall(function() d.CanTouch = true end)
				end
			end
		end
	end)
	pcall(function()
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if not hum then return end
		local base = tonumber(M.God.baseMax or 100) or 100
		if hum.MaxHealth > 1000 then
			hum.MaxHealth = base
			hum.Health = base
		end
		hum.Health = hum.MaxHealth
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
	end)
end
function M.God.Start()
	M.God.Stop()
	if not M.God.enabled then return end
	M.God.InstallHooks()
	M.God.Apply()
	pcall(function()
		M.God.charConn = M.LocalPlayer.CharacterAdded:Connect(function()
			task.wait(0.4)
			if M.God.enabled then M.God.Apply() end
		end)
	end)
	M.God.conn = M.RunService.Heartbeat:Connect(function(dt)
		if not M.God.enabled then return end
		M.God.acc = M.God.acc + dt
		M.God.hideAcc = M.God.hideAcc + dt
		if M.God.hideAcc >= 0.3 then
			M.God.hideAcc = 0
			M.God.StealthApply()
		end
		if M.God.acc < 0.05 then return end
		M.God.acc = 0
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if not hum then return end
		if hum.Health < hum.MaxHealth then
			pcall(function() hum.Health = hum.MaxHealth end)
		end
		if hum.MaxHealth < 1e6 then
			pcall(function() hum.MaxHealth = 9e9; hum.Health = 9e9 end)
		end
	end)
end

-- ===== 扩展反作弊绕过（AB）与服务器工具 =====
M.AB = M.AB or {}
M.AB.conns = {}
M.AB.flags = M.AB.flags or {
	adonis = false, prankSpeed = false, spoofSpeed = false,
	antiSeat = false, antiRagdoll = false, fakeOwner = false, staffWatch = false,
}
M.AB._staffSeen = M.AB._staffSeen or {}
function M.AB.SyncSettings()
	if not M.settings then return end
	M.settings.ab = M.settings.ab or {}
	for k in pairs(M.AB.flags) do
		if M.settings.ab[k] ~= nil then M.AB.flags[k] = M.settings.ab[k] and true or false end
	end
end
function M.AB.IsOn(key) return M.AB.flags[key] == true end
function M.AB.AnyOn()
	for _, v in pairs(M.AB.flags) do if v then return true end end
	return false
end
function M.AB.StopLoop()
	for i = #M.AB.conns, 1, -1 do
		pcall(function() M.AB.conns[i]:Disconnect() end)
		M.AB.conns[i] = nil
	end
end
function M.AB.DisableAdonis()
	pcall(function()
		local roots = {
			M.LocalPlayer:FindFirstChild("PlayerScripts"),
			game:GetService("ReplicatedFirst"),
			M.LocalPlayer:FindFirstChild("PlayerGui"),
			game:GetService("CoreGui"),
		}
		for _, root in ipairs(roots) do
			if root then
				for _, d in ipairs(root:GetDescendants()) do
					local ok, nm = pcall(function() return d.Name end)
					if ok and type(nm) == "string" and nm:lower():find("adonis", 1, true) then
						pcall(function()
							if d:IsA("LocalScript") then d.Disabled = true
							elseif d:IsA("ScreenGui") then d:Destroy() end
						end)
					end
				end
			end
		end
	end)
end
function M.AB.StaffCheck()
	pcall(function()
		local creatorId = game.CreatorId
		for _, pl in ipairs(M.Players:GetPlayers()) do
			if pl ~= M.LocalPlayer then
				local isStaff = false
				if creatorId and creatorId > 0 and pl.UserId == creatorId then isStaff = true end
				for _, attr in ipairs({ "Admin", "admin", "IsAdmin", "Staff", "Owner", "Moderator" }) do
					local ok, v = pcall(function() return pl:GetAttribute(attr) end)
					if ok and v then isStaff = true end
				end
				pcall(function()
					local team = pl.Team
					if team and type(team.Name) == "string" then
						local ln = team.Name:lower()
						if ln:find("admin", 1, true) or ln:find("staff", 1, true) or ln:find("mod", 1, true) then isStaff = true end
					end
				end)
				if isStaff and not M.AB._staffSeen[pl.Name] then
					M.AB._staffSeen[pl.Name] = true
					pcall(function() M.WindUI:Notify({ Title = "管理员观察", Content = "检测到管理员/所有者：" .. pl.Name, Duration = 5 }) end)
				end
			end
		end
	end)
end
function M.AB.InstallOwnerHook()
	if M.AB.hookDone then return end
	if type(hookmetamethod) ~= "function" or type(newcclosure) ~= "function" then return end
	M.AB.hookDone = true
	pcall(function()
		local old
		old = hookmetamethod(game, "__index", newcclosure(function(self, key)
			if M.AB.flags.fakeOwner and key == "UserId" and self == M.LocalPlayer then
				return game.CreatorId
			end
			return old(self, key)
		end))
	end)
end
function M.AB.Refresh()
	M.AB.StopLoop()
	if not M.AB.AnyOn() then return end
	local accSlow = 0
	local accPrank = 0
	M.AB.conns[#M.AB.conns + 1] = M.RunService.Heartbeat:Connect(function(dt)
		local F = M.AB.flags
		if not M.AB.AnyOn() then return end
		accSlow = accSlow + dt
		if F.adonis and accSlow >= 1 then pcall(M.AB.DisableAdonis) end
		if F.staffWatch and accSlow >= 2 then pcall(M.AB.StaffCheck) end
		if accSlow >= 1 then accSlow = 0 end
		local ch, hum, root = M.GetCharacter(M.LocalPlayer)
		if not hum or not root then return end
		if F.antiSeat then
			pcall(function()
				if hum.Sit or hum.SeatPart then hum.Sit = false end
			end)
		end
		if F.antiRagdoll then
			pcall(function()
				if hum.PlatformStand then hum.PlatformStand = false end
				local st = hum:GetState()
				if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
					hum:ChangeState(Enum.HumanoidStateType.Running)
				end
			end)
		end
		if F.prankSpeed then
			accPrank = accPrank + dt
			if accPrank >= 0.3 then
				accPrank = 0
				pcall(function()
					hum.UseJumpPower = true
					hum.WalkSpeed = 120
					hum.JumpPower = 220
				end)
			end
		end
		if F.spoofSpeed then
			pcall(function()
				local spd = tonumber(M.PlayerConfig.walkSpeed) or 16
				spd = math.clamp(spd, 0, 250)
				hum.WalkSpeed = 16
				local mv = hum.MoveDirection
				if mv.Magnitude > 0.05 and spd > 16 then
					root.CFrame = root.CFrame + mv.Unit * spd * dt
				end
			end)
		end
	end)
end
function M.AB.SetFlag(key, on)
	M.AB.flags[key] = on and true or false
	M.settings.ab = M.settings.ab or {}
	M.settings.ab[key] = M.AB.flags[key]
	if key == "fakeOwner" and on then pcall(M.AB.InstallOwnerHook) end
	M.AB.Refresh()
	pcall(M.saveProfile)
end
function M.serverHop()
	pcall(function()
		local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?limit=100&sortOrder=Asc", game.PlaceId)
		local ok, raw = pcall(function() return game:HttpGet(url, true) end)
		if not ok or type(raw) ~= "string" or raw == "" then
			if M.WindUI then pcall(function() M.WindUI:Notify({ Title = "服务器跳数", Content = "获取服务器列表失败", Duration = 3 }) end) end
			return
		end
		local decoded
		local ok2, d = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
		if ok2 then decoded = d end
		local list = (decoded and decoded.data) or {}
		local cands = {}
		for _, sv in ipairs(list) do
			if type(sv) == "table" and sv.id and sv.id ~= game.JobId and (tonumber(sv.playing) or 0) < (tonumber(sv.maxPlayers) or 0) then
				cands[#cands + 1] = sv
			end
		end
		if #cands == 0 then
			if M.WindUI then pcall(function() M.WindUI:Notify({ Title = "服务器跳数", Content = "没有找到可跳的服务器", Duration = 3 }) end) end
			return
		end
		local pick = cands[math.random(1, #cands)]
		M.TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, M.LocalPlayer)
	end)
end
M.AB.SyncSettings()
task.spawn(function()
	task.wait(1.5)
	pcall(function() if M.AB.AnyOn() then M.AB.Refresh() end end)
end)

M.Ultra = { enabled = false, conns = {}, corrections = 0, saves = 0,
	anchor = nil, lastFix = 0, fixCount = 0, fixWindow = 0 }
function M.Ultra.Stop()
	for _, c in ipairs(M.Ultra.conns) do pcall(function() c:Disconnect() end) end
	M.Ultra.conns = {}
	M.Ultra.anchor = nil
	M.Ultra.lastHealth = nil
end
function M.Ultra.IsFlying()
	local pc = M.PlayerConfig
	if pc and pc.flyEnabled then return true end
	if M.AntiFly and M.AntiFly.active then return true end
	if M.VehicleFly and M.VehicleFly.active then return true end
	return false
end
function M.Ultra.Start()
	M.Ultra.Stop()
	if not M.Ultra.enabled then return end
	local vel = Vector3.zero
	local function core(dt)
		if not M.Ultra.enabled then return end
		local _, hum, root = M.GetCharacter(M.LocalPlayer)
		if not root or not hum then
			M.Ultra.anchor = nil
			return
		end
		if M.Ultra.IsFlying() then
			M.Ultra.anchor = root.Position
			M.Ultra.fixCount = 0
			return
		end
		local p = root.Position
		local a = M.Ultra.anchor
		if not a then
			M.Ultra.anchor = p
			return
		end
		local d = (p - a).Magnitude
		local now = os.clock()
		local cooling = (now - (M.Ultra.lastFix or 0)) < 0.6
		local pulledBack = d > 22 and vel.Magnitude > 4 and (p - a):Dot(vel.Unit) < -8
		if pulledBack and not cooling and (M.Ultra.fixCount or 0) < 2 then
			pcall(function() root.CFrame = CFrame.new(a + Vector3.new(0, 0.5, 0)) end)
			M.Ultra.corrections = M.Ultra.corrections + 1
			M.Ultra.fixCount = (M.Ultra.fixCount or 0) + 1
			M.Ultra.lastFix = now
		end
		M.Ultra.fixWindow = (M.Ultra.fixWindow or 0) + (dt or 0)
		if M.Ultra.fixWindow >= 1 then
			M.Ultra.fixWindow = 0
			M.Ultra.fixCount = 0
		end
		if d < 40 then M.Ultra.anchor = p end
		local v = root.AssemblyLinearVelocity
		if v.Magnitude > 1 then vel = v end
	end
	table.insert(M.Ultra.conns, M.RunService.Heartbeat:Connect(core))
	table.insert(M.Ultra.conns, M.RunService.Heartbeat:Connect(function()
		if not M.Ultra.enabled then return end
		local _, hum, root = M.GetCharacter(M.LocalPlayer)
		if not hum or not root then return end
		local h = hum.Health
		local now = os.clock()
		if M.Ultra.lastHealth and h > 0 and h < M.Ultra.lastHealth - 20 then
			if not M.Ultra.IsFlying() and (now - (M.Ultra.lastSave or 0)) > 1.5 then
				pcall(function()
					if M.Ultra.anchor then root.CFrame = CFrame.new(M.Ultra.anchor) end
				end)
				M.Ultra.saves = M.Ultra.saves + 1
				M.Ultra.lastSave = now
			end
		end
		M.Ultra.lastHealth = h
	end))
end
M.Guard = { enabled = true, conn = nil, maxWalkSpeed = 300, maxFlySpeed = 2000 }
function M.Guard.SpeedCap(v)
	return v
end
function M.Guard.WalkCap(v)
	return v
end
M.Guard.warned = {}
function M.Guard.CheckSpeed(kind, value)
	if not M.Guard.enabled then return end
	local limit = kind == "walk"
		and (tonumber(M.settings.guardWalk) or 300)
		or (tonumber(M.settings.guardFly) or 2000)
	local v = tonumber(value) or 0
	if v <= limit then
		M.Guard.warned[kind] = false
		return
	end
	if M.Guard.warned[kind] then return end
	M.Guard.warned[kind] = true
	local name = kind == "walk" and "移动速度" or "飞行速度"
	local function revert()
		if kind == "walk" then
			M.PlayerConfig.walkSpeed = limit
			if M.PlayerConfig.walkEnabled then M.startWalkLoop() end
		else
			M.PlayerConfig.flySpeed = limit
		end
		M.Guard.warned[kind] = false
		pcall(function()
			M.WindUI:Notify({Title="已恢复", Content=name .. " 已回到安全值 " .. tostring(limit), Duration=3})
		end)
	end
	pcall(function()
		M.mainWindow:Dialog({
			Title = "温馨提示",
			Content = string.format("%s 已设为 %s，超过建议安全值 %s。\n\n该操作有较高概率被服务器判定异常并封禁，是否继续？",
				name, tostring(math.floor(v)), tostring(limit)),
			Icon = "shield",
			Buttons = {
				{ Title = "恢复安全值", Variant = "Secondary", Callback = revert },
				{ Title = "继续（自担风险）", Variant = "Primary", Callback = function()
					M.Guard.warned[kind] = false
				end },
			}
		})
	end)
end
function M.Guard.Stop()
	if M.Guard.conn then
		pcall(function() M.Guard.conn:Disconnect() end)
		M.Guard.conn = nil
	end
end
function M.Guard.Start()
	M.Guard.Stop()
	if not M.Guard.enabled then return end
	task.spawn(function()
		while M.Guard.enabled do
			task.wait(0.5)
			pcall(function()
				local _, hum, root = M.GetCharacter(M.LocalPlayer)
				if not hum or not root then return end
				root:SetNetworkOwner(M.LocalPlayer)
				local ch = M.LocalPlayer.Character
				if ch then
					for _, d in ipairs(ch:GetChildren()) do
						if d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("Beam") then
							d:Destroy()
						end
					end
				end
			end)
		end
	end)
end
M.AC.extra = false
M.AC.extraConn = nil
M.AC.loopConn = nil
M.AC.flags = {
}
M.AC.speedMemory = { walk = nil, jump = nil }
M.AC.telemetryKeywords = { "log", "stats", "telemetry", "analytics", "track", "monitor" }
function M.AC.AnyExtra()
	for _, v in pairs(M.AC.flags) do
		if v then return true end
	end
	return false
end
function M.AC.StopExtra()
	if M.AC.extraConn then
		pcall(function() M.AC.extraConn:Disconnect() end)
		M.AC.extraConn = nil
	end
	if M.AC.loopConn then
		pcall(function() M.AC.loopConn:Disconnect() end)
		M.AC.loopConn = nil
	end
	if not M.AC.enabled then
		M.AC.HideGuis(false)
	end
end
function M.AC.Refresh()
	M.AC.StopExtra()
	if not M.AC.extra then return end
	local F = M.AC.flags
	if F.speedProtect or F.keepOwner or F.teleportFix or F.stripMarks then
		M.AC.extraConn = M.RunService.Heartbeat:Connect(function()
			if not M.AC.extra then return end
			M.AC.extraAcc = (M.AC.extraAcc or 0) + 1
			local _, hum, root = M.GetCharacter(M.LocalPlayer)
			if not hum or not root then return end
			local F2 = M.AC.flags
			if F2.speedFix then
				if M.PlayerConfig.walkEnabled then
					M.AC.speedMemory.walk = M.PlayerConfig.walkSpeed
				end
				if M.PlayerConfig.jumpEnabled then
					M.AC.speedMemory.jump = M.PlayerConfig.jumpPower
				end
				if M.AC.speedMemory.walk and math.abs(hum.WalkSpeed - M.AC.speedMemory.walk) > 0.05 then
					hum.WalkSpeed = M.AC.speedMemory.walk
				end
				if M.AC.speedMemory.jump and math.abs(hum.JumpPower - M.AC.speedMemory.jump) > 0.05 then
					hum.JumpPower = M.AC.speedMemory.jump
				end
			end
			if F2.speedProtect then
				if M.PlayerConfig.walkEnabled and hum.WalkSpeed ~= M.PlayerConfig.walkSpeed then
					hum.WalkSpeed = M.Guard.WalkCap(M.PlayerConfig.walkSpeed)
				end
				if M.PlayerConfig.jumpEnabled and hum.JumpPower ~= M.PlayerConfig.jumpPower then
					hum.JumpPower = M.PlayerConfig.jumpPower
				end
			end
			if F2.teleportFix then
				local pos = root.Position
				local now = os.clock()
				if M.AC.tpLock and now < M.AC.tpLock then
					pcall(function()
						root.CFrame = CFrame.new(M.AC.lastPos) * (root.CFrame - root.CFrame.Position)
					end)
				elseif M.AC.lastPos and (pos - M.AC.lastPos).Magnitude > 25 then
					M.AC.tpLock = now + 1.2
					pcall(function()
						root.CFrame = CFrame.new(M.AC.lastPos) * (root.CFrame - root.CFrame.Position)
					end)
				else
					M.AC.lastPos = pos
				end
			end
			if F2.keepOwner then
				pcall(function() root:SetNetworkOwner(M.LocalPlayer) end)
			end
			if F2.hideCharacter then
				local ch = M.LocalPlayer.Character
				if ch and not ch:GetAttribute("AioveHidden") then
					pcall(function()
						ch.Name = M.AC.RandomName()
						ch:SetAttribute("AioveHidden", true)
					end)
				end
			end
			if F2.stripMarks then
				local function strip(container)
					if not container then return end
					for _, d in ipairs(container:GetDescendants()) do
						if d:IsA("Highlight") or d:IsA("Beam") then
							pcall(function() d:Destroy() end)
						elseif d:IsA("BillboardGui") then
							local txt = ""
							pcall(function()
								for _, t in ipairs(d:GetDescendants()) do
									if t:IsA("TextLabel") then txt = txt .. (t.Text or "") end
								end
							end)
							if txt:find("标签") or txt:find("名字") or txt == "" then
								pcall(function() d:Destroy() end)
							end
						end
					end
				end
				strip(M.LocalPlayer.Character)
				for _, pl in ipairs(M.Players:GetPlayers()) do
					if pl ~= M.LocalPlayer and pl.Character then strip(pl.Character) end
				end
			end
		end)
	end
	if F.loopDisable and not M.AC.IsSafeMode() then
		task.spawn(function()
			while M.AC.extra and M.AC.flags.loopDisable do
				pcall(M.AC.DisableLocalChecks)
				task.wait(2)
			end
		end)
	end
	if F.hideGuis then
		M.AC.HideGuis(true)
	end
end
function M.AC.SetFlag(name, on)
	M.AC.flags[name] = on and true or false
	if M.AC.flags[name] and not M.AC.extra then
		M.AC.extra = true
		M.AC.Enable(true)
	end
	if name == "speedFix" and on then
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum then
			M.AC.speedMemory.walk = hum.WalkSpeed
			M.AC.speedMemory.jump = hum.JumpPower
		end
	end
	if M.AC.extra then M.AC.Refresh() end
end
function M.AC.SetMasterRubberband(on)
	local v = on and true or false
	M.AC.flags.speedFix = v
	M.AC.flags.teleportFix = v
	M.AC.flags.keepOwner = v
	M.AC.extra = v or M.AC.extra
	if v then
		M.AC.Enable(true)
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum then
			M.AC.speedMemory.walk = hum.WalkSpeed
			M.AC.speedMemory.jump = hum.JumpPower
		end
		M.AC.Refresh()
	else
		M.AC.StopExtra()
	end
end
function M.AC.SetExtra(on)
	M.AC.extra = on and true or false
	if M.AC.extra then
		M.AC.Enable(true)
		M.AC.Refresh()
	else
		M.AC.StopExtra()
	end
end
function M.AC.SetAllExtra(on)
	for k in pairs(M.AC.flags) do
		M.AC.flags[k] = on and true or false
	end
	M.AC.extra = on and true or false
	if M.AC.extra then
		M.AC.Enable(true)
		M.AC.Refresh()
	else
		M.AC.StopExtra()
	end
end
function M.AC.IsSafeMode()
	return not (M.settings and M.settings.safeMode == false)
end
M.AC.demonConn = nil
function M.AC.SetDemon(on)
	M.settings.demonMode = on and true or false
	if M.AC.demonConn then
		pcall(function() M.AC.demonConn:Disconnect() end)
		M.AC.demonConn = nil
	end
	if on then
		M.settings.safeMode = false
		M.settings.stealthScan = true
		M.AC.extra = true
		for k in pairs(M.AC.flags) do M.AC.flags[k] = true end
		M.AC.Enable(true)
		pcall(M.AC.DisableLocalChecks)
		M.AC.Refresh()
		task.spawn(function()
			while M.settings.demonMode do
				task.wait(3)
				pcall(function()
					for k in pairs(M.AC.flags) do M.AC.flags[k] = true end
					M.AC.extra = true
					M.AC.Enable(true)
					M.AC.DisableLocalChecks()
					M.AC.Refresh()
				end)
			end
		end)
	else
		for k in pairs(M.AC.flags) do M.AC.flags[k] = false end
		M.AC.extra = false
		M.settings.safeMode = true
		pcall(M.AC.StopExtra)
	end
	M.saveProfile()
end
function M.AC.Enable(on)
	M.AC.enabled = on and true or false
	if M.AC.enabled then
		if M.AC.IsSafeMode() then
			return
		end
		if M.settings and M.settings.allowHooks == true then M.AC.InstallHook() end
		if not M.bootQuiet then M.AC.DisableLocalChecks() end
		if M.AC.hideBase ~= false then M.AC.HideGuis(true) end
	else
		M.AC.HideGuis(false)
	end
end
M.AntiRagdoll = { enabled = false, conns = {}, charConn = nil }
function M.AntiRagdoll.apply()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not hum then return end
	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
		hum.BreakJointsOnDeath = false
	end)
	if not M.AntiRagdoll.stateConn then
		M.AntiRagdoll.stateConn = hum.StateChanged:Connect(function(_, new)
			if not M.AntiRagdoll.enabled then return end
			if new == Enum.HumanoidStateType.Ragdoll
				or new == Enum.HumanoidStateType.FallingDown
				or new == Enum.HumanoidStateType.Physics then
				pcall(function()
					hum:ChangeState(Enum.HumanoidStateType.Running)
					if hum.PlatformStand then hum.PlatformStand = false end
					if hum.Sit then hum.Sit = false end
				end)
			end
		end)
	end
end
function M.AntiRagdoll.start()
	M.AntiRagdoll.enabled = true
	M.AntiRagdoll.apply()
	if not M.AntiRagdoll.charConn then
		M.AntiRagdoll.charConn = M.LocalPlayer.CharacterAdded:Connect(function()
			task.wait(0.6)
			if M.AntiRagdoll.enabled then M.AntiRagdoll.apply() end
		end)
	end
end
function M.AntiRagdoll.stop()
	M.AntiRagdoll.enabled = false
	if M.AntiRagdoll.stateConn then pcall(function() M.AntiRagdoll.stateConn:Disconnect() end); M.AntiRagdoll.stateConn = nil end
	if M.AntiRagdoll.charConn then pcall(function() M.AntiRagdoll.charConn:Disconnect() end); M.AntiRagdoll.charConn = nil end
	pcall(function()
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
			hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
			hum:SetStateEnabled(Enum.HumanoidStateType.Physics, true)
		end
	end)
end
M.AirWalk = { enabled = false, conn = nil, floorY = nil }M.AirWalk = { enabled = false, conn = nil, floorY = nil }
function M.stopAirWalk()
	M.AirWalk.enabled = false
	if M.AirWalk.conn then
		pcall(function() M.AirWalk.conn:Disconnect() end)
		M.AirWalk.conn = nil
	end
	if M.AirWalk.jumpConn then
		pcall(function() M.AirWalk.jumpConn:Disconnect() end)
		M.AirWalk.jumpConn = nil
	end
	M.AirWalk.floorY = nil
end
function M.startAirWalk()
	M.stopAirWalk()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then return false end
	M.AirWalk.enabled = true
	M.AirWalk.floorY = root.Position.Y
	M.AirWalk.jumpConn = M.UserInputService.InputBegan:Connect(function(input, processed)
		if not M.AirWalk.enabled then return end
		if processed then return end
		local isJump = input.KeyCode == Enum.KeyCode.Space
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
		if isJump then
			local _, _, r = M.GetCharacter(M.LocalPlayer)
			if r then
				pcall(function()
					r.AssemblyLinearVelocity = Vector3.new(0, 30, 0)
				end)
			end
		end
	end)
	M.AirWalk.conn = M.RunService.Heartbeat:Connect(function()
		if not M.AirWalk.enabled then return end
		local _, h, r = M.GetCharacter(M.LocalPlayer)
		if not r or not h or h.Health <= 0 then return end
		local vel = r.AssemblyLinearVelocity
		local state = h:GetState()
		if vel.Y > 0.5 and (state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall) then
			if not M.AirWalk.floorY or r.Position.Y > M.AirWalk.floorY then
				M.AirWalk.floorY = r.Position.Y
			end
		end
		if M.AirWalk.floorY and r.Position.Y < M.AirWalk.floorY - 0.05 then
			r.CFrame = CFrame.new(r.Position.X, M.AirWalk.floorY, r.Position.Z)
			r.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
		end
		if M.AirWalk.floorY and math.abs(vel.Y) < 0.5 then
			M.AirWalk.floorY = math.max(M.AirWalk.floorY, r.Position.Y)
		end
	end)
	return true
end
        M.__bootSentinel = nil
function M.createBootSentinel()
	pcall(function()
		if M.__bootSentinel then return end
		local p = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
		if not p then return end
		local g = Instance.new("ScreenGui")
		g.Name = "AioveHUB_Booting"
		g.ResetOnSpawn = false
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.Parent = p
		local f = Instance.new("TextLabel")
		f.Size = UDim2.fromOffset(196, 26)
		f.Position = UDim2.new(0, 16, 0, 44)
		f.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
		f.BackgroundTransparency = 0.15
		f.BorderSizePixel = 0
		f.Font = Enum.Font.GothamSemibold
		f.TextSize = 12
		f.TextColor3 = Color3.fromRGB(120, 255, 160)
		f.Text = "Aiove HUB 正在加载…"
		f.Parent = g
		M.__bootSentinel = g
		task.delay(20, function()
			if M.__bootSentinel then
				pcall(function() M.__bootSentinel:Destroy() end)
				M.__bootSentinel = nil
			end
		end)
	end)
end
        M.RemoteFolder = M.ReplicatedStorage:FindFirstChild("Remote")
        M.PlayerEvent = M.RemoteFolder and M.RemoteFolder:FindFirstChild("PlayerEvent")
        M.PlayerFunc = M.RemoteFolder and M.RemoteFolder:FindFirstChild("PlayerFunc")
        M.CommonColors = {
	["红色"] = Color3.fromRGB(255, 0, 0),
	["黄色"] = Color3.fromRGB(255, 255, 0),
	["绿色"] = Color3.fromRGB(0, 255, 0),
	["蓝色"] = Color3.fromRGB(0, 150, 255),
	["紫色"] = Color3.fromRGB(150, 0, 255),
	["白色"] = Color3.fromRGB(255, 255, 255),
	["黑色"] = Color3.fromRGB(0, 0, 0),
	["青色"] = Color3.fromRGB(0, 255, 255),
	["橙色"] = Color3.fromRGB(255, 165, 0),
	["粉色"] = Color3.fromRGB(255, 105, 180),
}
        function M.GetRainbowColor(speed)
	speed = speed or 5
	return Color3.fromHSV((tick() % speed) / speed, 1, 1)
end
        function M.GetColor(name)
	if name == "彩虹色" then
		return M.GetRainbowColor()
	end
	return M.CommonColors[name] or Color3.fromRGB(255, 0, 0)
end
        function M.GetPlayerRig(player)
	if not player then return end
	local char = player.Character
	if not char then
		pcall(function()
			local function match(m)
				if not (m and m:IsA("Model")) then return false end
				if m.Name ~= player.Name and m.Name ~= player.DisplayName then return false end
				return m:FindFirstChildOfClass("Humanoid") ~= nil or m:FindFirstChild("HumanoidRootPart") ~= nil
			end
			local m = M.Workspace:FindFirstChild(player.Name)
			if match(m) then char = m end
			if not char then
				for _, d in ipairs(M.Workspace:GetChildren()) do
					if match(d) then char = d break end
				end
			end
			if not char then
				for _, fn in ipairs({"Players", "Characters", "Character", "Avatars"}) do
					local folder = M.Workspace:FindFirstChild(fn)
					if folder then
						for _, d in ipairs(folder:GetChildren()) do
							if match(d) then char = d break end
						end
					end
					if char then break end
				end
			end
		end)
	end
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("RootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Head")
	if not root then
		if char.PrimaryPart and char.PrimaryPart:IsA("BasePart") then root = char.PrimaryPart end
	end
	if not root then
		local ok, res = pcall(function()
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") and (d.Name == "HumanoidRootPart" or d.Name == "RootPart" or d.Name == "Torso" or d.Name == "UpperTorso") then
					return d
				end
			end
			return nil
		end)
		if ok then root = res end
	end
	if not root then
		local ok2, res2 = pcall(function()
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("BasePart") then return d end
			end
			return nil
		end)
		if ok2 then root = res2 end
	end
	if not root then return end
	return char, hum, root
end
        function M.GetCharacter(player)
	player = player or M.LocalPlayer
	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	if not humanoid or not root then
		return
	end
	return character, humanoid, root
end
        function M.IsAlive(player)
	local _, humanoid = M.GetCharacter(player)
	return humanoid ~= nil and humanoid.Health > 0
end
        function M.CompatHttpGet(url)
	local ok, res = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(res) == "string" and #res > 64 then
		return res
	end
	local callers = {}
	if type(syn) == "table" and type(syn.request) == "function" then
		table.insert(callers, function(o) return syn.request(o) end)
	end
	if type(http) == "table" and type(http.request) == "function" then
		table.insert(callers, function(o) return http.request(o) end)
	end
	if type(http_request) == "function" then
		table.insert(callers, http_request)
	end
	if type(request) == "function" then
		table.insert(callers, request)
	end
	for _, fn in ipairs(callers) do
		local ok2, r = pcall(fn, { Url = url, Method = "GET" })
		if ok2 and type(r) == "table" then
			local body = r.Body or r.body
			if type(body) == "string" and #body > 64 then
				return body
			end
		end
	end
	return nil
end
function M.httpPost(url, body, headers)
	headers = headers or { ["Content-Type"] = "application/json" }
	local callers = {}
	if type(syn) == "table" and type(syn.request) == "function" then
		table.insert(callers, function(o) return syn.request(o) end)
	end
	if type(http) == "table" and type(http.request) == "function" then
		table.insert(callers, function(o) return http.request(o) end)
	end
	if type(http_request) == "function" then table.insert(callers, http_request) end
	if type(request) == "function" then table.insert(callers, request) end
	for _, fn in ipairs(callers) do
		local ok, r = pcall(fn, { Url = url, Method = "POST", Body = body, Headers = headers })
		if ok and type(r) == "table" then
			local code = r.StatusCode or r.Status or 0
			return (tonumber(code) or 0) >= 200 and (tonumber(code) or 0) < 300, r.Body or tostring(code)
		end
	end
	local ok2, res = pcall(function()
		return M.HttpService:PostAsync(url, body, Enum.HttpContentType.ApplicationJson, false)
	end)
	if ok2 and type(res) == "string" then return true, res end
	return false, "没有可用的 HTTP 接口"
end
        function M.CompatReadFile(name)
	if type(readfile) ~= "function" then return nil end
	local ok, data = pcall(readfile, name)
	if ok and type(data) == "string" then return data end
	return nil
end
        function M.CompatWriteFile(name, data)
	if type(writefile) ~= "function" then return false end
	local ok = pcall(writefile, name, data)
	return ok
end
        M.DrawingSafe = nil
do
	local native = type(Drawing) == "table" and type(Drawing.new) == "function"
	if native then
		M.DrawingSafe = Drawing
	else
		local stub = {}
		stub.new = function(_)
			return setmetatable({ Visible = false }, {
				__index = function() return function() end end,
				__newindex = function() end,
			})
		end
		M.DrawingSafe = stub
	end
end
        M.WindUI = nil
        M.WINDUI_CACHE = "AioveHUB_WindUI.lua"
        M.WINDUI_SOURCES = {
	"https://gh-proxy.com/https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/AioveUI.lua",
	"https://ghproxy.net/https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/AioveUI.lua",
	"https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/AioveUI.lua",
	"https://raw.githubusercontent.com/LumiereSeren/UI/refs/heads/main/cyyWind.lua",
	"https://cdn.jsdelivr.net/gh/LumiereSeren/UI@main/cyyWind.lua"
}
function M.PatchWindUI(src)
	if type(src) ~= "string" then return src end
	pcall(function()
		src = src:gsub("local M=L%.Position%-G",
			"local M=L.Position-G do local ax,ay=math.abs(M.X),math.abs(M.Y) if ax>220 or ay>220 then F=false C=nil return end end", 1)
		local needle = "e.InputChanged:Connect(function(N)"
		local idx = src:find(needle, 1, true)
		if idx then
			local inject = "e.InputEnded:Connect(function(N) if N.UserInputType==Enum.UserInputType.Touch or N.UserInputType==Enum.UserInputType.MouseButton1 then F=false C=nil end end) "
			src = src:sub(1, idx - 1) .. inject .. src:sub(idx)
		end
	end)
	return src
end
        function M.CompatCompileWindUI(src)
	if type(src) == "string" and src:sub(1, 15) ~= "--AIOVE_PATCHED" then
		src = "--AIOVE_PATCHED\n" .. tostring(M.PatchWindUI(src))
	end
	local compiler
	if type(loadstring) == "function" then
		compiler = loadstring
	elseif type(load) == "function" then
		compiler = function(s, n) return load(s, n) end
	else
		return nil, "当前执行器没有 loadstring / load"
	end
	local fn, err = compiler(src, "=AioveWindUI")
	if type(fn) ~= "function" then
		return nil, "UI 库编译失败: " .. tostring(err)
	end
	local ok, result = pcall(fn)
	if not ok then
		return nil, "UI 库执行失败: " .. tostring(result)
	end
	if type(result) ~= "table" then
		return nil, "UI 库返回值异常: " .. type(result)
	end
	return result
end
        function M.CompatFetchWindUISource()
	for _, url in ipairs(M.WINDUI_SOURCES) do
		local body = M.CompatHttpGet(url)
		if body and #body > 200 then
			M.CompatWriteFile(M.WINDUI_CACHE, body)
			return body
		end
	end
	return nil
end

--================================================================================
-- Aiove HUB · qy UI (Liquid Glass Pro) 外观 · WindUI 兼容适配层（测试版）
-- 仅替换界面渲染，业务功能沿用原脚本
--================================================================================
function M.buildQyUI()
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")
	local UserInputService = game:GetService("UserInputService")

	local TEXT = Color3.fromRGB(238, 245, 255)
	local DIM = Color3.fromRGB(160, 176, 206)
	local FAINT = Color3.fromRGB(118, 132, 160)
	local WHITE = Color3.fromRGB(255, 255, 255)
	local DARK = Color3.fromRGB(12, 17, 32)

	local ACCENTS = {
		aurora  = { main = Color3.fromRGB(110, 243, 255), deep = Color3.fromRGB(31, 168, 214), soft = Color3.fromRGB(182, 250, 255) },
		nebula  = { main = Color3.fromRGB(139, 92, 255),  deep = Color3.fromRGB(75, 43, 199),  soft = Color3.fromRGB(199, 176, 255) },
		magma   = { main = Color3.fromRGB(255, 199, 92),  deep = Color3.fromRGB(196, 134, 27), soft = Color3.fromRGB(255, 230, 181) },
		matrix  = { main = Color3.fromRGB(155, 255, 110), deep = Color3.fromRGB(79, 163, 36),  soft = Color3.fromRGB(214, 255, 192) },
		sakura  = { main = Color3.fromRGB(255, 139, 167), deep = Color3.fromRGB(196, 70, 95),  soft = Color3.fromRGB(255, 211, 220) },
		glacier = { main = Color3.fromRGB(191, 233, 255), deep = Color3.fromRGB(94, 156, 196), soft = Color3.fromRGB(234, 248, 255) },
		mono    = { main = Color3.fromRGB(255, 255, 255), deep = Color3.fromRGB(136, 146, 168), soft = Color3.fromRGB(232, 238, 248) },
	}
	local THEME_ALIAS = {
		Dark = "aurora", Light = "glacier", White = "mono", Default = "aurora",
		Aurora = "aurora", Nebula = "nebula", Magma = "magma", Matrix = "matrix",
		Sakura = "sakura", Glacier = "glacier", Mono = "mono",
		aurora = "aurora", nebula = "nebula", magma = "magma", matrix = "matrix",
		sakura = "sakura", glacier = "glacier", mono = "mono",
	}
	local accent = ACCENTS.aurora
	local activeGui = nil

	local THEMES = {}
	for _, nm in ipairs({ "Dark", "Light", "Aurora", "Nebula", "Magma", "Matrix", "Sakura", "Glacier", "Mono" }) do
		THEMES[nm] = { Text = TEXT, Placeholder = DIM, Button = ACCENTS[THEME_ALIAS[nm] or "aurora"].main, TabTitle = TEXT }
	end

	local ICON_GLYPH = {
		zap = "!", eye = "o", ["eye-off"] = "O", ["eye-closed"] = "O", crosshair = "+", layout = "=",
		settings = "*", info = "i", user = "@", users = "@@", move = "~", ["map-pin"] = "^", shield = "[D]",
		["shield-off"] = "D", wrench = "&", play = ">", power = "o", search = "?", ["file-text"] = "=",
		download = "v", trash = "x", ["trash-2"] = "x", scan = "o", hand = "*", car = "=", server = "=",
		send = ">", save = "S", plus = "+", ["message-circle"] = "!", ["heart-pulse"] = "+", flame = "!",
		["circle-x"] = "x", ["circle-alert"] = "!", check = "v", bell = "!", x = "x", wind = "~",
		video = ">", ["undo-2"] = "<", ["rotate-ccw"] = "<", ["sliders-horizontal"] = "#", terminal = "=",
		skull = "x", ["log-out"] = ">", list = "#", sparkles = "*", sun = "*", activity = "~", copy = "=",
		["refresh-cw"] = "<", clock = "o", crown = "*", circle = "o", ["message-square"] = "!",
		package = "=", flag = "!", star = "*", heart = "+", home = "^", ["mouse-pointer"] = ">",
		["mouse-pointer-2"] = ">", magnet = "U", shuffle = "~", ["move-vertical"] = "^", ["scroll-text"] = "=",
		["circle-dot"] = "o", key = "?", lock = "[x]", unlock = "[ ]", rocket = ">", flag2 = "!",
	}
	local function glyphOf(name)
		return ICON_GLYPH[tostring(name or "")] or "•"
	end

	local function new(class, parent, props)
		local o = Instance.new(class)
		if props then
			for k, v in pairs(props) do
				pcall(function() o[k] = v end)
			end
		end
		if parent then o.Parent = parent end
		return o
	end

	local function corner(o, r)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, r or 8)
		c.Parent = o
		return c
	end

	local function stroke(o, color, trans, thick)
		local s = Instance.new("UIStroke")
		s.Color = color or WHITE
		s.Transparency = trans or 0.85
		s.Thickness = thick or 1
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = o
		return s
	end

	local function gradient(o, c1, c2, rot)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(c1, c2)
		g.Rotation = rot or 0
		g.Parent = o
		return g
	end

	local function tw(o, t, props)
		if not o then return end
		local goal = {}
		for k, v in pairs(props) do goal[k] = v end
		goal.Size = props.Size
		pcall(function()
			TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
		end)
	end

	local function list(parent, pad, order)
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Vertical
		l.SortOrder = order or Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, pad or 6)
		l.Parent = parent
		return l
	end

	local function pad(inst, l, t, r, b)
		return new("UIPadding", inst, {
			PaddingLeft = UDim.new(0, l or 0),
			PaddingTop = UDim.new(0, t or 0),
			PaddingRight = UDim.new(0, r or 0),
			PaddingBottom = UDim.new(0, b or 0),
		})
	end

	local function screenParent()
		if gethui then
			local ok, h = pcall(gethui)
			if ok and h then return h end
		end
		return Players.LocalPlayer:WaitForChild("PlayerGui")
	end

	local function rowBase(parent, height)
		local row = new("Frame", parent, {
			Size = UDim2.new(1, 0, 0, height or 46),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.94,
			BorderSizePixel = 0,
		})
		corner(row, 12)
		return row
	end

	------------------------------------------------------------------------------
	-- 控件
	------------------------------------------------------------------------------
	local function makeToggle(parent, cfg)
		cfg = cfg or {}
		local obj = {}
		local hasDesc = cfg.Desc ~= nil and tostring(cfg.Desc) ~= ""
		local row = rowBase(parent, hasDesc and 60 or 48)
		local hit = new("TextButton", row, {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
			AutoButtonColor = false,
		})
		local title = new("TextLabel", row, {
			Position = UDim2.fromOffset(14, hasDesc and 7 or 0),
			Size = UDim2.new(1, -84, 0, hasDesc and 20 or 48),
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or ""),
			TextColor3 = TEXT,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if not hasDesc then title.TextYAlignment = Enum.TextYAlignment.Center end
		local desc
		if hasDesc then
			desc = new("TextLabel", row, {
				Position = UDim2.fromOffset(14, 29),
				Size = UDim2.new(1, -84, 0, 18),
				BackgroundTransparency = 1,
				Text = tostring(cfg.Desc),
				TextColor3 = DIM,
				Font = Enum.Font.Gotham,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		local track = new("Frame", row, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(44, 24),
			BackgroundColor3 = Color3.fromRGB(58, 74, 104),
			BorderSizePixel = 0,
		})
		corner(track, 12)
		local fill = new("Frame", track, {
			Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent.main,
			BackgroundTransparency = 0.25, BorderSizePixel = 0,
		})
		corner(fill, 12)
		local knob = new("Frame", track, {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.fromOffset(18, 18), BackgroundColor3 = WHITE, BorderSizePixel = 0,
		})
		corner(knob, 9)

		obj.value = (cfg.Default ~= nil and cfg.Default ~= false) or (cfg.Default == nil and cfg.Value == true)
		local function render(anim)
			local on = obj.value and true or false
			local sFill = on and UDim2.fromScale(1, 1) or UDim2.fromScale(0, 1)
			local pKnob = on and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
			if anim then
				tw(fill, 0.15, { Size = sFill })
				tw(knob, 0.15, { Position = pKnob })
			else
				fill.Size = sFill
				knob.Position = pKnob
			end
		end
		function obj:Set(v, fire, quiet)
			local nv = v and true or false
			local changed = (nv ~= obj.value)
			obj.value = nv
			render(true)
			if changed and fire ~= false and quiet ~= true and type(cfg.Callback) == "function" then
				task.spawn(function() pcall(cfg.Callback, nv) end)
			end
		end
		function obj:Get() return obj.value end
		function obj:SetDesc(s) if desc then desc.Text = tostring(s or "") end end
		function obj:SetTitle(s) title.Text = tostring(s or "") end
		hit.MouseButton1Click:Connect(function()
			obj:Set(not obj.value, true, false)
		end)
		render(false)
		return obj
	end

	local function makeSlider(parent, cfg)
		cfg = cfg or {}
		local obj = {}
		local val = cfg.Value
		local minV, maxV, defV = 0, 100, 0
		if type(val) == "table" then
			minV = tonumber(val.Min or val.min) or 0
			maxV = tonumber(val.Max or val.max) or 100
			defV = tonumber(val.Default or val.default) or minV
		else
			minV = tonumber(cfg.Min) or 0
			maxV = tonumber(cfg.Max) or 100
			defV = tonumber(val) or tonumber(cfg.Default) or minV
		end
		if maxV <= minV then maxV = minV + 1 end
		local step = tonumber(cfg.Step) or 0
		obj.Value = { Min = minV, Max = maxV, Default = defV }
		local hasDesc = cfg.Desc ~= nil and tostring(cfg.Desc) ~= ""
		local row = rowBase(parent, hasDesc and 78 or 66)
		local title = new("TextLabel", row, {
			Position = UDim2.fromOffset(14, 8),
			Size = UDim2.new(0.6, 0, 0, 16),
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or ""),
			TextColor3 = TEXT,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local valueLbl = new("TextLabel", row, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 8),
			Size = UDim2.fromOffset(90, 16),
			BackgroundTransparency = 1,
			Text = "",
			TextColor3 = accent.soft,
			Font = Enum.Font.Code,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local desc
		if hasDesc then
			desc = new("TextLabel", row, {
				Position = UDim2.fromOffset(14, 25),
				Size = UDim2.new(1, -28, 0, 14),
				BackgroundTransparency = 1,
				Text = tostring(cfg.Desc),
				TextColor3 = DIM, Font = Enum.Font.Gotham, TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		local track = new("Frame", row, {
			Position = UDim2.new(0, 14, 0, hasDesc and 50 or 44),
			Size = UDim2.new(1, -28, 0, 8),
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0,
		})
		corner(track, 4)
		local fill = new("Frame", track, {
			Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent.main, BorderSizePixel = 0,
		})
		corner(fill, 4)
		gradient(fill, accent.main, accent.soft, 0)
		local grip = new("Frame", track, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, BorderSizePixel = 0,
		})
		corner(grip, 7)

		local function fmt(v)
			if step > 0 and step < 1 then
				local nd = 2
				if step >= 0.1 then nd = 1 elseif step < 0.01 then nd = 3 end
				return string.format("%." .. nd .. "f", v)
			end
			return tostring(math.floor(v + 0.5))
		end
		local function snap(v)
			v = math.clamp(tonumber(v) or defV, minV, maxV)
			if step > 0 then
				v = minV + math.floor((v - minV) / step + 0.5) * step
				v = math.clamp(v, minV, maxV)
			end
			return v
		end
		local function apply(v)
			obj.value = v
			obj.Value.Default = v
			local ratio = (v - minV) / (maxV - minV)
			fill.Size = UDim2.fromScale(ratio, 1)
			grip.Position = UDim2.new(ratio, 0, 0.5, 0)
			valueLbl.Text = fmt(v)
		end
		apply(snap(defV))

		local dragging = false
		local function setFromX(x)
			local ax = track.AbsolutePosition.X
			local aw = track.AbsoluteSize.X
			if aw <= 0 then return end
			local nv = snap(minV + math.clamp((x - ax) / aw, 0, 1) * (maxV - minV))
			if nv ~= obj.value then
				apply(nv)
				if type(cfg.Callback) == "function" then pcall(cfg.Callback, obj.value) end
			end
		end
		track.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFromX(inp.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(inp)
			if not dragging then return end
			if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
				setFromX(inp.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		function obj:Set(v, fire, quiet)
			local nv = snap(v)
			local changed = (nv ~= obj.value)
			apply(nv)
			if changed and fire ~= false and quiet ~= true and type(cfg.Callback) == "function" then
				pcall(cfg.Callback, obj.value)
			end
		end
		function obj:Get() return obj.value end
		function obj:SetDesc(s) if desc then desc.Text = tostring(s or "") end end
		function obj:SetTitle(s) title.Text = tostring(s or "") end
		return obj
	end

	local function makeDropdown(parent, cfg, overlayParent)
		cfg = cfg or {}
		local obj = {}
		local values = cfg.Values or {}
		local cur = cfg.Value
		if cur == nil then cur = cfg.Default end
		if cur == nil then cur = values[1] end
		cur = tostring(cur or "")
		local hasDesc = cfg.Desc ~= nil and tostring(cfg.Desc) ~= ""
		local row = rowBase(parent, hasDesc and 72 or 60)
		local hit = new("TextButton", row, {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
			AutoButtonColor = false,
		})
		local title = new("TextLabel", row, {
			Position = UDim2.fromOffset(14, hasDesc and 7 or 0),
			Size = UDim2.new(1, -140, 0, hasDesc and 18 or 52),
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or ""),
			TextColor3 = TEXT,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if not hasDesc then title.TextYAlignment = Enum.TextYAlignment.Center end
		local desc
		if hasDesc then
			desc = new("TextLabel", row, {
				Position = UDim2.fromOffset(14, 29),
				Size = UDim2.new(1, -150, 0, 18),
				BackgroundTransparency = 1,
				Text = tostring(cfg.Desc),
				TextColor3 = DIM, Font = Enum.Font.Gotham, TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		local chip = new("Frame", row, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(122, 28),
			BackgroundColor3 = accent.main, BackgroundTransparency = 0.86,
			BorderSizePixel = 0,
		})
		corner(chip, 9)
		stroke(chip, accent.main, 0.55, 1)
		local valLbl = new("TextLabel", chip, {
			Position = UDim2.fromOffset(6, 0),
			Size = UDim2.new(1, -22, 1, 0),
			BackgroundTransparency = 1,
			Text = cur,
			TextColor3 = TEXT, Font = Enum.Font.GothamMedium, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local arrow = new("TextLabel", chip, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(12, 12),
			BackgroundTransparency = 1,
			Text = "v", TextColor3 = accent.soft, Font = Enum.Font.GothamBold, TextSize = 10,
		})
		obj.Value = cur

		local pop
		local function closePop()
			if pop then pcall(function() pop:Destroy() end) end
			pop = nil
		end
		local function openPop()
			closePop()
			local holder = overlayParent or activeGui or screenParent()
			local listH = math.min(#values, 8) * 34 + 12
			local sizeW = math.clamp(row.AbsoluteSize.X, 180, 260)
			local ax, ay = row.AbsolutePosition.X, row.AbsolutePosition.Y
			local win = row
			local okPos, posX, posY = pcall(function()
				local wp = win.AbsolutePosition
				local ws = win.AbsoluteSize
				local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
				local px = math.clamp(ax, 8, math.max(8, vp.X - sizeW - 8))
				local py = ay + row.AbsoluteSize.Y + 4
				if py + listH > vp.Y - 8 then py = math.max(8, ay - listH - 4) end
				return px, py
			end)
			pop = new("Frame", holder, {
				Name = "AioveQyDropdown",
				ZIndex = 600,
				Position = UDim2.fromOffset(posX or ax, posY or (ay + 40)),
				Size = UDim2.fromOffset(sizeW, listH),
				BackgroundColor3 = Color3.fromRGB(16, 22, 40),
				BackgroundTransparency = 0.04,
				BorderSizePixel = 0,
			})
			corner(pop, 12)
			stroke(pop, accent.main, 0.6, 1)
			local sc = new("ScrollingFrame", pop, {
				Size = UDim2.new(1, -8, 1, -8),
				Position = UDim2.fromOffset(4, 4),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 2,
			})
			list(sc, 2)
			for _, v in ipairs(values) do
				local sv = tostring(v)
				local item = new("TextButton", sc, {
					Size = UDim2.new(1, 0, 0, 30),
					BackgroundColor3 = WHITE,
					BackgroundTransparency = (sv == cur) and 0.8 or 1,
					BorderSizePixel = 0,
					Text = sv,
					TextColor3 = (sv == cur) and accent.soft or TEXT,
					Font = Enum.Font.GothamMedium,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					AutoButtonColor = false,
				})
				corner(item, 8)
				local lbl = item
				new("UIPadding", item, { PaddingLeft = UDim.new(0, 10) })
				item.MouseButton1Click:Connect(function()
					closePop()
					obj:Set(v, true, false)
				end)
			end
		end
		hit.MouseButton1Click:Connect(function()
			if pop then closePop() else openPop() end
		end)

		function obj:Set(v, fire, quiet)
			local nv = tostring(v or "")
			local changed = (nv ~= cur)
			cur = nv
			obj.Value = nv
			valLbl.Text = nv
			if changed and fire ~= false and quiet ~= true and type(cfg.Callback) == "function" then
				task.spawn(function() pcall(cfg.Callback, nv) end)
			end
		end
		function obj:Get() return cur end
		function obj:SetDesc(s) if desc then desc.Text = tostring(s or "") end end
		function obj:SetTitle(s) title.Text = tostring(s or "") end
		function obj:Destroy() closePop() end
		return obj
	end

	local function makeButton(parent, cfg)
		cfg = cfg or {}
		local obj = {}
		local hasDesc = cfg.Desc ~= nil and tostring(cfg.Desc) ~= ""
		local row = new("TextButton", parent, {
			Size = UDim2.new(1, 0, 0, hasDesc and 60 or 46),
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.94,
			BorderSizePixel = 0, Text = "", AutoButtonColor = false,
		})
		corner(row, 12)
		local glyph = new("TextLabel", row, {
			Position = UDim2.fromOffset(12, hasDesc and 7 or 0),
			Size = UDim2.fromOffset(18, hasDesc and 18 or 42),
			BackgroundTransparency = 1,
			Text = glyphOf(cfg.Icon),
			TextColor3 = accent.soft, Font = Enum.Font.GothamBold, TextSize = 14,
		})
		local title = new("TextLabel", row, {
			Position = UDim2.fromOffset(36, hasDesc and 7 or 0),
			Size = UDim2.new(1, -52, 0, hasDesc and 18 or 42),
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or ""),
			TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if not hasDesc then title.TextYAlignment = Enum.TextYAlignment.Center end
		local desc
		if hasDesc then
			desc = new("TextLabel", row, {
				Position = UDim2.fromOffset(36, 29),
				Size = UDim2.new(1, -52, 0, 18),
				BackgroundTransparency = 1,
				Text = tostring(cfg.Desc),
				TextColor3 = DIM, Font = Enum.Font.Gotham, TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		row.MouseButton1Click:Connect(function()
			if type(cfg.Callback) == "function" then
				task.spawn(function() pcall(cfg.Callback, tostring(cfg.Title or "")) end)
			end
		end)
		function obj:Set() end
		function obj:SetDesc(s) if desc then desc.Text = tostring(s or "") end end
		function obj:SetTitle(s) title.Text = tostring(s or "") end
		obj.Frame = row
		return obj
	end

	local function makeParagraph(parent, cfg)
		cfg = cfg or {}
		local obj = {}
		local row = new("Frame", parent, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.96,
			BorderSizePixel = 0,
		})
		corner(row, 12)
		local l = list(row, 3)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Left
		pad(row, 14, 9, 14, 9)
		local title = new("TextLabel", row, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or ""),
			TextColor3 = TEXT,
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
		})
		local desc = new("TextLabel", row, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = tostring(cfg.Desc or ""),
			TextColor3 = DIM,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
		})
		function obj:SetDesc(s) desc.Text = tostring(s or "") end
		function obj:SetTitle(s) title.Text = tostring(s or "") end
		function obj:Set(s) desc.Text = tostring(s or "") end
		obj.Frame = row
		return obj
	end

	local function makeInput(parent, cfg)
		cfg = cfg or {}
		local obj = {}
		local hasDesc = cfg.Desc ~= nil and tostring(cfg.Desc) ~= ""
		local row = rowBase(parent, hasDesc and 86 or 72)
		local title = new("TextLabel", row, {
			Position = UDim2.fromOffset(14, 7),
			Size = UDim2.new(1, -28, 0, 16),
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or ""),
			TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local desc
		if hasDesc then
			desc = new("TextLabel", row, {
				Position = UDim2.fromOffset(14, 24),
				Size = UDim2.new(1, -28, 0, 14),
				BackgroundTransparency = 1,
				Text = tostring(cfg.Desc),
				TextColor3 = DIM, Font = Enum.Font.Gotham, TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		local box = new("TextBox", row, {
			Position = UDim2.new(0, 14, 0, hasDesc and 46 or 32),
			Size = UDim2.new(1, -28, 0, 28),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.92,
			BorderSizePixel = 0,
			Text = tostring(cfg.Value or ""),
			PlaceholderText = tostring(cfg.Placeholder or ""),
			PlaceholderColor3 = FAINT,
			TextColor3 = TEXT,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
		})
		corner(box, 8)
		stroke(box, WHITE, 0.86, 1)
		new("UIPadding", box, { PaddingLeft = UDim.new(0, 8) })
		obj.Placeholder = tostring(cfg.Placeholder or "")
		obj.Value = tostring(cfg.Value or "")
		local lastText = obj.Value

		local function fire()
			local t = box.Text or ""
			if t ~= lastText then
				lastText = t
				if type(cfg.Callback) == "function" then pcall(cfg.Callback, t) end
			end
		end
		box.FocusLost:Connect(function(enter)
			if enter then fire() end
		end)

		function obj:Set(v, fire2, quiet)
			local nv = tostring(v or "")
			box.Text = nv
			obj.Value = nv
			local changed = nv ~= lastText
			lastText = nv
			if changed and fire2 ~= false and quiet ~= true and type(cfg.Callback) == "function" then
				pcall(cfg.Callback, nv)
			end
		end
		function obj:Get() return box.Text end
		function obj:SetPlaceholder(s)
			obj.Placeholder = tostring(s or "")
			box.PlaceholderText = obj.Placeholder
		end
		function obj:SetDesc(s) if desc then desc.Text = tostring(s or "") end end
		function obj:SetTitle(s) title.Text = tostring(s or "") end
		obj.Frame = row
		return obj
	end

	local function makeDivider(parent)
		local row = new("Frame", parent, {
			Size = UDim2.new(1, 0, 0, 12), BackgroundTransparency = 1,
		})
		local line = new("Frame", row, {
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.new(1, -20, 0, 1),
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.86, BorderSizePixel = 0,
		})
		return { Frame = row, Set = function() end }
	end

	local function makeSection(page, cfg)
		cfg = cfg or {}
		local sec = { __type = "Section" }
		local wrap = new("Frame", page, {
			Name = "Section",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
		local l = list(wrap, 8)
		local head = new("TextButton", wrap, {
			Name = "Head",
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.93,
			BorderSizePixel = 0,
			Text = "", AutoButtonColor = false,
		})
		corner(head, 10)
		local bar = new("Frame", head, {
			Position = UDim2.fromOffset(11, 10),
			Size = UDim2.fromOffset(3, 20),
			BackgroundColor3 = accent.main, BorderSizePixel = 0,
		})
		corner(bar, 2)
		local glyph = new("TextLabel", head, {
			Position = UDim2.fromOffset(22, 0),
			Size = UDim2.fromOffset(18, 40),
			BackgroundTransparency = 1,
			Text = glyphOf(cfg.Icon),
			TextColor3 = accent.soft, Font = Enum.Font.GothamBold, TextSize = 12,
		})
		local ttl = new("TextLabel", head, {
			Position = UDim2.fromOffset(44, 0),
			Size = UDim2.new(1, -74, 1, 0),
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or ""),
			TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local arrow = new("TextLabel", head, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			Text = "v",
			TextColor3 = DIM, Font = Enum.Font.GothamBold, TextSize = 11,
		})
		local body = new("Frame", wrap, {
			Name = "Body",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
		list(body, 7)
		pad(body, 2, 0, 2, 6)
		local opened = (cfg.Opened ~= false)
		sec.Opened = opened
		body.Visible = opened
		arrow.Text = opened and "v" or ">"
		head.MouseButton1Click:Connect(function()
			opened = not opened
			sec.Opened = opened
			body.Visible = opened
			arrow.Text = opened and "v" or ">"
		end)
		sec.Frame = wrap
		sec.Body = body
		sec.Toggle = function(self, c) return makeToggle(body, c) end
		sec.Slider = function(self, c) return makeSlider(body, c) end
		sec.Dropdown = function(self, c) return makeDropdown(body, c) end
		sec.Button = function(self, c) return makeButton(body, c) end
		sec.Paragraph = function(self, c) return makeParagraph(body, c) end
		sec.Input = function(self, c) return makeInput(body, c) end
		sec.Divider = function(self) return makeDivider(body) end
		sec.Keybind = function(self, c) return makeButton(body, c) end
		sec.Colorpicker = function(self, c) return makeButton(body, c) end
		function sec:SetDesc(s) end
		return sec
	end

	local API = {}
	API.__type = "WindUI"
	API.GetThemes = function() return THEMES end

	local function applyTheme(name)
		local nm = tostring(name or "Dark")
		local k = THEME_ALIAS[nm] or THEME_ALIAS[tostring(name or ""):lower()] or "aurora"
		accent = ACCENTS[k] or ACCENTS.aurora
		local th = THEMES[nm] or THEMES[nm:sub(1, 1):upper() .. nm:sub(2):lower()]
		if th then
			TEXT = th.Text or Color3.fromRGB(238, 245, 255)
			DIM = th.Placeholder or Color3.fromRGB(160, 176, 206)
		end
	end

	function API:SetTheme(name)
		local oldText, oldDim = TEXT, DIM
		pcall(applyTheme, name)
		pcall(function()
			if not activeGui then return end
			for _, d in ipairs(activeGui:GetDescendants()) do
				if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
					if d.TextColor3 == oldText then d.TextColor3 = TEXT end
				end
				if d:IsA("TextLabel") and d.TextColor3 == oldDim then d.TextColor3 = DIM end
			end
		end)
	end

	local notifyGui, notifyHolder
	local function ensureNotify()
		if notifyGui and notifyGui.Parent then return notifyGui end
		notifyGui = new("ScreenGui", nil, {
			Name = "AioveQyNotify",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 950,
		})
		notifyGui.Parent = screenParent()
		API.NotificationGui = notifyGui
		notifyHolder = new("Frame", notifyGui, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, 64),
			Size = UDim2.fromOffset(280, 10),
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
		})
		local l = list(notifyHolder, 8)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Right
		return notifyGui
	end

	function API:Notify(cfg)
		cfg = cfg or {}
		pcall(function()
			ensureNotify()
			local dur = math.clamp(tonumber(cfg.Duration) or 2.2, 1.2, 2.6)
			local card = new("Frame", notifyHolder, {
				Size = UDim2.fromOffset(280, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Color3.fromRGB(16, 22, 40),
				BackgroundTransparency = 0.06,
				BorderSizePixel = 0,
				ClipsDescendants = true,
			})
			corner(card, 14)
			stroke(card, accent.main, 0.55, 1)
			local l = list(card, 3)
			pad(card, 14, 10, 14, 10)
			local bar = new("Frame", card, {
				Size = UDim2.new(1, 0, 0, 3),
				BackgroundColor3 = accent.main,
				BorderSizePixel = 0,
			})
			corner(bar, 2)
			pcall(function()
				TweenService:Create(bar, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
			end)
			local t = new("TextLabel", card, {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = tostring(cfg.Title or "Aiove"),
				TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 15,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
			})
			local c = new("TextLabel", card, {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = tostring(cfg.Content or ""),
				TextColor3 = DIM, Font = Enum.Font.Gotham, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextWrapped = true,
			})
			task.delay(dur, function()
				if not card.Parent then return end
				pcall(function()
					TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
					for _, d in ipairs(card:GetDescendants()) do
						if d:IsA("TextLabel") then d.TextTransparency = 1 end
					end
				end)
				task.wait(0.28)
				pcall(function() card:Destroy() end)
			end)
		end)
	end

	function API:CreateWindow(cfg)
		cfg = cfg or {}
		local sg = new("ScreenGui", nil, {
			Name = "AioveQyUI",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 900,
		})
		sg.Parent = screenParent()
		API.ScreenGui = sg
		activeGui = sg
		API.DropdownGui = sg
		API.TooltipGui = sg

		local win = { __type = "Window", Parent = sg, IsOpenButtonEnabled = true, ScreenGui = sg }

		local root = new("Frame", sg, {
			Name = "AioveWindow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = cfg.Size or UDim2.fromOffset(780, 520),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = false,
		})
		win.Root = root

		local shadow = new("Frame", root, {
			Name = "Shadow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.new(1, 24, 1, 24),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.78,
			BorderSizePixel = 0,
		})
		corner(shadow, 28)

		local glass = new("Frame", root, {
			Name = "Glass",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = DARK,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			ClipsDescendants = true,
		})
		corner(glass, 22)
		gradient(glass, Color3.fromRGB(20, 30, 56), Color3.fromRGB(10, 14, 28), 120)
		local glassStroke = nil
		win.Glass = glass
		win.GlassStroke = glassStroke

		local bgImage = new("ImageLabel", glass, {
			Name = "BgImage",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = "",
			ImageTransparency = 0.56,
			ScaleType = Enum.ScaleType.Crop,
			Visible = true,
		})
		corner(bgImage, 22)
		win.BgImage = bgImage

		local headerH = 44
		if type(cfg.Topbar) == "table" and tonumber(cfg.Topbar.Height) then
			headerH = math.clamp(tonumber(cfg.Topbar.Height), 34, 64)
		end

		local header = new("Frame", glass, {
			Name = "Header",
			Size = UDim2.new(1, 0, 0, headerH),
			BackgroundTransparency = 1,
		})
		local title = new("TextLabel", header, {
			Name = "Title",
			Position = UDim2.fromOffset(18, 0),
			Size = UDim2.new(0, 220, 1, 0),
			BackgroundTransparency = 1,
			Text = tostring(cfg.Title or "Aiove HUB"),
			TextColor3 = TEXT,
			Font = Enum.Font.GothamBlack,
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		win.TitleLabel = title

		-- 顶栏拖动（以窗口中心为锚点，避免一拖就跳到屏幕左上）
		pcall(function()
			local dragging = false
			local startCenter, startMouse
			header.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					startMouse = inp.Position
					startCenter = root.AbsolutePosition + root.AbsoluteSize / 2
				end
			end)
			UserInputService.InputChanged:Connect(function(inp)
				if not dragging then return end
				if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
					local d = inp.Position - startMouse
					local sc = 1
					if root.Size.X.Offset > 0 and root.AbsoluteSize.X > 0 then
						sc = root.AbsoluteSize.X / root.Size.X.Offset
					end
					if sc < 0.05 then sc = 1 end
					local nx = startCenter.X + d.X
					local ny = startCenter.Y + d.Y
					root.Position = UDim2.fromOffset(nx / sc, ny / sc)
				end
			end)
			UserInputService.InputEnded:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end)
		end)

		-- 右侧按钮
		local minBtn = new("TextButton", header, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -46, 0.5, 0),
			Size = UDim2.fromOffset(28, 26),
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.93,
			BorderSizePixel = 0, Text = "—", TextColor3 = Color3.fromRGB(210, 230, 255),
			Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false,
		})
		corner(minBtn, 8)
		local closeBtn = new("TextButton", header, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(28, 26),
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.93,
			BorderSizePixel = 0, Text = "×", TextColor3 = Color3.fromRGB(255, 150, 170),
			Font = Enum.Font.GothamBold, TextSize = 15, AutoButtonColor = false,
		})
		corner(closeBtn, 8)

		-- 顶栏 tag 容器
		local tagHolder = new("Frame", header, {
			Name = "TagHolder",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.fromOffset(10, 26),
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
		})
		local tagLayout = Instance.new("UIListLayout")
		tagLayout.FillDirection = Enum.FillDirection.Horizontal
		tagLayout.Padding = UDim.new(0, 8)
		tagLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		tagLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		tagLayout.Parent = tagHolder

		-- 侧栏
		local sbw = math.clamp(tonumber(cfg.SideBarWidth) or 185, 120, 240)
		local sidebar = new("ScrollingFrame", glass, {
			Name = "Sidebar",
			Position = UDim2.new(0, 10, 0, headerH + 4),
			Size = UDim2.new(0, sbw - 8, 1, -(headerH + 4) - 12),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.94,
			BorderSizePixel = 0,
			ScrollBarThickness = 0,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
		})
		corner(sidebar, 16)
		stroke(sidebar, WHITE, 0.86, 1)
		local sideList = new("Frame", sidebar, {
			Name = "SideList",
			Position = UDim2.new(0, 6, 0, 8),
			Size = UDim2.new(1, -12, 0, 0),
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
		})
		list(sideList, 4)

		-- 内容区
		local content = new("Frame", glass, {
			Name = "Content",
			Position = UDim2.new(0, sbw + 4, 0, headerH + 4),
			Size = UDim2.new(1, -(sbw + 14), 1, -(headerH + 16)),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
		})

		-- 兼容用的假结构（脚本内部会探测这些节点）
		local mainHolder = new("Frame", glass, {
			Name = "AioveMainHolder",
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundTransparency = 1,
			Visible = true,
		})
		local scaleObj = new("UIScale", root, { Scale = 1 })
		local _baseW = (typeof(cfg.Size) == "UDim2" and cfg.Size.X.Offset > 0) and cfg.Size.X.Offset or 760
		local _baseH = (typeof(cfg.Size) == "UDim2" and cfg.Size.Y.Offset > 0) and cfg.Size.Y.Offset or 520
		local function _fit()
			pcall(function()
				local cam = workspace.CurrentCamera
				local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
				scaleObj.Scale = math.clamp(math.min(1, (vp.X - 12) / _baseW, (vp.Y - 12) / _baseH), 0.3, 1.1)
			end)
		end
		_fit()
		pcall(function()
			glass.Size = UDim2.fromOffset(_baseW, _baseH)
			glass:GetPropertyChangedSignal("Size"):Connect(function()
				local sz = glass.Size
				if sz.X.Scale == 0 and sz.Y.Scale == 0 and sz.X.Offset > 0 and sz.Y.Offset > 0 then
					root.Size = UDim2.fromOffset(sz.X.Offset, sz.Y.Offset)
					_baseW = sz.X.Offset
					_baseH = sz.Y.Offset
					_fit()
					glass.Size = UDim2.fromScale(1, 1)
				end
			end)
		end)
		pcall(function()
			local cam = workspace.CurrentCamera
			if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(_fit) end
		end)
		local mainProxy = new("Frame", mainHolder, {
			Name = "Main",
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundTransparency = 1,
			Visible = false,
		})
		local topbarProxy = new("Frame", mainProxy, {
			Name = "Topbar",
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundTransparency = 1,
			Visible = false,
		})
		local rightProxy = new("Frame", topbarProxy, {
			Name = "Right",
			Size = UDim2.new(0, 0, 0, 0),
			BackgroundTransparency = 1,
			Visible = false,
		})
		win.UIElements = {
			Main = glass,
			SideBar = nil,
			SideBarContainer = sidebar,
		}

		-- 打开按钮（胶囊）
		local openBtn = new("TextButton", sg, {
			Name = "OpenButton",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -18, 0.5, 0),
			Size = UDim2.fromOffset(96, 34),
			BackgroundColor3 = Color3.fromRGB(10, 16, 30),
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			Text = "Aiove HUB",
			TextColor3 = TEXT,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			AutoButtonColor = false,
			Visible = false,
		})
		corner(openBtn, 17)
		local openStroke = stroke(openBtn, accent.main, 0.5, 1.4)
		local openObj = {}
		function openObj:Visible(v)
			openBtn.Visible = v and true or false
		end
		openObj.Instance = openBtn
		do
			local dragging, startCenter, startMouse, moved = false, nil, nil, false
			openBtn.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					moved = false
					startMouse = inp.Position
					startCenter = openBtn.AbsolutePosition + openBtn.AbsoluteSize / 2
				end
			end)
			UserInputService.InputChanged:Connect(function(inp)
				if not dragging then return end
				if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
					local d = inp.Position - startMouse
					if math.abs(d.X) + math.abs(d.Y) > 6 then moved = true end
					if moved then
						pcall(function()
							openBtn.Position = UDim2.fromOffset(startCenter.X + d.X, startCenter.Y + d.Y)
						end)
					end
				end
			end)
			UserInputService.InputEnded:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					if dragging and not moved then
						if win.IsOpenButtonEnabled then win:Open() end
					end
					dragging = false
				end
			end)
		end
		win.OpenButtonMain = openObj
		win._openBtn = openBtn

		local tabs, tabByTitle = {}, {}

		local function selectTab(idx)
			if type(idx) == "string" then
				idx = tabByTitle[idx]
			end
			if not idx then idx = 1 end
			idx = math.clamp(tonumber(idx) or 1, 1, math.max(#tabs, 1))
			for i, t in ipairs(tabs) do
				local on = (i == idx)
				pcall(function()
					t.__item.BackgroundTransparency = on and 0.86 or 1
					t.__item.BackgroundColor3 = on and accent.main or WHITE
					t.__label.TextColor3 = on and Color3.fromRGB(12, 20, 34) or DIM
					t.__glyph.TextColor3 = on and Color3.fromRGB(12, 20, 34) or DIM
					t.__page.Visible = on
					t.Selected = on
				end)
			end
			win.__curTab = idx
		end

		function win:SelectTab(idx) pcall(selectTab, idx) end

		function win:Tab(tcfg)
			tcfg = tcfg or {}
			local titleText = tostring(tcfg.Title or "Tab")
			local page = new("ScrollingFrame", content, {
				Name = "Page_" .. titleText,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = accent.main,
				ScrollBarImageTransparency = 0.3,
				Visible = false,
				ClipsDescendants = true,
			})
			list(page, 10)
			pad(page, 4, 4, 14, 48)

			local n = #tabs + 1
			local item = new("TextButton", sideList, {
				Name = "Tab_" .. titleText,
				Size = UDim2.new(1, 0, 0, 40),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = n,
			})
			corner(item, 10)
			local glyph = new("TextLabel", item, {
				Position = UDim2.fromOffset(9, 0),
				Size = UDim2.fromOffset(18, 40),
				BackgroundTransparency = 1,
				Text = glyphOf(tcfg.Icon),
				TextColor3 = DIM, Font = Enum.Font.GothamBold, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			local lbl = new("TextLabel", item, {
				Position = UDim2.fromOffset(30, 0),
				Size = UDim2.new(1, -34, 1, 0),
				BackgroundTransparency = 1,
				Text = titleText,
				TextColor3 = DIM,
				Font = Enum.Font.GothamMedium,
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			item.MouseButton1Click:Connect(function()
				selectTab(n)
			end)

			local tab = { __type = "Tab", __page = page, __item = item, __label = lbl, __glyph = glyph, Title = titleText, Selected = false }
			tab.UIElements = { Main = item }
			tab.Section = function(self, c) return makeSection(page, c) end
			tab.Toggle = function(self, c) return makeToggle(page, c) end
			tab.Slider = function(self, c) return makeSlider(page, c) end
			tab.Dropdown = function(self, c) return makeDropdown(page, c) end
			tab.Button = function(self, c) return makeButton(page, c) end
			tab.Paragraph = function(self, c) return makeParagraph(page, c) end
			tab.Input = function(self, c) return makeInput(page, c) end
			tab.Divider = function(self) return makeDivider(page) end
			tabs[n] = tab
			tabByTitle[titleText] = n
			if n == 1 then selectTab(1) end
			return tab
		end

		-- 顶栏 Tag
		function win:Tag(tcfg)
			tcfg = tcfg or {}
			local pill = new("Frame", tagHolder, {
				Size = UDim2.fromOffset(10, 24),
				BackgroundColor3 = Color3.fromRGB(20, 30, 50),
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
				AutomaticSize = Enum.AutomaticSize.X,
			})
			corner(pill, 12)
			stroke(pill, tcfg.Color or accent.main, 0.55, 1)
			local l = Instance.new("UIListLayout")
			l.FillDirection = Enum.FillDirection.Horizontal
			l.Padding = UDim.new(0, 5)
			l.VerticalAlignment = Enum.VerticalAlignment.Center
			l.Parent = pill
			new("UIPadding", pill, { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) })
			local icon = new("TextLabel", pill, {
				Size = UDim2.fromOffset(12, 12),
				BackgroundTransparency = 1,
				Text = glyphOf(tcfg.Icon),
				TextColor3 = tcfg.Color or accent.main,
				Font = Enum.Font.GothamBold, TextSize = 11,
				AutomaticSize = Enum.AutomaticSize.X,
			})
			local lbl = new("TextLabel", pill, {
				Size = UDim2.fromOffset(0, 12),
				BackgroundTransparency = 1,
				Text = tostring(tcfg.Title or ""),
				TextColor3 = tcfg.Color or TEXT,
				Font = Enum.Font.GothamBold, TextSize = 10,
				AutomaticSize = Enum.AutomaticSize.X,
			})
			local obj = {}
			function obj:SetTitle(s) lbl.Text = tostring(s or "") end
			function obj:SetColor(c) pcall(function() lbl.TextColor3 = c; icon.TextColor3 = c end) end
			obj.Frame = pill
			return obj
		end

		function win:Divider()
			local d = new("Frame", glass, {
				Position = UDim2.new(0, 12, 0, headerH),
				Size = UDim2.new(1, -24, 0, 1),
				BackgroundColor3 = WHITE, BackgroundTransparency = 0.86, BorderSizePixel = 0,
			})
			return { Frame = d }
		end

		-- 关闭 / 打开
		local closeCbs, destroyCbs = {}, {}
		local isOpen = true
		function win:Open()
			isOpen = true
			root.Visible = true
			openBtn.Visible = false
			pcall(function()
				local Tw = TweenService
				Tw:Create(root, TweenInfo.new(0.16), {BackgroundTransparency = 1}):Play()
			end)
		end
		function win:Close()
			isOpen = false
			root.Visible = false
			if win.IsOpenButtonEnabled then
				openBtn.Visible = true
			end
			for _, cb in ipairs(closeCbs) do pcall(cb) end
		end
		minBtn.MouseButton1Click:Connect(function() win:Close() end)
		closeBtn.MouseButton1Click:Connect(function()
			pcall(function()
				win:Dialog({
					Title = "关闭脚本",
					Content = "确定要关闭脚本吗？\n关闭后所有功能都会停止。",
					Icon = "power",
					Buttons = {
						{ Title = "取消", Variant = "Secondary", Callback = function() end },
						{ Title = "确定关闭", Variant = "Primary", Callback = function()
							pcall(function() if M.fullShutdown then M.fullShutdown() end end)
							pcall(function() win:Destroy() end)
						end },
					},
				})
			end)
		end)
		win.__isOpen = function() return isOpen end

		function win:OnClose(cb) if type(cb) == "function" then table.insert(closeCbs, cb) end end
		function win:OnDestroy(cb) if type(cb) == "function" then table.insert(destroyCbs, cb) end end

		function win:Destroy()
			for _, cb in ipairs(destroyCbs) do pcall(cb) end
			win.Parent = nil
			api_destroyed = true
			pcall(function() sg:Destroy() end)
			if API.ScreenGui == sg then
				API.ScreenGui = nil
			end
		end

		function win:IsResizable(v) end
		function win:SetSize(sz)
			pcall(function()
				if typeof(sz) == "UDim2" then
					root.Size = sz
					glass.Size = UDim2.fromScale(1, 1)
					if sz.X.Offset > 0 then _baseW = sz.X.Offset end
					if sz.Y.Offset > 0 then _baseH = sz.Y.Offset end
					_fit()
				end
			end)
		end
		function win:SetBackgroundImage(uri)
			pcall(function()
				if uri == nil or uri == "" then
					bgImage.Image = ""
					bgImage.Visible = false
				else
					bgImage.Image = tostring(uri)
					bgImage.Visible = true
				end
			end)
		end
		function win:SetBackgroundImageTransparency(v)
			pcall(function()
				bgImage.ImageTransparency = math.clamp(tonumber(v) or 0.5, 0, 1)
			end)
		end
		function win:SetBackgroundTransparency(v)
			pcall(function()
				glass.BackgroundTransparency = math.clamp(tonumber(v) or 0, 0, 1)
			end)
		end
		function win:SetPanelBackground(v)
			pcall(function()
				if v == false then
					glass.BackgroundTransparency = 1
					if glassStroke then glassStroke.Transparency = 1 end
				else
					glass.BackgroundTransparency = 0.05
					if glassStroke then glassStroke.Transparency = 0.86 end
				end
			end)
		end

		function win:EditOpenButton(ocfg)
			ocfg = ocfg or {}
			pcall(function()
				if ocfg.Title then openBtn.Text = tostring(ocfg.Title) end
				if ocfg.Color then
					openStroke.Color = ocfg.Color
					openBtn.BackgroundColor3 = ocfg.Color
				end
				if ocfg.Icon then openBtn.Text = glyphOf(ocfg.Icon) .. " " .. openBtn.Text end
			end)
		end
		function win:DisableTopbarButtons() end

		-- 对话框
		function win:Dialog(dcfg)
			dcfg = dcfg or {}
			pcall(function()
				local overlay = new("Frame", sg, {
					Name = "DialogOverlay",
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.fromRGB(0, 0, 0),
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					ZIndex = 700,
				})
				local card = new("Frame", overlay, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(math.clamp(#(dcfg.Content or "") > 80 and 420 or 360, 280, 460), 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Color3.fromRGB(16, 22, 40),
					BackgroundTransparency = 0.03,
					BorderSizePixel = 0,
					ZIndex = 701,
				})
				corner(card, 16)
				stroke(card, accent.main, 0.55, 1)
				local l = list(card, 8)
				pad(card, 18, 16, 18, 16)
				new("TextLabel", card, {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Text = tostring(dcfg.Title or "提示"),
					TextColor3 = TEXT, Font = Enum.Font.GothamBold, TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					ZIndex = 702,
				})
				new("TextLabel", card, {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Text = tostring(dcfg.Content or ""),
					TextColor3 = DIM, Font = Enum.Font.Gotham, TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					TextWrapped = true,
					ZIndex = 702,
				})
				local btnRow = new("Frame", card, {
					Size = UDim2.new(1, 0, 0, 36),
					BackgroundTransparency = 1,
					ZIndex = 702,
				})
				local bl = Instance.new("UIListLayout")
				bl.FillDirection = Enum.FillDirection.Horizontal
				bl.HorizontalAlignment = Enum.HorizontalAlignment.Right
				bl.Padding = UDim.new(0, 8)
				bl.Parent = btnRow
				local function close()
					pcall(function() overlay:Destroy() end)
				end
				for _, bcfg in ipairs(dcfg.Buttons or {}) do
					local isPrimary = (bcfg.Variant == "Primary") or (bcfg.Variant == nil and false)
					local b = new("TextButton", btnRow, {
						Size = UDim2.fromOffset(112, 32),
						BackgroundColor3 = isPrimary and accent.main or WHITE,
						BackgroundTransparency = isPrimary and 0.1 or 0.9,
						BorderSizePixel = 0,
						Text = tostring(bcfg.Title or "确定"),
						TextColor3 = isPrimary and Color3.fromRGB(8, 14, 24) or TEXT,
						Font = Enum.Font.GothamBold, TextSize = 12,
						AutoButtonColor = false,
						ZIndex = 703,
					})
					corner(b, 10)
					b.MouseButton1Click:Connect(function()
						close()
						if type(bcfg.Callback) == "function" then task.spawn(function() pcall(bcfg.Callback) end) end
					end)
				end
			end)
		end

		function win:SetTheme(name) API:SetTheme(name) end

		return win
	end
	return API
end

        function M.CompatLoadWindUI()
	if M.useQyUI ~= false and type(M.buildQyUI) == "function" then
		local okq, qyui = pcall(M.buildQyUI)
		if okq and qyui then
			M.__qyUI = qyui
			M.__qyUIErr = nil
			return qyui
		end
		M.__qyUIErr = tostring(qyui)
	end
	M.__embedErr = nil
	local cached = M.CompatReadFile(M.WINDUI_CACHE)
	if cached and #cached >= 200 then
		local ui, err = M.CompatCompileWindUI(cached)
		if ui then
			if cached:sub(1, 15) ~= "--AIOVE_PATCHED" then
				task.spawn(function() pcall(function() M.CompatWriteFile(M.WINDUI_CACHE, "--AIOVE_PATCHED\n" .. tostring(M.PatchWindUI(cached))) end) end)
			end
			return ui
		end
		warn("[Aiove HUB] 本地 UI 缓存失效（" .. tostring(err) .. "），改为内嵌/联网获取")
	end
	local embedUI
	pcall(function()
		if M.WINDUI_PACK and M.unpackLib then
			local src0 = M.unpackLib(M.WINDUI_PACK)
			M.__embedLen = type(src0) == "string" and #src0 or -1
			if type(src0) == "string" and #src0 > 10000 then
				local ui0, err0 = M.CompatCompileWindUI(src0)
				if ui0 then
					embedUI = ui0
					task.spawn(function() pcall(function() M.CompatWriteFile(M.WINDUI_CACHE, "--AIOVE_PATCHED\n" .. tostring(M.PatchWindUI(src0))) end) end)
					return
				end
				M.__embedErr = "内嵌编译失败: " .. tostring(err0)
			else
				M.__embedErr = "内嵌解码长度异常: " .. tostring(M.__embedLen)
			end
		else
			M.__embedErr = "内嵌数据或解码函数缺失"
		end
	end)
	if embedUI then return embedUI end
	local src = M.CompatFetchWindUISource()
	if not src then
		local extra = M.__embedErr and ("｜" .. tostring(M.__embedErr) .. "（解码 " .. tostring(M.__embedLen or "?") .. " 字节）") or ""
		return nil, "无法获取 UI 库源码（网络受限 / 无 HttpGet）" .. extra
	end
	return M.CompatCompileWindUI(src)
end
        function M.prefetchWindUI()
        	if M.__windPrefetched then return end
        	M.__windPrefetched = true
        	task.spawn(function()
        		pcall(function()
        			local cached = M.CompatReadFile and M.CompatReadFile(M.WINDUI_CACHE)
        			if cached and #cached >= 200 then return end
        			if M.CompatFetchWindUISource then M.CompatFetchWindUISource() end
        		end)
        	end)
        end
        M.WINDU_LOAD_ERR = nil
function M.loadWindUIAsync()
	if M.__windLoading then return end
	M.__windLoading = true
	if M.bootLog then M.bootLog("开始加载 WindUI") end
	local ok, ui, err = pcall(M.CompatLoadWindUI)
	if ok and ui then
		M.WindUI = ui
		pcall(function()
			for _, k in ipairs({"ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui"}) do
				if ui[k] then ui[k].ResetOnSpawn = false end
			end
		end)
		if type(ui.Notify) == "function" and not ui.__aioveNotifyLog then
			ui.__aioveNotifyLog = true
			local origNotify = ui.Notify
			ui.Notify = function(self, cfg, ...)
				pcall(function()
					if type(cfg) == "table" then
						local txt = tostring(cfg.Title or "") .. "：" .. tostring(cfg.Content or "")
						local lvl = M.severityOfText and M.severityOfText(txt) or 0
						if lvl > 0 and M.logErr then
							M.logErr("通知", txt, lvl)
						end
					end
				end)
				return origNotify(self, cfg, ...)
			end
		end
		if M.bootLog then M.bootLog("WindUI 就绪") end
		return true
	end
	M.WINDU_LOAD_ERR = tostring(ok and err or ui)
	if M.bootLog then M.bootLog("WindUI 失败: " .. tostring(M.WINDU_LOAD_ERR)) end
	return false
end
function M.rescueReport(errMsg)
	local pkg = string.format(
		"time=%s\nversion=%s\nplace=%s\nuser=%s\nerror=%s\n",
		os.date("%Y-%m-%d %H:%M:%S"),
		tostring(M.VERSION or "unknown"),
		tostring(game.PlaceId),
		tostring(M.LocalPlayer and M.LocalPlayer.Name or "?"),
		tostring(errMsg)
	)
	M.lastErrorPackage = pkg
	pcall(function() writefile("AioveError.log", pkg) end)
	pcall(function()
		local url = M.settings and M.settings.errorReportURL
		if url and #tostring(url) > 8 and M.httpPost then
			M.httpPost(url, pkg)
		end
	end)
	return pkg
end
        M.SETTINGS_FILE = "AioveHUB_Settings.txt"
        -- 只持久化界面设置；功能开关每次启动都回到默认，不再恢复上次状态
        M.UI_SETTINGS_KEYS = {
            randomBg = true, borderColor = true, isBorderRainbow = true, borderEnabled = true,
            theme = true, themeSkin = true, windowTransparency = true, panelBackground = true,
            resizable = true, windowSize = true, textColor = true,
            extUiScale = true, fontIndex = true, hudScale = true, hudColor = true,
            bgIndex = true, bgGrad = true, bgEnabled = true, bgAssetId = true,
            bgKind = true, titleRainbow = true, showSplash = true, notifyDur = true,
            hudHidden = true, startupDing = true, welcomeVoice = true,
            skipWindUI = true, fastBoot = true, alwaysCompat = true, autoMap = true, askMode = true,
        }
        function M.filterUiSettings(src)
            local out = {}
            if type(src) ~= "table" then return out end
            for k, v in pairs(src) do
                if M.UI_SETTINGS_KEYS[k] and type(v) ~= "table" then out[k] = v end
            end
            return out
        end
        M.settings = {
	randomBg = false,
	borderColor = nil,
	isBorderRainbow = false,
	borderEnabled = true,
	theme = "Dark",
	windowTransparency = 15,
	panelBackground = true,
	resizable = true,
	windowSize = "中",
	textColor = "默认",
	totalUses = 0,
	errorReportURL = "",
	fullBright = false,
	radar = false,
	itemSearch = "",
	itemSearchOn = false,
	skipCutscene = false,
	fovValue = 70,
	startupDing = true,
	welcomeVoice = true,
	askMode = false,
	showSplash = true,
	alwaysCompat = false,
	skipWindUI = false,
	fastBoot = false,
	autoMap = false,
	hudHidden = false,
}
        function M.loadSettings()
	local ok, data = pcall(function()
		return readfile(M.SETTINGS_FILE)
	end)
	if ok and data then
		local ok2, decoded = pcall(function()
			return M.HttpService:JSONDecode(data)
		end)
		if ok2 and type(decoded) == "table" then
			for k, v in pairs(M.filterUiSettings(decoded)) do
				M.settings[k] = v
			end
		end
	end
end
        function M.saveSettings()
	pcall(function()
		local encoded = M.HttpService:JSONEncode(M.filterUiSettings(M.settings))
		if encoded == M.__lastSettingsJSON then return end
		writefile(M.SETTINGS_FILE, encoded)
		M.__lastSettingsJSON = encoded
	end)
end
M.PROFILE_FILES = { "AioveHUB_Profile.json", "/sdcard/Aivoe脚本/配置.json" }
M.profilePath = nil
function M.buildProfile()
	return { settings = M.filterUiSettings(M.settings) }
end
function M.applyProfile(p)
	if type(p) ~= "table" then return end
	local filtered = M.filterUiSettings(p.settings)
	for k, v in pairs(filtered) do
		M.settings[k] = v
	end
end
function M.pickProfilePath()
	-- 先读已有配置，绝不能用写入探针覆盖用户存档
	for _, path in ipairs(M.PROFILE_FILES) do
		local ok, data = pcall(function() return readfile(path) end)
		if ok and type(data) == "string" and #data > 0 then
			M.profilePath = path
			return path
		end
	end
	-- 没有旧配置时测一个可写路径：写空文件后删除，避免留下无效探针
	for _, path in ipairs(M.PROFILE_FILES) do
		local ok = pcall(function() writefile(path, "") end)
		if ok then
			pcall(function() if type(delfile) == "function" then delfile(path) end end)
			M.profilePath = path
			return path
		end
	end
	return nil
end
function M.saveProfile()
	pcall(function()
		local encoded = M.HttpService:JSONEncode(M.buildProfile())
		if not (encoded == M.__lastProfileJSON and M.profilePath) then
			local saved = false
			for _, path in ipairs(M.PROFILE_FILES) do
				local ok = pcall(function() writefile(path, encoded) end)
				if ok then
					local back = nil
					pcall(function() back = readfile(path) end)
					if type(back) == "string" and #back > 10 then
						saved = true
						M.profilePath = path
						M.__lastProfileJSON = encoded
						break
					end
				end
			end
			if not saved then
				M.profileFallback = M.buildProfile()
				pcall(function() getgenv().AioveProfile = M.profileFallback end)
			end
		end
		pcall(M.saveSettings)
	end)
end
function M.saveProfileSoon()
	if M.__saveSoonPending then return end
	M.__saveSoonPending = true
	task.delay(0.35, function()
		M.__saveSoonPending = false
		pcall(M.saveProfile)
	end)
end
function M.loadProfile()
	local data
	for _, path in ipairs(M.PROFILE_FILES) do
		local got = nil
		pcall(function() got = readfile(path) end)
		if type(got) == "string" and #got > 10 then
			data = got
			M.profilePath = path
			break
		end
	end
	if data then
		local okDec, decoded = pcall(function() return M.HttpService:JSONDecode(data) end)
		if okDec and type(decoded) == "table" then
			pcall(function() M.applyProfile(decoded) end)
			return
		end
		pcall(function()
			local bad = tostring(M.profilePath or "AioveHUB_Profile.json")
			if type(writefile) == "function" then
				writefile("AioveProfile_bad_" .. tostring(os.time()) .. ".json", tostring(data))
			end
			if type(appendfile) == "function" then
				appendfile("AioveError.log", "配置解析失败，已备份并回退默认: " .. bad .. "\n")
			end
		end)
		pcall(M.logErr, "配置", "解析失败已回退默认", 1)
		return
	end
	pcall(function()
		if type(getgenv().AioveProfile) == "table" then
			M.applyProfile(getgenv().AioveProfile)
		end
	end)
end
M.loadSettings()
pcall(M.pickProfilePath)
        M.BG_LIST = {
        	{ name = "彩虹线条少女", file = "bg1.jpg" },
        	{ name = "蓝发蓝瞳",     file = "bg2.jpg" },
        	{ name = "黑白双子",     file = "bg3.jpg" },
        	{ name = "红瞳特写",     file = "bg4.jpg" },
        	{ name = "粉发少女",     file = "bg5.jpg" },
        	{ name = "花海白发",     file = "bg6.jpg" },
        	{ name = "冰蓝剑气",     file = "bg7.jpg" },
	{ name = "四叶草眼",     file = "bg8.jpg" },
	{ name = "蓝光利刃",     file = "bg9.jpg" },
	{ name = "粉粉少女",     file = "bg10.jpg" },
	{ name = "山坡滑翔",     file = "bg11.jpg" },
	{ name = "被窝猫耳",     file = "bg12.jpg" },
        }
M.COUNTER_NS = "aiove-hub"
M.COUNTER_KEY = "launch"
function M.trackLaunch()
	pcall(function()
		task.delay(3, function()
			local base = "https://abacus.jasoncameron.dev/hit/" .. M.COUNTER_NS .. "/"
			pcall(function() game:HttpGet(base .. "launch?t=" .. tostring(os.time())) end)
			local d = os.date("%Y%m%d")
			pcall(function() game:HttpGet(base .. "day-" .. d .. "?t=" .. tostring(os.time())) end)
			local dflag = "AioveDayUser_" .. d .. ".dat"
			local done = false
			pcall(function() done = isfile and isfile(dflag) or false end)
			if not done then
				pcall(function() game:HttpGet(base .. "dayusers-" .. d .. "?t=" .. tostring(os.time())) end)
				pcall(function() writefile(dflag, os.date("%H:%M:%S")) end)
			end
			local flag = "AioveUserCounted.dat"
			local counted = false
			pcall(function() counted = isfile and isfile(flag) or false end)
			if not counted then
				pcall(function() game:HttpGet(base .. "users?t=" .. tostring(os.time())) end)
				pcall(function() writefile(flag, os.date("%Y-%m-%d %H:%M:%S")) end)
			end
		end)
	end)
end
function M.getCount(key)
	local ok, body = pcall(function()
		return game:HttpGet("https://abacus.jasoncameron.dev/get/" .. M.COUNTER_NS .. "/" .. key .. "?t=" .. tostring(os.time()))
	end)
	if not ok or type(body) ~= "string" then return nil end
	local v = body:match('"value"%s*:%s*(%d+)')
	return v and tonumber(v) or nil
end
function M.getLaunchCount() return M.getCount("launch") end
function M.getUserCount() return M.getCount("users") end
function M.getTodayCount() return M.getCount("day-" .. os.date("%Y%m%d")) end
function M.getTodayUsers() return M.getCount("dayusers-" .. os.date("%Y%m%d")) end
M.WINDUI_PACK = [==[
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
]==]
function M.unpackLib(data)
	local AL = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local MA = {}
	for i = 1, 64 do MA[AL:sub(i, i)] = i - 1 end
	local raw, rn, acc, nb = {}, 0, 0, 0
	for i = 1, #data do
		local v = MA[data:sub(i, i)]
		if v then
			acc = acc * 64 + v
			nb = nb + 6
			if nb >= 8 then
				nb = nb - 8
				local sh = 2 ^ nb
				rn = rn + 1
				raw[rn] = string.char(math.floor(acc / sh) % 256)
				acc = acc % sh
			end
		end
	end
	local comp = table.concat(raw, "", 1, rn)
	local t = {}
	for i = 1, #comp do
		t[i] = string.char((string.byte(comp, i) - 55) % 256)
	end
	comp = table.concat(t)
	local res, n, p2, clen = {}, 0, 1, #comp
	while p2 <= clen do
		local b = string.byte(comp, p2)
		if b == 240 then
			local v = string.byte(comp, p2 + 1)
			if v then n = n + 1; res[n] = string.char(v) end
			p2 = p2 + 2
		elseif b > 240 then
			local len = (b - 241) + 3
			local o1 = string.byte(comp, p2 + 1)
			local o2 = string.byte(comp, p2 + 2)
			if not o1 or not o2 then break end
			local off = o1 + o2 * 256
			p2 = p2 + 3
			local from = n - off + 1
			if from < 1 then break end
			for k = 0, len - 1 do
				local s2 = res[from + k]
				if s2 then n = n + 1; res[n] = s2 end
			end
		else
			n = n + 1
			res[n] = string.char(b)
			p2 = p2 + 1
		end
	end
	return table.concat(res, "", 1, n)
end
M.LOGO_PACK = [==[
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
]==]
function M.logoAsset()
	if M._logoAsset ~= nil then return M._logoAsset or nil end
	M._logoAsset = false
	pcall(function()
		local fname = "AioveLogo.png"
		local have = false
		pcall(function() have = (type(isfile) == "function") and isfile(fname) or false end)
		if not have then
			if not (M.LOGO_PACK and M.unpackLib) then return end
			local data = M.unpackLib(M.LOGO_PACK)
			if type(data) ~= "string" or #data < 100 then return end
			pcall(function() writefile(fname, data) end)
		end
		local uri
		if getcustomasset then pcall(function() uri = getcustomasset(fname) end) end
		if uri then M._logoAsset = uri end
	end)
	return M._logoAsset or nil
end
M.VOICE_PACK = [==[
JzYnKiebJ/snNyc3JzcnOid/JzcnNyc3Jzcngyd4J4QnfCeMJ4wnjCdAJ3kn+CdTJ1gnHyfXJz8nmycQJ54n9idlJ3gnxScwJ54n+SexJ40nvSdNJ7EniifVJyYnSCdAJxknvyevJ4wnBCc/JzgnfCf5J0UnnyeWJxYneyfZJ2AnMif7J98nkyeBJz0nZSdwJyUnLyd4J1EnSifTJ3gnSyeRJ1wntSf2J/InNydfJ08n7ye8Jw4n+Sc/J+YnPCf4J1YnqSenJ7snJSdjJwcn8ScnJ3wncCcxJ0gnNieVJ9MneSdFJ2UnXicwJ7QndifmJ0kn+ye/J8EnHieDJ/YnqieBJygnBSddJx0nRye3J0EnXScXJ50nxicKJ3knrie5JzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnAydYJz4nZye5J18nOSfCJ8AneifPJ8cnPycgJ1on4SdbJzgn0idCJ4knTSf0J38nTydAJywnqSdbJ6IngiegJ80n5CdpJ1QnSyeQJ48nfydcJ6Mn1Cc5J2kn9ye1Jz8nSCffJzsnPScdJ2Mn6icLJ6snASfCJ9UnxCfuJ88nfSelJ5wnBydQJ18nZye9JzwnxydJJ1onoyd9JwsniCd4Jz8nwyd1J5MnESfNJ98n0ic4J7wnLCe7J3snuSfLJzonfSc7J8QnhCfKJ6InVidiJzgncidgJ9MnKSdaJ3Mn+yeSJ2on5idLJ1cnDCdHJ0MnPSf4J00nfCcIJ0gn0idVJ1wneyfqJzYnKiebJ/snNidZJwMnSSdDJx8nsSc9J1QneCcrJ1knPCc5J7kn2SeIJ3knLyfHJ8Qn9CdQJzAnficGJ88ntyfEJ0knYidzJ1cnjCedJ4EnbSd5J6UnqSdbJ2Undye8J90n0yfQJ0AnKCezJ8knziffJ/8nWSfvJ/onjScaJ7wnQSfdJ3MnlCfuJ/cniSfDJwonQSdtJ6QnvydVJ0gnfCdCJwQn2yd9J3UnxCeNJw0nfyd1J6cnWSd7J4wnqSfkJz4nzicNJxonaid/J3snnyfEJz4nyyeAJz8nxyftJ+8ngScAJ88nUSeXJ30n2CdpJ7snBCddJ1YnTycEJ3EnqSc9J4MnHidCJ20nGydlJ04nmSeIJ10n0ifTJ74n2ieRJzYnKiebJ/snLSdwJ6sncSdLJ0En+idJJ0sn3Cf9J60nqieJJ88n/CdcJ2AnMSf6JzsnyyecJ9wnwydtJxInJydaJ+InDCeIJ34ncCe0J20nBydoJ78nKSdMJ/Qnvid0J8MnjSdTJ60nMidIJywn1SfFJ1YngyfaJwkn9yekJ6onSyceJ6QnZieRJ6sneCesJ6AnRyefJ2EnTCfFJ0Yn5Cd4J6AnyyfQJ0knRSdNJ6QnaCecJ/AneiePJ7EneCc/Jw4noyeMJwAnjSdrJ6Qn2if8J94ngCerJ+QnLScKJ14nVyemJ9snjyd7J7onCidaJ9cnESdbJ7gnOyfKJ3QnPCdiJ9EnBydPJzknOyeQJz0nqCcFJ8sn7yepJ3snmCc+JzYnKiebJ/snyidoJyMncSdTJ0cn+idDJxMndCdeJ+knPifcJzkniCeNJ+Mn1SfpJ18n0yeFJ9snACfLJ0MnUSfbJ/8nUyf7J0EnHCdxJ+cnxCdJJ5AnLCeHJzwn6yf4J+cnRCfbJ0wnxCdmJ9EndyfEJ2EnhidYJ2kn/idAJ9EnXSecJ1cnNCdVJ30n2SdrJ2snSSfZJwEn/icFJ/Un9Ce3J58ndSfQJ9knkCf+J0UnSicOJzgn/CfIJ88npSe0JxMnSSerJ3An0CcZJ0wnwSfyJ0knxyeBJ2YnaScTJ2An4CfsJ5QnQSdCJ3onfSdQJ88niCcbJ4An6SdxJ8AnKSdrJ2onryeLJykneifLJxgn8ieRJ8IngCfFJ1onqCdEJzYnKiebJ/snhSdaJ4sncSdnJz8nsic9J1Mn1SfIJ0cnDie1Jx8nHyebJ/gnbScbJzQn4CdXJ/QnyCeTJ2on9CfwJ6onbyf4Jzsn2yc7J7wnASesJ6knXyfPJ3wn5ieyJ9AneCd0J6UnTSflJ58noyetJ3InWyewJygnhidCJ1onhifwJ7knWSeSJ3QnEyerJ2onmyddJ0QnjCdNJ+AnUye2JyMn5yd9J3sntSexJyonvid9JzwnwSe6J/gn6SfqJ7kn2yd4J3onhyd0J5cneCdFJzonByc7Jy0n/yf5J3onSyfOJyEnqyfmJ9InUyeUJ+MndifrJwInyidwJzsnmSeQJ1cn5CdHJ18n5yfZJ0cnmic7JyUnAScfJ0YnOiexJzYnKiebJ/sneidiJ1snbSeIJ+snnSc9J8cnvCejJ2En/ScTJzsnSSdqJ90nHyf7J6AnaydcJy0nNydIJ3MnFCfrJzcnWSfVJx4nlydPJxsncSc6JzonrydpJyEnZCdJJ8InbSclJyon0CdZJ0wn8ifwJ74nUSdZJ2In0ifSJ9In7ye3Jzkn8iclJ7QnRSegJ+knPyflJ1QnBSfQJ3snWid6J20n3ieTJwAnOSdIJywnZCcpJzwnvyeDJ+4nOydVJ0cnsCcJJy4nZCdHJzknWSe4J8InridyJ78n2ScDJ9knhyc4J9Qn+ie4J8InbCc+J8snnSelJ20nnCdMJ7MnCCd8J0UnfyeBJ+wnbyfMJ8En5ie/J9cnjSc/JxknYycCJzYnKiebJ/snUCdYJ0MnaSekJ/MnUif7J5AnnydmJ2snmSelJ5snVCeDJwEnTyeeJ3onqCe9J6wn3ydGJwwnSiexJx8nhye3J7onTCeMJ0EnPSfEJ8InmSdqJwQnuSfUJ2sn9CcWJzQn9ScWJzUneifgJ1EngCchJ7cnPydHJ5on6CeKJzAnLCfuJ4YnNSfjJ6wn2ScRJ5snqydkJ4sn/idqJ8wnVCePJyInkifhJ+gn0Sd9Jy4ngCfSJ4YnIicsJ44ntCcKJ7EnbifgJ6MnqifyJ/InECcHJyIniidLJ1Anvyf/J/gnECfPJwgnOSfYJ+EnjSdtJz8nZScmJyonvCdbJ9onjidtJ0In2ieTJ9cn2CdBJ8YnPydoJ70nRCfVJzYnKiebJ/snTidZJ1snWSfBJ5UngCfBJ/QnTSdMJ74nyic+Jz4nlSfMJ9gnFScAJ0gnhSf/J24nTCffJzonECeeJ/knPicNJ10nOid7JzAnbycRJ2cn+yeTJ9EnGCfVJ8Yn6SexJ/wnIyd7JyEnXCdRJ/snMCd0J8snHyd7J5snaifxJ/MncCd3J0MnbyeoJ7knpid6JxAnNicSJzYnNScVJ8snGyeCJ4gnnieDJ+AniSfYJ4UnHSdaJ38nfifpJ24n9iegJ3AnBSciJzQnliebJ+wn7SfkJxYniifYJz8nwydhJ3QneifZJxwnRSdiJ8UnmyeoJzkn6ycDJ0Enjie7J0cnOSfMJ3YnCifrJ0wn8CfyJ6gn7yekJ0wn+ydDJzYnKiebJ/snSCdXJ7knOSfhJzUnAidIJzcnVSeLJzwnyCc8Jz8nEyeTJzYnIye1J0Mniic8J5cn2ye5Jx4nLCcAJy4neCfdJ4MnWydoJ64ngydoJwwnKif9J80ntyc/J7gnVifjJ+EnKicgJxUnMicJJyAndickJ2EnYScNJ9QnJSemJ/IngSfgJzQnSifvJ+AnKSc+J1onKyctJ0EnPCddJ90nYicpJyUnFye6J3InaCd6J/onAydOJ7knBSeZJ4snwCdjJ4EnEid2JzsnACe8JxUnNydCJ/8ncScLJ+4njyfeJ18nOiemJzYnNicrJ+MndycYJ+Yn8SdOJx0n8ifOJxonaScXJ70n/yc2J5EnJiclJ+sngycoJ4QnOCftJzYnKiebJ/snSSdUJzInYSffJzcnACf8J3cnVydBJ/QnGifbJ0MnBydWJzsnaie0JzMnzScHJ3cnhCefJzsncifQJwEnnycUJ0wnIiepJ1wnwCdLJ/ondScwJxgnNyfqJyon9ic2Jyknbic2JwwnsSfwJ8UnVyeEJy4n4SdZJ1cnrye3JxcnOCc8J9onaieWJzYnNicpJ+EnaCfAJ9gnSyfDJ+YnfCd9J44nWSe0J/UnHCerJ1onaCdUJ4snAyfkJ1cn7yd5JzcnSyc6J7QnjCePJzYnMie8J9Unyic/J94n3ycXJ1gnEyd3JzcnASekJyMn6Sd+J/YnKCfSJ7AnQidsJ84nYSc2J70n5yePJ8Un7yewJ/0nNidlJ/cnICfaJzYnKiebJ/snVCdZJwIndScJJ5UnsCfCJ6Mn+yfxJ3EnjyeFJ54nnSeoJzQntCdSJ3onXCceJwsnEifBJysn9Sc3J78nyye4J1YnSSfKJzgnTycyJyYnJCfHJ08nMichJ6AnbSf+JzYnMCcTJzYnMycfJ+QnECejJ4gn2ydGJ14nlicwJwwnSiftJ7An3yc7JzcnYSdUJ4UnqCdbJ1gndCckJzInYiehJ7Qnoyd4J2knaifRJ7wnrSflJ/QntScUJxAnRSe8J2wn1Cf/J98neifyJ2gn/CdTJ6kn/idGJ3UntCeZJ/cncSfKJzInlCfQJx8nFSfLJ2En6ydNJ0cnACeLJzsnRCcsJ+EnpydKJ4cnFicUJ1wn0ydUJ1cn9ScDJzYnKiebJ/snSydTJ+AnGSf5J4sn0if7J+8nTidUJyUnCSfbJzcnYSdzJ0Qn+Sc7J8YnsCdzJ4onryf0JxYnEieNJy8nZCcGJ6AnxicsJ48nvScyJ3wnFycCJ4En+icRJ1AnSidPJysnDCd4J/IndieJJ+gnNic2J8onLCc/J6snFid3J10ndSfhJ5cnVyfWJ3YnMyfAJ/0nWyfnJ5QnRidVJ1snNieOJ5snaCfzJ/EnkScZJ68n/ie7J0snkidTJ94nBCddJ5gnsSfUJ4EnvidvJ2MnlyfMJ/MnfSdPJ+QnECfvJwEnvyfcJ6wnUCcCJ1cnfideJ0Mn7ycNJ2InWidPJ3gnxScJJ+wnASdmJyknzicJJ1EnQic5Jy0nKCdkJzYnKiebJ/snWydTJ/gnNScFJ7UnuicBJ48naSf6J0cnLyeCJzMn+ScCJz8nwSfRJ+0nGSdaJ9QnSCerJ0knTCeyJ0InWCeTJ1cnYSeqJ2InVCc/Jz8nHCcOJ5QnMid9J9In2SdUJ2Un/SchJ+Yn6CeMJzwnvCf9J9QnfCefJ6YnKSd+J7EnoScSJ9onxScFJ80n3yeOJxAn1yfaJ+QnUCeJJ+UneSfSJ/AnGSfeJ7EnjCenJ0wnYScPJ28nQyckJ9on+yeBJ7snXiclJ8MnvSc4J/gnTSdPJzUn7ScWJ18nBidOJyQnUic2J/onaicMJ10nKSfkJ+onCyf0J2cnSycWJ5InNCe6JxcnRycsJ6EncSe3Jxcn8ycMJ4gnZydhJzYnKiebJ/snaydTJ2gnKSf9J7UnyicBJ48nnSfIJ8UnYScUJz0nQSdCJ60n0yc2JxAniCcxJ9UnWyekJ+0ncCdUJ44nqSdEJ9knPyfTJ4AnFicEJ8IndicHJy0nSSeOJy4nwidpJwsndCdWJyEnQCdYJ6UneCdLJ1sncSdCJ8knXydpJ3gn2Cf8J3EnHCcPJ7UnbCffJ0cnhSeuJ50nRyfrJ44nrSerJ0onOydPJ2cnwifsJ5Qndif5J8cndyeVJyYnlif/J9MnPidYJ20nvicsJycn9ye9J00nXycRJzAnLic6J0ongCdLJ0MnjydBJ80nISdTJ5AnRCceJ3AnQyemJ94nBye5J7cniCdBJ1MnQyeSJ/In0ifmJzEnDCdsJzYnKiebJ/snfSdSJ+onqSf5J5Mnwif7J48nrSfPJ0knWSdLJz8n8CdWJzYnJCc2J9YnLScgJ+YnKifSJ+Yn7CeKJ4EnticKJywn6yf/Jw0niyc/J6wnjSfQJ3cn0yf0J6AnxicQJ04n7ifcJ7onOSeIJ58nnye2JxknpSfXJ8cnqic+J5snAie4J2UnWCcBJ/8njif7J9wnEycqJ9InDSdLJ7AnOie3J8Qn1SdmJ+on9SfbJ0wn/CdyJ90noycyJ38n2CeOJ1YnByfXJzgnsicuJ6cnVCeqJ7gnPSdUJ+kn7ifRJzYnDyehJ4cnxydXJ6wnpie0Jy8nsifxJ48nticgJ3Mn5ieSJ5wnxCfdJ0cndScWJysnuSeSJ1Unfic0JzYnKiebJ/snkSdTJ0gnLScCJ1Unyif9J48nzidSJzcnXCfFJ+AnVif/J+Anmye5J6wn5yd6J88n2CfZJ+snwifqJxMnMidMJx8nQiefJxUnoieTJxwnIydsJ1kn5CedJ3cnjidhJ4gnFicNJ/8nXycFJ8InLScbJ5cnxSeqJyYnVic1Jw0neifDJ5InlSekJwgnRidpJ9YnpSfyJwMnPCeDJxUnRSfYJwMnNSfaJ+4nDCfrJ98npyd9J9wnSCdMJ/InRydvJ0gn1id5J9gn9CdLJ9wnIyeWJ/InwSd4Jy0nNic2J40nriebJ6snCSchJ9UnzCfmJy4nNCdjJ5MnzSfYJw4ngSe2JzYnficxJ+InoCc2J5wnUCcCJ9UnqCdgJzYnKiebJ/snoydTJ4onDScBJ7Unuif7J5MnRScFJ+MnXiehJ8wntyc4JwcnDCfdJxMnHSc3J2Qnoid2JwUnyCdFJ54nYCdFJ/Mn5SeEJ5onPidHJ+cnXScvJ4wnOicMJxEn1yeyJz4nCSfCJ2QnOydHJz4nmSdiJ7AnxycnJ4EniSf5Jy8nmyeGJ4kn7ifBJ7knfidkJzEn/CcCJ5Qn/ydxJ+wnKCeZJ38nNicZJxEnNSefJyYnNCejJxYnNSdmJ/InMCdQJ0Un6yeaJ1cnkCfGJ+EnUyc2JzYnBSfcJy8nJCd+J/InKSdsJ0InQCfVJ0wnCie1J2Mn6CcYJ70npiffJxEnYCd5J78nYSeXJzgnvSelJw8neifjJzonriftJzYnKiebJ/sntCdTJ8AnJSfpJ7UnAieHJ6snqSfqJ1EnQic+J3YnuifPJyMn2SeEJ2QnASe7J7snbyfbJw0ndicpJz0n5yd4J9gn9Se6J0InmidbJ3MngiejJ7Mn/idXJ60nMSfdJ+cnvid3JzUnVScbJ4knUie2J4In3SfhJ8MnhycDJ8wnrieqJxYnkCcGJwsnFif2JyQnIyfaJ94n9SfaJzYnySdkJ6AnnCfBJ3YnFic2J3EnJifyJ2En6ScfJy4nKyfRJ4cnLCdzJ7En/Ce/J0gndyeQJyUnBCd7J3gn+iclJ7QngSd9Jyon+ScMJ1cnOCcBJ5knKyeTJ0UncCcTJ+YnRyebJ5gngCd+J4EnkSd5J2onuycZJ6YnIyeKJzYnKiebJ/snxCdUJ1AnESfVJ5UnCicRJ88nvCe8J1on0ifgJ1InHSfgJ0gncCeFJ2YnGCe9J+En2ycxJ50nGCf1J2Enbyc4J5snyieQJ8onQifEJ0snyyf9JzgntycRJ7gn0yfxJ2EnyyfIJywntSe3J6QnKCcSJyInNCc1J7gntidaJzQnvCe1J/YnNic2JzQndCcDJwYnbicxJ/In8ycMJ4gn/ScQJzYnqSeTJ5AnXyc7JxEnHCfbJ8cnfSf+Jw0nYyfKJ+0n5CczJ7EnNyc4JxsnYSd3JzgnhSelJxEn0ickJzwnzSdwJ5onkSdZJ1gnayc+Jw0nHid6J3onCScMJ5MnQCcfJ/MnnifAJyonVyfFJ8UnzSefJy4nxCfoJzYnKiebJ/sn0idUJ4EnCSfJJ4snCid8J0MnWCe+JzUnZifIJysn4SfCJ/MniyfRJ4Un/yfnJ/cnTid+J14nSSfXJwMnOydCJ+QnqifKJwsnLicwJyQnKSd1J4QnKScYJxMnaCfLJzsnvyfAJ7gnPSdzJ2cnYSeHJ/MnFicgJ6cnuCcUJ7InDSf7J3MnhycZJxYn7icsJx8nfyd3JxcnZycZJ3onKSctJ6AnQCdQJ2wnsCetJ1knzSfHJ3gnNydBJ08neSeLJxon9SdZJ+wnAyf2J+wniScTJ2snjCfyJ9knqCfNJ/gn0yegJ1onQifeJyYnASeZJ9Enaic8J44nfCczJ4kn0yfkJ0knNic/JxYnNiePJ1on2ScNJzYndye/JzYnKiebJ/sn3ydUJ3gnkSfVJ5UnCicLJ48nYCc2JysnUyctJ/8njieKJwcndyeqJ94nhid9J28nuic/J0UnTyeIJ6gnyif+Jz4nAyc5J4MnUydOJ0snQidJJ0onrCdHJ0UnNydFJ6gnfiepJ6kndicSJ/YnoieGJ/QnsCdkJzMnHSfyJ0wnfyfpJ9MnGyeyJ6EneyeOJ+snHyflJw4nYSeFJ8MnwSewJwcnhyduJxsn2ycGJ5knQCfGJ0YnHiezJ/InHicdJwQnEyfiJ3gnySe/JzwnlCetJ3EnEifAJ0sn/ydZJ9snfydHJ+8nOifUJ88n/yf3J1QnSif8J6snFSdxJzonCydZJ30nACdXJ30nwCfzJ5knciclJzknuSfpJzYnKiebJ/sn7SdaJ6onqSfiJ1UnCicBJ5AnCydjJyknPydRJ+4nLSdpJzYnHSfUJ6gn9Ce+JxInJicWJ7YnNifyJxknRSd8Jw0npScuJwMnqScrJxMnCyeuJxAnkCfpJ2QnESfUJ18nESekJ1YnfydwJ4QnYCdhJ5AnaiegJ7QnYCcDJ7YnNic2JzYnNCc2JzQnbicsJ+4nXidiJyInDic2J8wnKycNJwAn3iclJ/8nqyeuJ2InbyewJ0InCSfxJwonFicWJ6QnVCfUJwcnYCeIJ9wnGicQJ1Mn5CdrJx0nnidBJ5kn7ydgJwEnECe7J98nXifOJ1QnOycLJ1snOieeJ9Ynqie6J0InjydBJ6MnzSdtJyQn9SccJyYnYidGJzYnKiebJ/sn4idXJ2InBScBJ5UnuSf8J1YnWSftJ2EnmCfJJ50nCieCJyEnqSddJwAn2ydrJ+YnuicYJ0on/CeGJ+wnNifDJ/YnNSceJxknfCcEJ0knJyfJJ50nzCf/J64nTieqJ2knmieWJ5EnUicqJxAntieNJx8nXycmJ0onwidHJ/AnUCcYJ5knnydrJygnwiexJyQn8icgJ3gn6ye0J9UnIycEJ0MnlCfuJ4cnyifaJ74nuyf7J2EnryfZJy4nDycZJ1knASfHJzcnkycOJ40nwCfcJ4snwSfCJ9snbydpJ18nRicCJ+YniSeIJ2kndSe9J7cn+idKJ0snAyeFJ34nFydMJ/cn5yeVJ9InTycMJ5gniSdaJ6cnGid8JzYnKiebJ/sn5CdXJ5AnHScZJ7UnvSdHJwUnzCcwJ50n+ifwJ2Yn2ye/JycnnydpJ9kntydZJyMnfScIJ8snMie5J24nwydZJ+EnBSd5J2gnnyfbJywnXicBJ/sn2idHJ4YnCSecJ/InxSdIJ+knDyevJz8nDyeqJ94nLSfCJ6UnxCeuJ9kn2ycEJ2wnEidPJ/UnjyeBJ3cnAifBJ94niCcYJxknaydwJ50n0SePJ8gnsSfTJ9wnayeFJz4nYydpJ60nNydSJ3An8SfWJ6EnYSdZJ/UnoCesJ3gnQidVJ1snlCdoJ2YnyyeZJ4Un0yd6J4on8SeYJ0gnwCfhJxUn4CdOJz0nPyfCJ2cnrCeTJxInPCeMJ0Mn9CcSJ5Angyd/JzYnKiebJ/sn5SdWJ6gnLSf9J5MnuicBJyEngydUJ7QnMScUJ2EnPScDJy0nmifUJwon5CfkJ7QnwyfbJ2InuicAJ6QnBSf9Jw0nhSeEJxwnFScOJ+MnXSfLJ9EnaieiJ9MnjSc+J2EnQSc/JwQnzyc2JwcnBSfeJ+wn8SexJ74n2CcbJ74n5ycwJ50nQScnJ6EnKCdvJ4AnkCceJ8EnDydaJxYn3CcBJ8In6idZJ6wnBCdqJ5snOCdBJ54nsSfBJyMnpideJ3YnBCfpJ88nPidJJ0Indid2J0AnJSfZJ50noie5Jw8nTycjJ8snySfPJ1sneycIJ5An0icmJ9In/CcLJ84n4iePJyEnwCeWJ3knVSeRJ7MnISf/J2onryf5JzYnKiebJ/sn6idWJ3AngSf6J1UntSdPJ/8n/yeGJ7Qn5ydJJ9AnISfJJ0YnpCcDJzIn7icyJ3YnBCcfJ28npydQJ0EnQSe6J30nfic6JwEnQSf+Jz0nyieGJ0InfydYJ5gnYieHJwEnUic2J/wnryfqJ9EngCecJ0Yn4CcYJ+wnPieCJ1QnlieYJ4snxCeiJ6MnxCfcJysnPSfMJycnkidFJ1wnzCfmJyUnDCchJyUnKyfGJ0cnyCdwJ4UntSf5J5knHydIJ6gnHSdiJ+cnVCdSJ1Un5CeTJ6UnXieYJ44nLCepJ9UnOCc/J/knsifBJ90ngCetJ/EnYCeZJ40ndyeZJ5EnbietJwMneyfSJ8gntic2J3MnzidbJ2kndicwJzYnKiebJ/sn8CdUJ8gn0Sf+J1UnsCe8J3snmyf9J0InzCfnJ2onVCdBJ3EnJSd7J/sn8yf8J4InNScQJ54nFSchJ8on6Sd0J/0nIycJJ2wniicLJ0kn4Cc2J1wnKSfrJ0IncydRJ+gnHifcJ/wnVydZJ3EnjCc4JxcnGydAJ4QnJifxJyInbyekJ38nOyewJ2Un7CdMJyMnwyeDJwsnlSdJJ1snyCdWJ4snkSdbJ98nTSehJ7InzCdCJ2UndCewJ9QnACcwJ/AnXCdfJ+cnzCeHJ/kn4Sc2J4wnRSfZJ+4njSd9JzEn4SeEJ+InsCc1J/YnISf1JwMnSycYJzInaidWJ1En4CeYJ9En2if4Jw8njCcAJ9UnRScMJ+8nfCfnJzYnKiebJ/sn/CdSJwknQSf1J7Unsic9J4snQydcJw8nKyfNJ3MnJyfIJ1cnCiczJ3InXCcbJ3YnzCeqJzwnBSfkJxcnXifAJ3onpydkJ4UnWyfsJ2gnqid6JwsngieBJ54nWSfjJ+0n1SdhJxAn5yfpJ2AniieNJ1gnQyfnJ4QnaSdKJ0QnxyfrJ48n0SewJ2QnDSfJJ6EnQidsJ3MnoSclJ04n0SdYJ2onSSdfJ4QnnSeJJ5QnoScMJ18nAycCJ+En5ieSJ7InCidxJ4snBie7J8knMScBJ10npCelJ7kn1ycBJwcnWic3J6AncSd5J1wnoideJ9UnCSeyJ30ncCelJyUnwSffJ1EnbSceJ0EnQyeyJ9UnrCdgJ2MnVCfsJzYnKiebJ/snDydTJ5gnLSe8J9MnsCe9J88nXCeMJ4gniidfJ68nECe+J2wnTCfeJ68nDCf0J6UnWyfcJ2cnWyd/Jw8nCSclJ30n4SfKJ08nTyf0J3gn7if9JyknVScfJ1MncScWJxwnuifYJzcnUScCJ1YnpCd/J2on/iddJ1kniycPJ74n5icPJ3onSCdIJ2AnbCexJ5snRCfSJ20nviduJ70n4icdJ54ngieqJyknDid6J5wntycTJzEn7idiJ4AnhScLJ2Un4SdNJ6UnjSc9Jz8nrSeLJ5onPSf8JzEnjydRJ8snBycAJzknyyekJ9YnoSdVJx0njCf9J9knSCd/Jw0npCfVJyEnVie9JxAnTCeNJwcnIyfMJ2UniCeOJzYnKiebJ/snICdUJ9gn2Sd7Jz8nsSd9J7MnmSfqJ/An0idwJ08nBycaJ7onaSdnJ9InISdpJ3AnVyfNJ6MnPycnJ2AnhCdVJzgnASduJ8UnOyfEJxcnyScoJwEneCc/J2wnSSfXJ78nOSeIJ1EnISeLJ9onVidBJ14nqSfVJ1gnyCfNJ3wn3CeqJ2knpyeGJ7AnSCc2J18n2SeCJ+QnCidsJ+YnhScUJ/8nAid5J10ncSdUJ8MnVSdPJw0nCydiJ7knKCfwJ4sneSd+JzEnoyd9Jw0nXycNJ1YnmichJ6UnkCepJ3knASemJ8knESdzJ9snnCfYJ/knaidmJzsngSfTJwInzSelJxUnmyebJ3wn1ifBJ6QnAieoJ14n0ifNJzYnKiebJ/snLCdXJ/onISdnJzcn+Ce9J4gnsCepJ08naicmJ64ndSduJ4wnqSfdJ90n2CeyJxYnwifMJzgnSSf8J+gnxCc9J5Mnhic7J1knficGJ8wnZScrJ+knuyfMJ50nUSetJ0knaycJJ24nUSfSJ6sn1SefJ7gnFycfJ38n4CdHJ7En7CcQJ0InkCfhJ2EnSSdFJ54n0idLJ14ncSepJ+YnMid1JyYnrCd2J68n8ycKJ94nyCdUJ4ondCd/J6Un8CekJ4QnBCccJ2knDydIJ9gngieUJx0nnyedJ8EnuieJJ64nmycRJ+0nCifSJ8snWCcUJxEnMSfWJ5knlCeyJ0cnjSd8J6AnBCeIJ50nJycJJ2snGCfSJyAnWSfQJzYnKiebJ/snLCdXJ/on4SdrJ0EnsCe9J5An+SefJ48nWidcJ+MnfycyJ+cnaSdSJ2knZidyJ0MnZyeZJ38niSd3J/cnzCeDJ+Yn2yc3JwUneSdTJw8nqCc3J5cnjCdTJ2YnhycNJ+EnKCdMJ9gnESeQJ3Aneic1J3onXCcqJ2EnYScbJ10nYifMJzsnJydKJ3YnxycFJ90naidnJyEn8Sc8J8MneSdTJ4InAydNJ7cnECcBJ4on4id/J+UnfCexJ6sn9ScEJ1EnCSeaJ24nICdCJ9snHSeEJ7knmyeYJ0onpSdMJ1MnsydPJ3cnFyecJ0UnqycBJ94nHSckJ7UnaCdfJ0gn8yegJ4snaSeNJ8onOCfdJ9InfydPJ+0nxCfsJzYnKiebJ/snLCdYJwsncSdnJzcnsCe9J6snQSdnJ20nDScHJw4n4SdvJ0knWCepJxEnuyfoJ2UniCfgJx0nqye/J9Mn7yc4J00nSifEJ94nSSesJ4knnycOJ6En8SchJ/InUSfjJw8nCyfgJ7QnjCcQJ8QnjieMJ18n/id3J3cnvCdnJ50n2yf4J8AnxCexJ4MnFyd9J/0nSyfPJzUnOCdxJ/onESdRJ/gnkydpJ0EnXSdoJyEn4ieBJ1YnNCeaJzYn4ScCJ+YnIyf9J/0nOSdcJ8YnACeYJ+MnbCcgJ+AnZyeXJ2EnXSdKJ1EnISeEJ5AntyfDJ2AnaieNJ0MnOycXJ18noidXJ+En4Sd4J7cn0ifXJ/YnQCftJ3wnryeNJzYnKiebJ/snJidTJ8EnbSdzJ0snryf9JzcngCd4J5gnrCdLJwAndyfcJ3snyyfIJ/onsSdBJ8EnOycHJ9Mnxie5J5UnmSdRJ/0ngCelJ3IniSdgJ7wnESfIJ8QnuCf0J+AntCe0J+gnMyeAJyInoScYJ0wnTCfWJzInyyf4J3gnWSfHJyMnJCc2JzYnNieLJ4sneifqJ+gnuSe9Jz0nQydIJ/8nJCc2J+YnNSeCJzYnNicwJ2knvSc9J0UncSdQJ1QnNicsJ5cn1yfcJ80njydDJ0cnVycfJ28n+Se5J70nPSdDJ1cnqydpJ5wnySf+J1onjSftJ5UnAidkJ34nWiddJ5AnYyfpJ+wnOydBJ9gnNicAJ7YnNic2JwQnkScQJzYnKiebJ/snNidZJ+onmSdbJz8nsCe9J4QnnCeXJ9cnuCe8Jz8nHyebJ6InXCcqJ4cn9yf5J4wngyd4J4QnfCdqJ2UnaCdnJ2cnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snLidXJ8MncCfDJzcnrye9JzMnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCcnJ3cniydEJ7An9idLJ8cnNyfKJycnaifaJ34nYicnJ0UnTyc9J8MnPSdOJzUnPSenJ7cnQCd3J5gnlyemJ5YnNSc5J74naSdMJycnLCcCJ9YnNSdOJzcnRye7Jzon3Sc+Jwsnuyd7JzonPyc2JzMnRSdDJ0InaSc5J7onSiffJ24nsCdlJ2Intic2JzMnkyecJ/gncye4J7snWCcmJ7gn+yfZJ4MnZSc3Jy8ndic2JzYn+yeZJ00nZSd3JzwnmydoJ88nOCfHJzwnFSc4J5onRiebJ0Mn3idCJxUnVyd2JzYnNic2Jy8nuyd4J5wnNyc+J/cnpCdoJzYnKiebJ/snsyc3JzcnOid/Jzgndyc3JzcnvSdRJ68nNydPJ0AnNyc6J88nXyeoJ5onOiffJ/snmydUJ1cnOCfzJz4nSic2JzYnNic2JzYn9yeYJzgnoSf4J0kn+CfwJ7cnSyenJ/AnKCfdJz4nkSe3J60n/CefJz4nSie3J2cn+icWJzonMif6J6InVye4J5gnGSe2J1knuCcBJ0EnUyd3J2wneCdAJ0InMCe3J5UndSc3J5wnaSebJ9EnDSeQJ7Un7ScAJ80n5CfqJ4gnhifxJ4QnSidCJ+wnTidlJy0nPyddJyUnfifjJ+sn0ifSJ0on/Cc5J2kngCdhJ/knfydDJ/0nPScOJ+gneyfNJ4wnJScNJ0cnIicXJ+En+yfbJzYnKiebJ/snNidnJ1sncCf/JzgnyyfPJzcn6Sd6J1snnydSJ/onnydIJ4MnIScFJ5cn1yfYJ6gnMCd9J90n0ycGJw0nBCfjJ6InLSfCJ2En9idLJwMnhye7J7wnqydiJ+EnmCd8J0YnmCcNJ4EnXic+JxwnACdWJ9IneydOJ+0nASdcJ0gnZCdAJ2AnbifzJ9YnUCfbJ/0nIieNJ38nKScwJ1wnySe5J2IngCdBJyonoCfsJwknDifIJ6AnWCd/J3AnPCdhJ5on3yd3J3cnfidvJ94n6CfQJ0knaCfpJ5snpCctJ94nXScqJ4knyycSJ9Mn8ycaJ/EnuCcOJ9QncieQJw0n/yfgJ4wnDSfVJ8on3ScCJ2InCic+J8onHycaJzYnKiebJ/sn+CdpJ4snaSdjJ4Inxid/JzgnXCdKJ9EnzidSJxEnnSenJ0wnnCfHJ3UnKyeHJ5knxScLJy0nKSfiJxInCyfMJ+wnEieOJyAnnCfJJ9UniieEJyEnNieqJ+8n1iezJ5wnbyfgJ0IniSeBJ2QnICfBJ4AnqieBJ8onkCf7J6MndCfPJ3wnqif/Jw4neyezJ40naScIJ3Antic5JwYnCydmJ0knJCfAJ3Mngid0J2wn3yekJ40n/yfRJ1MnqCdCJ6Qn0CfBJ2MnrycvJ58nKyeEJ7gnGSfqJ0En9yccJ0ongCcOJ+wnayc1J9gnaCeJJ3onqCfdJ0gnACdMJwAnrSfSJ4UnfSczJ8AnCSemJ4onXiehJ9QnZCfaJzYnKiebJ/snsSdmJysncSdbJ0onDyd/JzcnKye8J9gnRSdUJ8onkifhJ6InyicMJ2ondCfyJ24naSdKJxEnhCcgJ6Inhie7JxYntSeMJ6Qn1Sf2JwwnnCdvJ9wn8idPJ+QnACdQJ8onpid/Jy0nVyfVJxEnJCeZJ18nXycJJ/UnQSccJ+MnLydmJ08n5ye+J7EnySeSJx0nhScSJ4onbieeJ28n8Cc6JzgnXCeqJ44naCd1J7InoidfJ5cn/icVJ9wnwCe+J1AnpCe0JxknTScuJ7knKSfcJ88n0CfNJ8An/CcoJ3onYSc+JwAnPydhJ9wnDieBJ/wnSifZJ3AnaSd5J6MnDCfbJxAnMCcAJ8QnvSenJ/4ndifEJ6YnISdtJzYnKiebJ/sndCdfJ3snaSdbJzgnhidnJzgn2SdZJwsn7idgJ2InsCcoJ6MnqiejJ6AnDScsJ+wnsidQJ08nFCdWJ8QncyfVJ30nJSdpJ3wn9ifOJ5EnaidNJ8knnyfNJ4wnXCfpJ7Yn3SekJ40nEifxJ+knHSdoJ8YnpSc2J+AnryfLJ5sn1CcNJ6wnESd/J9snLye4JwQnZicIJwEnfyfDJ2on6if9Jzkn1CefJ/gnYyfdJ/cn/icCJx4naCfFJ+In6SeWJ5InqyfbJ3MnbSdgJ+wnSic1J5InAycBJ10nXifuJ5snvycPJ/4nNSclJ5MnQSeWJyQnRycJJ4AnKScYJ8AnZSdaJ3cn1Se3J/snKCdiJ1YnPie3J/8nQCfXJzYnKiebJ/snVidaJxsnPSenJzgnxiefJzgnQydXJ68ntyeXJzMnzieIJ6gnSienJzwntydIJ5gn8ydBJ38nzCe1J5YniSc9J8An8Cc/J7AnRieIJwEndCdFJ7YnqydiJ+knOidPJ7YnVSe8J5onDyfmJzYnkifdJ90nnicBJzsn+ScJJ5QnSSchJ8onWyd2JzYnECc8J/In4Sf+J4MnSCd1J4An0CfPJ80nxyf+J/AnZSd1JzYnNic2J+4nKSfJJwInGyfRJ3sn8CcrJ4QnSCduJ28nuCfYJ8AnNic2JzYnNic2JzYnkSdCJ6knHCfKJ2cndydzJzonFicMJzYnuCdJJzYnNictJ8QnDyfMJ8onoidjJ9ongCfYJ68n/yeTJzYnKiebJ/snSSdWJ+ondSffJzgn+CdnJzcnfScUJxYntCcEJ6MndCcSJ24nLie0J68neCdvJwInoCfLJyIn+yduJywnxifzJ9QnLycjJy0n/Sd5J0Qn2ydqJxIneidSJ70ngyeQJ34nEydLJ0cnlCd+J4knnyc7J0onhCcKJzcnpyd5J0In9yfoJ5gnnie5J4QnGidYJ/gn/idPJ0cnjyc3JwknoCdHJzcngidMJ3wnICdpJ9sn/CeWJ3Mn/ifEJ1gnUCdiJzUnGif7J5Qn6SdOJy0nBidRJ7MnuyfXJ7gn4yeEJx8nPichJ1EntSeoJ0Yn5CfWJzEnwiexJ4knZScfJzknJCfwJ/EnBCecJ4kn0CdsJ9EnqCduJ3AnzicAJzYnKiebJ/snTSdZJzknhSf+J00nGic7J7QnvSeRJz0nWyeaJwknlCd3J8snQCfzJ38naCexJ8UncScCJ2MnwidAJ70n8CebJ7UnpyfJJz8nlSehJw0nIieRJ/YnNScKJwEn3ycuJ40nLicFJ7YniieIJy0nqyd7J9An4yfGJ6InHSd+JzEn6SckJ2wnzCfIJ5AnQyetJwgn6ie2JyEnCyeQJ8wnTSfGJ0snnic2JyAntSfyJ74nhCfkJ7Mn7ieiJ1InKCctJ9wnFifLJ7sn1ieLJxInPCeuJzknkCcaJwUnMCevJw8n5yeWJ/wnyCeRJ4EnXCc0J64nIieLJ0QncCd3J2cnVyepJ1InDycTJ4YniSdIJ7oniSccJ3YnWCc7JzYnKiebJ/snSCdVJ+EniSfNJwEnEif9J8cn4CeZJ1En1idIJ0EnSCenJ+onnyf0J7InsSfJJ24n+icJJzUncycDJ4snCidhJ98nNCdwJ9cnfieUJ3Un6iekJ1onlCcAJ9MnhiesJ8EneCffJ2knoSfwJ2gnNSfiJzYn+ieMJy8nsieMJ4knDyc2JzIn6CcjJxYn1Cf/J9EnMCckJ84n7SfcJ0sn0CfRJ+EnISf1J/0n4ieRJ8AnHCeTJ1knAidiJ90nXyevJ+snlyeuJ7QnGidKJ54nNicZJ3cn+SdMJ4MnWCfjJ9InrSdNJ0sngSe3J8AnbycKJ9snZyf0J/Mn5ic5J3on9ycNJ+YnCyeNJ1knwie9J3wneyd7J+8nBycoJzYnKiebJ/snUCdXJ2MncSfAJ7MnDyf8J0snASfaJ98nMycYJwUnmyfJJ+wnnycqJ+onzyfDJzwnMCf0J8snUyehJyAnSSdSJwMn/ydXJ3gnmCefJxMniSdaJ20nFCcaJ1AnnSfnJx4nRCfqJyEniSeJJ2Mn9SfNJ9onWifaJ1onHSclJ7AnjSflJ7YnLCcuJ94nnCdgJ54nrCcPJ7wnnieNJ6YnNic2JzEnjid7J90n4iemJyEnNicwJ60n7iehJ5Qn7SezJwEnBCeeJ4on0Cf/J/0nWCcDJ8oniSd/J1cnuic7J7AnRSdsJ9cnOyexJ0knFCdmJzUnbCeWJ0EnMSfQJ0cn9SfuJ6cnASfQJ+8n1CeeJ9gnQydsJ8YnDiewJzYnKiebJ/snUidUJ1gn1SfdJ5UnACfCJz8n1yeDJ+In/SfhJ2snISe1Jxon3Sf9JwAn4yeuJxcngCc7JxEnBSdHJ2kndSeRJ18nFSemJ40npCchJ2gnEycoJ3YnNCeGJxQnPCfcJ5EnbCeAJ1onyCcPJ18n/SdnJygnpydHJ2wnRyfAJ6AnqifdJ0knyicVJ18nSyefJ+AnvCfYJ78nSyc2JxwncSfjJzYnUycNJ18n2ifAJ78nRCcWJysn2yeHJ8InxSdNJ6EnZCdhJ+wn9yeVJ7gnpid+J6MndyeUJ/knFidcJx0nTycBJ2wnECcCJ2snKydSJ7knBCcyJ64nQCfLJ1gnYSfYJ6on1SdTJ2EnjSdOJ2cnjCflJ9gnkSdpJzYnKiebJ/snYCdUJ4AnwSfUJ/UnCif9J9MnyCe0J4wn3CeYJzUnVCegJwAnlif+J2Yn1SfNJyEnLCeSJ+Yngyf6J3En0yddJ/on/CccJ60n2CclJ7gnRidaJ7knQyfpJ9knzyfzJ8Mn6Sd7J6InESdTJ5gnyCdCJzwnOic9J0UnYCeTJxknOCe9J60nxyfgJ9Uneyd2JzYnCCcLJwYnNiclJzYniScCJ+gnICfFJ3kn/idhJ7gnPSfTJ3wn7ScTJ+gnvCcYJ+4nsyc+Jwgn+yfOJ5wn/yeuJz8nDyeoJ2Yn5SflJ3onvCfxJ/onQCegJ80n1ieMJ1wn4CcFJy8nsicdJ5IndCdxJ6snZydmJ7knnyf7J8QnoyflJz8nWychJzYnKiebJ/snbSdTJ7knRSf1J5Unsic9J9UnsSdRJ90nYifCJ0EnLicAJ+UncCcEJ5UnMycFJzYnTyfcJ2gnxiefJ1wnCCdwJwEnNidMJ2snFic0J8knDierJ4EnjycZJzkn5yeEJ0sn2Sf3JykntyeYJ+wn0yeaJzUn6CfdJyEnrSfSJzYnNic2JzYn6CctJ0snuCe/Jxsn+ye8J0wnFSc8JzAnmicsJ3snmieqJ2knJSfZJ3cnNCc3JyEnbScdJxEnMCflJ+Yn3SfhJ9QneSceJwsn6Cf8JyknjCczJw8nmSeyJzYnOidtJ7QniCeTJyInxydpJz8nrScKJ+kn4SeQJ6UnNiebJ7knSicPJx4nrSc1J/YnMSc2J1gn1ieRJzYnKiebJ/snfidTJwgnESfpJ5Un+icDJ6cnXidSJyAnZye9J2gnESeOJ+UnKycKJ8wnIyc0J2cnByd/J/kn/SfIJ1UnvSdeJwsnWCdMJ+0nvifeJw0nhid+JzYnNic0JxInSyfnJ3InVydpJ6snYCd7J2En/CfCJ2wn8CfuJ1wnEieRJ8wn/SdXJ+Qn7CdDJ5knxiesJ9MnbSfzJzknhidNJx4nHSf1J14nbif0JwwnpCdnJzYnMCfQJ1wn8yeqJ+EniycwJ20neCeYJxUnmSexJ0onsSc0J7UnricJJ+YnmCfFJ3gnPSc6J8snuyeAJyMnqiflJ4onIycjJ68nuye/JwEnZyeoJxsngieuJ4snpCfWJzYnNic2JzInSycbJzYnKiebJ/snjSdTJ9onjScpJ5UnjSdBJ60n/ydrJwMnMCcOJ4YnMSeeJ6knjCc8J3on0iesJ3wnrifoJ5cn6id3J1cnWiecJwQnGSfdJ/8ncScxJ9snuScjJ8QnXCdJJ6gnXSciJ4wneSf7J2AnFienJ+QnsCfuJxInbCdNJwgnFidZJ4Mn+CctJ6knkCd/JyUnBCcsJzQnpyfVJ+8n9ieoJ0cnCSepJ8UndifBJ8In8icUJ8MnmyfwJ5YnzyflJ4UniycTJ98n5CcKJ90nmieZJwEnZycBJywnyiedJ9wn8Cf/J98nmSfUJ1AnCyf0J40nwCclJ4snwifUJ0Incie2JzYnNic0J/YnNic2JzQn1ieGJzYnMyfGJ5snmydxJzYnKiebJ/snnSdTJ3onDScNJ5UnpSeBJ6on0SfZJzwnIScgJwMnqyeaJy0nEScRJ9snNydCJysnzieRJ7An3Cf0J1gn1CdCJz8nZCeKJ2knVydXJ04nfCdUJwon0ydHJ7snfSe/J5wn3Cf3J8sngicQJ7cnLydTJ1QnLicwJ6AnWyd/J6on0CcGJ9snWyeKJ+knTydzJzonxyfNJ1EnVSdlJ+QnYicJJ54npif2J3onYSdUJ50nTyd+JxAnTifYJ5MnwScfJ5wn7CdhJ8En3ycWJwonLCerJ0gnQCc6J4MndCc2JywnVCdaJ4AnSCdoJ9sn/ScCJ0gn4SexJysnLifvJ+En3CeQJ10nHCfMJ3Qn4CeDJ9kntydfJzcnOCdCJzYnKiebJ/snrydTJ+kneSf1J5UnwidBJ/8nuydSJ6AnuSf3J5cnbicqJ3AnfCeOJ8InYSd7J1EnaieLJ00nwCePJ1En+ycsJ0knyyfsJ74nRCeCJx4n9SdaJ3on2ycbJ6YnfCcmJ5onNCfYJ6onCyeCJ1snYSeUJ7wnLCdKJ3snAydmJ4MnaScCJ2sngCdpJ4InRSffJz4nLifIJ48nYSd8J90nOSfXJ+Qn3ifSJ3AnWydMJ3EnfCf2J5InvychJ48n7ScPJ84nKyeCJ5AnUieiJ9AnMif2Jykn1yfiJ8snEieXJ+YnYydDJ/gnkSe3J9wnSSesJzMnoCdjJ3YnNicqJ5cnXidMJ+EnMSfiJ8YnKyfkJ1wn0ydcJ70nTye1JzYnKiebJ/snvydSJ9cnMSfQJ+0nfSeJJ2cn5icJJ8InPyceJ48n3CcAJw0nRie4J2knoyftJ2knQycdJxYnfieEJ7wneif4Jy0ncSdbJwsnpCdbJ1QnzSclJ8cnLScSJzYnyCelJ78nGic4J4QnjSfvJy0nKSdVJxwnpCc3J8UnjCfsJ64nJSe8JwIngCc0J14nNic2J3wnJicCJ+Qn9ic2JwonNic2J6QnMicpJ64nNSf2JzEnjicfJ8snNic2JzYnGSdbJ5cnPyfaJ6Qn3SfTJ+knXifMJ5In0icMJw8nXydSJyknfydnJ2MnBSevJ+onRCdYJ0YnqicNJ1gnBScTJ0In3yfRJ/0noicGJ4gnsScEJ0onkCfeJ7knxifAJzYnKiebJ/sn0ydSJ/sncSfgJ+0nAScBJykn8SeRJ8Qn/CcsJ9UnNidFJ8UniydhJ18nOSdVJ0snWiefJxsnpieIJ/4nMSfYJ3Mn2ie6Jx4nHyenJycnuidmJ3knMSe+J3wnRSdlJ4EnWifpJ9MnMCeKJzMnNScrJ64n7SfeJ+8n8idMJ8wn1ie0J2knnyexJ48npyezJ8gnuSecJ1En9icvJ/Unxyf+JxUnTSdBJ04nTSeeJ5gnrCdgJ9gneCdvJ8MnQyd5J0EnOSfFJ5snRicmJx4nrSeFJ/wnQyeLJ2MnJydBJ7gnWCfBJ1wnfCfxJ8cnQidqJzwnPCftJygnDiclJ5AnwyfgJxUnnidHJ10nLicBJ8snQidxJzsnEicVJzYnKiebJ/sn5ydXJ+knESfpJ5UnAicBJ5UnLie/JxwnaifUJwonqCcbJ28nwScuJwEndyfLJygncScuJyAnDCeCJ+8n/CdeJ9wn8yeVJ50ntifKJ6IniycjJ38nYyd5J/QnsScyJ2MnZydkJ+cnHieRJ8knjid2J6YnGCeWJ1InQidNJ6knBSfeJ5kn+Sd4JxkntyerJxMnbyc4J7on2SeMJ7AnhSeXJ/knWifyJ3AnlifNJ0UnYSeuJ30n6yctJ+AnISfWJ3Un+yfiJzMnuyeZJzsnWSfpJ+QncyfUJzknbicxJ9MnJCfXJ3knfyf/J4cnFyehJwEnsycpJxsneifIJ5snEScjJxUn3icFJ7YnGSdBJ7UnmichJ/cnaSe8JzYnKiebJ/sn5ydiJ0snWSfHJyUnEic8J1Qn0ictJ8wn7SfwJ70n4ic1Jycn0iecJz4nVycjJ9QnBifbJwInRScZJ0sneCfrJ+Anxic1Jx8nTSeJJ2MngicuJ74ncidgJ7Qneyf5J5EnJicJJ/EnZSdoJzUnaic9J5wnqieSJ3UnoCcXJxEnTSeaJx4nGic2J50nUyezJ6InkSeYJ20nTCdQJxQn6ifOJ/4n4ic7Jw4nDifSJ6cnQCcRJ3UnPSfuJxAnBCcXJx8nvCdIJ/UnrSeRJ/IncieFJz4nQCdgJzgnuCeLJ3knOiepJ1IncifLJ34nbScfJwcnEyduJ0knDyf9Jyonxic0J64nTCfmJ5gnLSeAJ08nvifyJ+EnMidwJzYnKiebJ/snvSdqJxsnXSfpJ5UnAicKJ1QnBSe2JyUnFicSJ8MnTCfdJwknsCdpJwgncye7J5gnOCddJ5EnzCdwJyInkSfAJx8nkifSJ2InEidjJ2wnyyfUJ3QnWSdbJ6EnxydHJ2gnPCeQJ9gn3Cd8J6Qn/Sd/J+wnlifCJ9In0SeIJ2MnxCc6J0UnwifJJxsnYideJ4Mnlie8J5QnfCdjJ9UndieQJ4kn5yexJ+cngSc8J5wnjidXJzgn2ifzJ/YnLifNJxInRyfVJ8gn8CcdJ+Qn8SfvJ50nvieXJ5EnSyczJzUn9idzJxQn2SdtJ2cn+yduJzgnhCcVJ8AnJCcgJ34njie1J7YncCd8J8YnIyfgJ8sncSfQJy4nQicOJzYnKiebJ/sncCdgJwMnaSfpJ7Mn+Sf+J6MnIif4J2In5Sc0JxInDyf9J+knyCc1JzEnByexJ5onaCcPJ+4nBCcIJ38nIyfmJx0niCdxJ3InBiftJ1In2SdzJzkncicGJwsngSd9JwEnyydTJy4nJSfJJ7knmScKJ28nRyfVJ1UnsScpJ/AnNic2JzYnCSd8JwQngiczJ9MnEicSJwYncyf1J1YnACewJ68noScoJ2MnnCeOJ7wn9SeQJwEnHidDJ8YnPicgJ8An1yfoJy8n2idJJ0ontidYJxYnpCfVJ3cnASeqJ6onIScTJ/8nyycDJxgnpyd4JwwnRyddJ2EnCSd9J/cn8CfxJ88ntCd3J4snRScUJ8snJifJJ2QnaydDJzYnKiebJ/snSydZJ3EnyScNJ5MnjSeFJ9EneSclJ4knpieQJ8wnRSeqJ0YnMyeBJ1InvSdYJ+AnYic2J3kneydbJ6AnNifOJw8nHSeNJ0knxydvJ/0nCSfKJ5AnmifdJ7UnvSeEJ9wnIyegJ2cncyerJ00nuyfDJ/4nWSdvJx8n2yc6Jz8nYifsJ4EnOicYJ9ontic1J2wnticbJ5YnKydsJzIn6yd9J0knQydoJ6YniyeGJzYngSfLJ50nDCfsJ7YnnCdfJ24nLCfBJ8En0CdYJ0InYydxJ9knHiduJ20n2Cc/JxMniCcKJ9An9yfnJ+gnTCdcJ8knqydCJ9snyif/JwcnwCddJ5cneye8J6YnKyfJJwAnlCdjJ6En4CevJzYnKiebJ/snRSdXJ2gnLic6J1UnlSeHJwkn3ydiJ1YnxSfxJ9YnHSc3JyQnBCeuJzUnZSfHJwonHSdTJ8UnhCf/J0UnfCd6J2cnGCc4J8YnsCepJ/AnvCfwJ94ntydXJ1gnWidkJ5wnlSetJ2gnNyfqJ80nwidwJ5onlCesJ2snlyePJ3snxSewJ88nQCcWJzInKSe7J9onNic2J+YnGSdjJ8snsiflJ7Qn0SeVJ3EnECfPJ4kn9iftJ5gn5ic0J4InDCcfJ60nsicIJwknSCdqJ6cnXSdnJyonfCe5J/snTidrJ7An3ScZJ+wntCf4J5gnrSd/J1onSifHJwcnlSfzJ0MnOCeyJ5AnPSc3J8knCyfrJ2cnoSd4J04ntCegJzYnKiebJ/snRydWJ0onLSf1J3Un0if8J1wnhydCJ6snRSfxJ/InficPJz8nDyeJJzwniyfyJ1YnOCegJ0gnPCfQJ1wnZCdSJwYnByfrJ+QnJieOJwUn8ScbJ7kn1yd2JwMn2Cd3J3snjSf0J70nMyf3J/Yn2Ce8JzUn2ydHJ+onYSdyJ+8nVCcdJ5Mndyd4J5snnSeuJ2Entic2J2In+CfXJxMn6idBJ6Yn6SfIJ4wntic2JzEnTycFJ64nlCeBJ3wnWidgJ5An3ieRJ2wnBCebJ64nsiemJzYn7icjJxInzScGJ6cnJiecJzkniCdSJx0n4SfLJ00nOCdyJ5knbSfsJ2EnBSfYJ8EnpyfrJ1En2yfuJxsnlye5J/wnjicvJzYnKiebJ/snTSdTJ5AnGScFJ3MnwidCJ10n1Sd3J00nvyc9J5InIieHJ9UnvCe4J/An5id/JyknPifNJ5wnoSftJ6gnkCfQJ2gnSSfxJ4cnhCf8J1Yn4idDJzcneyc/JxEn5yf5JzYnFCfAJ6Un2yeoJyEntSefJ8AngycOJ2onXyf3J/gnQCddJzMnTidNJzwnvye8J80nSSdrJwon0SeyJ/Qn/SfjJ8QnTCdhJ6Mn/yfaJ00nUifJJ+gn5Sc2Jwcnaid5J0cnLCdSJzkn6CcsJxMnYSc/J2onpiciJ8wn7yfRJyEnkiegJzwn+SfMJyUnvieHJ+UnxCc9JzEnWyefJwEnlifJJzknbyeqJzwnqCdjJ3cnXye3J6gnqSdhJzYnKiebJ/snXidTJ6AnFScdJ5UnuicIJzknrCc6Jy4nTieMJ/onwCc8J1AnISfjJ5cn6CctJwgnKid8J00nmSeqJzYnUic2J0In6CdgJzYnEyf6J4YnjidVJ4gnEidHJ3YnOCc+J3gnpiccJyEn/Ce6J9gnTCfBJ9Qn3CfWJy0ndCcZJ4cnsCcZJ5knfCe8J4InwScPJ4QnWSeXJ94nNifSJ7gnbifIJ48njSd7J7knUye9J8knhiemJysnDSeCJwgnfifQJ4gnOyduJ/YnrSdHJ1cnQCelJx4njCdLJ98nxic2J2QnwSdNJ4wnSSdPJ/0nfCdcJ4snWSdrJ8EnaicAJ5Qngyc9J8AnTSd8J2En/CdiJ3YnYSeDJ7AntCdjJzYnKiebJ/snbydSJxgnFScVJ5UniSd9JyUnDifJJ1UniicvJwQnUyffJ2gnbSelJ5Unlyf+J1MnSCexJwYnsSe1JyUnKCefJ9AnHifzJ+AnECegJxwn4yfnJ0sneyf7J9knSSdIJ2Aneif4J6YnNSfUJxknWCdnJ7sniyeiJ7gnGCceJ7cnWCfhJ2cnwCcrJ2gn3SehJ64nyycOJ6YnjifTJ5kneSdqJ1In/yceJwInaiceJxonUSfXJ54ngifxJ4En0CcgJ8cn1yd5J2snsyfAJ90nnCdmJyQnQSdJJ48npic1JxonTSd/J9EnNSfuJ0Un2ifAJzAnjSfNJ+En/icJJ9UnFicWJzYnLycEJ7YnDSfjJ3EngSd9J/gnxCfPJzYnKiebJ/sngidUJzgnHSe4J5Un+Sd9JwcnYidvJ9Qn5ycVJxQnDCdVJ3MnfCd3J5UnqyfoJyMn5yeiJ00nmCeOJ18n6CdHJ8gnzydjJ3snfCe4J9wnzSerJ0QnXCfMJzYnlCeeJ4EnCSdcJ0EnNCfHJ30nsyfoJ+wnWSegJ9gnhydpJ+InVSdLJ+onByfaJzcn2Se3J18neSedJ8wneSfhJ70nwSfYJ54nBic2J/YnMycsJyMnFCdPJ7gnkSfrJ+MnxCeIJ+onzScmJywnqSedJ1knnSeqJwAnSSfNJ9cnyCfIJ2EnGCdiJw0n3SdzJ+In0iemJ0UnhidzJ8cnHCfwJ+0noSfXJx0nGScSJ+En2CfiJ4YnNCd1J30n/ic9JzYnKiebJ/snkSdPJ3An0SeDJ+snsSd9J1MnBycsJ90nLyfEJ60nCCd8J9Mn5SeqJ1snvCdkJ28n0icjJ34n7CegJ7gnNyd0JxMnICdZJ0gneScHJzYnKSc1JyUnCyfxJ3snzCcAJzQnBCc/J5knlSc8J9kn3yfuJ0YnbCe5J8An1iewJ2knBidTJ8onnSc7J98nYydJJ0In8yeUJ+UnXCdKJyQncCfVJ0MnGyeKJ9wndScWJzUnJCdiJ2MnMSeRJ74nwyc2JyUn5CdNJ8InxCenJ+AnuCd7JwAnEideJ0cnVCesJ2InrSfIJz4nxSeUJwgnwCe6J08n8yfVJygnbSc/J+4nDCcvJ78nQydaJ04nsic0JzQnhCdiJw8nxyfKJzYnKiebJ/snsydLJ2gncSeLJ5Mnrye9J0cnDSdhJxwnkSeIJwQnoCfIJw4naCedJ48nWCdNJ5AnLye/J+AnDCeVJzcnTydsJwQngifVJygnmCc4J9snlSfOJ/Mnpyd+J0gn6CflJxQnNicKJzInSScmJ6UnZSfLJ6AnDielJwUnzCdhJ6gn8SeHJ6knZCfgJzonxidZJ5wnQSdwJ/8nLCehJ7wnlyeYJ2QnSic5Jwcn1ycNJ9QnnSckJ4YnGycCJwYnJiddJ4snSyfbJ98n4ydwJ/AnmSfHJ4snzydlJ0wniicJJ9gnqifXJ/MnECfOJ1MnOifrJwAnCyfRJ2cn6ydfJ4MnBycsJ/knxiepJ/cnIydTJ3MnSCeYJ1cn7ydoJzYnKiebJ/sn5SdOJ9gnpSeHJ5MngCe9JxsngicgJ3wnoCemJyonCicmJ0wnWCcWJ4YnFCf1JzUnxicsJ2AnQSfQJ0knkicuJzEnsSenJycnlyeHJ3knsCeKJ4YnZifBJ20nuieCJ7In5ifSJ7snDCd+J4onoCcDJ2MntyejJ2kniifdJ9QnXidlJ3QnuCfkJ2Mnfyf0J8snEye1JyAnmyeLJ3In+ifLJ9UnUSdJJ3En5Cf/J+wn5ifiJ4snHCfTJ3QnACfSJ24nkyeRJxEnmyebJ/cnySdxJ38nMicvJ5knbycwJ8onWyfDJ30nlicbJ5wnHyfjJzMnWidsJw4ncidbJ2snhCcUJ5on8ietJ+MnVyeIJ9gn5CfoJ/0niCdbJzYnKiebJ/snCSdPJ2gnXSeDJ3MnsCe9Jz8nfyelJ4AnvCciJ9EnZSeDJ4kn8yd7JxMnnyfuJ1InxSfMJ0cn4yc/J6AndydNJ+onIidoJ2IntSeZJ4onICeYJ1onByd/J0wnSScAJ3AnACeDJ7kn4SffJ+snoSceJ5Yn4ic0J48ngycMJ4IniSdlJ9onsSfJJ98niCfQJ4cnjCd2JzMnuidBJ2AnyidvJ0MnrScaJ7MnQydhJ2cn1yeXJ1cnvieJJyAnOCdqJzgnVSdlJzYn0idOJ7UniCfVJ2InDycwJ9YnQCdoJ4knlSeLJ6MnlCc0JwQnKSfdJ/kn0idJJ4gnuSe9JycnGCf2J/4nByeNJ4knfie2JzYnMyeIJ5MnUic/JzYnKiebJ/snKydXJ4onxSdnJzcn+Ce9J3QnXyfgJ+4nricaJ/UnySdBJ7Yn+SeCJxsnzCe4J7wneidAJ0cnOCdLJwonGCemJ+YnDSeTJyMnzCeCJ/wnaScZJ6snWSc/JwsnTSfEJ1on+CeTJygnsic/J58nfCdpJyEnfCclJ34n/SeWJ9QnwSf4J3gnOSc+J2Mn2Ce5J7knOydFJ5Aneic6JzsnPydxJ3AnUCeGJzYnNiczJwwnuSe9Jz0nQydKJ9onAidkJ8YnNic1J7YnnCc7J0En2ifOJxAndic2JzYnKSeiJ1wn1iecJ8knyCcdJ+knECecJ5wnQydDJ08nfid6J1onNicpJ5wnzScCJ2Mn6ScQJ38nACfNJ4InYyfpJzYnKiebJ/snLCdWJ8gnCSdjJ2cn+Ce9J4wnuSc8J4cn/yc2JzYnNic2JzQnnCfpJwEnASc/J08nZyd3JxonGScvJz8nkCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snMCdZJyonMCfLJzkn+ic9J4snjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeDJ3gnhCd8J2onZSdoJ2cnZyeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJzYnKiebJ/snsyc3JzcnOid/JzcnNyc3JzcnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeMJ4wnjCeM
]==]
function M.voiceAsset()
	if M._voiceAsset ~= nil then return M._voiceAsset or nil end
	M._voiceAsset = false
	pcall(function()
		local fname = "AioveStartupVoice.mp3"
		local have = false
		pcall(function() have = (type(isfile) == "function") and isfile(fname) or false end)
		if not have then
			if not (M.VOICE_PACK and M.unpackLib) then return end
			local data = M.unpackLib(M.VOICE_PACK)
			if type(data) ~= "string" or #data < 1000 then return end
			pcall(function() writefile(fname, data) end)
		end
		local uri
		if getcustomasset then pcall(function() uri = getcustomasset(fname) end) end
		if uri then M._voiceAsset = uri end
	end)
	return M._voiceAsset or nil
end
M.settings = M.settings or {}
M.settings.feats = M.settings.feats or {}
function M.featureOn(name, defaultOn)
	local v = M.settings.feats[name]
	if v == nil then return defaultOn == true end
	return v == true
end
function M.setFeature(name, on)
	M.settings.feats[name] = on and true or false
	pcall(M.saveProfile)
end
M.__errSeen = {}
function M.randName(prefix)
	local pool = "abcdefghijklmnopqrstuvwxyz"
	local t = {}
	for i = 1, 8 do
		local n = math.random(1, #pool)
		t[i] = pool:sub(n, n)
	end
	return tostring(prefix or "") .. table.concat(t)
end
-- 详细日志：记录功能开关/关键事件，供面板内查看
M.DETAIL_LOG = "AioveDetail.log"
function M.detailLog(tag, msg)
	pcall(function()
		local line = string.format("[%s] %s | %s\n", os.date("%m-%d %H:%M:%S"), tostring(tag), tostring(msg))
		if type(appendfile) == "function" then
			-- 超过约 300KB 就重建，避免无限增长
			local okSize = false
			pcall(function()
				if type(readfile) == "function" then
					local old = readfile(M.DETAIL_LOG)
					if type(old) == "string" and #old > 300000 then
						writefile(M.DETAIL_LOG, "-- 日志已滚动重建 --\n")
					end
				end
			end)
			appendfile(M.DETAIL_LOG, line)
		end
	end)
end

M.LOG_LEVEL_TAGS = { [1] = "[黄]", [2] = "[橙]", [3] = "[红]" }
M.LOG_LEVEL_COLORS = { [1] = "#FFE066", [2] = "#FFA940", [3] = "#FF4D4F" }
function M.logErr(tag, err, level)
	level = tonumber(level) or 2
	if level < 1 then level = 1 elseif level > 3 then level = 3 end
	local key = tostring(tag) .. "|" .. tostring(err)
	if M.__errSeen[key] then return end
	M.__errSeen[key] = true
	local msg = "[" .. os.date("%H:%M:%S") .. "] " .. (M.LOG_LEVEL_TAGS[level] or "[橙]") .. " " .. key
	pcall(function() if M.bootLog then M.bootLog(msg) end end)
	pcall(function()
		if type(appendfile) == "function" then
			appendfile("AioveError.log", msg .. "\n")
		elseif type(writefile) == "function" then
			writefile("AioveError.log", msg .. "\n")
		end
	end)
end
function M.severityOfText(txt)
	txt = tostring(txt or "")
	if txt:find("崩溃") or txt:find("致命") or txt:find("严重") or txt:find("报错") or txt:find("异常") or txt:find("错误") then
		return 3
	end
	if txt:find("失败") or txt:find("未成功") or txt:find("没成功") or txt:find("无法") or txt:find("未执行") or txt:find("不行") or txt:find("不能") or txt:find("不了") then
		return 2
	end
	if txt:find("提示") or txt:find("稍后") or txt:find("重试") or txt:find("警告") then
		return 1
	end
	return 0
end
function M.colorizeLogText(text)
	local out = {}
	for line in (tostring(text) .. "\n"):gmatch("(.-)\n") do
		local color = nil
		if line:find("[红]", 1, true) then
			color = M.LOG_LEVEL_COLORS[3]
		elseif line:find("[橙]", 1, true) then
			color = M.LOG_LEVEL_COLORS[2]
		elseif line:find("[黄]", 1, true) then
			color = M.LOG_LEVEL_COLORS[1]
		end
		local esc = line:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		if color then
			table.insert(out, '<font color="' .. color .. '">' .. esc .. '</font>')
		else
			table.insert(out, esc)
		end
	end
	return table.concat(out, "\n")
end
function M.normalizeSettings()
	local pc = M.PlayerConfig
	if pc then
		pc.walkSpeed = tonumber(pc.walkSpeed) or 16
		pc.jumpPower = tonumber(pc.jumpPower) or 50
		pc.flySpeed = math.clamp(tonumber(pc.flySpeed) or 30, 10, 2000)
		pc.flyAntiSpeed = math.clamp(tonumber(pc.flyAntiSpeed) or 30, 10, 2000)
		if pc.flyVersion == nil then pc.flyVersion = "飞行 V1" end
	end
	if M.AimConfig then
		M.AimConfig.showFov = false
		M.AimConfig.showCrosshair = false
		M.AimConfig.showTracer = false
		M.AimConfig.prediction = false
		M.AimConfig.faceTarget = false
	end
	if M.AimFOV then pcall(function() M.AimFOV.Visible = false end) end
	if M.AimTracer then pcall(function() M.AimTracer.Visible = false end) end
	if M.AimCrosshair then
		for _, line in pairs(M.AimCrosshair) do pcall(function() line.Visible = false end) end
	end
	local st = M.settings
	if st then
		if not tonumber(st.guardFly) or tonumber(st.guardFly) < 2000 then st.guardFly = 2000 end
		st.windowTransparency = tonumber(st.windowTransparency) or 15
		st.extUiScale = tonumber(st.extUiScale) or 1
		st.bgIndex = tonumber(st.bgIndex) or 1
	end
end
M.BG_GRADS = {
		{ name = "深夜蓝",   a = Color3.fromRGB(18, 24, 38),  b = Color3.fromRGB(40, 58, 92) },
		{ name = "暗紫月色", a = Color3.fromRGB(30, 20, 44),  b = Color3.fromRGB(70, 45, 105) },
		{ name = "樱粉",     a = Color3.fromRGB(48, 24, 34),  b = Color3.fromRGB(120, 60, 82) },
		{ name = "青霜",     a = Color3.fromRGB(14, 32, 38),  b = Color3.fromRGB(46, 96, 104) },
		{ name = "暗金",     a = Color3.fromRGB(34, 28, 14),  b = Color3.fromRGB(96, 78, 34) },
		{ name = "石墨黑",   a = Color3.fromRGB(16, 16, 18),  b = Color3.fromRGB(44, 46, 52) },
	}
        M.FONTS = {
        	{ name = "Gotham 粗体",  font = Enum.Font.GothamBold },
        	{ name = "Gotham 黑体",  font = Enum.Font.GothamBlack },
        	{ name = "SourceSans",   font = Enum.Font.SourceSansBold },
        	{ name = "Arial",        font = Enum.Font.ArialBold },
        	{ name = "Cartoon",      font = Enum.Font.Cartoon },
        	{ name = "Code",         font = Enum.Font.Code },
        	{ name = "Fantasy",      font = Enum.Font.Fantasy },
        	{ name = "Sci-Fi",       font = Enum.Font.SciFi },
        }
        function M.applyFont(index)
        	local f = M.FONTS[tonumber(index) or 1] or M.FONTS[1]
        	M.settings.fontIndex = index
        	pcall(function()
        		for _, obj in ipairs(M.__fontTargets or {}) do
        			if obj and obj.Parent then obj.Font = f.font end
        		end
        	end)
        	pcall(M.saveProfile)
        end
        function M.registerSizeTarget(obj, base)
        	M.__sizeTargets = M.__sizeTargets or {}
        	table.insert(M.__sizeTargets, { obj = obj, base = base or obj.TextSize })
        	M.applyHudScale(M.settings.hudScale or 1)
        end
        function M.applyHudScale(scale)
        	M.settings.hudScale = scale
        	pcall(function()
        		for _, it in ipairs(M.__sizeTargets or {}) do
        			if it.obj and it.obj.Parent then
        				it.obj.TextSize = math.clamp(math.floor(it.base * scale), 6, 30)
        			end
        		end
        	end)
        end
        function M.applyHudColor(i)
        	local palettes = {
        		{120, 255, 160}, {120, 200, 255}, {200, 150, 255},
        		{255, 140, 140}, {255, 215, 120}, {235, 235, 240},
        	}
        	local c = palettes[tonumber(i) or 1] or palettes[1]
        	M.settings.hudColor = i
        	pcall(function()
        		local col = Color3.fromRGB(c[1], c[2], c[3])
        		for _, t in ipairs(M.__fontTargets or {}) do
        			if t and t.Parent then t.TextColor3 = col end
        		end
        	end)
        end
        function M.registerFontTarget(obj)
        	M.__fontTargets = M.__fontTargets or {}
        	table.insert(M.__fontTargets, obj)
        	pcall(function()
        		local f = M.FONTS[tonumber(M.settings.fontIndex) or 1]
        		if f then obj.Font = f.font end
        	end)
        end
        M.backgroundImages = {}
        for _, v in ipairs(M.BG_LIST) do
        	table.insert(M.backgroundImages,
        		"https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/" .. v.file)
        end
        function M.getRandomBackground()
        	if not M.settings.randomBg then return "" end
        	if #M.backgroundImages == 0 then return "" end
        	return M.backgroundImages[math.random(1, #M.backgroundImages)]
        end
        M.mainWindow = nil
        M.rainbowTextConnection = nil
        M.borderRainbowConnection = nil
        M.isWindowOpen = false
        M.selectedTextColor = nil
        function M.applyBorderColor(color, rainbow)
	local mainFrame = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
	if not mainFrame then
		return
	end
	local stroke = mainFrame:FindFirstChild("MainBorder")
	if not stroke then
		return
	end
	local gradient = stroke:FindFirstChild("BorderGradient")
	if not gradient then
		return
	end
	stroke.Enabled = M.settings.borderEnabled
	if M.borderRainbowConnection then
		M.borderRainbowConnection:Disconnect()
		M.borderRainbowConnection = nil
	end
	if rainbow then
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("FF0000")),
			ColorSequenceKeypoint.new(0.16, Color3.fromHex("FFA500")),
			ColorSequenceKeypoint.new(0.33, Color3.fromHex("FFFF00")),
			ColorSequenceKeypoint.new(0.5, Color3.fromHex("00FF00")),
			ColorSequenceKeypoint.new(0.66, Color3.fromHex("0000FF")),
			ColorSequenceKeypoint.new(0.83, Color3.fromHex("4B0082")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("EE82EE")),
		})
		M.borderRainbowConnection = M.RunService.Heartbeat:Connect(function()
			local t = os.clock()
			if t - (M.borderRainbowLast or 0) < 0.05 then return end
			M.borderRainbowLast = t
			if gradient.Parent then
				gradient.Rotation = (gradient.Rotation + 1.5) % 360
			end
		end)
		M.settings.isBorderRainbow = true
		M.settings.borderColor = nil
	else
		local c = color or Color3.new(1, 1, 1)
		stroke.Color = c
		gradient.Color = ColorSequence.new(c)
		gradient.Rotation = 0
		M.settings.isBorderRainbow = false
		M.settings.borderColor = nil
	end
	M.saveSettings()
end
        function M.getPromptPosition(prompt)
	if not prompt or not prompt.Parent then
		return
	end
	local parent = prompt.Parent
	if parent:IsA("BasePart") then
		return parent.Position
	end
	if parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	if parent:IsA("Model") or parent:IsA("Folder") then
		local part = parent.PrimaryPart or parent:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.Position
		end
	end
end
        function M.findExecFn(name)
	local ok, fn = pcall(function() return getgenv and getgenv()[name] end)
	if ok and type(fn) == "function" then return fn end
	ok, fn = pcall(function() return _G and _G[name] end)
	if ok and type(fn) == "function" then return fn end
	ok, fn = pcall(function() return syn and syn[name] end)
	if ok and type(fn) == "function" then return fn end
	ok, fn = pcall(function() return type(name) == "string" and getfenv()[name] end)
	if ok and type(fn) == "function" then return fn end
	return nil
end
        function M.firePrompt(prompt)
	if not prompt or not prompt.Parent then
		return false
	end
	if prompt:IsA("ClickDetector") then
		local fired = false
		local fn = M.findExecFn("fireclickdetector")
		if not fn and type(fireclickdetector) == "function" then fn = fireclickdetector end
		if fn then
			pcall(function()
				fn(prompt)
				fired = true
			end)
			if not fired then
				pcall(function()
					fn(prompt, 0, "MouseClick")
					fired = true
				end)
			end
		end
		return fired
	end
	pcall(function()
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = math.max(tonumber(prompt.MaxActivationDistance) or 0, 200)
	end)
	local fired = false
	local fn = M.findExecFn("fireproximityprompt")
	if not fn and type(fireproximityprompt) == "function" then fn = fireproximityprompt end
	if fn then
		pcall(function()
			fn(prompt)
			fired = true
		end)
		if fired then return true end
	end
	-- 没有执行器函数时，直接模拟按住/松开，多试几次
	for i = 1, 3 do
		if not prompt.Parent then break end
		local began = pcall(function() prompt:InputHoldBegin() end)
		if began then
			fired = true
			task.wait(0.03)
			pcall(function() prompt:InputHoldEnd() end)
		else
			task.wait(0.02)
		end
	end
	return fired
end
        function M.targetAllowed(player, onlyPolice, onlyCivilian)
	if not player or player == M.LocalPlayer then
		return false
	end
	if onlyPolice then
		return player.Team and player.Team.Name == "Police"
	end
	if onlyCivilian then
		return player.Team and player.Team.Name == "Civilian"
	end
	return true
end
        function M.inCombat(player, enabled)
	if not enabled then
		return true
	end
	return player:GetAttribute("CombatMode") == true or player:GetAttribute("Pursuit") == true
end
        M.AimConfig = {
	enabled = false,
	prediction = false,
	teamCheck = false,
	wallCheck = false,
	showFov = false,
	showCrosshair = false,
	showTracer = false,
	friendCheck = false,
	onlyPolice = false,
	onlyCivilian = false,
	combatCheck = false,
	fov = 50,
	smoothness = 1,
	targetMode = "准心最近",
	targetPart = "头",
	color = "红色",
	fovThickness = 2,
	maxDistance = 800,
	ignoreDead = true,
	triggerMode = "始终",
	smartPart = false,
	smartPartDist = 120,
	stickiness = 0,
	switchDelay = 0,
	deadzone = 0,
	predictionScale = 15,
	centerOffX = 0,
	centerOffY = 0,
}
M.AimRuntime = { lastPlayer = nil, lastSwitchAt = 0 }
M.SilentAim = { enabled = false, part = "Head", hooked = false, hits = 0, lastTarget = nil }
function M.SilentAim.getTargetPos()
	local target = M.getBestAimTarget and M.getBestAimTarget()
	if not target then return nil end
	local part = target.part
	if not part or not part.Parent then return nil end
	M.SilentAim.lastTarget = target
	return part.Position
end
function M.SilentAim.install()
	if M.SilentAim.hooked then return true end
	local okAll = false
	pcall(function()
		local player = M.LocalPlayer
		local mouse = player:GetMouse()
		if not mouse then return end
		local mt = getrawmetatable and getrawmetatable(game)
		if not mt then return end
		local oldIndex = mt.__index
		if not oldIndex then return end
		setreadonly(mt, false)
		mt.__index = newcclosure(function(self, key)
			if self == mouse and M.SilentAim.enabled then
				local pos = M.SilentAim.getTargetPos()
				if pos then
					if key == "Hit" then
						M.SilentAim.hits = (M.SilentAim.hits or 0) + 1
						return CFrame.new(pos)
					elseif key == "Target" then
						local t = M.SilentAim.lastTarget
						return t and t.part or nil
					elseif key == "UnitRay" then
						local origin = M.Workspace.CurrentCamera.CFrame.Position
						return Ray.new(origin, (pos - origin).Unit * 1000)
					end
				end
			end
			return oldIndex(self, key)
		end)
		setreadonly(mt, true)
		okAll = true
	end)
	pcall(function()
		local cam = M.Workspace.CurrentCamera
		if not cam then return end
		local mt = getrawmetatable and getrawmetatable(cam)
		if not mt then return end
		local oldIndex = mt.__index
		if not oldIndex then return end
		setreadonly(mt, false)
		mt.__index = newcclosure(function(self, key)
			if self == cam and M.SilentAim.enabled and key == "ScreenPointToRay" then
				return function(_, x, y)
					local pos = M.SilentAim.getTargetPos()
					if pos then
						local origin = cam.CFrame.Position
						return Ray.new(origin, (pos - origin).Unit * 1000)
					end
					return oldIndex(self, key)(cam, x, y)
				end
			end
			return oldIndex(self, key)
		end)
		setreadonly(mt, true)
		okAll = true
	end)
	M.SilentAim.hooked = okAll
	return okAll
end
function M.SilentAim.setEnabled(on)
	if on and (M.settings and M.settings.blockHooks ~= false) then
		pcall(function()
			M.WindUI:Notify({
				Title = "静默自瞄已停用",
				Content = "hook 类功能会触发 Byfron 检测（BAC 系列封禁）。如需使用，请先在 UI设置 打开「允许 hook 类功能」。",
				Duration = 8,
			})
		end)
		return
	end
	M.SilentAim.enabled = on and true or false
	if M.SilentAim.enabled then
		local ok = M.SilentAim.install()
		pcall(function()
			M.WindUI:Notify({
				Title = "静默自瞄",
				Content = ok and "已注入（鼠标命中点被重定向）" or "当前执行器不支持 hook，静默模式不可用，请用普通自瞄",
				Duration = 5,
			})
		end)
	end
end
M.AimFOV = M.DrawingSafe.new("Circle")
M.AimFOV.Filled = false
M.AimFOV.NumSides = 64
        M.AimTracer = M.DrawingSafe.new("Line")
        M.AimCrosshair = {
	Top = M.DrawingSafe.new("Line"),
	Bottom = M.DrawingSafe.new("Line"),
	Left = M.DrawingSafe.new("Line"),
	Right = M.DrawingSafe.new("Line"),
	Center = M.DrawingSafe.new("Line")
}
for _, line in pairs(M.AimCrosshair) do
	line.Thickness = 2;
	line.Visible = false
end
        M.PartMap = {
	["头"] = {
		"Head"
	},
	["胸"] = {
		"UpperTorso",
		"Torso"
	},
	["左手"] = {
		"LeftHand",
		"Left Arm"
	},
	["右手"] = {
		"RightHand",
		"Right Arm"
	},
	["左腿"] = {
		"LeftFoot",
		"Left Leg"
	},
	["右腿"] = {
		"RightFoot",
		"Right Leg"
	}
}
        function M.aimTargetPart(char, partName)
	partName = partName or M.AimConfig.targetPart
	for _, name in ipairs(M.PartMap[partName] or {
		"Head"
	}) do
		local part = char:FindFirstChild(name)
		if part then
			return part
		end
	end
	return char:FindFirstChild("HumanoidRootPart")
end
        function M.aimVisible(part)
	if not M.AimConfig.wallCheck then
		return true
	end
	local camera = M.Workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {
		M.LocalPlayer.Character,
		camera
	}
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local hit = M.Workspace:Raycast(camera.CFrame.Position, part.Position - camera.CFrame.Position, params)
	return not hit or hit.Instance:IsDescendantOf(part.Parent)
end
        function M.aimScreenCenter(camera)
	camera = camera or M.Workspace.CurrentCamera
	if not camera then return Vector2.new(0, 0) end
	local vp = camera.ViewportSize
	local inset = Vector2.new(0, 0)
	pcall(function()
		local gs = game:GetService("GuiService")
		local it = gs:GetGuiInset()
		if typeof(it) == "Vector2" then inset = it end
	end)
	local cx = (vp.X + inset.X) / 2
	local cy = (vp.Y + inset.Y) / 2
	local cfg = M.AimConfig or {}
	cx = cx + (tonumber(cfg.centerOffX) or 0)
	cy = cy + (tonumber(cfg.centerOffY) or 0)
	return Vector2.new(cx, cy)
end
        function M.aimTriggerReady()
	local mode = M.AimConfig.triggerMode or "始终"
	if mode == "始终" or mode == "" then return true end
	local uis = M.UserInputService
	if not uis then return true end
	local ok, res = pcall(function()
		if mode == "按住 E" then
			return uis:IsKeyDown(Enum.KeyCode.E)
		elseif mode == "按住鼠标左键" then
			if uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return true end
			return uis:IsKeyDown(Enum.KeyCode.F)
		end
		return true
	end)
	return ok and res == true
end
        function M.getBestAimTarget()
	local camera = M.Workspace.CurrentCamera
	if not camera then return end
	if not M.aimTriggerReady() then return nil end
	local center = M.aimScreenCenter(camera)
	local myRoot
	do
		local _, _, r = M.GetCharacter(M.LocalPlayer)
		myRoot = r
	end
	local best, bestValue
	local candMap = {}
	for _, player in ipairs(M.Players:GetPlayers()) do
		if player ~= M.LocalPlayer and M.IsAlive(player) and M.targetAllowed(player, M.AimConfig.onlyPolice, M.AimConfig.onlyCivilian) and M.inCombat(player, M.AimConfig.combatCheck) then
			local skip = false
			if M.AimConfig.teamCheck and M.LocalPlayer.Team and player.Team == M.LocalPlayer.Team then skip = true end
			if not skip and M.AimConfig.friendCheck then
				local okF, friend = pcall(function()
					return M.LocalPlayer:IsFriendsWith(player.UserId)
				end)
				if okF and friend then skip = true end
			end
			if not skip then
				local char = player.Character
				local _, hum, root = M.GetCharacter(player)
				if char and hum and root then
					local partName = M.AimConfig.targetPart
					if M.AimConfig.smartPart then
						local cDist = (camera.CFrame.Position - root.Position).Magnitude
						if cDist > (tonumber(M.AimConfig.smartPartDist) or 120) then
							partName = "胸"
						else
							partName = "头"
						end
					end
					local part = M.aimTargetPart(char, partName)
					if part and M.aimVisible(part) then
						local tooFar = M.AimConfig.maxDistance and ((root.Position - part.Position).Magnitude > M.AimConfig.maxDistance)
						local isDead = M.AimConfig.ignoreDead and hum.Health <= 0
						if not tooFar and not isDead then
							local screen, onScreen = camera:WorldToViewportPoint(part.Position)
							if onScreen then
								local fov = (Vector2.new(screen.X, screen.Y) - center).Magnitude
								if fov <= M.AimConfig.fov then
									local score
									local mode = M.AimConfig.targetMode
									if mode == "距离最近" then
										score = myRoot and (myRoot.Position - root.Position).Magnitude or math.huge
									elseif mode == "血量最低" then
										score = hum.Health
									elseif mode == "威胁优先" then
										local d = myRoot and (myRoot.Position - root.Position).Magnitude or 0
										local hpRatio = (hum.MaxHealth > 0) and (hum.Health / hum.MaxHealth) or 1
										score = fov * 0.6 + d * 0.08 + hpRatio * 25
									else
										score = fov
									end
									local stick = tonumber(M.AimConfig.stickiness) or 0
									if stick > 0 and M.AimRuntime and M.AimRuntime.lastPlayer == player then
										score = score * (1 - math.clamp(stick / 10, 0, 0.9) * 0.8)
									end
									local cand = { player = player, part = part, screen = screen, fov = fov }
									candMap[player] = cand
									if not bestValue or score < bestValue then
										bestValue = score
										best = cand
									end
								end
							end
						end
					end
				end
			end
		end
	end
	local rt = M.AimRuntime or {}
	local sd = tonumber(M.AimConfig.switchDelay) or 0
	if best and sd > 0 and rt.lastPlayer and rt.lastPlayer ~= best.player and candMap[rt.lastPlayer] then
		if (os.clock() - (rt.lastSwitchAt or 0)) < sd then
			best = candMap[rt.lastPlayer]
		end
	end
	if best then
		M.AimRuntime = M.AimRuntime or {}
		if M.AimRuntime.lastPlayer ~= best.player then
			M.AimRuntime.lastSwitchAt = os.clock()
		end
		M.AimRuntime.lastPlayer = best.player
	end
	return best
end
M.RunService.RenderStepped:Connect(function(dt)
	if not M.AimConfig.enabled and not M.AimConfig.showFov and not M.AimConfig.showCrosshair and not M.AimConfig.showTracer then
		if M.AimFOV.Visible then M.AimFOV.Visible = false end
		if M.AimTracer.Visible then M.AimTracer.Visible = false end
		return
	end
	local camera = M.Workspace.CurrentCamera
	if not camera then
		return
	end
	local center = M.aimScreenCenter(camera)
	local color = M.GetColor(M.AimConfig.color)
	M.AimFOV.Position = center
	M.AimFOV.Radius = M.AimConfig.fov
	M.AimFOV.Thickness = M.AimConfig.fovThickness
	M.AimFOV.Color = color
	M.AimFOV.Visible = M.AimConfig.enabled and M.AimConfig.showFov
	local gap, size = 5, 15
	M.AimCrosshair.Top.From = Vector2.new(center.X, center.Y - gap)
	M.AimCrosshair.Top.To = Vector2.new(center.X, center.Y - gap - size)
	M.AimCrosshair.Bottom.From = Vector2.new(center.X, center.Y + gap)
	M.AimCrosshair.Bottom.To = Vector2.new(center.X, center.Y + gap + size)
	M.AimCrosshair.Left.From = Vector2.new(center.X - gap, center.Y)
	M.AimCrosshair.Left.To = Vector2.new(center.X - gap - size, center.Y)
	M.AimCrosshair.Right.From = Vector2.new(center.X + gap, center.Y)
	M.AimCrosshair.Right.To = Vector2.new(center.X + gap + size, center.Y)
	M.AimCrosshair.Center.From = Vector2.new(center.X - 2, center.Y)
	M.AimCrosshair.Center.To = Vector2.new(center.X + 2, center.Y)
	for _, line in pairs(M.AimCrosshair) do
		line.Color = color
		line.Visible = M.AimConfig.showCrosshair
	end
	M.AimTracer.Visible = false
	if M.AimConfig.enabled and M.aimTriggerReady() then
		local target = M.getBestAimTarget()
		if target then
			if M.AimConfig.showTracer then
				M.AimTracer.From = center
				M.AimTracer.To = Vector2.new(target.screen.X, target.screen.Y)
				M.AimTracer.Color = color
				M.AimTracer.Thickness = 2
				M.AimTracer.Transparency = 0.5
				M.AimTracer.Visible = true
			end
			local targetPos = target.part.Position
			if M.AimConfig.prediction then
				targetPos = targetPos + target.part.AssemblyLinearVelocity * dt * ((tonumber(M.AimConfig.predictionScale) or 15) / 10)
			end
			local aimScreenDist = (Vector2.new(target.screen.X, target.screen.Y) - center).Magnitude
			local aimDeadzone = tonumber(M.AimConfig.deadzone) or 0
			if aimDeadzone <= 0 or aimScreenDist > aimDeadzone then
				local targetCF = CFrame.new(camera.CFrame.Position, targetPos)
				camera.CFrame = M.AimConfig.smoothness >= 1 and targetCF or camera.CFrame:Lerp(targetCF, M.AimConfig.smoothness)
				if M.AimConfig.faceTarget ~= false then
					pcall(function()
						local _, hum, root = M.GetCharacter(M.LocalPlayer)
						if not root or not hum then return end
						hum.AutoRotate = false
						local flat = Vector3.new(targetPos.X, root.Position.Y, targetPos.Z)
						if (flat - root.Position).Magnitude > 0.1 then
							local want = CFrame.lookAt(root.Position, flat)
							root.CFrame = M.AimConfig.smoothness >= 1 and want or root.CFrame:Lerp(want, M.AimConfig.smoothness)
						end
					end)
				end
			end
		end
	end
end)
        M.HitboxConfig = {
	active = false,
	size = 10,
	transparency = 0.7,
	teamCheck = false,
	color = "红色",
	material = "Neon",
	rainbow = false,
	checkCorpses = false,
	outline = false,
	collision = false,
	glow = false,
	pulse = false,
	affectNPC = false,
}
        M.hitboxOriginal = {}
        function M.resetHitbox(char)
	if not char then return end
	local parts = M.hitboxParts and M.hitboxParts[char]
	if parts then
		for p, orig in pairs(parts) do
			pcall(function()
				if p.Parent then
					p.Size = orig.Size
					p.CanCollide = orig.CanCollide
					p.Transparency = orig.Transparency
					p.Massless = orig.Massless
				end
			end)
		end
		M.hitboxParts[char] = nil
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if root and M.hitboxOriginal[root] then
		local o = M.hitboxOriginal[root]
		pcall(function()
			root.Size = o.Size
			root.Transparency = o.Transparency
			root.Material = o.Material
			root.CanCollide = o.CanCollide
			root.Color = o.Color
		end)
		M.hitboxOriginal[root] = nil
	end
	local hl = root and root:FindFirstChild("AioveHitboxGlow")
	if hl then pcall(function() hl:Destroy() end) end
	local light = root and root:FindFirstChild("AioveHitboxLight")
	if light then pcall(function() light:Destroy() end) end
end
        function M.refreshHitboxes()
	for _, pl in ipairs(M.Players:GetPlayers()) do
		if pl ~= M.LocalPlayer and pl.Character then
			if M.HitboxConfig.teamCheck and M.LocalPlayer.Team and pl.Team == M.LocalPlayer.Team then
				M.resetHitbox(pl.Character)
			else
				M.applyHitbox(pl.Character)
			end
		end
	end
end
        function M.applyHitbox(char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if not M.hitboxOriginal[root] then
		M.hitboxOriginal[root] = {
			Size = root.Size,
			Transparency = root.Transparency,
			Material = root.Material,
			CanCollide = root.CanCollide,
			Color = root.Color
		}
	end
	if not M.HitboxConfig.active then
		M.resetHitbox(char);
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if M.HitboxConfig.checkCorpses and hum and hum.Health <= 0 then
		M.resetHitbox(char);
		return
	end
	local size = M.HitboxConfig.size
	if M.HitboxConfig.pulse then
		size = size * (math.sin(tick() * 2) * 0.2 + 1)
	end
	M.hitboxOriginal = M.hitboxOriginal or {}
	M.hitboxParts = M.hitboxParts or {}
	local parts = M.hitboxParts[char]
	if not parts then
		parts = {}
		for _, p in ipairs(char:GetChildren()) do
			if p:IsA("BasePart") then
				parts[p] = { Size = p.Size, CanCollide = p.CanCollide, Transparency = p.Transparency, Massless = p.Massless }
			end
		end
		M.hitboxParts[char] = parts
	end
	for p, orig in pairs(parts) do
		if p.Parent then
			pcall(function()
				p.Size = Vector3.new(size, size, size)
				p.Massless = true
				p.Transparency = M.HitboxConfig.transparency
			end)
		end
	end
	root.Size = Vector3.new(size, size, size)
	root.Transparency = M.HitboxConfig.transparency
	root.Material = Enum.Material[M.HitboxConfig.material] or Enum.Material.Neon
	root.CanCollide = M.HitboxConfig.collision
	root.Color = M.HitboxConfig.rainbow and M.GetRainbowColor(5) or M.GetColor(M.HitboxConfig.color)
	if M.HitboxConfig.outline then
		local hl = root:FindFirstChild("AioveHitboxGlow") or Instance.new("Highlight")
		hl.Name = "AioveHitboxGlow"
		hl.FillTransparency = 1
		hl.OutlineColor = root.Color
		hl.OutlineTransparency = M.HitboxConfig.transparency
		hl.Parent = root
	else
		local hl = root:FindFirstChild("AioveHitboxGlow")
		if hl then
			hl:Destroy()
		end
	end
	if M.HitboxConfig.glow then
		local light = root:FindFirstChild("AioveHitboxLight") or Instance.new("PointLight")
		light.Name = "AioveHitboxLight"
		light.Brightness = 5
		light.Range = 15
		light.Color = root.Color
		light.Parent = root
	else
		local light = root:FindFirstChild("AioveHitboxLight")
		if light then
			light:Destroy()
		end
	end
end
M.RunService.Heartbeat:Connect(function()
	if not M.HitboxConfig.active and not M.HitboxConfig.affectNPC then return end
	for _, player in ipairs(M.Players:GetPlayers()) do
		if player ~= M.LocalPlayer and player.Character then
			if M.HitboxConfig.teamCheck and M.LocalPlayer.Team and player.Team == M.LocalPlayer.Team then
				M.resetHitbox(player.Character)
			else
				M.applyHitbox(player.Character)
			end
		end
	end
	if M.HitboxConfig.affectNPC then
		for _, obj in ipairs(M.Workspace:GetDescendants()) do
			if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") and not M.Players:GetPlayerFromCharacter(obj) then
				M.applyHitbox(obj)
			end
		end
	end
end)
        M.ESP = {
	enabled = false,
	name = true,
	distance = true,
	health = true,
	highlight = true,
	teamColor = true,
	showTeam = true,
	tracer = false,
	tracerOrigin = "屏幕底部",
	showFugitive = true,
	selectedTeams = {},
	box = false,
	onlyAlive = true,
	outline = true,
	fill = false,
	color = "绿色",
	visibleOnly = false,
	onlyEnemies = false,
	trackers = {},
}
        M.TeamNames = {
	Chef = "厨师", Civilian = "平民", Delivery = "配送员", Farmer = "农民", Fire = "消防员",
	Police = "警察", Medical = "医护人员", Prisoner = "囚犯", ["Road Service"] = "道路服务", Transit = "交通"
}
        M.TeamColors = {
	Chef = Color3.fromRGB(255, 200, 0), Civilian = Color3.fromRGB(100, 200, 255), Delivery = Color3.fromRGB(255, 150, 50),
	Farmer = Color3.fromRGB(50, 200, 50), Fire = Color3.fromRGB(255, 50, 50), Police = Color3.fromRGB(50, 100, 255),
	Medical = Color3.fromRGB(255, 50, 255), Prisoner = Color3.fromRGB(255, 150, 150), ["Road Service"] = Color3.fromRGB(255, 255, 100), Transit = Color3.fromRGB(100, 255, 255)
}
        function M.getPlayerFaction(player)
	if not player then return "未知", "未知", nil end
	local team = player.Team
	local raw = team and team.Name or nil
	local teamColor = nil
	pcall(function()
		if team and team.TeamColor then teamColor = team.TeamColor.Color end
		if not teamColor and player.TeamColor then teamColor = player.TeamColor.Color end
	end)
	if (not raw or raw == "") then
		local attrs = {"Team", "TeamName", "Role", "Job", "Faction", "Occupation", "Class"}
		local char = player.Character
		for _, k in ipairs(attrs) do
			local v = player:GetAttribute(k)
			if v == nil and char then v = char:GetAttribute(k) end
			if v ~= nil and tostring(v) ~= "" then raw = tostring(v); break end
		end
	end
	if not raw or raw == "" then return "未知", "未知", teamColor end
	local key = tostring(raw)
	local name = M.TeamNames[key] or key
	return name, key, teamColor
end
        function M.getMapName()
	local w = M.Workspace or workspace
	local rs = game:GetService("ReplicatedStorage")
	local lighting = game:GetService("Lighting")
	local keys = {"MapName", "CurrentMap", "Map", "StageName", "地图名称"}
	for _, obj in ipairs({game, w, lighting, rs}) do
		for _, k in ipairs(keys) do
			local ok, v = pcall(function() return obj:GetAttribute(k) end)
			if ok and v ~= nil and tostring(v) ~= "" then return tostring(v) end
		end
	end
	for _, obj in ipairs({w, rs, lighting}) do
		for _, k in ipairs({"MapName", "CurrentMap", "StageName", "地图名称"}) do
			local v = obj:FindFirstChild(k)
			if v and v:IsA("StringValue") and v.Value ~= "" then return tostring(v.Value) end
		end
	end
	local gn = game.Name
	if gn and gn ~= "" then return tostring(gn) end
	return "未知地图"
end
        function M.isFugitive(player)
	return player.Team and player.Team.Name == "Civilian" and (player:GetAttribute("CombatMode") or player:GetAttribute("Pursuit"))
end
        function M.espAllowed(player)
	if not (M.ESP.enabled and player ~= M.LocalPlayer) then return false end
	local char, hum, root = M.GetPlayerRig(player)
	if not char or not root then return false end
	do
		local blocked = false
		pcall(function()
			if M.Ext and M.Ext.isWhite then
				if M.Ext.isWhite(player.Name) or M.Ext.isWhite(player.DisplayName) then
					blocked = true
				end
			end
		end)
		if blocked then return false end
	end
	if M.ESP.onlyAlive and hum and hum.Health <= 0 then return false end
	if M.ESP.onlyEnemies and player.Team and M.LocalPlayer.Team and player.Team == M.LocalPlayer.Team then
		return false
	end
	if M.ESP.visibleOnly then
		local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
		local camera = M.Workspace.CurrentCamera
		if myRoot and root and camera then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local ignore = { M.LocalPlayer.Character }
			pcall(function()
				for _, pl in ipairs(M.Players:GetPlayers()) do
					if pl.Character then table.insert(ignore, pl.Character) end
				end
			end)
			pcall(function()
				local cam = M.Workspace.CurrentCamera
				if cam then table.insert(ignore, cam) end
			end)
			params.FilterDescendantsInstances = ignore
			params.IgnoreWater = true
			local hit = M.Workspace:Raycast(camera.CFrame.Position, root.Position - camera.CFrame.Position, params)
			if hit and not (player.Character and hit.Instance:IsDescendantOf(player.Character)) and not hit.Instance:IsDescendantOf(char) then
				return false
			end
		end
	end
	local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
	local limit = tonumber(M.ESP.maxDistance) or 0
	if limit > 0 and myRoot and (myRoot.Position - root.Position).Magnitude > limit then return false end
	return true
end
        function M.removeESP(player)
	local t = M.ESP.trackers[player]
	if not t then return end
	if t.connections then for _, c in ipairs(t.connections) do pcall(function() c:Disconnect() end) end end
	if t.bill then pcall(function() t.bill:Destroy() end) end
	if t.highlight then pcall(function() t.highlight:Destroy() end) end
	if t.box then pcall(function() t.box:Destroy() end) end
	if t.boxPart then pcall(function() t.boxPart:Destroy() end) end
	if t.selBox then pcall(function() t.selBox:Destroy() end) end
	if t.tracer then pcall(function() t.tracer:Remove() end) end
	M.ESP.trackers[player] = nil
end
function M.retargetESP(player)
	local t = M.ESP.trackers[player]
	if not t then return false end
	local char, hum, root = M.GetPlayerRig(player)
	if not char or not root then return false end
	if t.bill then
		pcall(function() t.bill.Adornee = root end)
	end
	if t.highlight then
		pcall(function()
			if t.highlight.Parent == nil then
				local pg = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
				if pg then t.highlight.Parent = pg end
			end
			t.highlight.Adornee = char
		end)
	end
	if t.box and t.box:IsA("SelectionBox") then
		pcall(function() t.box.Adornee = char end)
	end
	return true
end
function M.scheduleESPSync(player, delay)
	M.__espSync = M.__espSync or {}
	local token = (M.__espSync[player] or 0) + 1
	M.__espSync[player] = token
	task.delay(delay or 0.12, function()
		if M.__espSync[player] ~= token then return end
		M.__espSync[player] = nil
		if not (M.ESP and M.ESP.enabled) then return end
		if M.ESP.trackers[player] then
			pcall(M.retargetESP, player)
		elseif M.espAllowed(player) then
			pcall(M.createESP, player)
		end
	end)
end
function M.readLog(name, maxLines)
	local txt = ""
	pcall(function()
		if type(readfile) == "function" then txt = readfile(name) or "" end
	end)
	if txt == "" then return "" end
	local lines = {}
	for line in (txt .. "\n"):gmatch("(.-)\n") do table.insert(lines, line) end
	local n = #lines
	maxLines = maxLines or 200
	if n > maxLines then
		local cut = {}
		for i = n - maxLines + 1, n do table.insert(cut, lines[i]) end
		lines = cut
	end
	return table.concat(lines, "\n")
end
function M.showLogViewer(titleText, bodyText)
	pcall(function()
		if M.LogGui then M.LogGui:Destroy(); M.LogGui = nil end
		local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
		if not parent then return end
		local gui = Instance.new("ScreenGui")
		gui.Name = M.randName("LogViewer_")
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 1000
		gui.IgnoreGuiInset = true
		gui.Parent = parent
		M.LogGui = gui

		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(0.94, 0, 0.74, 0)
		frame.Position = UDim2.new(0.03, 0, 0.13, 0)
		frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
		frame.BackgroundTransparency = 0.05
		frame.BorderSizePixel = 0
		frame.Active = false
		frame.Parent = gui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

		local head = Instance.new("TextLabel")
		head.Size = UDim2.new(1, -44, 0, 28)
		head.Position = UDim2.fromOffset(10, 4)
		head.BackgroundTransparency = 1
		head.Font = Enum.Font.GothamBold
		head.TextSize = 13
		head.TextColor3 = Color3.fromRGB(120, 255, 160)
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.Text = titleText or "日志"
		head.Parent = frame

		local close = Instance.new("TextButton")
		close.Size = UDim2.fromOffset(30, 26)
		close.Position = UDim2.new(1, -36, 0, 3)
		close.BackgroundColor3 = Color3.fromRGB(46, 52, 66)
		close.BackgroundTransparency = 0.3
		close.BorderSizePixel = 0
		close.Font = Enum.Font.GothamBold
		close.TextSize = 13
		close.TextColor3 = Color3.fromRGB(230, 230, 235)
		close.Text = "X"
		close.Parent = frame
		Instance.new("UICorner", close).CornerRadius = UDim.new(1, 0)
		close.MouseButton1Click:Connect(function() gui:Destroy() end)

		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, -16, 1, -80)
		scroll.Position = UDim2.fromOffset(8, 34)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 6
		scroll.ScrollBarImageColor3 = Color3.fromRGB(120, 255, 160)
		scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ScrollingEnabled = true
		scroll.ClipsDescendants = true
		scroll.Selectable = false
		scroll.Parent = frame

		local body = Instance.new("TextLabel")
		body.Size = UDim2.new(1, -10, 0, 0)
		body.AutomaticSize = Enum.AutomaticSize.None
		body.BackgroundTransparency = 1
		body.Font = Enum.Font.Code
		body.TextSize = 12
		body.TextWrapped = true
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.TextColor3 = Color3.fromRGB(220, 226, 236)
		body.RichText = true
		local plain = (bodyText == "" and "（暂无记录）" or tostring(bodyText or ""))
		body.Text = (M.colorizeLogText and M.colorizeLogText(plain)) or plain
		body.Parent = scroll

		local TextSvc = game:GetService("TextService")
		local function relayout()
			local w = math.max(scroll.AbsoluteSize.X - 16, 40)
			local h = 0
			local ok, res = pcall(function()
				return TextSvc:GetTextSize(plain, 12, Enum.Font.Code, Vector2.new(w, 100000))
			end)
			if ok and res then h = math.ceil(res.Y) + 12 end
			if h < 20 then
				local _, cnt = string.gsub(plain, "\n", "\n")
				h = (cnt + 1) * 16 + 12
			end
			body.Size = UDim2.new(1, -10, 0, h)
			scroll.CanvasSize = UDim2.new(0, 0, 0, h + 16)
			scroll.CanvasPosition = Vector2.new(0, 0)
		end
		relayout()
		scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)

		local hint = Instance.new("TextLabel")
		hint.Size = UDim2.new(1, -120, 0, 30)
		hint.Position = UDim2.new(0, 10, 1, -40)
		hint.BackgroundTransparency = 1
		hint.Font = Enum.Font.Gotham
		hint.TextSize = 11
		hint.TextColor3 = Color3.fromRGB(150, 160, 175)
		hint.TextXAlignment = Enum.TextXAlignment.Left
		hint.Text = "上下滑动查看全部（" .. tostring(#plain) .. " 字符）"
		hint.Parent = frame

		local function addScrollBtn(txt, x, dir)
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(38, 32)
			b.Position = UDim2.new(1, x, 1, -41)
			b.BackgroundColor3 = Color3.fromRGB(46, 52, 66)
			b.BackgroundTransparency = 0.15
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamBold
			b.TextSize = 15
			b.TextColor3 = Color3.fromRGB(230, 230, 235)
			b.Text = txt
			b.Parent = frame
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
			b.MouseButton1Click:Connect(function()
				local maxY = math.max(scroll.CanvasSize.Y.Offset - scroll.AbsoluteSize.Y, 0)
				local step = math.max(scroll.AbsoluteSize.Y * 0.7, 60)
				local t = scroll.CanvasPosition.Y + dir * step
				if t < 0 then t = 0 elseif t > maxY then t = maxY end
				scroll.CanvasPosition = Vector2.new(0, t)
			end)
		end
		addScrollBtn("▲", -100, -1)
		addScrollBtn("▼", -56, 1)
	end)
end
M.Spec = { enabled = false, target = nil, conn = nil, oldType = nil, oldSubject = nil }
function M.startSpectate(player)
	M.stopSpectate()
	local cam = workspace.CurrentCamera
	if not cam or not player then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	M.Spec.enabled = true
	M.Spec.target = player
	pcall(function()
		M.Spec.oldType = cam.CameraType
		M.Spec.oldSubject = cam.CameraSubject
	end)
	cam.CameraType = Enum.CameraType.Scriptable
	M.Spec.conn = M.RunService.RenderStepped:Connect(function()
		if not M.Spec.enabled then return end
		local p = M.Spec.target
		local c = p and p.Character
		local h = c and c:FindFirstChild("Head")
		if not h then
			M.stopSpectate()
			return
		end
		pcall(function()
			cam.CFrame = h.CFrame * CFrame.new(0, 0.1, 0.6) * CFrame.Angles(0, math.pi, 0)
		end)
	end)
end
function M.stopSpectate()
	M.Spec.enabled = false
	M.Spec.target = nil
	if M.Spec.conn then pcall(function() M.Spec.conn:Disconnect() end); M.Spec.conn = nil end
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = M.Spec.oldType or Enum.CameraType.Custom
			if M.Spec.oldSubject then cam.CameraSubject = M.Spec.oldSubject end
		end
	end)
end
M.Quality = { off = false, saved = nil }
function M.lowQuality(on)
	if on then
		if M.Quality.off then return end
		M.Quality.off = true
		M.Quality.saved = {}
		local n = 0
		pcall(function()
			for _, v in ipairs(workspace:GetDescendants()) do
				if v:IsA("BasePart") then
					table.insert(M.Quality.saved, { part = v, mat = v.Material })
					pcall(function() v.Material = Enum.Material.Plastic end)
					n = n + 1
					if n >= 8000 then break end
				end
			end
		end)
		pcall(function()
			local L = game:GetService("Lighting")
			M.Quality.lighting = { shadows = L.GlobalShadows, tech = L.Technology }
			L.GlobalShadows = false
		end)
	else
		M.Quality.off = false
		pcall(function()
			for _, it in ipairs(M.Quality.saved or {}) do
				pcall(function() if it.part and it.part.Parent then it.part.Material = it.mat end end)
			end
		end)
		M.Quality.saved = {}
		pcall(function()
			local L = game:GetService("Lighting")
			if M.Quality.lighting then L.GlobalShadows = M.Quality.lighting.shadows end
		end)
	end
end
M.MiniMap = { gui = nil, conn = nil, shown = false, dots = {}, range = 300 }
M.Radar = M.MiniMap
function M.minimapStart()
	if M.MiniMap.shown and M.MiniMap.gui then return end
	M.minimapStop()
	local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
	if not parent then return end
	local size = 150
	local RANGE = M.MiniMap.range or 300
	local gui = Instance.new("ScreenGui")
	gui.Name = M.randName("AioveRadar_")
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999
	gui.IgnoreGuiInset = true
	gui.Parent = parent
	M.MiniMap.gui = gui
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(size, size)
	frame.Position = UDim2.new(1, -size - 14, 1, -size - 90)
	frame.BackgroundColor3 = Color3.fromRGB(10, 16, 22)
	frame.BackgroundTransparency = 0.28
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(90, 255, 170)
	stroke.Thickness = 1.4
	stroke.Transparency = 0.25
	stroke.Parent = frame
	local me = Instance.new("Frame")
	me.Size = UDim2.fromOffset(8, 8)
	me.AnchorPoint = Vector2.new(0.5, 0.5)
	me.Position = UDim2.fromScale(0.5, 0.5)
	me.BackgroundColor3 = Color3.fromRGB(90, 255, 170)
	me.BorderSizePixel = 0
	me.Parent = frame
	Instance.new("UICorner", me).CornerRadius = UDim.new(1, 0)
	local north = Instance.new("TextLabel")
	north.Size = UDim2.fromOffset(24, 18)
	north.AnchorPoint = Vector2.new(0.5, 0)
	north.Position = UDim2.new(0.5, 0, 0, 2)
	north.BackgroundTransparency = 1
	north.Text = "N"
	north.TextColor3 = Color3.fromRGB(180, 255, 210)
	north.TextSize = 12
	north.Font = Enum.Font.GothamBold
	north.Parent = frame
	local info = Instance.new("TextLabel")
	info.Size = UDim2.new(1, 0, 0, 16)
	info.AnchorPoint = Vector2.new(0.5, 1)
	info.Position = UDim2.new(0.5, 0, 1, -2)
	info.BackgroundTransparency = 1
	info.Text = "雷达 " .. tostring(RANGE)
	info.TextColor3 = Color3.fromRGB(160, 230, 190)
	info.TextSize = 11
	info.Font = Enum.Font.Gotham
	info.Parent = frame
	local dots = {}
	M.MiniMap.dots = dots
	local function place(key, worldPos, color)
		local rel = worldPos - M.MiniMap.center
		if rel.Magnitude > RANGE then
			local d = dots[key]
			if d then d.Visible = false end
			return
		end
		local d = dots[key]
		if not d or not d.Parent then
			d = Instance.new("Frame")
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.BorderSizePixel = 0
			d.Parent = frame
			Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
			dots[key] = d
		end
		local cam = workspace.CurrentCamera
		local right = cam and cam.CFrame.RightVector or Vector3.new(1, 0, 0)
		local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
		local dx = rel:Dot(right)
		local dz = rel:Dot(look)
		local px = math.clamp(0.5 + (dx / RANGE) * 0.5, 0.06, 0.94)
		local py = math.clamp(0.5 - (dz / RANGE) * 0.5, 0.06, 0.94)
		d.Position = UDim2.fromScale(px, py)
		d.BackgroundColor3 = color
		d.Size = UDim2.fromOffset(key == M.LocalPlayer and 6 or 5, key == M.LocalPlayer and 6 or 5)
		d.Visible = true
	end
	M.MiniMap.shown = true
	M.MiniMap.conn = task.spawn(function()
		while M.MiniMap.shown and M.MiniMap.gui do
			local ok = pcall(function()
				local _, _, root = M.GetPlayerRig(M.LocalPlayer)
				if root then M.MiniMap.center = root.Position end
				if not M.MiniMap.center then return end
				local active = {}
				for _, pl in ipairs(M.Players:GetPlayers()) do
					if pl ~= M.LocalPlayer then
						local _, _, hrp = M.GetPlayerRig(pl)
						if hrp then
							local c = Color3.fromRGB(255, 90, 90)
							pcall(function() if pl.Team and pl.Team.TeamColor then c = pl.Team.TeamColor.Color end end)
							place(pl, hrp.Position, c)
							active[pl] = true
						end
					end
				end
				if M.NpcESP and M.NpcESP.models then
					for m in pairs(M.NpcESP.models) do
						if m.Parent then
							local part = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
							if part then place(m, part.Position, Color3.fromRGB(255, 170, 50)); active[m] = true end
						end
					end
				end
				for k, d in pairs(dots) do if not active[k] and d.Parent then d.Visible = false end end
			end)
			task.wait(0.2)
		end
	end)
end
function M.minimapStop()
	M.MiniMap.shown = false
	if M.MiniMap.conn then pcall(task.cancel, M.MiniMap.conn); M.MiniMap.conn = nil end
	if M.MiniMap.gui then pcall(function() M.MiniMap.gui:Destroy() end); M.MiniMap.gui = nil end
	M.MiniMap.dots = {}
end
M.radarStart = M.minimapStart
M.radarStop = M.minimapStop
function M.dumpGameScripts()
	local dir = "AioveDump"
	pcall(function() if type(isfolder) == "function" and not isfolder(dir) then makefolder(dir) end end)
	local n, fail = 0, 0
	pcall(function()
		for _, v in ipairs(game:GetDescendants()) do
			if v:IsA("LocalScript") or v:IsA("ModuleScript") or v:IsA("Script") then
				local ok, src = pcall(function() return v.Source end)
				if ok and type(src) == "string" and #src > 0 then
					local fname = dir .. "/" .. tostring(n) .. "_" .. v.Name:gsub("[^%w_]", "_") .. ".lua"
					n = n + 1
				else
					fail = fail + 1
				end
			end
		end
	end)
	return n, fail
end
M.binds = M.binds or {}
function M.bindKey(action, code)
	M.binds[action] = code
	pcall(M.saveProfile)
end
function M.startBinds()
	if M.__bindsStarted then return end
	M.__bindsStarted = true
	local UIS = game:GetService("UserInputService")
	UIS.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		local code = input.KeyCode
		if not code then return end
		for action, bound in pairs(M.binds or {}) do
			if bound == code then
				pcall(function()
					if action == "飞行" then
						M.PlayerConfig.flyEnabled = not M.PlayerConfig.flyEnabled
						if M.PlayerConfig.flyEnabled then M.startPlayerFly() else M.stopPlayerFly() end
					elseif action == "透视" then
						M.ESP.enabled = not M.ESP.enabled
						if M.ESP.enabled then M.refreshESP() else
							for p in pairs(M.ESP.trackers or {}) do M.removeESP(p) end
							M.ESP.trackers = {}
						end
					elseif action == "穿墙" then
						M.PlayerConfig.noclip = not M.PlayerConfig.noclip
						if M.PlayerConfig.noclip then M.startNoclip() else M.stopNoclip() end
					elseif action == "悬浮窗" then
						M.UniPanel = M.UniPanel or {}
						M.UniPanel.shown = not M.UniPanel.shown
						if M.UniPanel.shown then M.createUniPanel() else M.destroyUniPanel() end
					end
				end)
			end
		end
	end)
end
function M.setEspColor(r, g, b)
	M.ESP.customColor = Color3.fromRGB(r, g, b)
	M.ESP.teamColor = false
end
M.AutoTap = { on = false, patterns = {}, conns = {}, seen = {}, hit = {} }
local function vimTap(x, y)
	local VIM = game:GetService("VirtualInputManager")
	local ok = pcall(function()
		VIM:SendTouchEvent(0, Vector2.new(x, y), true, game)
		task.wait(0.04)
		VIM:SendTouchEvent(0, Vector2.new(x, y), false, game)
	end)
	if ok then return true end
	ok = pcall(function()
		VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
		task.wait(0.04)
		VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
	end)
	if ok then return true end
	pcall(function() if type(mouse1click) == "function" then mouse1click(x, y) end end)
	return false
end
M.FullBright = { on = false, saved = nil, conn = nil }
function M.fullBrightSet(on)
	local L = game:GetService("Lighting")
	if on then
		if not M.FullBright.saved then
			local saved = {}
			for _, k in ipairs({"Ambient","OutdoorAmbient","Brightness","ExposureCompensation","ClockTime","TimeOfDay","GlobalShadows","FogStart","FogEnd","FogColor","EnvironmentDiffuseScale","EnvironmentSpecularScale"}) do
				pcall(function() saved[k] = L[k] end)
			end
			M.FullBright.saved = saved
		end
		M.FullBright.on = true
		local function apply()
			pcall(function()
				L.Ambient = Color3.fromRGB(220, 240, 220)
				L.OutdoorAmbient = Color3.fromRGB(220, 240, 220)
				L.Brightness = 3
				L.ExposureCompensation = 1.5
				L.GlobalShadows = false
				L.FogStart = 0
				L.FogEnd = 100000
				L.TimeOfDay = "14:00:00"
				L.EnvironmentDiffuseScale = 1
				L.EnvironmentSpecularScale = 1
			end)
			local cc = L:FindFirstChild("AioveFullBrightCC")
			if not cc then
				cc = Instance.new("ColorCorrectionEffect")
				cc.Name = "AioveFullBrightCC"
				cc.Brightness = 0.12
				cc.Contrast = 0.05
				cc.Saturation = 0.08
				cc.Parent = L
			end
		end
		apply()
		if not M.FullBright.conn then
			M.FullBright.conn = task.spawn(function()
				while M.FullBright.on do task.wait(1); if M.FullBright.on then apply() end end
				M.FullBright.conn = nil
			end)
		end
	else
		M.FullBright.on = false
		if M.FullBright.saved then
			for k, v in pairs(M.FullBright.saved) do pcall(function() L[k] = v end) end
		end
		local cc = L:FindFirstChild("AioveFullBrightCC")
		if cc then pcall(function() cc:Destroy() end) end
		M.FullBright.saved = nil
		M.FullBright.conn = nil
	end
end
M.ItemSearch = { on = false, keyword = "", markers = {}, conn = nil, count = 0 }
function M.itemSearchStop()
	M.ItemSearch.on = false
	if M.ItemSearch.conn then pcall(task.cancel, M.ItemSearch.conn); M.ItemSearch.conn = nil end
	for _, data in pairs(M.ItemSearch.markers or {}) do
		pcall(function() if data.hl then data.hl:Destroy() end end)
		pcall(function() if data.bb then data.bb:Destroy() end end)
	end
	M.ItemSearch.markers = {}
	M.ItemSearch.count = 0
end
function M.itemSearchStart(keyword)
	M.itemSearchStop()
	keyword = tostring(keyword or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if keyword == "" then
		pcall(function() M.WindUI:Notify({Title="物品搜索", Content="先输入物品名称关键词", Duration=3}) end)
		return
	end
	M.ItemSearch.keyword = keyword
	M.ItemSearch.on = true
	local lower = string.lower(keyword)
	local localChar = M.LocalPlayer and M.LocalPlayer.Character
	local seen, n, limit = {}, 0, 80
	for _, d in ipairs(workspace:GetDescendants()) do
		if n >= limit then break end
		if d:IsA("BasePart") then
			local skip = false
			if localChar and d:IsDescendantOf(localChar) then skip = true end
			local model = d:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then skip = true end
			if not skip then
				local partHit = string.find(string.lower(d.Name), lower, 1, true)
				local parHit = d.Parent and string.find(string.lower(d.Parent.Name), lower, 1, true)
				local modelHit = model and string.find(string.lower(model.Name), lower, 1, true)
				if partHit or parHit or modelHit then
					if not (model and seen[model]) then
						if model then seen[model] = true end
						local target = model and (model.PrimaryPart or d) or d
						local hl = Instance.new("Highlight")
						hl.Name = "AioveItemHl"
						hl.Adornee = target
						hl.FillColor = Color3.fromRGB(255, 220, 60)
						hl.OutlineColor = Color3.fromRGB(255, 140, 0)
						hl.FillTransparency = 0.55
						hl.OutlineTransparency = 0.05
						hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						hl.Parent = target
						local bb = Instance.new("BillboardGui")
						bb.Name = "AioveItemBb"
						bb.Adornee = d
						bb.AlwaysOnTop = true
						bb.Size = UDim2.fromOffset(150, 22)
						bb.StudsOffset = Vector3.new(0, 2, 0)
						bb.Parent = d
						local label = Instance.new("TextLabel")
						label.Size = UDim2.fromScale(1, 1)
						label.BackgroundTransparency = 1
						label.TextColor3 = Color3.fromRGB(255, 235, 150)
						label.TextStrokeTransparency = 0.3
						label.TextScaled = true
						label.Font = Enum.Font.GothamBold
						label.Text = d.Name
						label.Parent = bb
						M.ItemSearch.markers[d] = { hl = hl, bb = bb, label = label, name = d.Name, part = d }
						n = n + 1
					end
				end
			end
		end
	end
	M.ItemSearch.count = n
	pcall(function() M.WindUI:Notify({Title="物品搜索", Content="“"..keyword.."” 找到 "..tostring(n)..(n >= limit and " 个（只显示前 80 个）" or " 个"), Duration=4}) end)
	M.ItemSearch.conn = task.spawn(function()
		while M.ItemSearch.on do
			local _, _, root = M.GetPlayerRig(M.LocalPlayer)
			for part, data in pairs(M.ItemSearch.markers) do
				if not part.Parent then
					pcall(function() if data.hl then data.hl:Destroy() end; if data.bb then data.bb:Destroy() end end)
					M.ItemSearch.markers[part] = nil
				elseif root and data.label then
					pcall(function() data.label.Text = string.format("%s [%d]", data.name, math.floor((part.Position - root.Position).Magnitude)) end)
				end
			end
			task.wait(0.5)
		end
	end)
end
M.SkipCutscene = { on = false, conn = nil, last = {} }
function M.skipCutsceneStop()
	M.SkipCutscene.on = false
	if M.SkipCutscene.conn then pcall(task.cancel, M.SkipCutscene.conn); M.SkipCutscene.conn = nil end
end
function M.skipCutsceneStart()
	if M.SkipCutscene.on then return end
	M.SkipCutscene.on = true
	M.SkipCutscene.conn = task.spawn(function()
		while M.SkipCutscene.on do
			pcall(function()
				local pg = M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
				if not pg then return end
				local now = tick()
				for _, obj in ipairs(pg:GetDescendants()) do
					if obj:IsA("TextButton") or obj:IsA("ImageButton") then
						local visible = true
						pcall(function()
							if obj.Visible == false or obj.AbsoluteSize.X < 4 or obj.AbsoluteSize.Y < 4 then visible = false end
						end)
						if visible then
							local txt = ""
							if obj:IsA("TextButton") then
								pcall(function() txt = tostring(obj.Text or "") end)
							end
							txt = (txt .. " " .. tostring(obj.Name)):lower()
							if string.find(txt, "跳过", 1, true) or string.find(txt, "skip", 1, true) then
								local own = false
								pcall(function()
									if M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main and obj:IsDescendantOf(M.mainWindow.UIElements.Main) then own = true end
								end)
								if not own and (not M.SkipCutscene.last[obj] or now - M.SkipCutscene.last[obj] > 1.0) then
									M.SkipCutscene.last[obj] = now
									local pos = obj.AbsolutePosition + obj.AbsoluteSize / 2
									pcall(vimTap, pos.X, pos.Y)
								end
							end
						end
					end
				end
			end)
			task.wait(0.5)
		end
	end)
end
function M.autoTapSetText(txt)
	M.AutoTap.patterns = {}
	for part in tostring(txt or ""):gmatch("[^,，%s]+") do
		if #part >= 1 then table.insert(M.AutoTap.patterns, part) end
	end
end
function M.autoTapCheck(obj)
	if not M.AutoTap.on then return end
	if not obj or not obj.Parent then return end
	local okv = pcall(function() return obj.Visible end)
	if okv and obj.Visible == false then return end
	local ok, val = pcall(function() return obj.Text end)
	if not ok or type(val) ~= "string" or val == "" then return end
	for _, pat in ipairs(M.AutoTap.patterns) do
		if string.find(val, pat, 1, true) then
			local pos = obj.AbsolutePosition + obj.AbsoluteSize / 2
			if pos.X > 0 and pos.Y > 0 then
				pcall(vimTap, pos.X, pos.Y)
				M.AutoTap.hit.count = (M.AutoTap.hit.count or 0) + 1
			end
			return
		end
	end
end
function M.autoTapStart()
	M.autoTapStop()
	M.AutoTap.on = true
	local function reg(obj)
		if not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then return end
		if M.AutoTap.seen[obj] then return end
		M.AutoTap.seen[obj] = true
		table.insert(M.AutoTap.conns, obj:GetPropertyChangedSignal("Text"):Connect(function()
			pcall(M.autoTapCheck, obj)
		end))
	end
	pcall(function()
		for _, obj in ipairs(game:GetDescendants()) do reg(obj) end
	end)
	table.insert(M.AutoTap.conns, game.DescendantAdded:Connect(function(obj)
		pcall(reg, obj)
	end))
	M.AutoTap.loopConn = M.RunService.Heartbeat:Connect(function()
		if not M.AutoTap.on then return end
		pcall(function()
			for obj in pairs(M.AutoTap.seen) do
				if not obj.Parent then M.AutoTap.seen[obj] = nil else M.autoTapCheck(obj) end
			end
		end)
	end)
end
function M.autoTapStop()
	M.AutoTap.on = false
	for _, c in ipairs(M.AutoTap.conns) do pcall(function() c:Disconnect() end) end
	M.AutoTap.conns = {}
	M.AutoTap.seen = {}
	if M.AutoTap.loopConn then pcall(function() M.AutoTap.loopConn:Disconnect() end); M.AutoTap.loopConn = nil end
end
function M.espDebug()
	local n = 0
	for _ in pairs(M.ESP.trackers or {}) do n = n + 1 end
	local alive = 0
	pcall(function()
		for _, pl in ipairs(M.Players:GetPlayers()) do
			if pl ~= M.LocalPlayer then
				local c, h, r = M.GetPlayerRig(pl)
				if r then alive = alive + 1 end
			end
		end
	end)
	return string.format("总开关:%s 追踪:%d 可显示玩家:%d\n名字:%s 距离:%s 方框:%s\n错误:%s",
		tostring(M.ESP.enabled), n, alive,
		tostring(M.ESP.name), tostring(M.ESP.distance), tostring(M.ESP.box),
		tostring(M.__espErr or "无"))
end
-- ===== 玩家透视：Highlight 轮廓 + BillboardGui 名字/距离 + SelectionBox 细框（含 2D 兜底） =====
M.espBoxGui = nil
function M.espGetBoxGui()
	if M.espBoxGui and M.espBoxGui.Parent then return M.espBoxGui end
	local parent = (gethui and gethui()) or (M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui")) or M.UI_PARENT
	if not parent then return nil end
	local g = Instance.new("ScreenGui")
	g.Name = M.randName("AioveEspBox_")
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 901
	g.Parent = parent
	M.espBoxGui = g
	return g
end
function M.createESP(player)
	M.removeESP(player)
	if not M.espAllowed(player) then return end
	local char, hum, root = M.GetPlayerRig(player)
	if not char or not root then return end
	local playerGui = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
	if not playerGui then return end

	local esColor = Color3.fromRGB(255, 70, 70)
	pcall(function()
		if M.Ext and M.Ext.isFriend and M.Ext.isFriend(player) then
			esColor = Color3.fromRGB(120, 240, 140)
		end
	end)
	if type(esColor) ~= "Color3" then esColor = Color3.fromRGB(255, 70, 70) end

	-- 12.6 版的 Highlight + 小号 BillboardGui
	-- Highlight 有全场上限（31 个），超了会失败：包 pcall，失败不影响名字/方框
	local highlight
	pcall(function()
		highlight = Instance.new("Highlight")
		highlight.Name = M.AC.RandomName()
		highlight.Adornee = char
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.FillColor = esColor
		highlight.OutlineColor = esColor
		highlight.OutlineTransparency = 0
		highlight.FillTransparency = 1
		highlight.Parent = playerGui
	end)

	local bill = Instance.new("BillboardGui")
	bill.Name = M.AC.RandomName()
	bill.AlwaysOnTop = true
	bill.MaxDistance = 0
	bill.Size = UDim2.fromOffset(150, 34)
	bill.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
	bill.Adornee = root
	pcall(function() bill.ResetOnSpawn = false end)
	bill.Parent = playerGui

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 16)
	name.Font = Enum.Font.GothamSemibold
	name.TextSize = 11
	name.TextColor3 = Color3.fromRGB(255, 255, 255)
	name.TextStrokeTransparency = 0.15
	name.Text = "..."
	name.Parent = bill

	local info = Instance.new("TextLabel")
	info.BackgroundTransparency = 1
	info.Position = UDim2.fromOffset(0, 15)
	info.Size = UDim2.new(1, 0, 0, 14)
	info.Font = Enum.Font.Gotham
	info.TextSize = 9
	info.TextColor3 = Color3.fromRGB(220, 225, 235)
	info.TextStrokeTransparency = 0.15
	info.Parent = bill

	-- 人物轮廓：用 Highlight 描边（和 NPC 透视一样的角色建模轮廓）
	-- 方框：改用 2D 屏幕框（Frame + UIStroke 只描边不填充），比 SelectionBox 稳定，不会被地图清掉/闪烁
	local box
	pcall(function()
		local boxGui = M.espGetBoxGui()
		if boxGui then
			box = Instance.new("Frame")
			box.Name = M.AC.RandomName()
			box.BackgroundTransparency = 1
			box.BorderSizePixel = 0
			box.Visible = false
			box.Parent = boxGui
			local st = Instance.new("UIStroke")
			st.Thickness = 1.5
			st.Color = esColor
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Parent = box
		end
	end)

	local conns = {}
	table.insert(conns, player.CharacterAdded:Connect(function()
		if M.ESP.enabled then
			M.scheduleESPSync(player, 0.05)
		end
	end))
	M.ESP.trackers[player] = {
		bill = bill, highlight = highlight, box = box,
		nameLabel = name, infoLabel = info, connections = conns,
	}
end
        function M.refreshESP()
	for player in pairs(M.ESP.trackers) do
		if not M.espAllowed(player) then M.removeESP(player) end
	end
	if not M.ESP.enabled then return end
	for _, player in ipairs(M.Players:GetPlayers()) do
		if M.espAllowed(player) and not M.ESP.trackers[player] then M.createESP(player) end
	end
end
function M.espDiag(notify)
	local players = {}
	pcall(function() players = M.Players:GetPlayers() end)
	local total, others, allowedN, tracked = #players, 0, 0, 0
	local samples = {}
	for _, pl in ipairs(players) do
		if pl ~= M.LocalPlayer then
			others = others + 1
			local okA, allow = pcall(M.espAllowed, pl)
			if okA and allow then allowedN = allowedN + 1 end
			if M.ESP.trackers[pl] then tracked = tracked + 1 end
			if #samples < 3 then
				local okR, char, hum, root = pcall(M.GetPlayerRig, pl)
				samples[#samples + 1] = string.format("%s[char=%s hum=%s root=%s allow=%s]", tostring(pl.Name),
					(okR and char) and "Y" or "N", (okR and hum) and "Y" or "N", (okR and root) and "Y" or "N",
					okA and tostring(allow) or ("ERR:" .. tostring(allow)))
			end
		end
	end
	local tinfo = "none"
	for _, t in pairs(M.ESP.trackers or {}) do
		local bp = t.bill and t.bill.Parent ~= nil
		local hp = t.highlight and t.highlight.Parent ~= nil
		local xp = t.box and t.box.Parent ~= nil
		tinfo = string.format("bill=%s hl=%s box=%s billOn=%s", tostring(bp), tostring(hp), tostring(xp),
			t.bill and tostring(t.bill.Enabled) or "nil")
		break
	end
	local line = string.format("开=%s 玩家=%d 其他=%d 允许=%d 追踪=%d err=%s boxGui=%s 样例[%s] 玩家样例[%s]",
		tostring(M.ESP.enabled), total, others, allowedN, tracked, tostring(M.__espErr),
		tostring(M.espBoxGui ~= nil), tinfo, table.concat(samples, " "))
	pcall(M.logErr, "ESP诊断", line, 1)
	if notify ~= false then
		pcall(function() M.WindUI:Notify({Title = "ESP 诊断", Content = line, Duration = 10}) end)
	end
	return line
end
M.__espDiagOnce = M.__espDiagOnce or function()
	pcall(function()
		if not M.ESP.enabled or M.__espEmptyLogged then return end
		local hasOther = false
		for _, p in ipairs(M.Players:GetPlayers()) do
			if p ~= M.LocalPlayer then hasOther = true break end
		end
		if hasOther and next(M.ESP.trackers or {}) == nil then
			M.__espEmptyLogged = true
			M.espDiag(false)
		end
	end)
end
M.Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		if M.ESP.enabled then M.scheduleESPSync(player, 0.12) end
	end)
end)
M.Players.PlayerRemoving:Connect(M.removeESP)

-- 每 60 秒完整重扫一遍所有玩家：清掉旧追踪器再重建，修复角色重载/流送后漏人
function M.rescanESP()
	if not M.ESP.enabled then return end
	for player in pairs(M.ESP.trackers) do
		pcall(M.removeESP, player)
	end
	for _, player in ipairs(M.Players:GetPlayers()) do
		if player ~= M.LocalPlayer and M.espAllowed(player) then
			local ok, err = pcall(M.createESP, player)
			if not ok then
				M.__espErr = tostring(err)
				pcall(M.logErr, "ESP60秒重扫", err, 2)
			end
		end
	end
end
function M.startESPRescanLoop()
	if M.__espRescanRunning then return end
	M.__espRescanRunning = true
	task.spawn(function()
		while M.__espRescanRunning do
			task.wait(60)
			if M.ESP.enabled then
				local ok, err = pcall(M.rescanESP)
				if not ok then pcall(M.logErr, "ESP60秒重扫", err, 2) end
			end
		end
	end)
end
M.startESPRescanLoop()

-- ===== 玩家进入/离开服务器通知 + 当前在线人数 =====
M.PlayerNotify = { enabled = true, seen = {}, gui = nil, label = nil, count = 0 }
function M.PlayerNotify.onlineCount()
	local ok, n = pcall(function() return #M.Players:GetPlayers() end)
	return (ok and n) or 0
end
function M.PlayerNotify.refresh()
	local n = M.PlayerNotify.onlineCount()
	M.PlayerNotify.count = n
	if M.PlayerNotify.label and M.PlayerNotify.label.Parent then
		M.PlayerNotify.label.Text = "在线玩家: " .. tostring(n) .. " 人"
	end
	return n
end
local function __playerNaming(player)
	local name = tostring(player.DisplayName or player.Name or "未知")
	local account = tostring(player.Name or "?")
	if name ~= account then
		return name .. " (@" .. account .. ")"
	end
	return name
end
local function __notifyPlayer(eventName, player, isSelf)
	if not (M.PlayerNotify and M.PlayerNotify.enabled) then return end
	local n = M.PlayerNotify.refresh()
	local who = __playerNaming(player)
	local suffix = isSelf and "（自己）" or ""
	local text = (eventName == "玩家进入" and "加入了游戏：" or "离开了游戏：") .. who .. suffix .. "\n当前服务器玩家人数：" .. tostring(n)
	local ok = pcall(function()
		M.StarterGui = M.StarterGui or game:GetService("StarterGui")
		local icon = nil
		pcall(function()
			if player and player.UserId then
				icon = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150&format=Png"
			end
		end)
		local payload = {
			Title = "游戏通知",
			Text = text,
			Duration = 5,
		}
		if icon then payload.Icon = icon end
		M.StarterGui:SetCore("SendNotification", payload)
	end)
	if not ok then
		pcall(function()
			if M.WindUI and M.WindUI.Notify then
				M.WindUI:Notify({ Title = eventName, Content = text, Duration = 4 })
			end
		end)
	end
end
function M.PlayerNotify.handleAdded(player)
	if not player then return end
	if M.PlayerNotify.seen[player] then
		M.PlayerNotify.refresh()
		return
	end
	M.PlayerNotify.seen[player] = true
	__notifyPlayer("玩家进入", player, player == M.LocalPlayer)
end
function M.PlayerNotify.handleRemoving(player)
	if not player then return end
	M.PlayerNotify.seen[player] = nil
	__notifyPlayer("玩家离开", player, player == M.LocalPlayer)
end
function M.PlayerNotify.start()
	for _, pl in ipairs(M.Players:GetPlayers()) do
		M.PlayerNotify.seen[pl] = true
	end
	M.Players.PlayerAdded:Connect(function(pl)
		pcall(M.PlayerNotify.handleAdded, pl)
	end)
	M.Players.PlayerRemoving:Connect(function(pl)
		pcall(M.PlayerNotify.handleRemoving, pl)
	end)
	pcall(function()
		if M.notifyOnlineHud == nil then M.notifyOnlineHud = true end
		M.createOnlineCountHud()
	end)
	M.PlayerNotify.refresh()
end
function M.createOnlineCountHud()
	pcall(function()
		if M.PlayerNotify.gui and M.PlayerNotify.gui.Parent then return end
		if M.notifyOnlineHud == false then return end
		local parent = M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not parent then return end
		local g = Instance.new("ScreenGui")
		g.Name = M.randName("")
		g.ResetOnSpawn = false
		g.DisplayOrder = 902
		g.Parent = parent
		local holder = Instance.new("Frame")
		holder.Name = "OnlineCount"
		holder.AnchorPoint = Vector2.new(1, 0)
		holder.Position = UDim2.new(1, -200, 0, -12)
		holder.Size = UDim2.fromOffset(190, 22)
		holder.BackgroundTransparency = 1
		holder.BorderSizePixel = 0
		holder.Parent = g
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.Position = UDim2.fromOffset(0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Center
		lbl.TextStrokeTransparency = 0.2
		lbl.TextColor3 = Color3.fromRGB(120, 255, 160)
		lbl.Text = "在线玩家: " .. tostring(M.PlayerNotify.onlineCount()) .. " 人"
		lbl.Parent = holder
		M.PlayerNotify.gui = g
		M.PlayerNotify.label = lbl
	end)
end
task.spawn(function()
	while true do
		task.wait(5)
		pcall(function() M.PlayerNotify.refresh() end)
	end
end)
        M.espAccumulator = 0
M.RunService.Heartbeat:Connect(function(dt)
	if not M.ESP.enabled then return end
	M.espAccumulator += dt
	local espInterval = (M.settings and M.settings.perfMode) and 0.6 or 0.35
	if M.espAccumulator < espInterval then return end
	M.espAccumulator = 0
	M.__espSweep = (M.__espSweep or 0) + 1
	if M.__espSweep >= 1 then
		M.__espSweep = 0
		pcall(function()
			for _, pl in ipairs(M.Players:GetPlayers()) do
				if pl ~= M.LocalPlayer and not M.ESP.trackers[pl] then
					local okA, allow = pcall(M.espAllowed, pl)
					if okA and allow then
						local okc, errc = pcall(M.createESP, pl)
						if not okc then M.__espErr = tostring(errc); pcall(M.logErr, "createESP", errc, 2) end
					elseif not okA then
						M.__espErr = tostring(allow)
					end
				end
			end
		end)
	end
	local __lchar, __lhum, __myRoot = M.GetCharacter(M.LocalPlayer)
	local __cam = M.Workspace.CurrentCamera
	for player, t in pairs(M.ESP.trackers) do
		local __okU, __errU = pcall(function()
		local char, hum, root = M.GetPlayerRig(player)
		if (t.bill and t.bill.Parent == nil) or (t.highlight and t.highlight.Parent == nil) or (t.box and t.box.Parent == nil) then
			pcall(M.removeESP, player)
			pcall(M.createESP, player)
			return
		end
		if not root or (hum and hum.Health <= 0) then
			if t.bill then t.bill.Enabled = false end
			if t.highlight then t.highlight.Enabled = false end
			if t.box then pcall(function() t.box.Visible = false end) end
		else
			local fug = M.ESP.showFugitive and M.isFugitive(player)
			local factionName, factionKey, teamColor = M.getPlayerFaction(player)
			local team = factionKey ~= "未知" and factionKey or nil
			local isFriend = false
			pcall(function() isFriend = M.Ext and M.Ext.isFriend and M.Ext.isFriend(player) or false end)
			local color
			if M.ESP.customColor then
				color = M.ESP.customColor
			elseif M.ESP.teamColor ~= false and teamColor then
				color = teamColor
			elseif M.ESP.teamColor ~= false then
				-- 没有 TeamColor：优先用阵营预设色；同阵营同色，无阵营时按玩家固定色
				if team and M.TeamColors and M.TeamColors[team] then
					color = M.TeamColors[team]
				else
					local key = team or tostring(player.Name or "x")
					local hsum = 0
					for i = 1, #key do hsum = (hsum + key:byte(i) * i) % 360 end
					color = Color3.fromHSV(hsum / 360, 0.7, 1)
				end
			elseif isFriend then
				color = Color3.fromRGB(120, 240, 140)
			else
				color = Color3.fromRGB(255, 70, 70)
			end
			local teamName = fug and "逃犯" or factionName
			local distance = 0
			if __myRoot then
				distance = math.floor((__myRoot.Position - root.Position).Magnitude)
			elseif __cam then
				distance = math.floor((__cam.CFrame.Position - root.Position).Magnitude)
			end
			if distance <= 0 then distance = 1 end
			if t.bill then
				if t.bill.Adornee ~= root then t.bill.Adornee = root end
				t.bill.Enabled = (M.ESP.name ~= false) or (M.ESP.distance ~= false) or (M.ESP.health ~= false)
				local n = t.nameLabel
				if n then
					local prefix = ""
					if M.ESP.showTeam ~= false and teamName and teamName ~= "" and teamName ~= "未知" then
						prefix = "[" .. tostring(teamName) .. "] "
					end
					n.Text = prefix .. player.DisplayName
					n.TextColor3 = color
					n.Visible = (M.ESP.name ~= false)
				end
				local inf = t.infoLabel
				if inf then
					local parts = {}
					if M.ESP.distance ~= false then parts[#parts+1] = tostring(distance) .. "m" end
					if M.ESP.health ~= false then parts[#parts+1] = math.floor((hum and hum.Health) or 0) .. " HP" end
					inf.Text = table.concat(parts, "  ")
					inf.TextColor3 = color
					inf.Visible = (#parts > 0)
				end
				if t.highlight then
					pcall(function()
						if t.highlight.Adornee ~= char then t.highlight.Adornee = char end
						t.highlight.FillColor = color
						t.highlight.OutlineColor = color
						t.highlight.FillTransparency = 1
						t.highlight.OutlineTransparency = 0
						t.highlight.Enabled = (M.ESP.highlight ~= false) or (M.ESP.outline ~= false)
					end)
				end
				if t.box then
					pcall(function()
						local shown = (M.ESP.box ~= false)
						if not shown or not __cam then t.box.Visible = false return end
						local st = t.box:FindFirstChildOfClass("UIStroke")
						if st then st.Color = color end
						local cbase = root.Position
						local topW = cbase + Vector3.new(0, 3.1, 0)
						local botW = cbase - Vector3.new(0, 2.9, 0)
						local headPart = char and char:FindFirstChild("Head")
						if headPart then topW = headPart.Position + Vector3.new(0, 0.9, 0) end
						local sT, onT = __cam:WorldToViewportPoint(topW)
						local sB, onB = __cam:WorldToViewportPoint(botW)
						if not (onT and onB) then t.box.Visible = false return end
						local insetV = Vector2.new(0, 0)
						pcall(function()
							local it = game:GetService("GuiService"):GetGuiInset()
							if typeof(it) == "Vector2" then insetV = it end
						end)
						local y1 = sT.Y + insetV.Y
						local y2 = sB.Y + insetV.Y
						local bh = math.abs(y2 - y1)
						local bw = math.max(bh * 0.55, 8)
						local bx = sT.X + insetV.X - bw / 2
						local by = math.min(y1, y2)
						t.box.Position = UDim2.fromOffset(math.floor(bx), math.floor(by))
						t.box.Size = UDim2.fromOffset(math.floor(math.max(bw, 8)), math.floor(math.max(bh, 10)))
						t.box.Visible = true
					end)
				end
			end
			if t.boxPart and t.boxPart.Parent and not t.boxPart:FindFirstChild("AioveEspWeld") then
				t.boxPart.CFrame = root.CFrame * CFrame.new(0, 1.2, 0)
			end
			if t.tracer then
				local camera = M.Workspace.CurrentCamera
				if M.ESP.tracer and camera then
					local screen, onScreen = camera:WorldToViewportPoint(root.Position)
					local startY = camera.ViewportSize.Y + (tonumber(M.ESP.tracerVertical) or 0)
					t.tracer.From = Vector2.new(camera.ViewportSize.X / 2, startY)
					t.tracer.To = Vector2.new(screen.X, screen.Y)
					t.tracer.Color = color
					t.tracer.Visible = onScreen and screen.Z > 0
				else
					t.tracer.Visible = false
				end
			end
		end
		end)
		if not __okU then
			M.__espErr = tostring(__errU)
			if not M.__espErrLogged then
				M.__espErrLogged = true
				pcall(M.logErr, "ESP循环", __errU, 2)
			end
		end
	end
end)
        M.PlayerConfig = {
	walkEnabled = false,
	walkSpeed = 16,
	jumpEnabled = false,
	jumpPower = 50,
	jumpMultiplier = 1,
	infiniteJump = false,
	flyEnabled = false,
	flySpeed = 30,
	flyVersion = "飞行 V1",
	flyByCamera = false,
	flyMode = "物理",
	flyAntiEnabled = false,
	flyAntiSpeed = 30,
	noclip = false,
}
        M.PlayerRuntime = {
	walkConn = nil,
	jumpConn = nil,
	flyConn = nil,
	bodyVelocity = nil,
	bodyGyro = nil,
	noclipConn = nil,
	collisionCache = {},
}
        M.playerQuickGui = nil
        M.playerQuickButton = nil
        M.playerQuickUpButton = nil
        M.playerQuickDownButton = nil
        M.playerQuickPanelVertical = 0
        M.playerQuickShown = false
        M.noclipQuickShown = false
local noclipQuickGui, noclipQuickButton, noclipQuickRainbow
        M.noclipQuickPos = UDim2.new(0, 20, 0.5, 45)
        M.playerQuickLocked = false
        M.playerQuickPos = UDim2.new(0, 100, 0.5, - 25)
        M.playerQuickRainbow = nil
        M.playerFlyToggle = nil
        M.PlayerControls = nil
do
	pcall(function()
		local ps = M.LocalPlayer:FindFirstChild("PlayerScripts")
		if not ps then return end
		local pm = ps:FindFirstChild("PlayerModule")
		if not pm then
			pm = ps:WaitForChild("PlayerModule", 6)
		end
		if not pm then return end
		local controls = require(pm):GetControls()
		if controls and type(controls.GetMoveVector) == "function" then
			M.PlayerControls = controls
		end
	end)
end
        function M.fallbackMoveVector()
	local _, hum = M.GetCharacter(M.LocalPlayer)
	local cam = M.Workspace.CurrentCamera
	if not hum or not cam then return Vector3.zero end
	local md = hum.MoveDirection
	if md.Magnitude < 0.01 then return Vector3.zero end
	local right = cam.CFrame.RightVector
	local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	if flatLook.Magnitude < 1e-3 then return Vector3.zero end
	flatLook = flatLook.Unit
	return Vector3.new(md:Dot(right), 0, -md:Dot(flatLook))
end
        function M.getMoveVector()
	if M.PlayerControls then
		local ok, v = pcall(function()
			return M.PlayerControls:GetMoveVector()
		end)
		if ok and typeof(v) == "Vector3" then
			return v
		end
	end
	return M.fallbackMoveVector()
end
        function M.stopWalkLoop()
	if M.PlayerRuntime.walkConn then
		M.PlayerRuntime.walkConn:Disconnect()
		M.PlayerRuntime.walkConn = nil
	end
end
M.hideTags = { on = false, conn = nil }
function M.hideTagsStart()
	M.hideTagsStop()
	M.hideTags.on = true
	local function sweep()
		local function strip(container)
			if not container then return end
			for _, d in ipairs(container:GetDescendants()) do
				if d:IsA("BillboardGui") then
					local txt = ""
					pcall(function()
						for _, t in ipairs(d:GetDescendants()) do
							if t:IsA("TextLabel") then txt = txt .. (t.Text or "") end
						end
					end)
					if txt:find("标签") or txt:find("名字") then
						pcall(function() d:Destroy() end)
					end
				end
			end
		end
		for _, pl in ipairs(M.Players:GetPlayers()) do
			if pl ~= M.LocalPlayer and pl.Character then strip(pl.Character) end
		end
	end
	sweep()
	M.hideTags.conn = M.RunService.Heartbeat:Connect(function()
		M.hideTags.acc = (M.hideTags.acc or 0) + 1
		if M.hideTags.acc < 60 then return end
		M.hideTags.acc = 0
		pcall(sweep)
	end)
end
function M.hideTagsStop()
	M.hideTags.on = false
	if M.hideTags.conn then pcall(function() M.hideTags.conn:Disconnect() end); M.hideTags.conn = nil end
end
function M.applyTheme(name)
	local palettes = {
		["暗夜蓝"] = { bg = Color3.fromRGB(24, 30, 42), accent = Color3.fromRGB(120, 205, 255) },
		["纯黑"]   = { bg = Color3.fromRGB(10, 10, 12), accent = Color3.fromRGB(200, 200, 205) },
		["亮色"]   = { bg = Color3.fromRGB(232, 236, 244), accent = Color3.fromRGB(60, 110, 240) },
	}
	local pal = palettes[tostring(name)] or palettes["暗夜蓝"]
	pcall(function()
		local gui = M.mainWindow and M.mainWindow.Parent
		if not gui then return end
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("Frame") and d.Name == "Main" then
				pcall(function() d.BackgroundColor3 = pal.bg end)
			end
		end
	end)
	return true
end
M.playStartupDing = function(force)
	if M.__startupDingPlayed and not force then return end
	if not force and _G.__AioveDingAt and (tick() - _G.__AioveDingAt) < 10 then
		M.__startupDingPlayed = true
		return
	end
	M.__startupDingPlayed = true
	if not force then _G.__AioveDingAt = tick() end
	local function __pingFallback()
		local ok, err = pcall(function()
			local ss = game:GetService("SoundService")
			local snd = Instance.new("Sound")
			snd.Name = "AioveStartupDing"
			snd.SoundId = "rbxasset://sounds/electronicpingshort.wav"
			snd.Volume = 0.7
			snd.PlaybackSpeed = 1.1
			snd.Parent = ss
			local usedLocal = false
			if type(ss.PlayLocalSound) == "function" then
				local okp = pcall(function() ss:PlayLocalSound(snd) end)
				usedLocal = okp
			end
			if not usedLocal then
				local okp = pcall(function() snd:Play() end)
				if not okp then
					local pg = M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
					snd.Parent = pg or M.Workspace
					pcall(function() snd:Play() end)
				end
			end
			task.delay(0.5, function()
				pcall(function()
					local okPlay = (snd.IsLoaded == true) and (snd.IsPlaying == true or (tonumber(snd.TimePosition) or 0) > 0)
					if not okPlay then
						local st = "loaded=" .. tostring(snd.IsLoaded) .. " playing=" .. tostring(snd.IsPlaying)
							.. " timeLen=" .. tostring(snd.TimeLength) .. " timePos=" .. tostring(snd.TimePosition)
							.. " svcVol=" .. tostring(ss.Volume) .. " local=" .. tostring(usedLocal)
						if M.logErr then M.logErr("启动提示音", "未播放成功 " .. st, 2) end
					end
				end)
				pcall(function() snd:Destroy() end)
			end)
		end)
		if not ok and M.logErr then pcall(M.logErr, "启动提示音", "创建失败: " .. tostring(err), 2) end
	end
	-- 启动语音：女声「欢迎您！主人喵～」，本地 mp3 经 getcustomasset 播放
	local function __speakVoice()
		local uri = (M.voiceAsset and M.voiceAsset()) or nil
		if uri then
			local okS, errS = pcall(function()
				local ss = game:GetService("SoundService")
				local snd = Instance.new("Sound")
				snd.Name = "AioveStartupFish"
				snd.SoundId = uri
				snd.Volume = 1
				snd.Parent = ss
				local usedLocal = false
				if type(ss.PlayLocalSound) == "function" then
					usedLocal = pcall(function() ss:PlayLocalSound(snd) end)
				end
				if not usedLocal then pcall(function() snd:Play() end) end
				M.__startupVoiceObj = { sound = snd }
			end)
			if okS then return true end
			if M.logErr then pcall(M.logErr, "启动提示音", "大肥鱼语音创建失败: " .. tostring(errS) .. "，改用 TTS", 2) end
		end
		local okS, errS = pcall(function()
			local vcs = game:GetService("VoiceChatService")
			if vcs and vcs.UseAudioApi ~= Enum.AudioApiRollout.Enabled then
				pcall(function() vcs.UseAudioApi = Enum.AudioApiRollout.Enabled end)
			end
			local ws = game:GetService("Workspace")
			local tts = Instance.new("AudioTextToSpeech")
			tts.Name = "AioveStartupVoice"
			tts.Text = "欢迎您！主人喵～"
			tts.VoiceId = "502"
			tts.AutoLocalize = false
			pcall(function() tts.Volume = 3 end)
			local out = Instance.new("AudioDeviceOutput")
			out.Name = "AioveStartupVoiceOut"
			out.Parent = ws
			local wire = Instance.new("Wire")
			wire.SourceInstance = tts
			wire.TargetInstance = out
			wire.Parent = tts
			tts.Parent = ws
			M.__startupVoiceObj = { tts = tts, out = out, wire = wire }
			pcall(function() tts:LoadAsync() end)
			task.wait(0.25)
			pcall(function() tts:Play() end)
		end)
		if not okS then
			if M.logErr then pcall(M.logErr, "启动提示音", "TTS 创建失败: " .. tostring(errS), 2) end
			return false
		end
		return true
	end
	local function __dingDoPlay()
		local spoke = __speakVoice()
		task.delay(1.2, function()
			local playing, hasObj = false, false
			pcall(function()
				local o = M.__startupVoiceObj
				local obj = o and (o.sound or o.tts)
				if obj then
					hasObj = true
					playing = (obj.IsPlaying == true) or ((tonumber(obj.TimePosition) or 0) > 0)
				end
			end)
			if not playing then
				-- 不重复 Play：语音对象可能仍在加载，重播会让同一段音频响两次
				if M.logErr then pcall(M.logErr, "启动提示音", "语音1.2s未开始播放 hasObj=" .. tostring(hasObj) .. "，不再重播", 1) end
				if not hasObj then __pingFallback() end
			end
		end)
		task.delay(40, function()
			pcall(function()
				local o = M.__startupVoiceObj
				if o then
					if o.wire then pcall(function() o.wire:Destroy() end) end
					if o.sound then pcall(function() o.sound:Destroy() end) end
					if o.tts then pcall(function() o.tts:Destroy() end) end
					if o.out then pcall(function() o.out:Destroy() end) end
					M.__startupVoiceObj = nil
				end
			end)
		end)
	end
	if not force and game and game.IsLoaded and type(game.IsLoaded) == "function" and not game:IsLoaded() then
		task.spawn(function()
			local waited = 0
			while not game:IsLoaded() and waited < 25 do
				task.wait(0.25)
				waited = waited + 0.25
			end
			task.wait(0.4)
			__dingDoPlay()
		end)
	else
		__dingDoPlay()
	end
end
M.playWelcomeVoice = function()
	if M.__welcomeVoicePlayed then return end
	M.__welcomeVoicePlayed = true
	pcall(function() M.playStartupDing() end)
end

M.playBeep = function(good)
	pcall(function()
		local snd = Instance.new("Sound")
		snd.SoundId = good and "rbxassetid://9114216806" or "rbxassetid://9114216806"
		snd.Volume = 0.35
		snd.PlaybackSpeed = good and 1.1 or 0.8
		snd.Parent = M.Workspace
		snd:Play()
		task.delay(1.5, function() pcall(function() snd:Destroy() end) end)
	end)
end
-- ===== 地图检测：名字匹配则自动执行对应脚本 =====
function M.autoRunByMap()
	if not (M.settings and M.settings.autoMap) then return end
	local placeName = ""
	pcall(function() placeName = tostring(game.Name or "") end)
	if placeName == "" then return end
	local lower = placeName:lower()
	for _, item in ipairs(M.OtherScriptNames or {}) do
		local disp = tostring(item.name or "")
		local key = disp:gsub("封了 别怪我", ""):gsub(" ", "")
		if #key >= 2 and (lower:find(key:lower(), 1, true) or placeName:find(key, 1, true)) then
			pcall(function()
				M.WindUI:Notify({Title="自动执行", Content="检测到地图「" .. placeName .. "」，正在运行：" .. disp, Duration=5})
			end)
			pcall(item.run)
			pcall(M.playBeep, true)
			return
		end
	end
end
M.ChestESP = { on = false, conn = nil, marks = {} }
-- ===== 宝箱/资源透视 =====
function M.chestEspStart()
	M.chestEspStop()
	M.ChestESP.on = true
	local pats = { "chest", "crate", "宝箱", "箱子", "resource", "ore", "矿石", "collect", "糖", "蛋" }
	local function sweep()
		local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not parent then return end
		local n = 0
		for _, d in ipairs(M.Workspace:GetDescendants()) do
			if d:IsA("BasePart") then
				local name = d.Name:lower()
				for _, pat in ipairs(pats) do
					if name:find(pat, 1, true) then
						n = n + 1
						if not d:FindFirstChild("AioveChestMark") then
							local bill = Instance.new("BillboardGui")
							bill.Name = "AioveChestMark"
							bill.Size = UDim2.fromOffset(90, 20)
							bill.AlwaysOnTop = true
							bill.Adornee = d
							bill.Parent = parent
							local lbl = Instance.new("TextLabel")
							lbl.Size = UDim2.fromScale(1, 1)
							lbl.BackgroundTransparency = 1
							lbl.Font = Enum.Font.GothamBold
							lbl.TextSize = 12
							lbl.TextColor3 = Color3.fromRGB(255, 215, 90)
							lbl.TextStrokeTransparency = 0.3
							lbl.Text = "★ " .. d.Name
							lbl.Parent = bill
						end
						break
					end
				end
			end
			if n > 400 then break end
		end
	end
	sweep()
	M.ChestESP.conn = M.RunService.Heartbeat:Connect(function()
		M.ChestESP.acc = (M.ChestESP.acc or 0) + 1
		if M.ChestESP.acc < 300 then return end
		M.ChestESP.acc = 0
		if M.ChestESP.on then pcall(sweep) end
	end)
end
function M.chestEspStop()
	M.ChestESP.on = false
	if M.ChestESP.conn then pcall(function() M.ChestESP.conn:Disconnect() end); M.ChestESP.conn = nil end
	pcall(function()
		local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if parent then
			for _, d in ipairs(parent:GetChildren()) do
				if d:IsA("BillboardGui") and d.Name == "AioveChestMark" then d:Destroy() end
			end
		end
	end)
end
-- ===== 页面滚动修复：重算所有 ScrollingFrame 画布 =====
-- 自瞄悬浮窗：一个小面板，点一下开关
M.AimQuick = M.AimQuick or { shown = false, gui = nil }
function M.createAimQuick()
	if M.AimQuick.gui then M.AimQuick.gui:Destroy(); M.AimQuick.gui = nil end
	if not M.AimQuick.shown then return end
	local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
	if not parent then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "AioveAimQuick"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 996
	gui.Parent = parent
	M.AimQuick.gui = gui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(96, 86)
	frame.Position = UDim2.new(0, 20, 0.30, 0)
	frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Active = true
	M.enableSafeDrag(frame)
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, -8, 0, 16)
	head.Position = UDim2.fromOffset(4, 0)
	head.BackgroundTransparency = 1
	head.Font = Enum.Font.GothamBold
	head.TextSize = 10
	head.TextColor3 = Color3.fromRGB(255, 120, 120)
	head.Text = "自瞄"
	head.Parent = frame

	local state = Instance.new("TextLabel")
	state.Size = UDim2.new(1, -8, 0, 14)
	state.Position = UDim2.fromOffset(4, 15)
	state.BackgroundTransparency = 1
	state.Font = Enum.Font.Gotham
	state.TextSize = 9
	state.TextColor3 = Color3.fromRGB(190, 196, 208)
	state.Text = "状态：关"
	state.Parent = frame

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -12, 0, 30)
	btn.Position = UDim2.fromOffset(6, 32)
	btn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 12
	btn.TextColor3 = Color3.fromRGB(232, 232, 238)
	btn.Text = "开启"
	btn.Parent = frame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	local silent = Instance.new("TextButton")
	silent.Size = UDim2.new(1, -12, 0, 24)
	silent.Position = UDim2.fromOffset(6, 64)
	silent.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
	silent.BorderSizePixel = 0
	silent.Font = Enum.Font.Gotham
	silent.TextSize = 10
	silent.TextColor3 = Color3.fromRGB(200, 206, 218)
	silent.Text = "静默：关"
	silent.Parent = frame
	Instance.new("UICorner", silent).CornerRadius = UDim.new(0, 6)

	local function refresh()
		local on = M.AimConfig and M.AimConfig.enabled
		btn.Text = on and "关闭" or "开启"
		btn.TextColor3 = on and Color3.fromRGB(120, 255, 160) or Color3.fromRGB(232, 232, 238)
		state.Text = "状态：" .. (on and "开" or "关")
		local sm = M.SilentAim and M.SilentAim.enabled
		silent.Text = "静默：" .. (sm and "开" or "关")
		silent.TextColor3 = sm and Color3.fromRGB(120, 255, 160) or Color3.fromRGB(200, 206, 218)
	end
	refresh()

	btn.MouseButton1Click:Connect(function()
		if not M.AimConfig then return end
		M.AimConfig.enabled = not M.AimConfig.enabled
		refresh()
	end)
	silent.MouseButton1Click:Connect(function()
		if not M.SilentAim then return end
		pcall(M.SilentAim.setEnabled, not M.SilentAim.enabled)
		refresh()
	end)
	task.spawn(function()
		while M.AimQuick.gui and M.AimQuick.gui.Parent do
			task.wait(0.5)
			pcall(refresh)
		end
	end)
end
function M.destroyAimQuick()
	if M.AimQuick.gui then M.AimQuick.gui:Destroy(); M.AimQuick.gui = nil end
end

function M.fixScroll()
	local n = 0
	pcall(function()
		local gui = M.mainWindow and M.mainWindow.Parent
		if not gui then return end
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("ScrollingFrame") then
				pcall(function()
					d.ScrollingEnabled = true
					d.ScrollingDirection = Enum.ScrollingDirection.Y
					d.AutomaticCanvasSize = Enum.AutomaticSize.Y
					d.CanvasSize = UDim2.new(0, 0, 0, 0)
					d.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
					n = n + 1
				end)
			end
		end
	end)
	return n
end
-- ===== 控制卡死急救：镜头/自动转向/站立恢复 =====
function M.fixControl()
	pcall(function()
		local cam = M.Workspace and M.Workspace.CurrentCamera
		if cam and cam.CameraType ~= Enum.CameraType.Custom then
			cam.CameraType = Enum.CameraType.Custom
		end
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum then
			hum.AutoRotate = true
			hum.PlatformStand = false
			hum.Sit = false
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
		end
		if M.AimConfig then M.AimConfig.enabled = false end
		if M.stopSpectate then M.stopSpectate() end
	end)
	pcall(function() M.WindUI:Notify({Title="控制已恢复", Content="镜头与移动已重置", Duration=3}) end)
end
function M.startWalkLoop()
	M.stopWalkLoop()
	if not M.PlayerConfig.walkEnabled then
		return
	end
	M.PlayerRuntime.walkConn = M.RunService.Heartbeat:Connect(function()
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum and M.PlayerConfig.walkEnabled then
			hum.WalkSpeed = M.PlayerConfig.walkSpeed
		end
	end)
end
        function M.isGrounded(hum)
	if not hum then
		return false
	end
	local state = hum:GetState()
	return state == Enum.HumanoidStateType.Landed or state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.RunningNoPhysics
end
        function M.stopJumpHandler()
	if M.PlayerRuntime.jumpConn then
		M.PlayerRuntime.jumpConn:Disconnect()
		M.PlayerRuntime.jumpConn = nil
	end
end
        function M.startJumpHandler()
	M.stopJumpHandler()
	if not M.PlayerConfig.jumpEnabled then
		return
	end
	M.PlayerRuntime.jumpConn = M.UserInputService.JumpRequest:Connect(function()
		if not M.PlayerConfig.jumpEnabled then
			return
		end
		local _, hum, root = M.GetCharacter(M.LocalPlayer)
		if not hum or not root or hum.Health <= 0 then
			return
		end
		if not M.PlayerConfig.infiniteJump and not M.isGrounded(hum) then
			return
		end
		pcall(function()
			hum.UseJumpPower = true
			local power = tonumber(M.PlayerConfig.jumpPower) or 50
			if power <= 0 then power = 50 end
			if hum.JumpPower <= 0 then hum.JumpPower = power end
			local mult = tonumber(M.PlayerConfig.jumpMultiplier) or 1
			local up = math.max(55, power * mult * 0.9)
			local vel = root.AssemblyLinearVelocity
			if vel.Y < up then
				root.AssemblyLinearVelocity = Vector3.new(vel.X, up, vel.Z)
			end
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	end)
end
        function M.clearPhysicalFly()
	if M.PlayerRuntime.flyConn then
		M.PlayerRuntime.flyConn:Disconnect()
		M.PlayerRuntime.flyConn = nil
	end
	if M.PlayerRuntime.bodyVelocity then
		M.PlayerRuntime.bodyVelocity:Destroy()
		M.PlayerRuntime.bodyVelocity = nil
	end
	if M.PlayerRuntime.bodyGyro then
		M.PlayerRuntime.bodyGyro:Destroy()
		M.PlayerRuntime.bodyGyro = nil
	end
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
	end
end
        function M.clearWarpFly()
	if M.PlayerRuntime.flyConn then
		M.PlayerRuntime.flyConn:Disconnect()
		M.PlayerRuntime.flyConn = nil
	end
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum then
		hum.AutoRotate = true
	end
end
        function M.updatePlayerQuick()
	if not M.playerQuickButton then return end
	M.playerQuickButton.Text = M.PlayerConfig.flyEnabled and "飞行 V1: 开" or "飞行 V1: 关"
	M.playerQuickButton.TextColor3 = M.PlayerConfig.flyEnabled and Color3.fromRGB(0,255,120) or Color3.fromRGB(255,120,120)
end
        function M.stopPlayerFly()
	M.PlayerConfig.flyEnabled = false
	if M.stopLowFly then pcall(M.stopLowFly) end
	M.playerQuickPanelVertical = 0
	M.clearPhysicalFly()
	M.clearWarpFly()
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
		pcall(function() hum.Sit = false end)
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		task.defer(function()
			if hum.Parent and hum.Health > 0 then
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
			end
		end)
	end
	M.updatePlayerQuick()
end
        function M.startFlightV1()
	M.clearWarpFly()
	M.clearPhysicalFly()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then return end
	M.PlayerConfig.flyEnabled = true
	hum.PlatformStand = false
	hum.Sit = false
	hum.AutoRotate = false
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
	local bv = Instance.new("BodyVelocity")
	bv.Name = M.AC.RandomName()
	bv.MaxForce = Vector3.new(9e9,9e9,9e9)
	bv.P = 50000
	bv.Velocity = Vector3.zero
	bv.Parent = root
	M.PlayerRuntime.bodyVelocity = bv
	local bg = Instance.new("BodyGyro")
	bg.Name = M.AC.RandomName()
	bg.MaxTorque = Vector3.new(9e9,9e9,9e9)
	bg.P = 9e4
	bg.D = 1000
	bg.CFrame = root.CFrame
	bg.Parent = root
	M.PlayerRuntime.bodyGyro = bg
	M.PlayerRuntime.flyConn = M.RunService.RenderStepped:Connect(function()
		if not M.PlayerConfig.flyEnabled or M.PlayerConfig.flyVersion ~= "飞行 V1" then return end
		local _, currentHum, currentRoot = M.GetCharacter(M.LocalPlayer)
		local cam = M.Workspace.CurrentCamera
		if not currentRoot or not currentHum or not cam or not M.PlayerRuntime.bodyVelocity then return end
		local move = M.getMoveVector()
		local horizontal = cam.CFrame.RightVector * move.X + cam.CFrame.LookVector * (-move.Z)
		horizontal = Vector3.new(horizontal.X,0,horizontal.Z)
		if horizontal.Magnitude > 1 then horizontal = horizontal.Unit end
		local __spd = M.getActiveFlySpeed and M.getActiveFlySpeed() or M.PlayerConfig.flySpeed
		local velocity = horizontal * M.Guard.SpeedCap(__spd)
		velocity += Vector3.new(0, M.playerQuickPanelVertical * __spd, 0)
		M.PlayerRuntime.bodyVelocity.Velocity = velocity
		local look = cam.CFrame.LookVector
		local flatLook = Vector3.new(look.X,0,look.Z)
		if flatLook.Magnitude > 0.05 and M.PlayerRuntime.bodyGyro then
			M.PlayerRuntime.bodyGyro.CFrame = CFrame.lookAt(currentRoot.Position, currentRoot.Position + flatLook.Unit, Vector3.yAxis)
		end
	end)
	M.updatePlayerQuick()
end
        function M.startFlightV2()
	M.clearPhysicalFly()
	M.clearWarpFly()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then return end
	M.PlayerConfig.flyEnabled = true
	hum.AutoRotate = false
	M.PlayerRuntime.flyConn = M.RunService.RenderStepped:Connect(function(dt)
		if not M.PlayerConfig.flyEnabled or M.PlayerConfig.flyVersion ~= "飞行 V2" then return end
		local _, currentHum, currentRoot = M.GetCharacter(M.LocalPlayer)
		local cam = M.Workspace.CurrentCamera
		if not currentRoot or not currentHum or not cam then return end
		local move = M.getMoveVector()
		local direction = Vector3.zero
		if move.Magnitude > 0.01 then
			local look = cam.CFrame.LookVector
			local right = cam.CFrame.RightVector
			direction = right * move.X + look * (-move.Z)
			if direction.Magnitude > 1 then direction = direction.Unit end
		else
			local worldMove = currentHum.MoveDirection
			if worldMove.Magnitude > 0.01 then
				direction = worldMove.Unit
			end
		end
		if direction.Magnitude > 0.01 then
			direction = direction.Unit
			local delta = direction * M.Guard.SpeedCap(M.getActiveFlySpeed and M.getActiveFlySpeed() or M.PlayerConfig.flySpeed) * dt
			currentRoot.CFrame = currentRoot.CFrame + delta
		end
		currentRoot.AssemblyLinearVelocity = Vector3.zero
		currentRoot.AssemblyAngularVelocity = Vector3.zero
		currentHum.PlatformStand = false
		currentHum.Sit = false
		currentHum.AutoRotate = false
		pcall(function() currentHum:ChangeState(Enum.HumanoidStateType.Running) end)
	end)
	M.updatePlayerQuick()
end
        function M.whenCharacterReady(fn, tries)
	tries = tries or 40
	task.spawn(function()
		for _ = 1, tries do
			local _, hum, root = M.GetCharacter(M.LocalPlayer)
			if root and hum and hum.Health > 0 then
				local ok, err = pcall(fn)
				if not ok then warn("[Aiove HUB] 延迟启动失败: " .. tostring(err)) end
				return
			end
			task.wait(0.5)
		end
	end)
end
        M.AntiFly = {
	active = false,
}
        function M.stopAntiFly()
	M.AntiFly.active = false
	M.AntiFly.expected = nil
	M.PlayerConfig.flyAntiEnabled = false
	if M.AntiFly.conn then
		M.AntiFly.conn:Disconnect()
		M.AntiFly.conn = nil
	end
	if M.AntiFly.connPost then
		M.AntiFly.connPost:Disconnect()
		M.AntiFly.connPost = nil
	end
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
	end
end
M.UniPanel = { shown = false, gui = nil, modeIndex = 1 }
-- 统一“当前飞行速度”：防回拉/进阶/究极 与 V1/V2/V3 共用同一份速度，改一处其他地方同步
function M.getActiveFlySpeed()
	if M.AntiFly and (M.AntiFly.active or (M.PlayerConfig and (M.PlayerConfig.flyAntiEnabled or M.PlayerConfig.flyProEnabled or M.PlayerConfig.flyUltraEnabled))) then
		return tonumber(M.PlayerConfig.flyAntiSpeed) or tonumber(M.PlayerConfig.flySpeed) or 30
	end
	return tonumber(M.PlayerConfig.flySpeed) or 30
end
function M.setActiveFlySpeed(v)
	local n = math.clamp(tonumber(v) or 30, 10, 2000)
	M.PlayerConfig.flySpeed = n
	M.PlayerConfig.flyAntiSpeed = n
end
function M.setFlySpeedBoth(v)
	local n = math.clamp(tonumber(v) or 30, 10, 2000)
	M.PlayerConfig.flySpeed = n
	M.PlayerConfig.flyAntiSpeed = n
	return n
end
M.__speedWarnAt = M.__speedWarnAt or 0
function M.notifySpeedOver300(n)
	n = tonumber(n)
	if not n or n <= 300 then return end
	local now = os.clock()
	if now - (M.__speedWarnAt or 0) < 2 then return end
	M.__speedWarnAt = now
	pcall(function()
		M.WindUI:Notify({Title="速度提醒", Content="当前速度 " .. tostring(math.floor(n)) .. "，已超过 300，可能被服务器检测或拉回。", Duration=3})
	end)
end
-- ===== 低检测模式（模仿正常移动，减少服务器回拉/封号信号）=====
function M.lowRayDown(root, dist, extraIgnore)
	if not root then return nil end
	local rp = RaycastParams.new()
	pcall(function() rp.FilterType = Enum.RaycastFilterType.Exclude end)
	pcall(function() rp.FilterType = Enum.RaycastFilterType.Blacklist end)
	local list = {}
	local ch = M.LocalPlayer and M.LocalPlayer.Character
	if ch then table.insert(list, ch) end
	if extraIgnore then table.insert(list, extraIgnore) end
	rp.FilterDescendantsInstances = list
	rp.IgnoreWater = true
	local ok, res = pcall(function()
		return M.Workspace:Raycast(root.Position, Vector3.new(0, -(dist or 200), 0), rp)
	end)
	if ok then return res end
	return nil
end
M.LowFly = M.LowFly or { active = false, conns = {}, curSpeed = 0, expected = nil, penUntil = 0, baseWalk = 16 }
function M.stopLowFly()
	M.LowFly.active = false
	for _, c in ipairs(M.LowFly.conns or {}) do pcall(function() c:Disconnect() end) end
	M.LowFly.conns = {}
	M.LowFly.curSpeed = 0
	M.LowFly.expected = nil
	if M.PlayerConfig then M.PlayerConfig.flyLowEnabled = false end
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
	end
end
function M.startLowFly()
	if M.PlayerConfig.flyEnabled then pcall(M.stopPlayerFly) end
	if M.stopAntiFly then pcall(M.stopAntiFly) end
	if M.stopAntiFlyPro then pcall(M.stopAntiFlyPro) end
	if M.stopAntiFlyUltra then pcall(M.stopAntiFlyUltra) end
	M.stopLowFly()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then
		M.PlayerConfig.flyLowEnabled = true
		M.whenCharacterReady(M.startLowFly)
		return
	end
	M.LowFly.active = true
	M.LowFly.expected = root.Position
	M.LowFly.curSpeed = 0
	M.LowFly.penUntil = 0
	M.LowFly.baseWalk = tonumber(hum.WalkSpeed) or 16
	M.PlayerConfig.flyLowEnabled = true
	hum.PlatformStand = false
	hum.Sit = false
	hum.AutoRotate = false
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
	local function step(dt)
		if not M.LowFly.active then return end
		local _, h, r = M.GetCharacter(M.LocalPlayer)
		if not r or not h then return end
		local now = os.clock()
		local cam = M.Workspace.CurrentCamera
		local move = M.getMoveVector()
		local dir = Vector3.zero
		if cam then
			dir = cam.CFrame.RightVector * move.X + cam.CFrame.LookVector * (-move.Z)
			if dir.Magnitude > 1 then dir = dir.Unit end
		end
		local spdMax = math.clamp(tonumber(M.PlayerConfig.flySpeed) or 28, 10, 60)
		local target = spdMax * math.clamp(dir.Magnitude, 0, 1)
		local pen = now < (M.LowFly.penUntil or 0)
		if pen then target = target * 0.6 end
		M.LowFly.curSpeed = M.LowFly.curSpeed + (target - M.LowFly.curSpeed) * math.min(1, (dt or 0.016) * 3)
		local v = dir * M.LowFly.curSpeed
		local hit = M.lowRayDown(r, 150)
		local maxAlt = 3.5
		if hit then
			local alt = r.Position.Y - hit.Position.Y
			if alt > maxAlt then
				v = Vector3.new(v.X, math.min(v.Y, 0) - math.min((alt - maxAlt) * 4, 24), v.Z)
			elseif alt < 1.2 then
				v = Vector3.new(v.X, math.max(v.Y, 0), v.Z)
			end
		else
			if v.Y > 0 then v = Vector3.new(v.X, 0, v.Z) end
		end
		if pen then v = Vector3.new(v.X, 0, v.Z) end
		pcall(function()
			r.AssemblyLinearVelocity = v
			r.AssemblyAngularVelocity = Vector3.zero
		end)
		h.PlatformStand = false
		if math.abs((h.WalkSpeed or 0) - (M.LowFly.baseWalk or 16)) > 0.05 then
			pcall(function() h.WalkSpeed = M.LowFly.baseWalk or 16 end)
		end
		pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
		local exp = M.LowFly.expected
		if exp then
			local drift = (r.Position - exp).Magnitude
			local allow = M.LowFly.curSpeed * (dt or 0.016) * 4 + 4
			if drift > allow then
				M.LowFly.penUntil = now + 1
				pcall(function()
					r.CFrame = CFrame.new(exp) * (r.CFrame - r.CFrame.Position)
					r.AssemblyLinearVelocity = Vector3.zero
				end)
			else
				M.LowFly.expected = r.Position
			end
		else
			M.LowFly.expected = r.Position
		end
	end
	M.LowFly.conns[#M.LowFly.conns + 1] = M.RunService.RenderStepped:Connect(step)
end
M.LowMove = M.LowMove or { active = false, conn = nil, cur = 16, cap = 40, base = nil }
function M.stopLowMove()
	M.LowMove.active = false
	if M.LowMove.conn then pcall(function() M.LowMove.conn:Disconnect() end); M.LowMove.conn = nil end
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum and M.LowMove.base then pcall(function() hum.WalkSpeed = M.LowMove.base end) end
end
function M.startLowMove()
	M.stopLowMove()
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if not hum then M.whenCharacterReady(M.startLowMove); return end
	M.LowMove.active = true
	M.LowMove.base = tonumber(hum.WalkSpeed) or 16
	M.LowMove.cur = M.LowMove.base
	local function tick(dt)
		if not M.LowMove.active then return end
		local _, h = M.GetCharacter(M.LocalPlayer)
		if not h then return end
		local base = tonumber(M.LowMove.base) or 16
		local cap = math.clamp(tonumber(M.LowMove.cap) or 40, base, 120)
		local want = base
		if M.PlayerConfig.walkEnabled then
			want = math.clamp(tonumber(M.PlayerConfig.walkSpeed) or base, base, cap)
		end
		local c = tonumber(M.LowMove.cur) or base
		c = c + (want - c) * math.min(1, (dt or 0.016) * 1.2)
		M.LowMove.cur = c
		if math.abs((h.WalkSpeed or 0) - c) > 0.05 then h.WalkSpeed = c end
	end
	M.LowMove.conn = M.RunService.Heartbeat:Connect(tick)
end
M.ANTIFLY_REPULL_THRESHOLD = M.ANTIFLY_REPULL_THRESHOLD or 8
M.UNI_MODES = { "飞行 V1", "飞行 V2", "飞行 V3（兼容）", "防回拉", "进阶防回拉", "究极防回拉", "低检测飞行" }
function M.destroyUniPanel()
	if M.UniPanel.gui then
		pcall(function() M.UniPanel.gui:Destroy() end)
		M.UniPanel.gui = nil
	end
end
function M.uniIsRunning()
	return (M.PlayerConfig and (M.PlayerConfig.flyEnabled or M.PlayerConfig.flyLowEnabled))
		or (M.AntiFly and M.AntiFly.active)
		or (M.AntiFlyPro and M.AntiFlyPro.active)
		or (M.AntiFlyUltra and M.AntiFlyUltra.active)
		or (M.LowFly and M.LowFly.active)
	end
function M.uniStart()
	local mode = M.UNI_MODES[M.UniPanel.modeIndex]
	if M.stopLowFly then pcall(M.stopLowFly) end
	if mode == "低检测飞行" then
		M.PlayerConfig.flyVersion = "低检测飞行"
		pcall(M.startLowFly)
	elseif mode == "究极防回拉" then
		pcall(M.startAntiFlyUltra)
	elseif mode == "进阶防回拉" then
		pcall(M.startAntiFlyPro)
	elseif mode == "防回拉" then
		pcall(M.startAntiFly)
	else
		M.PlayerConfig.flyVersion = mode
		if M.stopAntiFly then pcall(M.stopAntiFly) end
		if M.stopAntiFlyPro then pcall(M.stopAntiFlyPro) end
		if M.stopAntiFlyUltra then pcall(M.stopAntiFlyUltra) end
		pcall(M.startPlayerFly)
	end
end
function M.uniStop()
	M.PlayerConfig.flyEnabled = false
	if M.stopAntiFly then pcall(M.stopAntiFly) end
	if M.stopAntiFlyPro then pcall(M.stopAntiFlyPro) end
	if M.stopAntiFlyUltra then pcall(M.stopAntiFlyUltra) end
	if M.stopLowFly then pcall(M.stopLowFly) end
	if M.stopPlayerFly then pcall(M.stopPlayerFly) end
end
function M.createUniPanel()
	M.destroyUniPanel()
	if not M.UniPanel.shown then return end
	local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
	if not parent then return end
	-- 统一悬浮窗速度：按当前所选模式取同一份速度，切换模式时把速度带过去
	local function uniModeIsAnti()
		local m = M.UNI_MODES[M.UniPanel.modeIndex]
		return m == "防回拉" or m == "进阶防回拉" or m == "究极防回拉"
	end
	local function uniSpeed()
		if uniModeIsAnti() then
			return tonumber(M.PlayerConfig.flyAntiSpeed) or tonumber(M.PlayerConfig.flySpeed) or 30
		end
		return tonumber(M.PlayerConfig.flySpeed) or 30
	end
	local function uniSetSpeed(v)
		local n = math.clamp(tonumber(v) or 30, 10, 2000)
		M.PlayerConfig.flySpeed = n
		M.PlayerConfig.flyAntiSpeed = n
		M.notifySpeedOver300(n)
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = M.randName("AioveUniPanel_")
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 996
	gui.Parent = parent
	M.UniPanel.gui = gui
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(96, 230)
	frame.Position = UDim2.new(0, 20, 0.35, -115)
	frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
	M.enableSafeDrag(frame)
	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, -8, 0, 20)
	head.Position = UDim2.fromOffset(4, 0)
	head.BackgroundTransparency = 1
	head.Font = Enum.Font.GothamBold
	head.TextSize = 11
	head.TextColor3 = Color3.fromRGB(120, 255, 160)
	head.Text = "速度 " .. tostring(math.floor(uniSpeed()))
	head.Parent = frame
	pcall(function() M.addCollapse(frame, UDim2.fromOffset(96, 230), 26) end)
	local y = 22
	local function btn(text, h, cb)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -12, 0, h or 28)
		b.Position = UDim2.fromOffset(6, y)
		y = y + (h or 28) + 4
		b.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamSemibold
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(232, 232, 238)
		b.Text = text
		b.Parent = frame
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		b.MouseButton1Click:Connect(function() pcall(cb) end)
		return b
	end
	local function shortMode()
		local m = M.UNI_MODES[M.UniPanel.modeIndex]
		if m == "飞行 V1" then return "V1" end
		if m == "飞行 V2" then return "V2" end
		if m == "飞行 V3（兼容）" then return "V3" end
		if m == "低检测飞行" then return "低检测" end
		if m == "进阶防回拉" then return "进阶防回" end
		if m == "究极防回拉" then return "究极防回" end
		return "防回拉"
	end
	local modeBtn
	modeBtn = btn("模式：" .. shortMode(), 28, function()
		local prevSpeed = uniSpeed()
		local wasRunning = M.uniIsRunning()
		M.UniPanel.modeIndex = (M.UniPanel.modeIndex % #M.UNI_MODES) + 1
		uniSetSpeed(prevSpeed)
		modeBtn.Text = "模式：" .. shortMode()
		if wasRunning then
			-- 运行中直接切模式：先停旧模式再按新模式启动
			pcall(M.uniStop)
			task.wait(0.12)
			pcall(M.uniStart)
		end
	end)
	local runBtn
	runBtn = btn("开始", 28, function()
		if M.uniIsRunning() then M.uniStop() else M.uniStart() end
	end)
	do
		local rowY = y
		y = y + 24
		local function mini(text, dx, delta)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0.5, -9, 0, 22)
			b.Position = UDim2.fromOffset(dx, rowY)
			b.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamSemibold
			b.TextSize = 11
			b.TextColor3 = Color3.fromRGB(232, 232, 238)
			b.Text = text
			b.Parent = frame
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
			b.MouseButton1Click:Connect(function()
				pcall(function()
					local _, _, r = M.GetCharacter(M.LocalPlayer)
					if r then r.CFrame = r.CFrame + Vector3.new(0, delta, 0) end
				end)
			end)
		end
		mini("上升 ↑", 6, 6)
		mini("下降 ↓", 51, -6)
	end
	btn("减速 -50", 26, function()
		uniSetSpeed(uniSpeed() - 50)
	end)
	btn("加速 +50", 26, function()
		uniSetSpeed(uniSpeed() + 50)
	end)
	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -12, 0, 24)
	input.Position = UDim2.fromOffset(6, y)
	y = y + 28
	input.BackgroundColor3 = Color3.fromRGB(34, 34, 42)
	input.BorderSizePixel = 0
	input.Font = Enum.Font.GothamSemibold
	input.TextSize = 11
	input.TextColor3 = Color3.fromRGB(235, 235, 240)
	input.PlaceholderText = "输速度"
	input.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
	input.Text = ""
	input.ClearTextOnFocus = true
	input.Parent = frame
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 6)
	input.FocusLost:Connect(function()
		local n = tonumber(input.Text)
		if n then uniSetSpeed(n) end
		input.Text = ""
	end)
	btn("关闭", 26, function()
		M.UniPanel.shown = false
		M.uniStop()
		M.destroyUniPanel()
	end)
	task.spawn(function()
		while gui.Parent do
			task.wait(0.25)
			pcall(function()
				local running = M.uniIsRunning()
				runBtn.Text = running and "停止" or "开始"
				runBtn.BackgroundColor3 = running and Color3.fromRGB(30, 80, 55) or Color3.fromRGB(40, 40, 48)
				head.Text = shortMode() .. " · 速度 " .. tostring(math.floor(uniSpeed()))
			end)
		end
	end)
end
M.AntiFlyPanel = { gui = nil, shown = false, vertical = 0 }
M.AntiFly.vertical = 0
function M.destroyAntiFlyPanel()
	if M.AntiFlyPanel.gui then
		pcall(function() M.AntiFlyPanel.gui:Destroy() end)
		M.AntiFlyPanel.gui = nil
	end
end
M.__cbWrapped = setmetatable({}, { __mode = "k" })
function M.wrapCallback(cfg, tag)
	if type(cfg) ~= "table" then return cfg end
	local cb = cfg.Callback
	if type(cb) == "function" and not M.__cbWrapped[cb] then
		M.__cbWrapped[cb] = true
		cfg.Callback = function(...)
			local ok, err = pcall(cb, ...)
			if not ok then
				pcall(M.logErr, tag or "回调", err, 2)
				pcall(M.detailLog, tag or "回调", "失败 " .. tostring(cfg.Title or "") .. " : " .. tostring(err))
			else
				local a = select(1, ...)
				if type(a) == "boolean" or type(a) == "number" or type(a) == "string" then
					pcall(M.detailLog, tag or "UI", tostring(cfg.Title or "") .. " -> " .. tostring(a))
				end
			end
		end
	end
	return cfg
end
function M.wrapSection(sec, tag)
	if type(sec) ~= "table" then return sec end
	if sec.__aioveWrapped then return sec end
	local names = { "Toggle", "Slider", "Button", "Input", "Dropdown", "Paragraph", "Divider", "Keybind", "Colorpicker" }
	for _, name in ipairs(names) do
		local orig = sec[name]
		if type(orig) == "function" then
			sec[name] = function(self, cfg, ...)
				if type(cfg) == "table" then M.wrapCallback(cfg, tag) end
				return orig(self, cfg, ...)
			end
		end
	end
	sec.__aioveWrapped = true
	return sec
end
M.watchdogStarted = false
function M.startWatchdog()
	if M.watchdogStarted then return end
	M.watchdogStarted = true
	local rebuilt = false
	task.spawn(function()
		while true do
			task.wait(5)
			if M.shutdown then break end
			local alive = false
			pcall(function()
				local gui = M.mainWindow and M.mainWindow.Parent
				alive = gui ~= nil and gui.Parent ~= nil
			end)
			if not alive and not rebuilt and M.WindUI then
				rebuilt = true
				pcall(M.logErr, "看门狗", "主界面消失，重建一次", 1)
				pcall(function()
					M.mainWindow = nil
					M.createMainWindow()
				end)
			end
		end
	end)
end
function M.addCollapse(frame, expandedSize, collapsedHeight)
	local collapsed = false
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(22, 20)
	btn.Position = UDim2.new(1, -26, 0, 1)
	btn.BackgroundColor3 = Color3.fromRGB(46, 52, 66)
	btn.BackgroundTransparency = 0.3
	btn.BorderSizePixel = 0
	btn.Text = "−"
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.TextColor3 = Color3.fromRGB(226, 232, 240)
	btn.ZIndex = 20
	btn.Parent = frame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
	local function collect()
		local list = {}
		for _, ch in ipairs(frame:GetChildren()) do
			if ch ~= btn and ch:IsA("GuiObject") then
				local isTitle = (ch:IsA("TextLabel") or ch:IsA("TextButton")) and ch.Position.Y.Offset <= 6
				if not isTitle then table.insert(list, ch) end
			end
		end
		return list
	end
	btn.MouseButton1Click:Connect(function()
		collapsed = not collapsed
		if collapsed then
			frame.Size = UDim2.fromOffset(expandedSize.X.Offset, collapsedHeight or 26)
			btn.Text = "+"
			for _, ch in ipairs(collect()) do pcall(function() ch.Visible = false end) end
		else
			frame.Size = expandedSize
			btn.Text = "−"
			for _, ch in ipairs(frame:GetChildren()) do
				if ch:IsA("GuiObject") then pcall(function() ch.Visible = true end) end
			end
		end
	end)
	return btn
end
function M.createAntiFlyPanel()
	M.destroyAntiFlyPanel()
	if not M.AntiFlyPanel.shown then return end
	local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
	if not parent then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = M.randName("AioveAntiFlyPanel_")
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 997
	gui.Parent = parent
	M.AntiFlyPanel.gui = gui
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(96, 254)
	frame.Position = UDim2.new(0, 20, 0.45, -127)
	frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
	M.enableSafeDrag(frame)
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -8, 0, 22)
	title.Position = UDim2.fromOffset(4, 2)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 12
	title.TextColor3 = Color3.fromRGB(120, 255, 160)
	title.Text = "防回拉飞行"
	title.Parent = frame
	pcall(function() M.addCollapse(frame, UDim2.fromOffset(96, 254), 26) end)
	local function makeBtn(text, y, action)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -12, 0, 30)
		b.Position = UDim2.fromOffset(6, y)
		b.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamSemibold
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(230, 230, 235)
		b.Text = text
		b.Parent = frame
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		b.MouseButton1Click:Connect(function()
			pcall(action)
		end)
		return b
	end
	local flyBtn
	local function refreshFlyBtn()
		if not flyBtn then return end
		flyBtn.Text = M.AntiFly.active and "停止飞行" or "开始飞行"
		flyBtn.BackgroundColor3 = M.AntiFly.active and Color3.fromRGB(30, 80, 55) or Color3.fromRGB(40, 40, 48)
	end
	flyBtn = makeBtn("开始飞行", 26, function()
		if M.AntiFly.active then
			M.stopAntiFly()
		else
			M.startAntiFly()
		end
		refreshFlyBtn()
	end)
	local speedLabel
	local function refreshSpeed()
		if speedLabel then
			speedLabel.Text = "速度 " .. tostring(math.floor(M.getActiveFlySpeed()))
		end
	end
	makeBtn("减速 -50", 60, function()
		M.setActiveFlySpeed(M.getActiveFlySpeed() - 50)
		M.notifySpeedOver300(M.getActiveFlySpeed())
		refreshSpeed()
	end)
	makeBtn("加速 +50", 94, function()
		M.setActiveFlySpeed(M.getActiveFlySpeed() + 50)
		M.notifySpeedOver300(M.getActiveFlySpeed())
		refreshSpeed()
	end)
	speedLabel = Instance.new("TextLabel")
	speedLabel.Size = UDim2.new(1, -12, 0, 20)
	speedLabel.Position = UDim2.fromOffset(6, 128)
	speedLabel.BackgroundTransparency = 1
	speedLabel.Font = Enum.Font.GothamBold
	speedLabel.TextSize = 11
	speedLabel.TextColor3 = Color3.fromRGB(120, 255, 160)
	speedLabel.Text = "速度 " .. tostring(math.floor(M.getActiveFlySpeed()))
	speedLabel.Parent = frame
	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -12, 0, 28)
	input.Position = UDim2.fromOffset(6, 150)
	input.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
	input.BorderSizePixel = 0
	input.Font = Enum.Font.GothamSemibold
	input.TextSize = 11
	input.TextColor3 = Color3.fromRGB(235, 235, 240)
	input.PlaceholderText = "输入速度"
	input.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
	input.Text = ""
	input.ClearTextOnFocus = true
	input.Parent = frame
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 6)
	input.FocusLost:Connect(function()
		local n = tonumber(input.Text)
		if n then
			M.setActiveFlySpeed(n)
			M.notifySpeedOver300(M.getActiveFlySpeed())
			refreshSpeed()
		end
		input.Text = ""
	end)
	makeBtn("进阶防回拉", 184, function()
		if M.PlayerConfig and M.PlayerConfig.flyProEnabled then
			M.stopAntiFlyPro()
		else
			M.startAntiFlyPro()
		end
	end)
	makeBtn("关闭", 218, function()
		M.AntiFlyPanel.shown = false
		M.destroyAntiFlyPanel()
		M.stopAntiFly()
	end)
	refreshFlyBtn()
end
	M.AntiFlyPro = M.AntiFlyPro or { active = false, expected = nil, conns = {}, repull = 0 }
	-- ===== 进阶防回拉：三路写位，遇大跳变跟随服务器 =====
function M.startAntiFlyPro()
		if M.PlayerConfig.flyEnabled then M.stopPlayerFly() end
		if M.PlayerConfig.flyAntiEnabled then M.stopAntiFly() end
		M.stopAntiFlyPro()
		local _, hum, root = M.GetCharacter(M.LocalPlayer)
		if not root or not hum then
			M.PlayerConfig.flyProEnabled = true
			M.whenCharacterReady(M.startAntiFlyPro)
			return
		end
		M.AntiFlyPro.active = true
		M.AntiFlyPro.expected = root.Position
		M.PlayerConfig.flyProEnabled = true
		hum.PlatformStand = false
		hum.Sit = false
		hum.AutoRotate = false
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
		M.AntiFlyPro.conns[#M.AntiFlyPro.conns + 1] = M.RunService.RenderStepped:Connect(function(dt)
			if not M.AntiFlyPro.active then return end
			local _, h, r = M.GetCharacter(M.LocalPlayer)
			if not r or not h then return end
			pcall(function() r:SetNetworkOwner(M.LocalPlayer) end)
			local cam = M.Workspace.CurrentCamera
			local move = M.getMoveVector()
			local dir = Vector3.zero
			if cam then
				dir = cam.CFrame.RightVector * move.X + cam.CFrame.LookVector * (-move.Z)
				if dir.Magnitude > 1 then dir = dir.Unit end
			end
			if M.AntiFlyPro.vertical and M.AntiFlyPro.vertical ~= 0 then
				dir = dir + Vector3.new(0, M.AntiFlyPro.vertical, 0)
			end
			local target = dir * M.Guard.SpeedCap(tonumber(M.getActiveFlySpeed and M.getActiveFlySpeed() or M.PlayerConfig.flyAntiSpeed) or 30)
			pcall(function()
				r.AssemblyLinearVelocity = target
				r.AssemblyAngularVelocity = Vector3.zero
			end)
			local base = M.AntiFlyPro.expected or r.Position
			if (r.Position - base).Magnitude > 60 then
				M.AntiFlyPro.expected = r.Position
				M.AntiFlyPro.teleported = (M.AntiFlyPro.teleported or 0) + 1
				if M.AntiFlyPro.teleported >= 4 then
					M.AntiFlyPro.teleported = 0
					pcall(M.askTeleportStop, "进阶防回拉")
				end
				return
			end
			if (r.Position - base).Magnitude > (M.ANTIFLY_REPULL_THRESHOLD or 8) then
				M.AntiFlyPro.repull = (M.AntiFlyPro.repull or 0) + 1
				pcall(function()
					r.CFrame = CFrame.new(base) * (r.CFrame - r.CFrame.Position)
				end)
			end
			local want = base + target * dt
			if (r.Position - base).Magnitude > (M.ANTIFLY_REPULL_THRESHOLD or 8) then
				M.AntiFlyPro.repull = M.AntiFlyPro.repull + 1
				pcall(function()
					local rot2 = r.CFrame - r.CFrame.Position
					r.CFrame = CFrame.new(want) * rot2
					r.AssemblyLinearVelocity = target
				end)
			end
			M.AntiFlyPro.expected = want
		end)
		M.AntiFlyPro.conns[#M.AntiFlyPro.conns + 1] = M.RunService.Stepped:Connect(function()
			if not M.AntiFlyPro.active then return end
			local _, h, r = M.GetCharacter(M.LocalPlayer)
			if not r then return end
			pcall(function() r:SetNetworkOwner(M.LocalPlayer) end)
			local exp = M.AntiFlyPro.expected
			if exp and (r.Position - exp).Magnitude > (M.ANTIFLY_REPULL_THRESHOLD or 8) then
				r.CFrame = CFrame.new(exp) * (r.CFrame - r.CFrame.Position)
			end
		end)
		M.AntiFlyPro.conns[#M.AntiFlyPro.conns + 1] = M.RunService.Heartbeat:Connect(function()
			if not M.AntiFlyPro.active then return end
			local _, h, r = M.GetCharacter(M.LocalPlayer)
			if not r then return end
			pcall(function()
				r:SetNetworkOwner(M.LocalPlayer)
				local exp = M.AntiFlyPro.expected
				if exp and (r.Position - exp).Magnitude > (M.ANTIFLY_REPULL_THRESHOLD or 8) then
					local rot3 = r.CFrame - r.CFrame.Position
					r.CFrame = CFrame.new(exp) * rot3
				end
				if h then
					h.PlatformStand = false
					h.Sit = false
					h.AutoRotate = false
				end
			end)
		end)
	end
	M.V3Quick = M.V3Quick or { shown = false, gui = nil }
	function M.createV3Quick()
		if M.V3Quick.gui then M.V3Quick.gui:Destroy(); M.V3Quick.gui = nil end
		if not M.V3Quick.shown then return end
		local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
		if not parent then return end
		local gui = Instance.new("ScreenGui")
		gui.Name = "AioveV3Quick"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 995
		gui.Parent = parent
		M.V3Quick.gui = gui
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromOffset(96, 82)
		frame.Position = UDim2.new(0, 20, 0.62, 0)
		frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
		frame.BackgroundTransparency = 0.15
		frame.BorderSizePixel = 0
		frame.Active = true
		M.enableSafeDrag(frame)
		frame.Parent = gui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
		local head = Instance.new("TextLabel")
		head.Size = UDim2.new(1, -8, 0, 16)
		head.Position = UDim2.fromOffset(4, 0)
		head.BackgroundTransparency = 1
		head.Font = Enum.Font.GothamBold
		head.TextSize = 10
		head.TextColor3 = Color3.fromRGB(120, 255, 160)
		head.Text = "V3 飞行"
		head.Parent = frame
		local spd = Instance.new("TextLabel")
		spd.Size = UDim2.new(1, -8, 0, 18)
		spd.Position = UDim2.fromOffset(4, 16)
		spd.BackgroundTransparency = 1
		spd.Font = Enum.Font.Gotham
		spd.TextSize = 10
		spd.TextColor3 = Color3.fromRGB(190, 196, 208)
		spd.Text = "速度 " .. tostring(math.floor(M.getActiveFlySpeed and M.getActiveFlySpeed() or tonumber(M.PlayerConfig.flySpeed) or 30))
		spd.Parent = frame
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -12, 0, 34)
		btn.Position = UDim2.fromOffset(6, 44)
		btn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
		btn.BorderSizePixel = 0
		btn.Font = Enum.Font.GothamSemibold
		btn.TextSize = 12
		btn.TextColor3 = Color3.fromRGB(232, 232, 238)
		btn.Parent = frame
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
		local function refresh()
			local on = M.PlayerConfig.flyEnabled and M.PlayerConfig.flyVersion == "飞行 V3（兼容）"
			btn.Text = on and "关闭" or "开启"
			btn.TextColor3 = on and Color3.fromRGB(120, 255, 160) or Color3.fromRGB(232, 232, 238)
			pcall(function()
				spd.Text = "速度 " .. tostring(math.floor(M.getActiveFlySpeed and M.getActiveFlySpeed() or tonumber(M.PlayerConfig.flySpeed) or 30))
			end)
		end
		refresh()
		btn.MouseButton1Click:Connect(function()
			local on = M.PlayerConfig.flyEnabled and M.PlayerConfig.flyVersion == "飞行 V3（兼容）"
			pcall(function()
				if on then
					M.stopPlayerFly()
				else
					M.PlayerConfig.flyVersion = "飞行 V3（兼容）"
					M.startPlayerFly()
				end
			end)
			task.wait(0.1)
			refresh()
		end)
		task.spawn(function()
			while M.V3Quick.gui and M.V3Quick.gui.Parent do
				task.wait(0.4)
				pcall(refresh)
			end
		end)
	end
	function M.destroyV3Quick()
		if M.V3Quick.gui then M.V3Quick.gui:Destroy(); M.V3Quick.gui = nil end
	end
	M.AntiFlyUltra = M.AntiFlyUltra or { active = false, conns = {}, expected = nil }
	-- ===== 究极防回拉：三路写位，从不认输 =====
function M.startAntiFlyUltra()
		pcall(function() M.stopAntiFlyPro() end)
		pcall(function() M.stopAntiFly() end)
		M.stopAntiFlyUltra()
		local _, hum, root = M.GetCharacter(M.LocalPlayer)
		if not root or not hum then
			M.PlayerConfig.flyUltraEnabled = true
			M.whenCharacterReady(M.startAntiFlyUltra)
			return
		end
		M.AntiFlyUltra.active = true
		M.AntiFlyUltra.expected = root.Position
		M.PlayerConfig.flyUltraEnabled = true
		hum.PlatformStand = false
		hum.Sit = false
		hum.AutoRotate = false
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
		local function dirFromCam()
			local cam = M.Workspace.CurrentCamera
			local move = M.getMoveVector()
			local dir = Vector3.zero
			if cam then
				dir = cam.CFrame.RightVector * move.X + cam.CFrame.LookVector * (-move.Z)
				if dir.Magnitude > 1 then dir = dir.Unit end
			end
			return dir
		end
		M.AntiFlyUltra.conns[#M.AntiFlyUltra.conns + 1] = M.RunService.RenderStepped:Connect(function(dt)
			if not M.AntiFlyUltra.active then return end
			local _, h, r = M.GetCharacter(M.LocalPlayer)
			if not r or not h then return end
			pcall(function() r:SetNetworkOwner(M.LocalPlayer) end)
			local spd = tonumber(M.getActiveFlySpeed and M.getActiveFlySpeed() or M.PlayerConfig.flyAntiSpeed) or 30
			local target = dirFromCam() * spd
			local base = M.AntiFlyUltra.expected or r.Position
			local want = base + target * dt
			pcall(function()
				local rot = r.CFrame - r.CFrame.Position
				r.CFrame = CFrame.new(want) * rot
				r.AssemblyLinearVelocity = target
				r.AssemblyAngularVelocity = Vector3.zero
			end)
			M.AntiFlyUltra.expected = want
		end)
		M.AntiFlyUltra.conns[#M.AntiFlyUltra.conns + 1] = M.RunService.Stepped:Connect(function()
			if not M.AntiFlyUltra.active then return end
			local _, _, r = M.GetCharacter(M.LocalPlayer)
			local exp = M.AntiFlyUltra.expected
			if not r or not exp then return end
			if (r.Position - exp).Magnitude > 0.5 then
				pcall(function()
					r.CFrame = CFrame.new(exp) * (r.CFrame - r.CFrame.Position)
				end)
			end
		end)
		M.AntiFlyUltra.conns[#M.AntiFlyUltra.conns + 1] = M.RunService.Heartbeat:Connect(function()
			if not M.AntiFlyUltra.active then return end
			local _, h, r = M.GetCharacter(M.LocalPlayer)
			local exp = M.AntiFlyUltra.expected
			if not r or not exp then return end
			pcall(function()
				r:SetNetworkOwner(M.LocalPlayer)
				if (r.Position - exp).Magnitude > 0.5 then
					r.CFrame = CFrame.new(exp) * (r.CFrame - r.CFrame.Position)
				end
				if h then
					h.PlatformStand = false
					h.Sit = false
					h.AutoRotate = false
					h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
				end
			end)
		end)
	end
	M.WalkGuard = { mode = "关闭", conns = {}, expected = nil }
	function M.WalkGuard.stop()
		M.WalkGuard.mode = "关闭"
		for _, c in ipairs(M.WalkGuard.conns or {}) do pcall(function() c:Disconnect() end) end
		M.WalkGuard.conns = {}
		if M.WalkGuard.bindName then
			pcall(function() M.RunService:UnbindFromRenderStep(M.WalkGuard.bindName) end)
			M.WalkGuard.bindName = nil
		end
		M.WalkGuard.expected = nil
		M.WalkGuard.lastPos = nil
		M.WalkGuard.lastVel = nil
		M.WalkGuard.lastT = nil
		M.WalkGuard.lockUntil = 0
		M.WalkGuard.fixes = 0
	end
	-- ===== 移动防回拉：关闭/普通/进阶/究极（逐帧位移检测 + 锚点硬回写 + 反服务器抢夺） =====
function M.WalkGuard.start(mode)
		M.WalkGuard.stop()
		M.WalkGuard.mode = mode or "普通"
		if M.WalkGuard.mode == "关闭" then return end
		local _, hum, root = M.GetCharacter(M.LocalPlayer)
		if not root or not hum then
			M.whenCharacterReady(function() M.WalkGuard.start(mode) end)
			return
		end
		local ultra = (M.WalkGuard.mode == "究极")
		local pro = (M.WalkGuard.mode == "进阶") or ultra
		M.WalkGuard.expected = root.Position
		M.WalkGuard.lastPos = root.Position
		M.WalkGuard.lastVel = root.AssemblyLinearVelocity
		M.WalkGuard.lastT = os.clock()
		M.WalkGuard.lockUntil = 0
		M.WalkGuard.fixes = 0
		local function takeOwner(r)
			pcall(function() r:SetNetworkOwner(M.LocalPlayer) end)
			pcall(function()
				local g = getgenv and getgenv()
				if type(g) == "table" then
					for _, k in ipairs({ "setnetworkowner", "SetNetworkOwner", "networkowner" }) do
						if type(g[k]) == "function" then pcall(g[k], r, M.LocalPlayer) end
					end
				end
			end)
		end
		local function keepSpeed()
			local _, h = M.GetCharacter(M.LocalPlayer)
			if not h then return end
			if M.PlayerConfig.walkEnabled then
				local want = math.clamp(tonumber(M.PlayerConfig.walkSpeed) or 16, 1, 2000)
				if math.abs(h.WalkSpeed - want) > 0.05 then h.WalkSpeed = want end
			end
			if M.PlayerConfig.jumpEnabled then
				local wantJ = tonumber(M.PlayerConfig.jumpPower) or 50
				if math.abs((h.JumpPower or 0) - wantJ) > 0.05 then pcall(function() h.JumpPower = wantJ end) end
			end
		end
		keepSpeed()
		M.WalkGuard.conns[#M.WalkGuard.conns + 1] = M.RunService.Heartbeat:Connect(keepSpeed)
		if not pro then return end
		local writing = false
		local inGuard = false
		local function snapTo(r, pos)
			writing = true
			pcall(function()
				r.CFrame = CFrame.new(pos) * (r.CFrame - r.CFrame.Position)
			end)
			writing = false
		end
		local function guardStep()
			if inGuard then return end
			inGuard = true
			if M.WalkGuard.mode == "关闭" then inGuard = false return end
			local _, h, r = M.GetCharacter(M.LocalPlayer)
			if not r or not h then
				M.WalkGuard.lastPos = nil
				inGuard = false
				return
			end
			local now = os.clock()
			local p = r.Position
			local lastPos = M.WalkGuard.lastPos
			if not lastPos then
				M.WalkGuard.lastPos = p
				M.WalkGuard.lastT = now
				M.WalkGuard.lastVel = r.AssemblyLinearVelocity
				M.WalkGuard.expected = p
				inGuard = false
				return
			end
			local locked = now < (M.WalkGuard.lockUntil or 0)
			if locked then
				local off = (p - lastPos).Magnitude
				if off > 0.05 then
					snapTo(r, lastPos)
					pcall(function()
						local back = (lastPos - p)
						if back.Magnitude > 0.05 and r.AssemblyLinearVelocity:Dot(back.Unit) < 0 then
							r.AssemblyLinearVelocity = Vector3.zero
						end
					end)
					M.WalkGuard.lastT = now
				else
					M.WalkGuard.lastT = now
					M.WalkGuard.lastVel = r.AssemblyLinearVelocity
				end
				if ultra then
					takeOwner(r)
					pcall(function()
						if h.PlatformStand then h.PlatformStand = false end
					end)
				end
				inGuard = false
				return
			end
			local dt = math.max(now - (M.WalkGuard.lastT or now), 1 / 240)
			local lastVel = M.WalkGuard.lastVel or r.AssemblyLinearVelocity
			local wantSpeed = math.clamp(tonumber(M.PlayerConfig.walkSpeed) or 16, 1, 2000)
			local allow = math.max(wantSpeed, lastVel.Magnitude, 16) * dt * (ultra and 1.35 or 1.6) + (ultra and 0.6 or 1.6)
			local moved = (p - lastPos).Magnitude
			if moved > allow then
				M.WalkGuard.fixes = (M.WalkGuard.fixes or 0) + 1
				M.WalkGuard.lockUntil = now + (ultra and 1.6 or 1.0)
				M.WalkGuard.expected = lastPos
				snapTo(r, lastPos)
				pcall(function()
					local back = (lastPos - p)
					if back.Magnitude > 0.05 and r.AssemblyLinearVelocity:Dot(back.Unit) < 0 then
						r.AssemblyLinearVelocity = Vector3.zero
					end
				end)
				M.WalkGuard.lastT = now
				inGuard = false
				return
			end
			M.WalkGuard.lastPos = p
			M.WalkGuard.lastT = now
			M.WalkGuard.lastVel = r.AssemblyLinearVelocity
			M.WalkGuard.expected = p
			if ultra then
				takeOwner(r)
				pcall(function()
					if h.PlatformStand then h.PlatformStand = false end
				end)
			end
			inGuard = false
		end
		M.WalkGuard.conns[#M.WalkGuard.conns + 1] = M.RunService.RenderStepped:Connect(guardStep)
		if ultra then
			M.WalkGuard.conns[#M.WalkGuard.conns + 1] = M.RunService.Stepped:Connect(guardStep)
		end
		pcall(function()
			M.WalkGuard.conns[#M.WalkGuard.conns + 1] = root:GetPropertyChangedSignal("CFrame"):Connect(function()
				if writing then return end
				if M.WalkGuard.mode == "关闭" then return end
				guardStep()
			end)
		end)
		if ultra then
			local bn = "__AioveWG_" .. tostring(math.random(100000, 999999))
			M.WalkGuard.bindName = bn
			pcall(function()
				M.RunService:BindToRenderStep(bn, Enum.RenderPriority.Last.Value, guardStep)
			end)
		end
	end
	function M.stopAntiFlyUltra()
		M.AntiFlyUltra = M.AntiFlyUltra or { conns = {} }
		M.AntiFlyUltra.active = false
		for _, c in ipairs(M.AntiFlyUltra.conns or {}) do pcall(function() c:Disconnect() end) end
		M.AntiFlyUltra.conns = {}
		M.PlayerConfig.flyUltraEnabled = false
	end
	function M.stopAntiFlyPro()
		M.AntiFlyPro = M.AntiFlyPro or { conns = {} }
		M.AntiFlyPro.active = false
		for _, c in ipairs(M.AntiFlyPro.conns or {}) do pcall(function() c:Disconnect() end) end
		M.AntiFlyPro.conns = {}
		M.PlayerConfig.flyProEnabled = false
	end
	-- ===== 普通防回拉：速度驱动 + 小偏差纠正 =====
function M.antiFlyMove(_, dt)
	if not M.AntiFly.active then return end
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum or hum.Health <= 0 then return end
	pcall(function() root:SetNetworkOwner(M.LocalPlayer) end)
	pcall(function() root:CanSetNetworkOwnership() end)
	local cam = M.Workspace.CurrentCamera
	local move = M.getMoveVector()
	local dir = Vector3.zero
	if cam then
		dir = cam.CFrame.RightVector * move.X + cam.CFrame.LookVector * (-move.Z)
		if dir.Magnitude > 1 then dir = dir.Unit end
	else
		local worldMove = hum.MoveDirection
		if worldMove.Magnitude > 0.01 then dir = worldMove.Unit end
	end
	if M.AntiFly.vertical and M.AntiFly.vertical ~= 0 then
		dir = dir + Vector3.new(0, M.AntiFly.vertical, 0)
	end
	if M.PlayerConfig.flyByCamera and cam then
		dir = cam.CFrame.LookVector
	end
	local spd = M.Guard.SpeedCap(tonumber(M.getActiveFlySpeed and M.getActiveFlySpeed() or M.PlayerConfig.flyAntiSpeed) or 30)
	if M.PlayerConfig.flySmooth then spd = math.min(spd, 120) end
	local target = dir * spd
	pcall(function()
		if M.PlayerConfig.flySmooth then
			root.AssemblyLinearVelocity = root.AssemblyLinearVelocity:Lerp(target, 0.45)
		else
			root.AssemblyLinearVelocity = target
		end
		root.AssemblyAngularVelocity = Vector3.zero
	end)
	if M.AntiFly.expected then
		local drift = (root.Position - M.AntiFly.expected).Magnitude
		if drift > M.ANTIFLY_REPULL_THRESHOLD then
			M.AntiFly.repull = M.AntiFly.repull + 1
		end
	end
	M.AntiFly.expected = root.Position
	hum.PlatformStand = false
	hum.Sit = false
	hum.AutoRotate = false
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
end
M.__tpAsked = false
function M.askTeleportStop(mode)
	if M.__tpAsked then return end
	M.__tpAsked = true
	task.delay(20, function() M.__tpAsked = false end)
	local content = "检测到你被服务器强制拉回多次（当前模式：" .. tostring(mode) .. "）。\n\n继续开着会出现「传回 → 又飞回」的来回闪；关闭后可以正常落地交互。\n\n是否关闭？"
	local okDialog = false
	pcall(function()
		if M.mainWindow and M.mainWindow.Dialog then
			M.mainWindow:Dialog({
				Title = "已被强制拉回多次",
				Content = content,
				Icon = "triange-alert",
				Buttons = {
					{
						Title = "关闭防回拉",
						Variant = "Primary",
						Callback = function()
							pcall(function()
								if mode == "进阶" then M.stopAntiFlyPro() else M.stopAntiFly() end
								if M.WindUI and M.WindUI.Notify then
									M.WindUI:Notify({Title = "已关闭", Content = "防回拉已停止", Duration = 3})
								end
							end)
						end,
					},
					{ Title = "继续（可能来回闪）", Variant = "Secondary", Callback = function() end },
				},
			})
			okDialog = true
		end
	end)
	if not okDialog then
		pcall(function()
			if M.WindUI and M.WindUI.Notify then
				M.WindUI:Notify({Title = "被强制拉回多次", Content = "建议关闭防回拉（" .. tostring(mode) .. "）以便落地交互", Duration = 8})
			end
		end)
	end
end
function M.antiFlyPostPhysics()
	if not M.AntiFly.active then return end
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then return end
	local exp = M.AntiFly.expected
	if not exp then return end
	local drift = (root.Position - exp).Magnitude
	if drift > 60 then
		M.AntiFly.tp = (M.AntiFly.tp or 0) + 1
		M.AntiFly.expected = root.Position
		M.AntiFly.lastPos = root.Position
		M.AntiFly.guardUntil = nil
		if (M.AntiFly.tp or 0) >= 3 then
			M.AntiFly.tp = 0
			pcall(M.askTeleportStop, "普通防回拉")
		end
		return
	end
	if drift > M.ANTIFLY_REPULL_THRESHOLD then
		M.AntiFly.repull = (M.AntiFly.repull or 0) + 1
		M.AntiFly.guardUntil = os.clock() + 1
		pcall(function()
			local ratio = math.clamp(drift / 40, 0.3, 0.85)
			local back = exp - (root.Position - exp) * (1 - ratio)
			root.CFrame = CFrame.new(back) * (root.CFrame - root.CFrame.Position)
			local v = root.AssemblyLinearVelocity
			if v.Magnitude > 1 then
				local dir = (exp - root.Position)
				if dir.Magnitude > 0.1 and v:Dot(dir.Unit) < 0 then
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end)
	elseif M.AntiFly.guardUntil and os.clock() < M.AntiFly.guardUntil then
		pcall(function()
			root.CFrame = CFrame.new(exp) * (root.CFrame - root.CFrame.Position)
		end)
	end
	M.AntiFly.lastPos = root.Position
end
        function M.startAntiFly()
	if M.PlayerConfig.flyEnabled then
		M.stopPlayerFly()
	end
	M.stopAntiFly()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then
		M.PlayerConfig.flyAntiEnabled = true
		M.whenCharacterReady(M.startAntiFly)
		return
	end
	M.AntiFly.active = true
	M.AntiFly.expected = root.Position
	M.AntiFly.repull = 0
	M.PlayerConfig.flyAntiEnabled = true
	hum.PlatformStand = false
	hum.Sit = false
	hum.AutoRotate = false
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
	M.AntiFly.conn = M.RunService.Stepped:Connect(M.antiFlyMove)
	M.AntiFly.connPost = M.RunService.Heartbeat:Connect(M.antiFlyPostPhysics)
end
        M.destroyPlayerQuick = nil
        M.playerV2QuickShown = false
        M.playerV2QuickGui = nil
        M.playerV2QuickButton = nil
        M.playerV2QuickPos = UDim2.new(0,20,0.55,0)
        M.createPlayerV2Quick = nil
        M.destroyPlayerV2Quick = nil
        M.updatePlayerV2Quick = nil
        function M.startFlightV3()
	M.clearPhysicalFly()
	M.clearWarpFly()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then return end
	M.PlayerConfig.flyEnabled = true
	hum.PlatformStand = false
	hum.Sit = false
	hum.AutoRotate = false
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
	M.PlayerRuntime.flyConn = M.RunService.RenderStepped:Connect(function(dt)
		if not M.PlayerConfig.flyEnabled or M.PlayerConfig.flyVersion ~= "飞行 V3（兼容）" then return end
		local _, h, r = M.GetCharacter(M.LocalPlayer)
		local cam = M.Workspace.CurrentCamera
		if not h or not r or not cam then return end
		local dir
		if M.PlayerConfig.flyByCamera then
		else
			local move = M.getMoveVector()
			dir = cam.CFrame.RightVector * move.X + cam.CFrame.LookVector * (-move.Z)
			if dir.Magnitude > 1 then dir = dir.Unit end
		end
		local spd = M.Guard.SpeedCap(M.getActiveFlySpeed and M.getActiveFlySpeed() or M.PlayerConfig.flySpeed)
		if M.PlayerConfig.flySmooth then
			spd = math.min(spd, 120)
		end
		local target = dir * spd
		pcall(function()
			if M.PlayerConfig.flySmooth then
				local cur = r.AssemblyLinearVelocity
				r.AssemblyLinearVelocity = cur:Lerp(target, 0.45)
				r.AssemblyAngularVelocity = Vector3.zero * 0.5
			else
				r.AssemblyLinearVelocity = target
				r.AssemblyAngularVelocity = Vector3.zero
			end
		end)
	end)
	M.updatePlayerQuick()
end
        function M.startPlayerFly()
	if M.PlayerConfig and M.PlayerConfig.flyVersion == "低检测飞行" then
		pcall(M.startLowFly)
		return
	end
	if M.AntiFly.active then
		M.stopAntiFly()
	end
	local _, flyHum, flyRoot = M.GetCharacter(M.LocalPlayer)
	if not flyRoot or not flyHum then
		M.whenCharacterReady(M.startPlayerFly)
		return
	end
	if M.PlayerConfig.flyVersion == "飞行 V3（兼容）" then
		if M.destroyPlayerQuick then M.destroyPlayerQuick() end
		M.startFlightV3()
		if M.playerV2QuickShown then M.createPlayerV2Quick() end
		task.defer(M.updatePlayerV2Quick)
	elseif M.PlayerConfig.flyVersion == "飞行 V2" then
		if M.destroyPlayerQuick then M.destroyPlayerQuick() end
		M.startFlightV2()
		if M.playerV2QuickShown then M.createPlayerV2Quick() end
		task.defer(M.updatePlayerV2Quick)
	else
		M.destroyPlayerV2Quick()
		M.startFlightV1()
		if M.playerQuickShown then M.createPlayerQuick() end
	end
end
M.destroyPlayerQuick = function()
	if M.playerQuickRainbow then M.playerQuickRainbow:Disconnect(); M.playerQuickRainbow=nil end
	if M.playerQuickGui then M.playerQuickGui:Destroy(); M.playerQuickGui=nil end
	M.playerQuickButton=nil
	M.playerQuickUpButton=nil
	M.playerQuickDownButton=nil
end
M.destroyPlayerV2Quick = function()
	if M.playerV2QuickGui then
		M.playerV2QuickGui:Destroy()
		M.playerV2QuickGui=nil
	end
	M.playerV2QuickButton=nil
end
M.updatePlayerV2Quick = function()
	if not M.playerV2QuickButton then return end
	M.playerV2QuickButton.Text = M.PlayerConfig.flyEnabled and "飞行 V2：开" or "飞行 V2：关"
	M.playerV2QuickButton.TextColor3 = M.PlayerConfig.flyEnabled and Color3.fromRGB(0,255,120) or Color3.fromRGB(255,120,120)
end
M.createPlayerV2Quick = function()
	M.destroyPlayerV2Quick()
	if not M.playerV2QuickShown then return end
	M.playerV2QuickGui=Instance.new("ScreenGui")
	M.playerV2QuickGui.Name="PlayerFlyV2Control"
	M.playerV2QuickGui.ResetOnSpawn=false
	M.playerV2QuickGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	M.playerV2QuickGui.Parent=M.UI_PARENT or M.resolveGuiParent()
	local panel=Instance.new("Frame")
	panel.Size=UDim2.new(0,118,0,48)
	panel.Position=M.playerV2QuickPos
	panel.BackgroundColor3=Color3.fromRGB(20,20,20)
	panel.BackgroundTransparency=0.18
	panel.BorderSizePixel=0
	panel.Active=true
	M.enableSafeDrag(panel)
	panel.Parent=M.playerV2QuickGui
	local pc=Instance.new("UICorner",panel); pc.CornerRadius=UDim.new(0,12)
	local ps=Instance.new("UIStroke",panel); ps.Thickness=1.5
	M.playerV2QuickButton=Instance.new("TextButton")
	M.playerV2QuickButton.Size=UDim2.new(1,-12,1,-12)
	M.playerV2QuickButton.Position=UDim2.new(0,6,0,6)
	M.playerV2QuickButton.BackgroundColor3=Color3.fromRGB(35,35,35)
	M.playerV2QuickButton.BorderSizePixel=0
	M.playerV2QuickButton.Font=Enum.Font.GothamSemibold
	M.playerV2QuickButton.TextSize=12
	M.playerV2QuickButton.Parent=panel
	local bc=Instance.new("UICorner",M.playerV2QuickButton); bc.CornerRadius=UDim.new(0,8)
	M.playerV2QuickButton.MouseButton1Click:Connect(function()
		M.PlayerConfig.flyVersion="飞行 V2"
		if M.PlayerConfig.flyEnabled then M.stopPlayerFly() else M.startPlayerFly() end
		M.updatePlayerV2Quick()
	end)
	panel:GetPropertyChangedSignal("Position"):Connect(function()
		if not M.playerQuickLocked then M.playerV2QuickPos=panel.Position end
	end)
	M.updatePlayerV2Quick()
end
        function M.createPlayerQuick()
	M.destroyPlayerQuick()
	if M.PlayerConfig.flyVersion ~= "飞行 V1" then return end
	if not M.playerQuickShown then return end
	M.playerQuickGui=Instance.new("ScreenGui")
	M.playerQuickGui.Name="PlayerFlyV1Control"
	M.playerQuickGui.ResetOnSpawn=false
	M.playerQuickGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	M.playerQuickGui.Parent=M.UI_PARENT or M.resolveGuiParent()
	local panel=Instance.new("Frame")
	panel.Size=UDim2.new(0,118,0,92)
	panel.Position=M.playerQuickPos
	panel.BackgroundColor3=Color3.fromRGB(20,20,20)
	panel.BackgroundTransparency=0.18
	panel.BorderSizePixel=0
	panel.Active=true
	M.enableSafeDrag(panel)
	panel.Parent=M.playerQuickGui
	local panelCorner=Instance.new("UICorner")
	panelCorner.CornerRadius=UDim.new(0,12)
	panelCorner.Parent=panel
	local panelStroke=Instance.new("UIStroke")
	panelStroke.Thickness=1.5
	panelStroke.Parent=panel
	M.playerQuickButton=Instance.new("TextButton")
	M.playerQuickButton.Size=UDim2.new(1,-12,0,30)
	M.playerQuickButton.Position=UDim2.new(0,6,0,6)
	M.playerQuickButton.BackgroundColor3=Color3.fromRGB(35,35,35)
	M.playerQuickButton.BorderSizePixel=0
	M.playerQuickButton.Font=Enum.Font.GothamSemibold
	M.playerQuickButton.TextSize=12
	M.playerQuickButton.Parent=panel
	local bc=Instance.new("UICorner",M.playerQuickButton); bc.CornerRadius=UDim.new(0,8)
	M.playerQuickUpButton=Instance.new("TextButton")
	M.playerQuickUpButton.Size=UDim2.new(0.5,-8,0,34)
	M.playerQuickUpButton.Position=UDim2.new(0,6,0,48)
	M.playerQuickUpButton.Text="▲ 上升"
	M.playerQuickUpButton.BackgroundColor3=Color3.fromRGB(30,80,55)
	M.playerQuickUpButton.BorderSizePixel=0
	M.playerQuickUpButton.Font=Enum.Font.GothamSemibold
	M.playerQuickUpButton.TextSize=12
	M.playerQuickUpButton.Parent=panel
	local uc=Instance.new("UICorner",M.playerQuickUpButton); uc.CornerRadius=UDim.new(0,8)
	M.playerQuickDownButton=Instance.new("TextButton")
	M.playerQuickDownButton.Size=UDim2.new(0.5,-8,0,34)
	M.playerQuickDownButton.Position=UDim2.new(0.5,2,0,48)
	M.playerQuickDownButton.Text="▼ 下降"
	M.playerQuickDownButton.BackgroundColor3=Color3.fromRGB(80,45,45)
	M.playerQuickDownButton.BorderSizePixel=0
	M.playerQuickDownButton.Font=Enum.Font.GothamSemibold
	M.playerQuickDownButton.TextSize=12
	M.playerQuickDownButton.Parent=panel
	local dc=Instance.new("UICorner",M.playerQuickDownButton); dc.CornerRadius=UDim.new(0,8)
	M.playerQuickRainbow=M.RunService.RenderStepped:Connect(function()
		local t = os.clock()
		if t - (M.playerQuickRainbowLast or 0) < 0.15 then return end
		M.playerQuickRainbowLast = t
		if panelStroke.Parent then panelStroke.Color=M.GetRainbowColor(5) end
	end)
	M.updatePlayerQuick()
	M.playerQuickButton.MouseButton1Click:Connect(function()
		if M.PlayerConfig.flyEnabled then M.stopPlayerFly() else M.startPlayerFly() end
		if M.playerFlyToggle then
			if type(M.playerFlyToggle.Set) == "function" then
				pcall(function() M.playerFlyToggle:Set(M.PlayerConfig.flyEnabled, false, true) end)
			elseif type(M.playerFlyToggle.SetState) == "function" then
				pcall(function() M.playerFlyToggle:SetState(M.PlayerConfig.flyEnabled) end)
			end
		end
	end)
	local function bindVertical(button,value)
		button.MouseButton1Down:Connect(function() M.playerQuickPanelVertical=value end)
		button.MouseButton1Up:Connect(function() if M.playerQuickPanelVertical==value then M.playerQuickPanelVertical=0 end end)
		button.InputEnded:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
				if M.playerQuickPanelVertical==value then M.playerQuickPanelVertical=0 end
			end
		end)
	end
	bindVertical(M.playerQuickUpButton,1)
	bindVertical(M.playerQuickDownButton,-1)
	panel:GetPropertyChangedSignal("Position"):Connect(function()
		if not M.playerQuickLocked then M.playerQuickPos=panel.Position end
	end)
end
        M.noclipPartConnections = {}
        function M.applyNoclipPart(part)
	if not part or not part:IsA("BasePart") then return end
	if M.PlayerRuntime.collisionCache[part] == nil then
		M.PlayerRuntime.collisionCache[part] = part.CanCollide
	end
	part.CanCollide = false
end
        function M.restoreNoclip()
	for part, old in pairs(M.PlayerRuntime.collisionCache) do
		if part and part.Parent then
			pcall(function() part.CanCollide = old end)
		end
	end
	M.PlayerRuntime.collisionCache = {}
	for _, c in ipairs(M.noclipPartConnections) do pcall(function() c:Disconnect() end) end
	table.clear(M.noclipPartConnections)
end
        function M.stopNoclip()
	M.PlayerRuntime.noclipConn = nil
	M.restoreNoclip()
end
        function M.startNoclip()
	M.stopNoclip()
	if not M.PlayerConfig.noclip then return end
	local char = M.LocalPlayer.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do M.applyNoclipPart(part) end
	table.insert(M.noclipPartConnections, char.DescendantAdded:Connect(M.applyNoclipPart))
	M.PlayerRuntime.noclipConn = task.spawn(function()
		while M.PlayerConfig.noclip and M.LocalPlayer.Character == char and char.Parent do
			task.wait(0.25)
			for part in pairs(M.PlayerRuntime.collisionCache) do
				if part and part.Parent and part.CanCollide then part.CanCollide = false end
			end
		end
	end)
end
M.LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	M.PlayerRuntime.collisionCache = {}
	if M.settings and M.settings.forceThirdPerson then
		pcall(function()
			M.LocalPlayer.CameraMode = Enum.CameraMode.Classic
		end)
	end
	pcall(function() if M.PlayerNotify then M.PlayerNotify.refresh() end end)
	if M.PlayerConfig.walkEnabled then
		M.startWalkLoop()
	end
	if M.PlayerConfig.jumpEnabled then
		M.startJumpHandler()
	end
	if M.PlayerConfig.noclip then
		M.startNoclip()
	end
	if M.PlayerConfig.flyEnabled then
		local version = M.PlayerConfig.flyVersion
		M.PlayerConfig.flyEnabled = false
		task.wait(0.2)
		M.PlayerConfig.flyVersion = version
		M.startPlayerFly()
	end
	if M.PlayerConfig.flyAntiEnabled then
		M.PlayerConfig.flyAntiEnabled = false
		task.wait(0.2)
		M.startAntiFly()
	end
end)
        function M.updateNoclipQuick()
	if not noclipQuickButton then return end
	noclipQuickButton.Text = M.PlayerConfig.noclip and "穿墙: 开" or "穿墙: 关"
	noclipQuickButton.TextColor3 = M.PlayerConfig.noclip and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 120, 120)
end
        function M.destroyNoclipQuick()
	if noclipQuickRainbow then noclipQuickRainbow:Disconnect(); noclipQuickRainbow=nil end
	if noclipQuickGui then noclipQuickGui:Destroy(); noclipQuickGui=nil; noclipQuickButton=nil end
end
        function M.createNoclipQuick()
	M.destroyNoclipQuick()
	if not M.noclipQuickShown then return end
	noclipQuickGui=Instance.new("ScreenGui")
	noclipQuickGui.Name="NoclipQuickSwitch"
	noclipQuickGui.ResetOnSpawn=false
	noclipQuickGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	noclipQuickGui.Parent=M.UI_PARENT or M.resolveGuiParent()
	noclipQuickButton=Instance.new("TextButton")
	noclipQuickButton.Size=UDim2.new(0,80,0,35)
	noclipQuickButton.Position=M.noclipQuickPos
	noclipQuickButton.BackgroundColor3=Color3.fromRGB(20,20,20)
	noclipQuickButton.BackgroundTransparency=0.4
	noclipQuickButton.BorderSizePixel=0
	noclipQuickButton.Font=Enum.Font.GothamSemibold
	noclipQuickButton.TextSize=12
	noclipQuickButton.Active=true
	M.enableSafeDrag(noclipQuickButton)
	noclipQuickButton.Parent=noclipQuickGui
	local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,8); corner.Parent=noclipQuickButton
	local stroke=Instance.new("UIStroke"); stroke.Thickness=1.5; stroke.Parent=noclipQuickButton
	noclipQuickRainbow=M.RunService.RenderStepped:Connect(function()
		local t = os.clock()
		if t - (M.noclipQuickRainbowLast or 0) < 0.15 then return end
		M.noclipQuickRainbowLast = t
		if stroke.Parent then stroke.Color=M.GetRainbowColor(5) end
	end)
	M.updateNoclipQuick()
	noclipQuickButton.MouseButton1Click:Connect(function()
		M.PlayerConfig.noclip=not M.PlayerConfig.noclip
		if M.PlayerConfig.noclip then M.startNoclip() else M.stopNoclip() end
		M.updateNoclipQuick()
		if noclipToggle then
			if type(noclipToggle.Set) == "function" then
				pcall(function() noclipToggle:Set(M.PlayerConfig.noclip, false, true) end)
			elseif type(noclipToggle.SetState) == "function" then
				pcall(function() noclipToggle:SetState(M.PlayerConfig.noclip) end)
			end
		end
	end)
	noclipQuickButton:GetPropertyChangedSignal("Position"):Connect(function() M.noclipQuickPos=noclipQuickButton.Position end)
end
        M.VehicleFly = {
	active = false,
	speed = 80,
	version = "飞车 V2",
	bv = nil,
	bg = nil,
	conn = nil,
	root = nil,
	lastVelocity = Vector3.zero,
	hover = false,
	antiPull = false,
	vertical = 0,
	expected = nil,
	lowDetect = false,
	lowCap = 35,
}
        M.vehicleQuickGui = nil
        M.vehicleQuickButton = nil
        M.vehicleQuickShown = false
        M.vehicleQuickLocked = false
        M.vehicleQuickPos = UDim2.new(0, 10, 0.5, -25)
        M.vehicleQuickRainbow = nil
        function M.updateVehicleQuick()
	if M.vehicleQuickButton then
		M.vehicleQuickButton.Text = M.VehicleFly.active and "飞车：开" or "飞车：关"
		M.vehicleQuickButton.TextColor3 = M.VehicleFly.active and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 120, 120)
	end
	if M.vehicleQuickInfo then
		pcall(function()
			M.vehicleQuickInfo.Text = string.gsub(tostring(M.VehicleFly.version), "飞车 ", "") .. " · 速度 " .. tostring(math.floor(tonumber(M.VehicleFly.speed) or 80))
		end)
	end
	if M.vehicleQuickHoverBtn then
		pcall(function() M.vehicleQuickHoverBtn.Text = "悬停：" .. ((M.VehicleFly.hover and "开") or "关") end)
	end
	if M.vehicleQuickAntiBtn then
		pcall(function() M.vehicleQuickAntiBtn.Text = "防回拉：" .. ((M.VehicleFly.antiPull and "开") or "关") end)
	end
	if M.vehicleQuickLowBtn then
		pcall(function() M.vehicleQuickLowBtn.Text = "低检测：" .. ((M.VehicleFly.lowDetect and "开") or "关") end)
	end
	if M.vehicleQuickVerBtn then
		pcall(function() M.vehicleQuickVerBtn.Text = "版本：" .. (string.gsub(tostring(M.VehicleFly.version), "飞车 ", "")) end)
	end
	if M.vehicleQuickVertBtn then
		pcall(function() M.vehicleQuickVertBtn.Text = "垂直 " .. tostring(math.floor(tonumber(M.VehicleFly.vertical) or 0)) end)
	end
end
        function M.getVehicleRoot()
	local _, hum, charRoot = M.GetCharacter(M.LocalPlayer)
	if hum and hum.SeatPart and hum.SeatPart:IsA("BasePart") then
		local seat = hum.SeatPart
		local model = seat:FindFirstAncestorOfClass("Model")
		if model then
			if model.PrimaryPart and model.PrimaryPart:IsA("BasePart") then return model.PrimaryPart end
			if seat.AssemblyRootPart then return seat.AssemblyRootPart end
		end
		return seat.AssemblyRootPart or seat
	end
	if charRoot then
		local nearest, nearestDist
		for _, obj in ipairs(M.Workspace:GetDescendants()) do
			if obj:IsA("Model") and obj ~= charRoot.Parent then
				local seat = obj:FindFirstChildWhichIsA("VehicleSeat", true) or obj:FindFirstChildWhichIsA("Seat", true)
				local root = obj.PrimaryPart or (seat and seat:IsA("BasePart") and seat.AssemblyRootPart)
				if root and root:IsA("BasePart") and not root.Anchored then
					local d=(root.Position-charRoot.Position).Magnitude
					if d <= 80 and (not nearestDist or d < nearestDist) then nearest,nearestDist=root,d end
				end
			end
		end
		if nearest then return nearest end
		return charRoot
	end
	return nil
end
        function M.stopVehicleFly()
	M.VehicleFly.active = false
	if M.VehicleFly.conn then M.VehicleFly.conn:Disconnect(); M.VehicleFly.conn = nil end
	if M.VehicleFly.bv then M.VehicleFly.bv:Destroy(); M.VehicleFly.bv = nil end
	if M.VehicleFly.bg then M.VehicleFly.bg:Destroy(); M.VehicleFly.bg = nil end
	M.VehicleFly.root = nil
	M.VehicleFly.lastVelocity = Vector3.zero
	M.updateVehicleQuick()
end
        function M.vehicleFlyV1Step(root, cam)
	local look=cam.CFrame.LookVector
	local flat=Vector3.new(look.X,0,look.Z)
	if flat.Magnitude<0.05 then flat=root.CFrame.LookVector end
	flat=flat.Unit
	local vertical=math.clamp(look.Y,-0.75,0.75)*M.VehicleFly.speed
	return flat*M.VehicleFly.speed+Vector3.new(0,vertical,0),CFrame.lookAt(root.Position,root.Position+flat,Vector3.yAxis)
end
        function M.vehicleFlyV2Step(root, cam)
	local direction=cam.CFrame.LookVector
	if direction.Magnitude<0.05 then direction=root.CFrame.LookVector end
	return direction.Unit*M.VehicleFly.speed,CFrame.lookAt(root.Position,root.Position+Vector3.new(direction.X,0,direction.Z),Vector3.yAxis)
end
        function M.vehicleFlyV3Step(root, cam)
	local direction=cam.CFrame.LookVector
	if direction.Magnitude<0.05 then direction=root.CFrame.LookVector end
	direction=direction.Unit
	local target=direction*M.VehicleFly.speed
	local alpha=math.clamp(0.12+M.VehicleFly.speed/2000,0.12,0.25)
	M.VehicleFly.lastVelocity=M.VehicleFly.lastVelocity:Lerp(target,alpha)
	local flat=Vector3.new(direction.X,0,direction.Z)
	if flat.Magnitude<0.05 then flat=root.CFrame.LookVector end
	return M.VehicleFly.lastVelocity,CFrame.lookAt(root.Position,root.Position+flat.Unit,Vector3.yAxis)
end
        function M.startVehicleFly()
	local root=M.getVehicleRoot()
	if not root then
		pcall(function() M.WindUI:Notify({Title="飞车",Content="附近没有可控制的车辆/物体",Duration=2.5}) end)
		return
	end
	M.stopVehicleFly()
	M.VehicleFly.active=true; M.VehicleFly.root=root; M.VehicleFly.lastVelocity=Vector3.zero
	M.VehicleFly.bv=Instance.new("BodyVelocity")
	M.VehicleFly.bv.Name=M.AC.RandomName()
	M.VehicleFly.bv.MaxForce=Vector3.new(1e9,1e9,1e9); M.VehicleFly.bv.P=50000; M.VehicleFly.bv.Velocity=Vector3.zero; M.VehicleFly.bv.Parent=root
	M.VehicleFly.bg=Instance.new("BodyGyro")
	M.VehicleFly.bg.Name=M.AC.RandomName()
	M.VehicleFly.bg.MaxTorque=Vector3.new(1e9,1e9,1e9); M.VehicleFly.bg.P=50000; M.VehicleFly.bg.D=1000; M.VehicleFly.bg.CFrame=root.CFrame; M.VehicleFly.bg.Parent=root
	M.VehicleFly.conn=M.RunService.Heartbeat:Connect(function(dt)
		if not M.VehicleFly.active or not M.VehicleFly.bv or not M.VehicleFly.bg then return end
		local currentRoot=M.VehicleFly.root
		if not currentRoot or not currentRoot.Parent then M.stopVehicleFly(); return end
		local cam=M.Workspace.CurrentCamera
		if not cam then return end
		local velocity,rotation
		if M.VehicleFly.version=="飞车 V1" then velocity,rotation=M.vehicleFlyV1Step(currentRoot,cam)
		elseif M.VehicleFly.version=="飞车 V3" then velocity,rotation=M.vehicleFlyV3Step(currentRoot,cam)
		else velocity,rotation=M.vehicleFlyV2Step(currentRoot,cam) end
		if M.VehicleFly.lowDetect then
			local cap = math.clamp(tonumber(M.VehicleFly.lowCap) or 35, 1, 80)
			local cur = M.VehicleFly.lastVelocity or Vector3.zero
			cur = cur:Lerp(velocity, math.min(1, (dt or 0.016) * 2.5))
			if cur.Magnitude > cap then cur = cur.Unit * cap end
			M.VehicleFly.lastVelocity = cur
			velocity = cur
			velocity = Vector3.new(velocity.X, math.clamp(velocity.Y, -12, 12), velocity.Z)
			local hit = M.lowRayDown and M.lowRayDown(currentRoot, 60, currentRoot) or nil
			if hit then
				local alt = currentRoot.Position.Y - hit.Position.Y
				if alt > 3 then
					velocity = Vector3.new(velocity.X, math.min(velocity.Y, 0) - math.min((alt - 3) * 4, 24), velocity.Z)
				end
			elseif velocity.Y > 0 then
				velocity = Vector3.new(velocity.X, 0, velocity.Z)
			end
		end
		if M.VehicleFly.hover then
			velocity = Vector3.zero
			rotation = currentRoot.CFrame
		else
			local vv = tonumber(M.VehicleFly.vertical) or 0
			if vv ~= 0 then
				velocity = velocity + Vector3.new(0, vv, 0)
			end
		end
		if M.VehicleFly.antiPull then
			pcall(function() currentRoot:SetNetworkOwner(M.LocalPlayer) end)
			local exp = M.VehicleFly.expected
			if exp == nil then
				M.VehicleFly.expected = currentRoot.Position
			elseif (currentRoot.Position - exp).Magnitude > math.max((tonumber(M.VehicleFly.speed) or 80) * 0.5, 24) then
				pcall(function()
					currentRoot.CFrame = CFrame.new(exp) * (currentRoot.CFrame - currentRoot.CFrame.Position)
					currentRoot.AssemblyLinearVelocity = Vector3.zero
				end)
			else
				M.VehicleFly.expected = exp + velocity * (dt or 0.016)
			end
		else
			M.VehicleFly.expected = nil
		end
		M.VehicleFly.bv.Velocity=velocity
		M.VehicleFly.bg.CFrame=rotation
	end)
	M.updateVehicleQuick()
end
        function M.destroyVehicleQuick()
	if M.vehicleQuickRainbow then M.vehicleQuickRainbow:Disconnect(); M.vehicleQuickRainbow = nil end
	if M.vehicleQuickGui then
		M.vehicleQuickGui:Destroy()
		M.vehicleQuickGui = nil
	end
	M.vehicleQuickButton = nil
	M.vehicleQuickInfo = nil
	M.vehicleQuickHoverBtn = nil
	M.vehicleQuickAntiBtn = nil
	M.vehicleQuickLowBtn = nil
	M.vehicleQuickVerBtn = nil
	M.vehicleQuickVertBtn = nil
end
        function M.createVehicleQuick()
	M.destroyVehicleQuick()
	if not M.vehicleQuickShown then return end
	M.vehicleQuickGui = Instance.new("ScreenGui")
	M.vehicleQuickGui.Name = "AioveVehiclePanel"
	M.vehicleQuickGui.ResetOnSpawn = false
	M.vehicleQuickGui.DisplayOrder = 994
	M.vehicleQuickGui.Parent = M.UI_PARENT or M.resolveGuiParent()
	local frame = Instance.new("Frame")
	frame.Name = "VehiclePanel"
	frame.Size = UDim2.fromOffset(108, 366)
	frame.Position = M.vehicleQuickPos or UDim2.new(0, 10, 0.5, -25)
	frame.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Active = not M.vehicleQuickLocked
	frame.Parent = M.vehicleQuickGui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
	M.enableSafeDrag(frame)
	do
		local stroke = Instance.new("UIStroke", frame)
		stroke.Thickness = 1.5
		M.vehicleQuickRainbow = M.RunService.RenderStepped:Connect(function()
			local t = os.clock()
			if t - (M.vehicleQuickRainbowLast or 0) < 0.15 then return end
			M.vehicleQuickRainbowLast = t
			if stroke.Parent then stroke.Color = M.GetRainbowColor(5) end
		end)
	end
	frame:GetPropertyChangedSignal("Position"):Connect(function()
		if not M.vehicleQuickLocked then M.vehicleQuickPos = frame.Position end
	end)
	local info = Instance.new("TextLabel")
	info.Size = UDim2.new(1, -8, 0, 18)
	info.Position = UDim2.fromOffset(4, 2)
	info.BackgroundTransparency = 1
	info.Font = Enum.Font.GothamBold
	info.TextSize = 10
	info.TextColor3 = Color3.fromRGB(120, 255, 160)
	info.Text = "V2 · 速度 80"
	info.Parent = frame
	M.vehicleQuickInfo = info
	local y = 22
	local function mk(text, h, cb)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -12, 0, h or 26)
		b.Position = UDim2.fromOffset(6, y)
		y = y + (h or 26) + 4
		b.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamSemibold
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(232, 232, 238)
		b.Text = text
		b.Parent = frame
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		b.MouseButton1Click:Connect(function() pcall(cb) end)
		return b
	end
	local function mkPair(l1, cb1, l2, cb2)
		local rowY = y
		y = y + 26
		local function mini(text, dx, cb)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0.5, -9, 0, 22)
			b.Position = UDim2.fromOffset(dx, rowY)
			b.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamSemibold
			b.TextSize = 10
			b.TextColor3 = Color3.fromRGB(232, 232, 238)
			b.Text = text
			b.Parent = frame
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
			b.MouseButton1Click:Connect(function() pcall(cb) end)
			return b
		end
		return mini(l1, 6, cb1), mini(l2, 57, cb2)
	end
	M.vehicleQuickButton = mk("飞车：关", 26, function()
		if M.VehicleFly.active then M.stopVehicleFly() else M.startVehicleFly() end
	end)
	M.vehicleQuickVerBtn = mk("版本：V2", 26, function()
		local order = { "飞车 V1", "飞车 V2", "飞车 V3" }
		local cur = M.VehicleFly.version
		local idx = 1
		for i, v in ipairs(order) do if v == cur then idx = i end end
		M.VehicleFly.version = order[(idx % #order) + 1]
		if M.VehicleFly.active then M.stopVehicleFly(); task.defer(function() pcall(M.startVehicleFly) end) end
		M.updateVehicleQuick()
	end)
	M.vehicleQuickHoverBtn = mk("悬停：关", 26, function()
		M.VehicleFly.hover = not M.VehicleFly.hover and true or false
		M.updateVehicleQuick()
	end)
	M.vehicleQuickAntiBtn = mk("防回拉：关", 26, function()
		M.VehicleFly.antiPull = not M.VehicleFly.antiPull and true or false
		M.VehicleFly.expected = nil
		M.updateVehicleQuick()
	end)
	M.vehicleQuickLowBtn = mk("低检测：关", 26, function()
		M.VehicleFly.lowDetect = not M.VehicleFly.lowDetect and true or false
		M.VehicleFly.lastVelocity = Vector3.zero
		M.updateVehicleQuick()
	end)
	mkPair("升 ↑", function()
		M.VehicleFly.vertical = math.clamp((tonumber(M.VehicleFly.vertical) or 0) + 25, -200, 200)
		M.updateVehicleQuick()
	end, "降 ↓", function()
		M.VehicleFly.vertical = math.clamp((tonumber(M.VehicleFly.vertical) or 0) - 25, -200, 200)
		M.updateVehicleQuick()
	end)
	M.vehicleQuickVertBtn = mk("垂直 0", 24, function()
		M.VehicleFly.vertical = 0
		M.updateVehicleQuick()
	end)
	mkPair("减速 -50", function()
		M.VehicleFly.speed = math.clamp((tonumber(M.VehicleFly.speed) or 80) - 50, 1, 2000)
		M.updateVehicleQuick()
	end, "加速 +50", function()
		M.VehicleFly.speed = math.clamp((tonumber(M.VehicleFly.speed) or 80) + 50, 1, 2000)
		M.updateVehicleQuick()
	end)
	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -12, 0, 24)
	input.Position = UDim2.fromOffset(6, y)
	y = y + 28
	input.BackgroundColor3 = Color3.fromRGB(34, 34, 42)
	input.BorderSizePixel = 0
	input.Font = Enum.Font.GothamSemibold
	input.TextSize = 11
	input.TextColor3 = Color3.fromRGB(235, 235, 240)
	input.PlaceholderText = "输速度"
	input.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
	input.Text = ""
	input.ClearTextOnFocus = true
	input.Parent = frame
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 6)
	input.FocusLost:Connect(function()
		local n = tonumber(input.Text)
		if n then M.VehicleFly.speed = math.clamp(n, 1, 2000) end
		input.Text = ""
		M.updateVehicleQuick()
	end)
	mkPair("车到身边", function()
		local root = M.getVehicleRoot()
		local _, _, cr = M.GetCharacter(M.LocalPlayer)
		if not root or not cr or root == cr then
			pcall(function() M.WindUI:Notify({Title="飞车", Content="附近没找到可控制的车辆", Duration=2.5}) end)
			return
		end
		pcall(function()
			root.CFrame = CFrame.new(cr.Position + cr.CFrame.LookVector * 4 + Vector3.new(0, 2, 0))
			root.AssemblyLinearVelocity = Vector3.zero
			M.WindUI:Notify({Title="飞车", Content="车辆已拉到身边", Duration=2})
		end)
	end, "下车", function()
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum and hum.Sit then
			pcall(function() hum.Sit = false; hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
		else
			pcall(function() M.WindUI:Notify({Title="飞车", Content="当前不在座位上", Duration=2}) end)
		end
	end)
	mk("关闭面板", 24, function()
		M.vehicleQuickShown = false
		M.destroyVehicleQuick()
		pcall(M.quickSync, "fw_veh", false)
	end)
	M.updateVehicleQuick()
end
        M.speedLimitEnabled = false
        M.originalGetSpeedLimit = nil
pcall(function()
	local Algorithms = require(M.ReplicatedStorage.Modules.Algorithms)
	M.originalGetSpeedLimit = Algorithms.getSpeedLimitAtPos
	Algorithms.getSpeedLimitAtPos = function(...)
		if M.speedLimitEnabled then
			return 9999
		end
		return M.originalGetSpeedLimit(...)
	end
end)
        M.FastInteractConfig = {
	enabled = false,
	distance = 25,
	instant = false,
	manual = false,
	rangeOn = false,
	original = {},
	connection = nil,
	registryConnection = nil,
	registry = {},
	lastRescan = 0,
	shownConn = nil,
	fired = {},
	loopRunning = false,
}
        M.ProximityPromptService = game:GetService("ProximityPromptService")
        function M.applyPromptSettings(prompt)
	if not prompt then return end
	local isPrompt = prompt:IsA("ProximityPrompt")
	local isClick = prompt:IsA("ClickDetector")
	if not isPrompt and not isClick then return end
	if M.FastInteractConfig.enabled then
		if M.FastInteractConfig.original[prompt] == nil then
			M.FastInteractConfig.original[prompt] = {
				distance = prompt.MaxActivationDistance,
				hold = isPrompt and prompt.HoldDuration or nil,
				los = isPrompt and prompt.RequiresLineOfSight or nil,
			}
		end
		prompt.MaxActivationDistance = math.clamp(tonumber(M.FastInteractConfig.distance) or 25, 5, 2000)
		if isPrompt and (M.FastInteractConfig.instant or M.FastInteractConfig.manual) then
			prompt.HoldDuration = 0
			pcall(function() prompt.RequiresLineOfSight = false end)
		end
	end
end
        function M.restorePromptSettings()
	for prompt, old in pairs(M.FastInteractConfig.original) do
		if prompt and prompt.Parent then
			pcall(function()
				prompt.MaxActivationDistance = old.distance
				if prompt:IsA("ProximityPrompt") then
					prompt.HoldDuration = old.hold or 0
					if old.los ~= nil then prompt.RequiresLineOfSight = old.los end
				end
			end)
		end
	end
	M.FastInteractConfig.original = {}
end
        function M.setFastInteract(enabled, distance, instant, manual)
	M.FastInteractConfig.enabled = enabled == true
	M.FastInteractConfig.distance = math.clamp(tonumber(distance) or 25, 5, 2000)
	M.FastInteractConfig.instant = (M.FastInteractConfig.enabled and instant == true) or false
	M.FastInteractConfig.manual = (M.FastInteractConfig.enabled and manual == true and not M.FastInteractConfig.instant) or false
	if M.FastInteractConfig.instant then
		pcall(function()
			if not M.findExecFn("fireproximityprompt") and type(fireproximityprompt) ~= "function" then
				warn("[Aiove 快速交互] 当前执行器没有 fireproximityprompt，自动触发已改用 InputHold 模拟")
			end
		end)
	end
	if not M.FastInteractConfig.enabled then
		M.FastInteractConfig.rangeOn = false
		M.restorePromptSettings()
		if M.FastInteractConfig.connection then
			pcall(function() M.FastInteractConfig.connection:Disconnect() end)
			M.FastInteractConfig.connection = nil
		end
		if M.FastInteractConfig.registryConnection then
			pcall(function() M.FastInteractConfig.registryConnection:Disconnect() end)
			M.FastInteractConfig.registryConnection = nil
		end
		if M.FastInteractConfig.shownConn then
			pcall(function() M.FastInteractConfig.shownConn:Disconnect() end)
			M.FastInteractConfig.shownConn = nil
		end
		M.FastInteractConfig.fired = {}
		M.FastInteractConfig.registry = {}
		return
	end
	M.FastInteractConfig.registry = {}
	for _, obj in ipairs(M.Workspace:GetDescendants()) do
		if obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
			M.FastInteractConfig.registry[obj] = true
			M.applyPromptSettings(obj)
		end
	end
	if not M.FastInteractConfig.connection then
		M.FastInteractConfig.connection = M.Workspace.DescendantAdded:Connect(function(obj)
			if obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
				M.FastInteractConfig.registry[obj] = true
				task.defer(function() M.applyPromptSettings(obj) end)
			end
		end)
	end
	if type(M.ProximityPromptService) == "table" or type(M.ProximityPromptService) == "userdata" then
		if not M.FastInteractConfig.shownConn then
			pcall(function()
				M.FastInteractConfig.shownConn = M.ProximityPromptService.PromptShown:Connect(function(prompt)
					if not (M.FastInteractConfig.enabled and M.FastInteractConfig.instant) then return end
					if M.FastInteractConfig.fired[prompt] then return end
					M.FastInteractConfig.fired[prompt] = os.clock()
					M.firePrompt(prompt)
				end)
			end)
		end
	end
	if not M.FastInteractConfig.loopRunning then
		M.FastInteractConfig.loopRunning = true
		task.spawn(function()
			while M.FastInteractConfig.enabled do
				local rng = math.clamp(tonumber(M.FastInteractConfig.distance) or 25, 5, 2000)
				task.wait(M.FastInteractConfig.instant and 0.15 or (rng > 200 and 0.6 or 0.35))
				if not M.FastInteractConfig.enabled then break end
				rng = math.clamp(tonumber(M.FastInteractConfig.distance) or 25, 5, 2000)
				-- 游戏有时每帧重写 HoldDuration/视线/距离，这里持续重新施加，保证“取消等待”真的生效
				local nowClock = os.clock()
				if nowClock - (M.FastInteractConfig.lastRescan or 0) >= 2 then
					M.FastInteractConfig.lastRescan = nowClock
					pcall(function()
						for _, obj in ipairs(M.Workspace:GetDescendants()) do
							if obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
								M.FastInteractConfig.registry[obj] = true
								M.applyPromptSettings(obj)
							end
						end
					end)
				end
				pcall(function()
					for obj in pairs(M.FastInteractConfig.registry) do
						if obj and obj.Parent then M.applyPromptSettings(obj) end
					end
				end)
				if M.FastInteractConfig.instant then
					pcall(function()
						local _, _, root = M.GetCharacter(M.LocalPlayer)
						if not root then
							local _, _, r2 = M.GetPlayerRig(M.LocalPlayer)
							root = r2
						end
						if not root then return end
						local seen = {}
						for obj in pairs(M.FastInteractConfig.registry) do
							if not obj or not obj.Parent then
								M.FastInteractConfig.registry[obj] = nil
							else
								local pos = M.getPromptPosition(obj)
								if pos and (pos - root.Position).Magnitude <= rng then
									local active = obj:IsA("ClickDetector") or (obj:IsA("ProximityPrompt") and obj.Enabled)
									if active then
										seen[obj] = true
										local last = M.FastInteractConfig.fired[obj]
										local now = os.clock()
										local due = (last == nil) or (M.FastInteractConfig.instant and type(last) == "number" and (now - last) >= 0.15)
										if due then
											M.FastInteractConfig.fired[obj] = M.FastInteractConfig.instant and now or true
											M.firePrompt(obj)
										end
									end
								end
							end
						end
						for obj in pairs(M.FastInteractConfig.fired) do
							if not seen[obj] then M.FastInteractConfig.fired[obj] = nil end
						end
					end)
				end
			end
			M.FastInteractConfig.loopRunning = false
			if M.FastInteractConfig.enabled then
				task.defer(function()
					if M.FastInteractConfig.enabled and not M.FastInteractConfig.loopRunning then
						M.setFastInteract(true, M.FastInteractConfig.distance, M.FastInteractConfig.instant, M.FastInteractConfig.manual)
					end
				end)
			end
		end)
	end
end
        M.RespawnConfig = {
	enabled = false,
	lastCFrame = nil,
	connection = nil,
}
        function M.captureLastPosition()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if hum and root and hum.Health > 0 then
		M.RespawnConfig.lastCFrame = root.CFrame
	end
end
M.RunService.Heartbeat:Connect(function()
	if M.RespawnConfig.enabled then
		M.captureLastPosition()
	end
end)
        function M.setLocalRespawn(enabled)
	M.RespawnConfig.enabled = enabled == true
	if M.RespawnConfig.connection then
		M.RespawnConfig.connection:Disconnect()
		M.RespawnConfig.connection = nil
	end
	if not M.RespawnConfig.enabled then return end
	M.RespawnConfig.connection = M.LocalPlayer.CharacterAdded:Connect(function(character)
		task.spawn(function()
			local root = character:WaitForChild("HumanoidRootPart", 8)
			if not root or not M.RespawnConfig.lastCFrame then return end
			for i = 1, 12 do
				task.wait(0.25)
				if not character.Parent or not root.Parent then return end
				local target = M.RespawnConfig.lastCFrame
				if (root.Position - target.Position).Magnitude > 8 then
					pcall(function() character:PivotTo(target) end)
				end
			end
		end)
	end)
	M.captureLastPosition()
end
        function M.readRoleInfo()
	local L = {}
	local lp = M.LocalPlayer
	local char, hum, root = M.GetCharacter(lp)
	local function add(k, v) table.insert(L, string.format("%s: %s", k, tostring(v))) end
	add("玩家名", lp.Name)
	add("显示名", lp.DisplayName or lp.Name)
	add("UserId", lp.UserId)
	add("账号年龄(天)", lp.AccountAge)
	add("队伍", lp.Team and lp.Team.Name or "无")
	add("角色模型", char and char.Name or "无")
	if hum then
		add("血量", string.format("%.0f / %.0f (%.0f%%)", hum.Health, hum.MaxHealth, (hum.Health / math.max(hum.MaxHealth, 1)) * 100))
		add("行走速度", string.format("%.1f", hum.WalkSpeed))
		add("跳跃力", string.format("%.1f", hum.JumpPower))
		add("人形状态", tostring(hum:GetState()))
		add("平台站立", tostring(hum.PlatformStand))
		add("坐姿", tostring(hum.Sit))
		add("最大坡度", string.format("%.1f", hum.MaxSlopeAngle or 0))
		add("髋部高度", string.format("%.2f", hum.HipHeight or 0))
	end
	if root then
		local pos = root.Position
		add("位置", string.format("%.1f, %.1f, %.1f", pos.X, pos.Y, pos.Z))
		add("朝向", string.format("%.1f, %.1f", root.Orientation.Y, root.Orientation.X))
		local v = root.AssemblyLinearVelocity
		add("移动速度", string.format("%.1f", v.Magnitude))
	end
	local equipped = char and char:FindFirstChildOfClass("Tool")
	add("手持道具", equipped and equipped.Name or "无")
	local backpack = lp:FindFirstChildOfClass("Backpack")
	if backpack then
		local names = {}
		for _, t in ipairs(backpack:GetChildren()) do
			if t:IsA("Tool") then table.insert(names, t.Name) end
		end
		add("背包道具", #names > 0 and table.concat(names, ", ") or "空")
	end
	local attrs = {}
	pcall(function()
		if char then
			for k, v in pairs(char:GetAttributes()) do table.insert(attrs, k .. "=" .. tostring(v)) end
		end
	end)
	pcall(function()
		for k, v in pairs(lp:GetAttributes()) do table.insert(attrs, k .. "=" .. tostring(v)) end
	end)
	if #attrs > 0 then add("属性", table.concat(attrs, " | ")) end
	add("PlaceId", tostring(game.PlaceId))
	add("JobId", tostring(game.JobId ~= "" and game.JobId or "未知"))
	add("在线人数", #M.Players:GetPlayers())
	pcall(function()
		local stats = game:GetService("Stats")
		add("延迟(ms)", string.format("%.0f", stats.Network.ServerStatsItem["Data Ping"]:GetValue()))
	end)
	return table.concat(L, "\n")
end
        M.TeleportPlayerConfig = {
    targetName = "",
    offsetMode = "后方",
    offsetDistance = 3,
    loopEnabled = false,
    loopInterval = 0.35,
}
        M.teleportLoopToken = 0
        function M.getTeleportPlayers()
    local list = {}
    for _, p in ipairs(M.Players:GetPlayers()) do
        if p ~= M.LocalPlayer then
            table.insert(list, p.Name)
        end
    end
    table.sort(list)
    return list
end
        function M.findTeleportTarget(name)
    if name and name ~= "" then
        local exact = M.Players:FindFirstChild(name)
        if exact and exact ~= M.LocalPlayer then return exact end
        local low = string.lower(name)
        for _, p in ipairs(M.Players:GetPlayers()) do
            if p ~= M.LocalPlayer and string.find(string.lower(p.Name), low, 1, true) then
                return p
            end
        end
    end
    return nil
end
        function M.getTeleportTargetCFrame(target, mode, distance)
    if not target or not target.Character then return nil end
    local root = target.Character:FindFirstChild("HumanoidRootPart")
    local head = target.Character:FindFirstChild("Head")
    if not root then return nil end
    distance = math.clamp(tonumber(distance) or 3, 1, 100)
    if mode == "头顶" then
        return CFrame.new((head and head.Position or root.Position) + Vector3.new(0, distance, 0)) * CFrame.Angles(0, root.Orientation.Y * math.pi / 180, 0)
    elseif mode == "前方" then
        return root.CFrame * CFrame.new(0, 0, -distance)
    else
        return root.CFrame * CFrame.new(0, 0, distance)
    end
end
        -- ===== 传送到玩家附近 =====
function M.teleportNearPlayer(target, mode, distance)
    local char = M.LocalPlayer.Character
    if not char or not char.Parent then return false end
    local cf = M.getTeleportTargetCFrame(target, mode, distance)
    if not cf then return false end
    local ok = pcall(function() char:PivotTo(cf) end)
    return ok
end
M.Grief = { freezeConn = nil, freezeTarget = nil }
function M.Grief.targetPlayer()
	return M.findTeleportTarget(M.TeleportPlayerConfig.targetName)
end
function M.Grief.claim(root)
	local ok = pcall(function() root:SetNetworkOwner(M.LocalPlayer) end)
	pcall(function() root:CanSetNetworkOwnership() end)
	return ok
end
function M.Grief.fling()
	local target = M.Grief.targetPlayer()
	local _, hum, root = M.GetCharacter(target)
	if not root or not hum then return false, "没有目标" end
	M.Grief.claim(root)
	pcall(function() root.AssemblyAngularVelocity = Vector3.new(1e7, 1e7, 1e7) end)
	pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, 120000, 0) end)
	pcall(function()
		local bav = Instance.new("BodyAngularVelocity")
		bav.AngularVelocity = Vector3.new(0, 1e6, 0)
		bav.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
		bav.P = 1e9
		bav.Parent = root
		task.delay(2, function() pcall(function() bav:Destroy() end) end)
	end)
	return true, "已尝试甩飞 " .. tostring(target and target.Name)
end
function M.Grief.freeze()
	local target = M.Grief.targetPlayer()
	if not target then return false, "没有目标" end
	M.Grief.unfreeze()
	M.Grief.freezeTarget = target
	M.Grief.freezeConn = M.RunService.Heartbeat:Connect(function()
		local t = M.Grief.freezeTarget
		if not t or not M.Grief.freezeConn then return end
		local _, h, r = M.GetCharacter(t)
		if not r then return end
		M.Grief.claim(r)
		pcall(function()
			r.AssemblyLinearVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
		end)
	end)
	return true, "已冻结 " .. tostring(target.Name)
end
function M.Grief.unfreeze()
	if M.Grief.freezeConn then
		pcall(function() M.Grief.freezeConn:Disconnect() end)
		M.Grief.freezeConn = nil
	end
	M.Grief.freezeTarget = nil
end
function M.Grief.pull()
	local target = M.Grief.targetPlayer()
	local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
	local _, _, tRoot = M.GetCharacter(target)
	if not myRoot or not tRoot then return false, "没有目标" end
	M.Grief.claim(tRoot)
	local ok = pcall(function()
		target.Character:PivotTo(CFrame.new(myRoot.Position + Vector3.new(0, 0, -3)))
	end)
	return ok, ok and ("已尝试拉近 " .. tostring(target.Name)) or "服务器拒绝"
end
function M.Grief.vanish(on)
	local target = M.Grief.targetPlayer()
	local char = target and target.Character
	if not char then return false, "没有目标" end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			pcall(function() d.LocalTransparencyModifier = on and 1 or 0 end)
		end
	end
	return true, on and ("已隐藏 " .. tostring(target.Name)) or ("已恢复 " .. tostring(target.Name))
end
M.StickConfig = { enabled = false, conn = nil }
function M.stopStickFollow()
	M.StickConfig.enabled = false
	if M.StickConfig.conn then
		pcall(function() M.StickConfig.conn:Disconnect() end)
		M.StickConfig.conn = nil
	end
end
-- ===== 贴合跟随：每帧贴住目标，无传送后摇 =====
function M.startStickFollow()
	M.stopStickFollow()
	M.StickConfig.enabled = true
	M.StickConfig.conn = M.RunService.RenderStepped:Connect(function()
		if not M.StickConfig.enabled then return end
		local target = M.findTeleportTarget(M.TeleportPlayerConfig.targetName)
		if not target then return end
		local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
		local _, tHum, tRoot = M.GetCharacter(target)
		if not myRoot or not tRoot or not tHum or tHum.Health <= 0 then return end
		local base = CFrame.new(tRoot.Position + Vector3.new(0, 3.6, 0))
		myRoot.CFrame = base * (myRoot.CFrame - myRoot.CFrame.Position)
		myRoot.AssemblyLinearVelocity = Vector3.zero
	end)
end
        function M.stopTeleportLoop()
    M.TeleportPlayerConfig.loopEnabled = false
    M.teleportLoopToken += 1
end
        function M.startTeleportLoop()
    M.stopTeleportLoop()
    M.TeleportPlayerConfig.loopEnabled = true
    M.teleportLoopToken += 1
    local token = M.teleportLoopToken
    task.spawn(function()
        while M.TeleportPlayerConfig.loopEnabled and token == M.teleportLoopToken do
            local target = M.findTeleportTarget(M.TeleportPlayerConfig.targetName)
            if target then
                M.teleportNearPlayer(target, M.TeleportPlayerConfig.offsetMode, M.TeleportPlayerConfig.offsetDistance)
            end
            task.wait(math.clamp(tonumber(M.TeleportPlayerConfig.loopInterval) or 0.35, 0.1, 3))
        end
    end)
end
        M.AioveWaypoint = {
    positions = {},
    markers = {},
    loopEnabled = false,
    loopSlot = 1,
    loopInterval = 0.5,
    loopToken = 0,
    cycleEnabled = false,
    cycleToken = 0,
    tool = nil,
    toolConnection = nil,
    count = 0,
}
        function M.aioveWaypointRoot()
    local char = M.LocalPlayer.Character
    if not char or not char.Parent then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end
        function M.aioveAddWaypoint()
    local root = M.aioveWaypointRoot()
    if not root then return nil end
    local slot = M.AioveWaypoint.count + 1
    M.AioveWaypoint.positions[slot] = root.CFrame
    M.AioveWaypoint.count = slot
    M.aioveSpawnWaypointMarker(slot, root.CFrame)
    return slot
end
function M.aioveSpawnWaypointMarker(slot, cf)
    pcall(function()
        if M.AioveWaypoint.markers[slot] then
            M.AioveWaypoint.markers[slot]:Destroy()
        end
    end)
    local part = Instance.new("Part")
    part.Name = "AioveWP_" .. tostring(slot)
    part.Shape = Enum.PartType.Ball
    part.Size = Vector3.new(2.4, 2.4, 2.4)
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.Material = Enum.Material.Neon
    part.Color = Color3.fromRGB(120, 255, 160)
    part.Transparency = 0.35
    part.CFrame = cf + Vector3.new(0, 3, 0)
    part.Parent = M.Workspace
    local bill = Instance.new("BillboardGui")
    bill.Name = "AioveWPLabel"
    bill.Size = UDim2.fromOffset(110, 26)
    bill.AlwaysOnTop = true
    bill.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
    bill.Adornee = part
    bill.Parent = part
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.TextColor3 = Color3.fromRGB(120, 255, 160)
    label.TextStrokeTransparency = 0.35
    label.Text = "标点" .. tostring(slot)
    label.Parent = bill
    M.AioveWaypoint.markers[slot] = part
    return part
end
function M.killUIElement(el)
	if not el then return end
	pcall(function() el:Destroy() end)
	pcall(function() el:Remove() end)
	for _, key in ipairs({ "Frame", "Object", "Instance", "Gui", "Element", "Main" }) do
		pcall(function()
			local inst = el[key]
			if typeof(inst) == "Instance" then inst:Destroy() end
		end)
	end
	pcall(function() el:SetVisible(false) end)
	pcall(function() el.Visible = false end)
	pcall(function() el:SetParent(nil) end)
end
function M.aioveClearWaypoints()
    for slot, part in pairs(M.AioveWaypoint.markers or {}) do
        pcall(function()
            if part then part:Destroy() end
        end)
    end
    M.AioveWaypoint.markers = {}
    M.AioveWaypoint.positions = {}
    M.AioveWaypoint.count = 0
    M.aioveStopWaypointLoop()
end
        function M.aioveTeleportWaypoint(slot)
    slot = tonumber(slot) or 1
    if slot < 1 or slot > M.AioveWaypoint.count then return false end
    if not M.AioveWaypoint.positions[slot] then return false end
    local cf = M.AioveWaypoint.positions[slot]
    local char = M.LocalPlayer.Character
    if not cf or not char or not char.Parent then return false end
    return pcall(function()
        char:PivotTo(cf)
    end)
end
        function M.aioveStopWaypointLoop()
    M.AioveWaypoint.loopEnabled = false
    M.AioveWaypoint.loopToken += 1
    M.AioveWaypoint.cycleEnabled = false
    M.AioveWaypoint.cycleToken += 1
end
        function M.aioveStartWaypointLoop()
    M.aioveStopWaypointLoop()
    local slot = M.AioveWaypoint.loopSlot
    if not M.AioveWaypoint.positions[slot] then return false end
    M.AioveWaypoint.loopEnabled = true
    M.AioveWaypoint.loopToken += 1
    local token = M.AioveWaypoint.loopToken
    local interval = math.clamp(tonumber(M.AioveWaypoint.loopInterval) or 0, 0, 5)
    task.spawn(function()
        if interval <= 0.02 then
            while M.AioveWaypoint.loopEnabled and token == M.AioveWaypoint.loopToken do
                M.aioveTeleportWaypoint(M.AioveWaypoint.loopSlot)
                M.RunService.RenderStepped:Wait()
            end
        else
            while M.AioveWaypoint.loopEnabled and token == M.AioveWaypoint.loopToken do
                M.aioveTeleportWaypoint(M.AioveWaypoint.loopSlot)
                task.wait(interval)
            end
        end
    end)
    return true
end
        function M.aioveDestroyWaypointTool()
    if M.AioveWaypoint.toolConnection then
        pcall(function() M.AioveWaypoint.toolConnection:Disconnect() end)
        M.AioveWaypoint.toolConnection = nil
    end
    if M.AioveWaypoint.tool then
        pcall(function() M.AioveWaypoint.tool:Destroy() end)
        M.AioveWaypoint.tool = nil
    end
end
        function M.aioveCreateWaypointTool()
    M.aioveDestroyWaypointTool()
    local backpack = M.LocalPlayer:FindFirstChildOfClass("Backpack")
    if not backpack then return false end
    local tool = Instance.new("Tool")
    tool.Name = "标点传送"
    tool.ToolTip = "装备后点击地图进行传送"
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    M.AioveWaypoint.tool = tool
    M.AioveWaypoint.toolConnection = tool.Activated:Connect(function()
        local mouse = M.LocalPlayer:GetMouse()
        local hit = mouse and mouse.Hit
        if not hit then return end
        local char = M.LocalPlayer.Character
        if not char or not char.Parent then return end
        pcall(function()
            char:PivotTo(CFrame.new(hit.Position + Vector3.new(0, 3, 0)))
        end)
    end)
    tool.Parent = backpack
    return true
end
        function M.createMainWindow()
	if M.mainWindow then
		pcall(function()
			M.mainWindow:Destroy()
		end)
		M.mainWindow = nil
	end
	local __aioveWinCfg = {
		Title = "Aiove HUB",
		Icon = "zap",
		IconTransparency = 0.5,
		IconThemed = true,
		Author = "",
		Folder = "AioveHUB",
		Size = ({
			["小"] = UDim2.fromOffset(680, 480),
			["中"] = UDim2.fromOffset(760, 520),
			["大"] = UDim2.fromOffset(840, 560),
		})[M.settings.windowSize or "中"] or UDim2.fromOffset(760, 520),
		Transparent = true,
		Theme = M.settings.theme or "Dark",
		User = {
			Enabled = false,
			Callback = function()
			end,
			Anonymous = false
		},
		SideBarWidth = 185,
		ScrollBarEnabled = true,
		HideSearchBar = false,
		Resizable = true,
		HidePanelBackground = false,
		Topbar = {Height = 44, ButtonsType = "Mac"},
		IgnoreAlerts = true,
		Background = M.getRandomBackground(),
		BackgroundImageTransparency = 0.56,
	}
	M.TabNames = {}
	M.SearchIndex = {}
	M.FlightTab = nil
	M.MoveTab = nil
	M.FPSTab = nil
	M.AimTab = nil
	M.ExtTabRef = nil
	M.mainWindow = M.WindUI and M.WindUI:CreateWindow(__aioveWinCfg)
	if not M.mainWindow then
		-- WindUI 每个实例只允许建一个窗口：旧窗口被销毁（如重生/重建）后重新载入一份 WindUI 再建
		pcall(function()
			M.WindUI = nil
			M.__windLoading = false
			if M.loadWindUIAsync then M.loadWindUIAsync() end
		end)
		if M.WindUI then
			pcall(function()
				M.mainWindow = M.WindUI:CreateWindow(__aioveWinCfg)
			end)
		end
	end
	if M.mainWindow then
		pcall(function()
			local w = M.WindUI
			if w then
				for _, k in ipairs({"ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui"}) do
					if w[k] then w[k].ResetOnSpawn = false end
				end
			end
		end)
	end
	if M.splashHide then pcall(M.splashHide) end
	pcall(function()
		local win = M.mainWindow
		local function wrapSection(sec)
			if type(sec) ~= "table" or sec.__aioveWrapped then return sec end
			sec.__aioveWrapped = true
			local orig = sec.Toggle
			if type(orig) == "function" then
				rawset(sec, "Toggle", function(self, cfg)
					if type(cfg) == "table" and type(cfg.Title) == "string" then
						local title = cfg.Title
						local cb = cfg.Callback
						if cfg.Default == true then M.featureMark(title, true) end
						if type(cb) == "function" then
							cfg.Callback = function(v)
								M.featureMark(title, v and true or false)
								return cb(v)
							end
						end
					end
					return orig(self, cfg)
				end)
			end
			for _, nm in ipairs({ "Slider", "Button", "Input", "Dropdown" }) do
				local fn = sec[nm]
				if type(fn) == "function" then
					rawset(sec, nm, function(self, cfg, ...)
						if type(cfg) == "table" then M.wrapCallback(cfg, nm) end
						return fn(self, cfg, ...)
					end)
				end
			end
			return sec
		end
		local function wrapTab(tab)
			if type(tab) ~= "table" or tab.__aioveTabWrapped then return tab end
			tab.__aioveTabWrapped = true
			local origSec = tab.Section
			if type(origSec) == "function" then
				rawset(tab, "Section", function(self, cfg)
					return wrapSection(origSec(self, cfg))
				end)
			end
			return tab
		end
		local origTab = win.Tab
		if type(origTab) == "function" then
			rawset(win, "Tab", function(self, cfg)
				return wrapTab(origTab(self, cfg))
			end)
		end
	end)
	M.isWindowOpen = true
	M.FavStore = M.FavStore or {}
	M.FavTitles = M.FavTitles or {}
	M.FavState = M.FavState or {}
	pcall(function()
		M.SearchIndex = M.SearchIndex or {}
		if M.mainWindow and not M.__favPatched then
			M.__favPatched = true
			M.__curTabName = ""
			local origTab = M.mainWindow.Tab
			if type(origTab) == "function" then
				rawset(M.mainWindow, "Tab", function(self, cfg)
					local tab = origTab(self, cfg)
					pcall(function()
						if type(cfg) == "table" and cfg.Title then M.__curTabName = cfg.Title end
					end)
					pcall(function()
						local origSec = tab.Section
						if type(origSec) == "function" then
							rawset(tab, "Section", function(_self, scfg)
								local sec = origSec(_self, scfg)
								pcall(function()
									local origT = sec.Toggle
									if type(origT) == "function" then
										rawset(sec, "Toggle", function(__self, tcfg)
											if type(tcfg) == "table" and type(tcfg.Title) == "string" then
												local title = tcfg.Title
												local cb = tcfg.Callback
												M.FavStore[title] = cb
												M.FavTitles[title] = true
												pcall(function()
													table.insert(M.SearchIndex, {
														t = title,
														d = tostring(tcfg.Desc or ""),
														tab = M.__curTabName or "",
													})
												end)
											end
											return origT(__self, tcfg)
										end)
									end
									for _, name in ipairs({ "Slider", "Dropdown", "Button", "Input" }) do
										local origM = sec[name]
										if type(origM) == "function" then
											rawset(sec, name, function(__self, mcfg)
												if type(mcfg) == "table" and type(mcfg.Title) == "string" then
													pcall(function()
														table.insert(M.SearchIndex, {
															t = mcfg.Title,
															d = tostring(mcfg.Desc or ""),
															tab = M.__curTabName or "",
														})
													end)
												end
												return origM(__self, mcfg)
											end)
										end
									end
								end)
								return sec
							end)
						end
					end)
					return tab
				end)
			end
		end
	end)
	M.isWindowOpen = true
	pcall(function()
		if M.mainWindow and M.__tabWrappedWin ~= M.mainWindow then
			M.__tabWrappedWin = M.mainWindow
			local origTab = M.mainWindow.Tab
			if type(origTab) == "function" then
				rawset(M.mainWindow, "Tab", function(self, cfg)
					local t = origTab(self, cfg)
					pcall(function()
						if type(cfg) == "table" and cfg.Title then
							if M.registerTabName then M.registerTabName(cfg.Title) end
						end
					end)
					return t
				end)
			end
		end
	end)
	pcall(function()
		if M.mainWindow and M.mainWindow.OnDestroy then
	M.TabNames = M.TabNames or {}
	M.SEARCH_MAP = {
		{ k = "飞行", t = "通用" }, { k = "速度", t = "通用" }, { k = "跳跃", t = "通用" },
		{ k = "穿墙", t = "通用" }, { k = "踏空", t = "通用" }, { k = "渐变", t = "UI设置" },
		{ k = "背景", t = "UI设置" }, { k = "缩放", t = "UI设置" }, { k = "字体", t = "UI设置" },
		{ k = "透视", t = "通用" }, { k = "ESP", t = "通用" }, { k = "自瞄", t = "FPS" },
		{ k = "碰撞箱", t = "FPS" }, { k = "锁血", t = "绕过反作弊" }, { k = "防拉回", t = "绕过反作弊" },
		{ k = "坐标", t = "个人信息" }, { k = "延迟", t = "个人信息" },
	}
	function M.searchOpen()
		pcall(function()
			if M.SearchGui and M.SearchGui.Parent then M.SearchGui:Destroy() end
			local parent = gethui and gethui() or M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = M.randName("AioveSearch_")
			g.DisplayOrder = 2147482000
			g.ResetOnSpawn = false
			g.IgnoreGuiInset = true
			g.Parent = parent
			local dim = Instance.new("Frame")
			dim.Size = UDim2.fromScale(1, 1)
			dim.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			dim.BackgroundTransparency = 0.45
			dim.BorderSizePixel = 0
			dim.Parent = g
			local box = Instance.new("Frame")
			box.AnchorPoint = Vector2.new(0.5, 0.5)
			box.Position = UDim2.fromScale(0.5, 0.5)
			box.Size = UDim2.new(0.9, 0, 0.8, 0)
			box.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
			box.BackgroundTransparency = 0.03
			box.BorderSizePixel = 0
			box.Parent = g
			Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)
			local input = Instance.new("TextBox")
			input.Size = UDim2.new(1, -24, 0, 40)
			input.Position = UDim2.fromOffset(12, 12)
			input.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
			input.BorderSizePixel = 0
			input.Font = Enum.Font.Gotham
			input.TextSize = 13
			input.TextColor3 = Color3.fromRGB(240, 245, 250)
			input.PlaceholderText = "  搜索功能，比如 速度 / 透视 / 背景"
			input.PlaceholderColor3 = Color3.fromRGB(130, 136, 148)
			input.Text = ""
			input.TextXAlignment = Enum.TextXAlignment.Left
			input.Parent = box
			Instance.new("UICorner", input).CornerRadius = UDim.new(0, 20)
			local close = Instance.new("TextButton")
			close.Size = UDim2.fromOffset(30, 30)
			close.Position = UDim2.new(1, -40, 0, 17)
			close.BackgroundTransparency = 1
			close.Font = Enum.Font.GothamBold
			close.TextSize = 18
			close.TextColor3 = Color3.fromRGB(200, 205, 215)
			close.Text = "×"
			close.Parent = box
			close.MouseButton1Click:Connect(function() g:Destroy() end)
			local list = Instance.new("ScrollingFrame")
			list.Size = UDim2.new(1, -24, 1, -70)
			list.Position = UDim2.fromOffset(12, 60)
			list.BackgroundTransparency = 1
			list.BorderSizePixel = 0
			list.ScrollBarThickness = 4
			list.CanvasSize = UDim2.new(0, 0, 0, 0)
			list.AutomaticCanvasSize = Enum.AutomaticSize.Y
			list.Parent = box
			Instance.new("UIListLayout", list).Padding = UDim.new(0, 6)
			local function makeRow(icon, title, desc, page)
				local row = Instance.new("TextButton")
				row.Size = UDim2.new(1, -6, 0, 52)
				row.BackgroundColor3 = Color3.fromRGB(22, 25, 33)
				row.BorderSizePixel = 0
				row.Text = ""
				row.AutoButtonColor = true
				row.Parent = list
				Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
				local ic = Instance.new("TextLabel")
				ic.Size = UDim2.fromOffset(26, 26)
				ic.Position = UDim2.new(0, 12, 0.5, -13)
				ic.BackgroundTransparency = 1
				ic.Font = Enum.Font.GothamBold
				ic.TextSize = 15
				ic.TextColor3 = Color3.fromRGB(140, 200, 240)
				ic.Text = icon
				ic.Parent = row
				local tt = Instance.new("TextLabel")
				tt.Size = UDim2.new(1, -60, 0, 18)
				tt.Position = UDim2.fromOffset(44, 8)
				tt.BackgroundTransparency = 1
				tt.Font = Enum.Font.GothamBold
				tt.TextSize = 12
				tt.TextXAlignment = Enum.TextXAlignment.Left
				tt.TextColor3 = Color3.fromRGB(235, 240, 246)
				tt.Text = title
				tt.Parent = row
				local dd = Instance.new("TextLabel")
				dd.Size = UDim2.new(1, -60, 0, 18)
				dd.Position = UDim2.fromOffset(44, 26)
				dd.BackgroundTransparency = 1
				dd.Font = Enum.Font.Gotham
				dd.TextSize = 10
				dd.TextXAlignment = Enum.TextXAlignment.Left
				dd.TextTruncate = Enum.TextTruncate.AtEnd
				dd.TextColor3 = Color3.fromRGB(150, 158, 170)
				dd.Text = desc ~= "" and desc or ("在「" .. page .. "」页")
				dd.Parent = row
				return row
			end
			local function render(kw)
				for _, c in ipairs(list:GetChildren()) do
					if c:IsA("TextButton") then c:Destroy() end
				end
				kw = tostring(kw or "")
				local n = 0
				local seen = {}
				for _, item in ipairs(M.SearchIndex or {}) do
					if kw == "" or string.find(item.t, kw, 1, true) or string.find(item.d or "", kw, 1, true) then
						local key = item.tab .. "|" .. item.t
						if not seen[key] then
							seen[key] = true
							local row = makeRow("T", item.t, item.d or "", item.tab or "")
							row.MouseButton1Click:Connect(function()
								pcall(function()
									for i, name in ipairs(M.TabNames or {}) do
										if name == item.tab then M.mainWindow:SelectTab(i) end
									end
								end)
								g:Destroy()
							end)
							n = n + 1
						end
					end
					if n >= 40 then break end
				end
				for _, item in ipairs(M.SEARCH_MAP or {}) do
					if kw ~= "" and (string.find(item.k, kw, 1, true) or string.find(item.t, kw, 1, true)) then
						local key = "map|" .. item.k
						if not seen[key] then
							seen[key] = true
							local row = makeRow("≡", "跳到「" .. item.t .. "」", "关键词：" .. item.k, item.t)
							row.MouseButton1Click:Connect(function()
								pcall(function()
									for i, name in ipairs(M.TabNames or {}) do
										if name == item.t then M.mainWindow:SelectTab(i) end
									end
								end)
								g:Destroy()
							end)
							n = n + 1
						end
					end
				end
				if n == 0 then
					local row = makeRow("?", "没找到", "换个词试试，比如 速度 / 透视 / 背景", "")
					row.BackgroundTransparency = 0.5
				end
			end
			input:GetPropertyChangedSignal("Text"):Connect(function() render(input.Text) end)
			render("")
			M.SearchGui = g
		end)
	end
	function M.registerTabName(name)
		M.TabNames = M.TabNames or {}
		table.insert(M.TabNames, name)
	end
	pcall(function()
		task.wait()
		local SelfTab = M.mainWindow:Tab({Title = "个人信息", Icon = "user", Locked = false})
		local sec = SelfTab:Section({Title = "我的状态", Icon = "activity", Opened = true})
		M.SelfRows = {}
		local fields = {
			{ key = "hp",     title = "血量" },
			{ key = "speed",  title = "移动速度" },
			{ key = "jump",   title = "跳跃力" },
			{ key = "pos",    title = "坐标" },
			{ key = "state",  title = "状态" },
			{ key = "team",   title = "队伍" },
			{ key = "tool",   title = "手持" },
			{ key = "ping",   title = "延迟" },
			{ key = "fps",    title = "帧率" },
			{ key = "name",   title = "显示名" },
			{ key = "uid",    title = "用户 ID" },
			{ key = "map",    title = "当前地图名称" },
			{ key = "place",  title = "地图 ID" },
			{ key = "uptime", title = "在线时长" },
		}
		local runSec = sec:Section({Title = "运行统计", Icon = "activity", Opened = true})
		M.RunStats = {
			count = runSec:Paragraph({ Title = "已开功能数", Desc = "0" }),
			list  = runSec:Paragraph({ Title = "当前功能", Desc = "无" }),
			time  = runSec:Paragraph({ Title = "本次使用", Desc = "0 分 0 秒" }),
		}
		for _, f in ipairs(fields) do
			local row = sec:Paragraph({ Title = f.title, Desc = "—" })
			M.SelfRows[f.key] = row
		end
		M.__bootTime = os.clock()
		task.spawn(function()
			while M.SelfRows and M.SelfRows.hp do
				task.wait(1)
				if not (M.mainWindow and SelfTab.Selected) then continue end
				pcall(function()
					local ch = M.LocalPlayer.Character
					local hum = ch and ch:FindFirstChildOfClass("Humanoid")
					local root = ch and ch:FindFirstChild("HumanoidRootPart")
					local function set(k, v)
						local r = M.SelfRows[k]
						if r and r.SetDesc then pcall(function() r:SetDesc(tostring(v)) end) end
					end
					set("hp", hum and (math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth)) or "无角色")
					set("speed", hum and math.floor(hum.WalkSpeed) or "—")
					set("jump", hum and math.floor(hum.JumpPower) or "—")
					set("pos", root and string.format("%.0f, %.0f, %.0f", root.Position.X, root.Position.Y, root.Position.Z) or "—")
					set("state", hum and tostring(hum:GetState()):gsub("Enum.HumanoidStateType.", "") or "—")
					do
						local teamName = nil
						pcall(function()
							if M.LocalPlayer.Team then teamName = M.LocalPlayer.Team.Name end
						end)
						if not teamName and ch then
							pcall(function()
								local attr = ch:GetAttribute("Team") or ch:GetAttribute("team") or ch:GetAttribute("TeamName")
								if attr then teamName = tostring(attr) end
							end)
						end
						if not teamName and ch then
							pcall(function()
								local tag = ch:FindFirstChild("Team") or ch:FindFirstChild("TeamName")
								if tag and tag:IsA("StringValue") then teamName = tag.Value end
							end)
						end
						if not teamName then
							pcall(function()
								local hum = ch and ch:FindFirstChildOfClass("Humanoid")
								if hum and hum.DisplayName then teamName = nil end
							end)
						end
						set("team", teamName or "无队伍（单人）")
					end
					local tool = ch and ch:FindFirstChildOfClass("Tool")
					set("tool", tool and tool.Name or "空手")
					set("ping", math.floor((M.LocalPlayer:GetNetworkPing() or 0) * 1000) .. " ms")
					M.__fpsFrames = (M.__fpsFrames or 0) + 1
					set("fps", tostring(M.__fpsValue or "—"))
					set("name", M.LocalPlayer.DisplayName .. " (@" .. M.LocalPlayer.Name .. ")")
					set("uid", M.LocalPlayer.UserId)
					set("map", M.getMapName())
					set("place", game.PlaceId)
					pcall(function()
						if M.syncFeatures then M.syncFeatures() end
						local names = {}
						for name in pairs(M.ActiveFeatures or {}) do table.insert(names, name) end
						table.sort(names)
						local n = #names
						if M.RunStats then
							pcall(function() M.RunStats.count:SetDesc(tostring(n)) end)
							pcall(function() M.RunStats.list:SetDesc(n > 0 and table.concat(names, "、") or "无") end)
							pcall(function()
								local secs = math.floor(os.clock() - (M.__bootTime or 0))
								M.RunStats.time:SetDesc(string.format("%d 分 %d 秒", math.floor(secs / 60), secs % 60))
							end)
						end
					end)
					set("uptime", string.format("%d 分 %d 秒", math.floor((os.clock() - (M.__bootTime or 0)) / 60), math.floor((os.clock() - (M.__bootTime or 0)) % 60)))
				end)
			end
		end)
	end)
	M.mainWindow:OnDestroy(function()
				pcall(function()
					local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
					local ov = main and main:FindFirstChild("AioveBgOverlay")
					if ov then ov:Destroy() end
				end)
				pcall(function() if M.TopRight.gui then M.TopRight.gui:Destroy(); M.TopRight.gui = nil end end)
				pcall(function() if M.HealthHud.gui then M.HealthHud.gui:Destroy(); M.HealthHud.gui = nil end end)
			end)
		end
	end)
	pcall(function()
		if M.settings.bgEnabled == nil then M.settings.bgEnabled = true end
		if M.settings.bgEnabled ~= false and (M.settings.bgAssetId or "") ~= "" and M.applyBgAssetId then
			M.applyBgAssetId(M.settings.bgAssetId)
		elseif M.settings.bgEnabled ~= false and M.applyGrad then
			M.applyGrad(tonumber(M.settings.bgGrad) or tonumber(M.settings.bgIndex) or 1)
		end
	end)
	pcall(function()
		if M.fallbackGui then
			M.fallbackGui:Destroy()
			M.fallbackGui = nil
		end
	end)
	local Gui = M.mainWindow.Parent
	local titleLabel, titleIcon
	local function findTitle()
		if titleLabel and titleLabel.Parent then return true end
		titleLabel, titleIcon = nil, nil
		pcall(function()
			local main = M.mainWindow
			local gui = main and main.Parent
			if not gui then return end
			for _, d in ipairs(gui:GetDescendants()) do
				if d:IsA("TextLabel") then
					local t = d.Text or ""
					local nm = d.Name or ""
					local full = d:GetFullName()
					local isUser = full:find("UserIcon", 1, true) or nm == "UserName" or nm == "DisplayName"
					if not isUser then
						if t == "Aiove HUB" or t == "欢迎您的使用" then
						elseif not titleLabel and (t:find("Aiove HUB", 1, true) or (nm == "Title" and #t > 0)) then
							titleLabel = d
						end
					end
				elseif d:IsA("ImageLabel") and not titleIcon then
					pcall(function()
						local p = d.Parent
						if p and p.Name == "Left" then titleIcon = d end
					end)
				end
			end
			if titleLabel then
				titleLabel.RichText = true
				titleLabel.Text = "<i>Aiove HUB</i>"
			end
			if M.bootLog then
				M.bootLog("标题控件: " .. (titleLabel and titleLabel:GetFullName() or "未找到"))
			end
		end)
		return titleLabel ~= nil
	end
	findTitle()
	task.spawn(function()
		local hue = 0
		local checks = 0
		local titleMiss = 0
		while M.mainWindow do
			task.wait(0.6)
			checks = checks + 1
			local guiAlive = false
			pcall(function()
				local gui = M.mainWindow and M.mainWindow.Parent
				guiAlive = gui ~= nil and gui.Parent ~= nil
			end)
			if not guiAlive then break end
			if checks % 8 == 0 then
				local found = findTitle()
				if found then titleMiss = 0 else titleMiss = titleMiss + 1 end
			end
			local doIconFix = (checks % 10 == 1)
			hue = (hue + 0.03) % 1
			pcall(function()
				if M.__titleRainbowPaused then return end
				if M.settings and M.settings.titleRainbow == false then return end
				if doIconFix then
					-- 图标改成皇冠（WindUI 的 crown 资源），低频扫描避免每次遍历整棵 GUI
					pcall(function()
						local gui = M.mainWindow and M.mainWindow.Parent
						if not gui then return end
						local ZAP = "rbxassetid://130551565616516"
						local CROWN = "rbxassetid://127843403295538"
						for _, d in ipairs(gui:GetDescendants()) do
							if d:IsA("ImageLabel") and d.Image == ZAP then
								d.Image = CROWN
							end
						end
						local pg = M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
						if pg then
							for _, d in ipairs(pg:GetDescendants()) do
								if d:IsA("ImageLabel") and d.Image == ZAP then
									d.Image = CROWN
								end
							end
						end
					end)
				end
				if titleLabel and titleLabel.Parent then
					if (titleLabel.Text or "") ~= "<i>Aiove HUB</i>" then
						pcall(function()
							titleLabel.RichText = true
							titleLabel.Text = "<i>Aiove HUB</i>"
							titleLabel.Font = Enum.Font.GothamBoldItalic
						end)
					end
					if checks % 4 == 0 then
						pcall(function()
							local rootGui = M.mainWindow and M.mainWindow.Parent
							if rootGui then
								for _, d in ipairs(rootGui:GetDescendants()) do
									if d:IsA("TextLabel") and (d.Text == "Aiove HUB" or d.Text == "<i>Aiove HUB</i>") then
										local gg = d:FindFirstChild("AioveRainbow")
										if not gg then
											gg = Instance.new("UIGradient")
											gg.Name = M.randName("AioveRainbow_")
											gg.Parent = d
											d.TextColor3 = Color3.fromRGB(255, 255, 255)
										end
										if gg.Offset ~= Vector2.new((hue * 2) % 1, 0) then
											gg.Color = ColorSequence.new({
												ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 92, 92)),
												ColorSequenceKeypoint.new(0.20, Color3.fromRGB(255, 196, 92)),
												ColorSequenceKeypoint.new(0.40, Color3.fromRGB(120, 255, 140)),
												ColorSequenceKeypoint.new(0.60, Color3.fromRGB(96, 214, 255)),
												ColorSequenceKeypoint.new(0.80, Color3.fromRGB(150, 140, 255)),
												ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 120, 220)),
											})
											gg.Offset = Vector2.new((hue * 2) % 1, 0)
										end
									end
								end
							end
						end)
					end
					local grad = titleLabel:FindFirstChild("AioveRainbow")
					if not grad then
						grad = Instance.new("UIGradient")
						grad.Name = "AioveRainbow"
						grad.Parent = titleLabel
					end
					grad.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 92, 92)),
						ColorSequenceKeypoint.new(0.20, Color3.fromRGB(255, 196, 92)),
						ColorSequenceKeypoint.new(0.40, Color3.fromRGB(120, 255, 140)),
						ColorSequenceKeypoint.new(0.60, Color3.fromRGB(96, 214, 255)),
						ColorSequenceKeypoint.new(0.80, Color3.fromRGB(150, 140, 255)),
						ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 120, 220)),
					})
					grad.Rotation = 0
					grad.Offset = Vector2.new((hue * 2) % 1, 0)
					titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
					pcall(function() titleLabel.Name = "AioveTitle" end)
					if M.bootLog and not M.__titleLogged then
						M.__titleLogged = true
						M.bootLog("标题已上色: " .. tostring(titleLabel.TextColor3))
					end
				end
				if titleIcon and titleIcon.Parent then
					titleIcon.ImageColor3 = Color3.fromHSV(hue, 1, 1)
				end
			end)
		end
	end)
	if M.settings and (M.settings.stealthStart or M.settings.stealthGethui) then
		pcall(function() Gui.Name = M.AC.RandomName() end)
	end
	pcall(function()
		M.mainWindow:DisableTopbarButtons({"Close", "Minimize", "Fullscreen"})
		local topbar = M.mainWindow.UIElements.Main.Main.Topbar
		local bar = topbar and (topbar:FindFirstChild("Right") or topbar)
		if not bar then return end
		local function makeGlyph(glyph, order, action)
			local b = Instance.new("TextButton")
			b.Name = "AioveGlyph" .. order
			b.Size = UDim2.fromOffset(44, 44)
			b.LayoutOrder = order
			b.BackgroundTransparency = 1
			b.AutoButtonColor = false
			b.BorderSizePixel = 0
			b.Text = glyph
			b.Font = Enum.Font.GothamBold
			b.TextSize = 40
			b.TextColor3 = Color3.fromRGB(235, 235, 240)
			b.Parent = bar
			b.ZIndex = 9999
			b.TextStrokeTransparency = 1
			b.TextYAlignment = Enum.TextYAlignment.Center
			b.MouseEnter:Connect(function()
				pcall(function() b.TextColor3 = Color3.fromRGB(120, 255, 160) end)
			end)
			b.MouseLeave:Connect(function()
				pcall(function() b.TextColor3 = Color3.fromRGB(235, 235, 240) end)
			end)
			b.MouseButton1Click:Connect(function()
				pcall(action)
			end)
			return b
		end
		makeGlyph("-", 1, function() M.mainWindow:Close() end)
		makeGlyph("×", 2, function()
			pcall(function()
				if M.mainWindow and M.mainWindow.Dialog then
					M.mainWindow:Dialog({
						Title = "关闭脚本",
						Content = "确定要关闭脚本吗？\n关闭后所有功能都会停止。",
						Icon = "power",
						Buttons = {
							{
								Title = "取消",
								Variant = "Secondary",
								Callback = function() end,
							},
							{
								Title = "确定关闭",
								Variant = "Primary",
								Callback = function()
									pcall(M.fullShutdown)
									pcall(function() M.mainWindow:Destroy() end)
								end,
							},
						},
					})
				else
					pcall(M.fullShutdown)
					pcall(function() M.mainWindow:Destroy() end)
				end
			end)
		end)
	end)
	pcall(function()
		local cont = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.SideBarContainer
		if not cont then return end
		for _, d in ipairs(cont:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text == "Search" then
				d.Text = "搜索功能"
			end
		end
	end)
	local TimeTag = M.mainWindow:Tag({
		Title = "当前时间: 00:00:00",
		Icon = "clock",
		Color = Color3.fromHex("#58E88A"),
		Border = true
	})
	pcall(function()
		M.mainWindow:Tag({
			Title = "26.10.4 成立",
			Icon = "crown",
			Color = Color3.fromHex("#FFD966"),
			Border = true
		})
	end)
	local clockConnection
	local lastClockText = ""
	local nextClockAt = 0
	clockConnection = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then
			if clockConnection then clockConnection:Disconnect() end
			return
		end
		local now = os.clock()
		if now < nextClockAt then return end
		nextClockAt = now + 1
		local currentTime = os.date("%H:%M:%S")
		if currentTime ~= lastClockText then
			lastClockText = currentTime
			pcall(function() TimeTag:SetTitle("当前时间: " .. currentTime) end)
		end
	end)
	M.mainWindow:EditOpenButton({
		Title = "Aiove HUB",
		Icon = "zap",
		CornerRadius = UDim.new(1, 16),
		StrokeThickness = 1.5,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 180, 70)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 255, 120)),
		}),
	})
	local mainFrame = M.mainWindow.UIElements.Main
	if mainFrame then
		local stroke = Instance.new("UIStroke")
		stroke.Name = "MainBorder"
		stroke.Thickness = 3
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Enabled = M.settings.borderEnabled
		stroke.Parent = mainFrame
		local gradient = Instance.new("UIGradient")
		gradient.Name = "BorderGradient"
		gradient.Parent = stroke
		M.applyBorderColor(M.settings.isBorderRainbow and nil or Color3.fromRGB(0, 230, 110), M.settings.isBorderRainbow == true)
		pcall(function()
			local corner = mainFrame:FindFirstChild("AioveMainCorner") or Instance.new("UICorner")
			corner.Name = "AioveMainCorner"
			corner.CornerRadius = UDim.new(0, 18)
			corner.Parent = mainFrame
			mainFrame.ClipsDescendants = true
		end)
	end
	task.wait()
	local InfoTab = M.mainWindow:Tab({
		Title = "信息",
		Icon = "info",
		Locked = false
	})
	local SessionStart = os.clock()
	local TotalUseCount = tonumber(M.settings.totalUses) or 1
	local cachedRegion = "未知"
	task.spawn(function()
		pcall(function()
			local LocalizationService = game:GetService("LocalizationService")
			cachedRegion = tostring(LocalizationService:GetCountryRegionForPlayerAsync(M.LocalPlayer) or "未知")
		end)
	end)
	local function getLocalRegion()
		return cachedRegion
	end
	local function getExecutorDisplay()
		return "未知（Roblox 标准 API 不提供）"
	end
	local function getLocalPlatform()
		if M.UserInputService.TouchEnabled and not M.UserInputService.KeyboardEnabled and not M.UserInputService.MouseEnabled then
			return "移动端（Android / iOS）"
		elseif M.UserInputService.GamepadEnabled and not M.UserInputService.KeyboardEnabled then
			return "游戏主机 / 手柄"
		elseif M.UserInputService.KeyboardEnabled or M.UserInputService.MouseEnabled then
			return "电脑（Windows / macOS）"
		end
		return "未知"
	end
	local function getRobloxStoreSource()
		return "无法可靠判断（官方 API 不提供）"
	end
	local function getPlayerDevice(player)
		local attr = player:GetAttribute("DeviceType") or player:GetAttribute("Platform") or player:GetAttribute("Device")
		if attr ~= nil and tostring(attr) ~= "" then
			return tostring(attr)
		end
		if player == M.LocalPlayer then
			return getLocalPlatform()
		end
		return "未知（未公开）"
	end
	local function getSessionTimeText()
		local elapsed = math.floor(os.clock() - SessionStart)
		local h = math.floor(elapsed / 3600)
		local m = math.floor((elapsed % 3600) / 60)
		local sec = elapsed % 60
		return string.format("%02d:%02d:%02d", h, m, sec)
	end
	local function getPlayerSnapshot(player)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local pos = root and root.Position
		local hp = hum and string.format("%.0f/%.0f", hum.Health, hum.MaxHealth) or "无"
		local speed = hum and string.format("%.0f", hum.WalkSpeed) or "-"
		local state = "-"
		pcall(function()
			state = tostring(hum:GetState()):gsub("Enum.HumanoidStateType.", "")
		end)
		local tool = char and char:FindFirstChildOfClass("Tool")
		local lines = {
			string.format("【%s】(%s) ID:%s", tostring(player.DisplayName), tostring(player.Name), tostring(player.UserId)),
			string.format("  队伍:%s  血量:%s  速度:%s  状态:%s",
				player.Team and player.Team.Name or "无", hp, speed, state),
			string.format("  位置:%s  手持:%s",
				pos and string.format("%.0f,%.0f,%.0f", pos.X, pos.Y, pos.Z) or "-",
				tool and tool.Name or "无"),
			string.format("  账号:%s天  设备:%s", tostring(player.AccountAge), getPlayerDevice(player)),
		}
		return table.concat(lines, "\n")
	end
	local function getAllInfoText()
		local lines = {
			"当前时间：" .. os.date("%Y-%m-%d %H:%M:%S"),
			"服务器ID：" .. tostring(game.JobId ~= "" and game.JobId or "未知"),
			"地区：" .. getLocalRegion(),
			"本机设备：" .. getLocalPlatform(),
			"累计启动脚本：" .. tostring(TotalUseCount) .. " 次",
			"本次使用时长：" .. getSessionTimeText(),
			"在线玩家：" .. tostring(#M.Players:GetPlayers()) .. " 人",
			"",
		}
		for _, plr in ipairs(M.Players:GetPlayers()) do
			table.insert(lines, getPlayerSnapshot(plr))
			table.insert(lines, "")
		end
		return table.concat(lines, "\n")
	end
	local StatsSection = InfoTab:Section({Title = "统计", Icon = "activity", Opened = true})
	local StatsParagraph = StatsSection:Paragraph({
		Title = "使用统计",
		Desc = "累计启动脚本：" .. tostring(TotalUseCount) .. " 次\n本次使用时长：00:00:00"
	})
	local nextStatsRefresh = 0
	local StatsConn
	StatsConn = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then pcall(function() StatsConn:Disconnect() end); return end
		if not (InfoTab.Selected and StatsSection.Opened) then return end
		local now = os.clock()
		if now < nextStatsRefresh then return end
		nextStatsRefresh = now + 1
		pcall(function()
			StatsParagraph:SetDesc("累计启动脚本：" .. tostring(TotalUseCount) .. " 次\n本次使用时长：" .. getSessionTimeText())
		end)
	end)
	local InfoTopSection = InfoTab:Section({Title = "顶栏：右上角 \"-\" 最小化  \"×\" 关闭", Icon = "smile", Opened = true})
	InfoTopSection:Button({
		Title = "搜索功能",
		Desc = "输关键词跳到对应页面（开关/滑条/下拉/按钮都能搜）",
		Icon = "search",
		Callback = function() pcall(M.searchOpen) end
	})
	InfoTopSection:Paragraph({Title = "当前版本", Desc = tostring(M.VERSION) .. "   （每次更新末位 +1）"})
	InfoTopSection:Button({
		Title = "检查版本更新",
		Desc = "当前 " .. tostring(M.VERSION or "?") .. " · 点击对比线上版本",
		Icon = "download",
		Callback = function() pcall(M.checkUpdate) end
	})
	InfoTopSection:Paragraph({Title = "Aiove HUB公告", Desc = "实时信息中心 · 每秒自动更新"})
local announcements = {
    { Time = "01-02 05:30", Title = "关闭脚本必生效", Desc = "引导页「关闭脚本」现在先拆界面再停功能（teardownUI 提到最前）并把无敌关闭；补 1.5s 延迟建面、自动地图、自动更新等定时任务的 shutdown 守卫，避免关闭后续流程又冒出界面", Image = "power", ImageSize = 24 },

    { Time = "01-02 05:12", Title = "无敌改真免伤", Desc = "无敌（上帝模式）改用真免伤：角色部件 CanQuery/CanTouch=false 让射线类子弹打不中，加 hookmetamethod 拦截本地 TakeDamage 与 Health 降低写入；关闭时恢复部件属性", Image = "shield", ImageSize = 24 },

    { Time = "01-02 04:51", Title = "关闭脚本真正退出", Desc = "引导页/顶栏「关闭脚本」现在会真的收尾：新增 teardownUI 销毁启动页、主窗口、胶囊小点、Aiove 各界面与 ESP 方框、清空 WindUI 备用界面；看门狗在关闭后停止不再重建；启动延迟任务加 shutdown 守卫", Image = "power", ImageSize = 24 },

    { Time = "01-02 04:41", Title = "透视诊断 + 侧栏去重修复", Desc = "加 ESP 诊断（视觉页按钮/开透视自动写日志：追踪人数、允许情况、样例玩家、报错）；修复侧栏去重代码把 ScrollingFrame 当表取 .Frame 报错导致去重不生效；可见性射线忽略相机（第一人称武器视图模型挡住）；ESP 循环报错记日志", Image = "eye", ImageSize = 24 },

    { Time = "01-01 20:07", Title = "全脚本查错修复", Desc = "修复多处隐患：notifyGeneral 作用域、销毁回调里不存在的函数/漏 M.、MODULE_DIR 未定义、StartTab 作用域、心跳连接自引用、ANTIFLY_REPULL_THRESHOLD 未定义、stopStick 笔误、ESP 空操作、切换开关同步（SetState→Set）、SelectedPlayer 未赋值", Image = "bug", ImageSize = 24 },

    { Time = "01-01 19:29", Title = "启动语音女声", Desc = "启动语音改为女声「欢迎您！主人喵～」（本地 mp3 内嵌），不再用大肥鱼的问候片段", Image = "volume-2", ImageSize = 24 },

    { Time = "01-01 19:21", Title = "浮窗切换 + 启动音一次", Desc = "修复：统一飞行悬浮窗运行中可直接切换模式（不用先关）；启动语音只播一次，去掉1.2s重播与跨实例重复播放", Image = "volume-2", ImageSize = 24 },

    { Time = "01-01 19:02", Title = "服务器面板 + 反作弊绕过扩展", Desc = "信息页新增服务器读取/服务器跳数/复制作业ID；绕过反作弊新增行为分区（阿多尼斯、抗坐、反布偶、速度欺骗、假所有者ID、管理员观察等）", Image = "server", ImageSize = 24 },

    { Time = "01-01 17:24", Title = "修复混淆管线误伤内建函数", Desc = "修复混淆时 math.clamp / math.floor 等内建被改名导致界面建到一半报错（别人只看到三个标签）", Image = "shield", ImageSize = 24 },

    { Time = "01-01 16:54", Title = "修复标题彩虹崩溃", Desc = "titleMiss 未初始化：标题查找失败时 titleMiss=nil 做加法报错崩溃，补 local titleMiss=0", Image = "bug", ImageSize = 24 },

    { Time = "01-01 16:31", Title = "修复混淆版语法错误", Desc = "minify 重写为字符串感知扫描器，不再把字符串里的 -- 当注释截断（修复 混淆版解码失败 Expected <eof> got end）", Image = "bug", ImageSize = 24 },

    { Time = "01-01 15:57", Title = "自杀按钮", Desc = "通用 > 人物与视角 新增自杀按钮，一键让角色倒下", Image = "skull", ImageSize = 24 },

    { Time = "01-01 15:51", Title = "悬浮窗独立标签", Desc = "悬浮窗整块从通用内移到独立标签，放在通用下面（顶部栏下左侧标签列表）", Image = "layout", ImageSize = 24 },

    { Time = "01-01 15:48", Title = "通用默认折叠", Desc = "通用页所有分区默认收起，不默认展开", Image = "chevron-down", ImageSize = 24 },

    { Time = "01-01 15:32", Title = "ESP 方框稳定", Desc = "玩家方框改为 2D 屏幕框（只描边不填充）替代 SelectionBox，修复一键开启后没框、红框一闪而过；方框随角色头脚投影实时贴合", Image = "square", ImageSize = 24 },

    { Time = "01-01 15:25", Title = "自瞄准心居中与悬浮窗", Desc = "红色自瞄准心改用屏幕几何中心（含 GuiInset 与左右/上下偏移微调）；自瞄悬浮窗开关置顶（自瞄总开关下方）；关闭胶囊后的小绿点改为全局拖拽", Image = "crosshair", ImageSize = 24 },

    { Time = "01-01 14:10", Title = "侧栏标签稳定", Desc = "修复侧栏标签顺序错乱/重复（去掉整表重排，改为只固定启动与投稿反馈位置，并自动去重）；WindUI 界面重生不再被销毁；重建界面/看门狗可重新载入 WindUI 重建窗口", Image = "layout", ImageSize = 24 },

    { Time = "01-01 10:10", Title = "低检测飞行·低检测移动", Desc = "统一飞行悬浮窗新增「低检测飞行」（贴地限高/限速/平滑加速/被拉回自动降速）；移动页新增低检测移动+限速；飞车新增低检测飞车+限速（面板可开关）", Image = "shield", ImageSize = 24 },

    { Time = "01-01 09:59", Title = "统一飞行·飞车悬浮窗", Desc = "所有飞行模式（V1/V2/V3/防回拉/进阶/究极）合进一个统一悬浮窗；飞车面板改成完整控制面板，新增悬停、防回拉、上升下降、垂直速度、把车叫到身边、下车", Image = "layout", ImageSize = 24 },

    { Time = "01-01 09:45", Title = "自瞄独立标签页", Desc = "自瞄从战斗辅助拆出为独立标签（飞行/移动/FPS 下方），新增触发方式、智能选部位、目标粘性、换目标冷却、准心死区、预判强度、威胁优先", Image = "crosshair", ImageSize = 24 },

    { Time = "01-01 09:24", Title = "透视漏人修复", Desc = "Highlight 超上限不再中断名字/方框创建；只显示可见不再被其他玩家挡住；NPC 轮廓限 12 个给玩家留余量", Image = "eye", ImageSize = 24 },

    { Time = "01-01 09:21", Title = "准心与透视稳定", Desc = "自瞄准心/FOV 改用相机投影中心；修复 FOV 圆重复创建；透视掉了立即自动重建", Image = "crosshair", ImageSize = 24 },

    { Time = "01-01 09:06", Title = "悬浮窗与方框", Desc = "通用页新增「悬浮窗」分区（全部悬浮窗开关联动同步）；玩家/NPC 方框改为只描边不填充", Image = "layout", ImageSize = 24 },

    { Time = "01-01 08:56", Title = "标签顺序", Desc = "启动标签放到投稿反馈上方；投稿反馈固定在侧栏最后一个", Image = "play", ImageSize = 24 },

    { Time = "01-01 08:47", Title = "启动语音·大肥鱼", Desc = "启动语音换成网上大肥鱼（DeepSeek 鲸鱼娘）原声片段，本地 mp3 内嵌播放；不混淆不上传", Image = "volume-2", ImageSize = 24 },

    { Time = "01-01 08:34", Title = "启动女声 + 标签位置", Desc = "启动提示音改为女声「欢迎您！主人喵～」；启动与投稿反馈标签交换位置；启动设置持久化", Image = "volume-2", ImageSize = 24 },

    { Time = "01-01 08:05", Title = "启动提示音等加载完成再响", Desc = "之前脚本在游戏加载完成前就喊了一声，客户端那时静音；现在等 game:IsLoaded() 再响（最多等 25 秒）", Image = "bell", ImageSize = 24 },

    { Time = "01-01 07:59", Title = "提示音成功不再写日志", Desc = "启动提示音正常播放时不再写入错误日志，只在播放失败时记录（橙色）", Image = "bell", ImageSize = 24 },

    { Time = "01-01 07:12", Title = "启动提示音诊断", Desc = "启动提示音改为可重复试听（启动页新增「试听启动提示音」按钮，开启开关时也会响一声），并把播放状态写入错误日志便于排查", Image = "bell", ImageSize = 24 },

    { Time = "01-01 06:48", Title = "修复启动失败", Desc = "源码首部 BOM 导致 loadstring 报 U+feff 编译失败：去掉源码 BOM，压缩与混淆加载时也自动剥离", Image = "alert-triangle", ImageSize = 24 },

    { Time = "01-01 06:39", Title = "关闭胶囊", Desc = "启动页新增「关闭胶囊」/「恢复胶囊」：关闭后隐藏悬浮胶囊与界面，只留一个小圆点可重开界面，功能继续运行", Image = "circle", ImageSize = 24 },

    { Time = "01-01 06:20", Title = "启动声音", Desc = "修复启动提示音一直不响：改用客户端内置音效（不再依赖有权限限制的云端音频），默认开启且只播一次", Image = "bell", ImageSize = 24 },

    { Time = "12-31 15:06", Title = "启动提速", Desc = "跳过启动模式询问默认直接加载（启动页新增开关可恢复）、引导页在窗口出现时立刻退场、界面库补丁缓存、各标签逐帧构建不卡顿", Image = "zap", ImageSize = 24 },

    { Time = "12-31 14:21", Title = "搜索框移到左栏顶部", Desc = "左侧栏最上方启用内置搜索（放大镜）：输入关键词搜索标签页与功能项（开关/滑条/下拉/按钮），点结果跳到对应页并滚动定位", Image = "search", ImageSize = 24 },

    { Time = "12-31 14:01", Title = "通用页新增常用区", Desc = "通用标签页顶部新增常用快捷区（ESP/透视/NPC/自动攻击/穿墙/飞行/无限跳/移速），与原开关联动，并默认展开人物与视角、增强、快速交互", Image = "sliders-horizontal", ImageSize = 24 },

    { Time = "12-31 13:53", Title = "错误日志分级着色", Desc = "AioveError.log 所有未成功的操作自动记录，黄色/橙色/红色三级严重度，日志查看器按级别着色（不再默认白色）", Image = "file-text", ImageSize = 24 },

    { Time = "12-31 13:50", Title = "背景切换失败写入错误日志", Desc = "背景图切换失败时把原因写入 AioveError.log（主窗口节点缺失/bgOverlayShow 异常/渐变失败等），通知里也显示具体原因", Image = "image", ImageSize = 24 },

    { Time = "12-31 13:49", Title = "修复背景图切换", Desc = "修复 bgOverlayShow 返回值恒为 false 的问题：点背景图切换时不再误报「这次没切成功」，图片能正常显示；渐变兜底也会正确生效并清理旧背景", Image = "image", ImageSize = 24 },

    { Time = "12-31 13:44", Title = "启动标签页+日志可滚动", Desc = "左侧栏最下方新增独立「启动」标签页；日志查看器改为可上下滑动查看完整日志", Image = "play", ImageSize = 24 },

    { Time = "12-31 11:51", Title = "启动分区挪到个人信息页", Desc = "最左边「个人信息」标签页底部新增启动分区（引导页/兼容面板/极速启动/自动执行/提示音/欢迎语音/隐藏HUD/仅关UI）", Image = "play", ImageSize = 24 },

    { Time = "12-31 11:41", Title = "防回拉加强2", Desc = "防回拉支持反服务器抢夺：CFrame 属性变更即回写、RenderStepped末位通道、1.6秒锁定窗口、终极端持续抢所有权", Image = "shield", ImageSize = 24 },

    { Time = "12-31 11:39", Title = "移动防回拉加强", Desc = "防回拉改为逐帧位移检测+锚点硬回写，被拉回时恢复位置并清反向速度，究极双通道看守", Image = "shield", ImageSize = 24 },

    { Time = "12-31 11:30", Title = "复原速度", Desc = "移动页新增复原速度按钮；同步显示修复", Image = "rotate-ccw", ImageSize = 24 },

    { Time = "12-27 07:09", Title = "快速交互手动版", Desc = "新增手动快速交互：只取消长按等待并扩大提示距离，仍需自己点击，不自动触发", Image = "volume", ImageSize = 24 },

    { Time = "12-27 06:42", Title = "透视复活不掉线", Desc = "复活时透视标记改为原地重新绑定新角色，不再销毁重建，修复每次复活透视掉一次", Image = "volume", ImageSize = 24 },

    { Time = "12-27 06:23", Title = "快速交互加速修复", Desc = "持续强制取消长按等待，并按0.15秒连续触发，解决开启后交互速度不变", Image = "volume", ImageSize = 24 },

    { Time = "12-27 06:04", Title = "快速交互修复", Desc = "快速交互改为全工作区交互控件登记表扫描，支持提示/点击器、模型/附件父级，开启即自动触发", Image = "volume", ImageSize = 24 },

    { Time = "12-27 05:52", Title = "个人信息显示当前地图", Desc = "个人信息页新增当前地图名称，并保留地图 ID", Image = "volume", ImageSize = 24 },

    { Time = "12-27 05:42", Title = "ESP每60秒重扫", Desc = "ESP 开启时每 60 秒清空追踪器并重新扫描所有玩家，修复重载或流送后漏人", Image = "volume", ImageSize = 24 },

    { Time = "12-27 05:40", Title = "角色名称与阵营配色", Desc = "FPS/ESP 角色名称显示，并支持按阵营颜色分区", Image = "volume", ImageSize = 24 },

    { Time = "12-27 05:38", Title = "只保存UI设置", Desc = "取消功能开关记忆；只保存主题/背景/字体/缩放等界面设置", Image = "volume", ImageSize = 24 },

    { Time = "12-27 05:29", Title = "视角设置归位", Desc = "第一人称/强制第三人称/视角转移移到通用-人物与视角", Image = "volume", ImageSize = 24 },

    { Time = "12-27 05:06", Title = "清理旧版残留", Desc = "删除旧脚本遗留的农夫、刷钱、战斗等死代码，保留现有功能", Image = "zap", ImageSize = 24 },

    { Time = "12-27 04:47", Title = "存档审计修复", Desc = "修复启动覆盖存档、配置探针破坏、重复写盘、跳过过场扫描异常", Image = "volume", ImageSize = 24 },

    { Time = "12-27 04:41", Title = "夜视雷达物品搜索", Desc = "新增全亮夜视、雷达、物品搜索高亮、自动跳过过场", Image = "volume", ImageSize = 24 },

    { Time = "12-27 00:32", Title = "第三人称平滑", Desc = "强制第三人称兼容更多地图并减少相机抢夺与僵硬", Image = "volume", ImageSize = 24 },

    { Time = "12-27 00:30", Title = "强制第三人称", Desc = "视觉区加入强制第三人称开关", Image = "volume", ImageSize = 24 },

    { Time = "12-27 00:26", Title = "无限跳修复", Desc = "改为速度冲量跳跃，空中按跳可继续上升", Image = "volume", ImageSize = 24 },

    { Time = "12-27 00:24", Title = "源码发布", Desc = "暂不混淆，GitHub 直接发布完整源码", Image = "volume", ImageSize = 24 },

    { Time = "12-26 17:41", Title = "女声修复", Desc = "修复欢迎语音设置无效属性导致无法播放", Image = "volume", ImageSize = 24 },

    { Time = "12-26 17:18", Title = "玩家透视兼容", Desc = "兼容自定义骨架与特殊角色模型，修复有玩家但追踪为0", Image = "volume", ImageSize = 24 },

    { Time = "12-26 16:04", Title = "女声欢迎", Desc = "界面加载完成后播放 DeepSeek Aiove欢迎您", Image = "volume", ImageSize = 24 },

    { Time = "12-26 15:41", Title = "启动缓存", Desc = "混淆包解码结果缓存，后续启动跳过解压", Image = "zap", ImageSize = 24 },

    { Time = "12-26 15:10", Title = "启动修复", Desc = "恢复稳定启动结构；将通用页与其余标签改为后台分阶段构建，主窗口先显示；修复 1.8.9 启动问题", Image = "zap", ImageSize = 24 },

    { Time = "12-26 14:36", Title = "启动模式选择", Desc = "启动前新增模式选择页：正常加载/进入安全模式(跳过UI)；移除启动随机等待并缩短引导延迟", Image = "zap", ImageSize = 24 },

    { Time = "12-26 14:29", Title = "空闲卡顿修复", Desc = "隐藏的信息面板不再后台刷新；读取其他玩家/服务器信息仅在对应标签展开时更新；时钟每秒一次；个人信息页未选中时不刷新", Image = "zap", ImageSize = 24 },

    { Time = "12-26 14:23", Title = "降低周期卡顿", Desc = "观战下拉仅在打开时刷新；玩家列表变化不再每3秒重建UI；1.8.5 空间查询与视角修复保留", Image = "zap", ImageSize = 24 },

    { Time = "12-26 14:16", Title = "视角提示修复", Desc = "阻止视角下拉刷新自动关闭视角并重复弹提示；远距交互循环改为空间查询", Image = "zap", ImageSize = 24 },

    { Time = "12-26 14:13", Title = "UI加载加速", Desc = "优先读取UI源码缓存；内嵌解码成功后写入缓存，避免每次启动重复解码", Image = "zap", ImageSize = 24 },

    { Time = "12-26 13:47", Title = "快速交互增强", Desc = "交互范围扩到2000；自动触发范围外提示/点击；支持附件与模型父级；修复一键互动", Image = "zap", ImageSize = 24 },

    { Time = "12-26 13:33", Title = "ESP距离限制修复", Desc = "ESP强制全图显示；移除延迟自适应对ESP距离的覆盖；BillboardGui不限距离", Image = "zap", ImageSize = 24 },

    { Time = "12-26 13:22", Title = "速度滑条修复", Desc = "速度滑条改为非阻塞提醒；飞行滑条不再每步重建悬浮窗；防回拉速度保存去抖", Image = "zap", ImageSize = 24 },

    { Time = "12-26 12:22", Title = "速度上限2000与ESP默认关", Desc = "飞行/防回拉速度上限改为2000，悬浮窗速度超过300弹提醒；ESP方框默认关闭；去掉改移速时自动重置镜头移动", Image = "zap", ImageSize = 24 },

    { Time = "12-19 13:05", Title = "NPC透视排除建筑", Desc = "收紧NPC识别：只对带Humanoid、人形骨架或动画控制器的模型透视，多部件建筑不再被高亮；清理残留标记", Image = "scan", ImageSize = 24 },
    { Time = "12-19 12:59", Title = "防回拉速度同步", Desc = "统一悬浮窗切到防回拉飞行时把当前速度同步过去，V1/V2/V3 与防回拉共用同一份速度，显示、加减速和输入框保持一致", Image = "zap", ImageSize = 24 },
    { Time = "12-18 20:27", Title = "透视修复", Desc = "玩家轮廓独立显示不受方框开关影响；NPC透视支持无Humanoid建模对象并修正血条与清理", Image = "eye", ImageSize = 24 },

    { Time = "12-18 18:05", Title = "头像与音效", Desc = "玩家进出通知带头像；启动成功播放叮一声；滑条与输入框双向同步；透视改人物轮廓描边并保留边线方框；在线人数移到FPS上方并去底板", Image = "bell", ImageSize = 24 },

    { Time = "12-18 16:23", Title = "作者自动更新", Desc = "仅作者账号启动时比对GitHub版本并自动拉取切换；普通账号不受影响", Image = "refresh-cw", ImageSize = 24 },

    { Time = "12-18 16:19", Title = "玩家进出通知", Desc = "右下角原生游戏通知：玩家进入/离开服务器并显示当前在线人数；右上角常驻在线人数", Image = "users", ImageSize = 24 },

    { Time = "12-18 16:09", Title = "后台性能修复", Desc = "修复挂后台卡顿：标题循环不再每0.2秒扫描整棵GUI，彩虹与主题刷新降频，启动统计请求延迟", Image = "zap", ImageSize = 24 },

    { Time = "12-18 16:05", Title = "性能优化", Desc = "ESP循环不再每帧重复建对象、开火/自瞄/彩虹边框降低每帧开销、自动存盘与后台扫描降频，游戏更流畅", Image = "zap", ImageSize = 24 },

    { Time = "12-18 16:04", Title = "拖速度即生效", Desc = "移动速度拖动直接生效，移除启动开关，默认速度取当前移速不再固定200", Image = "move", ImageSize = 24 },

    { Time = "12-18 13:15", Title = "透视回到12.6+NPC方框", Desc = "恢复12月6日透视实现（Highlight+150x34名字距离），方框改用NPC那套BoxHandleAdornment 4x5x4", Image = "eye", ImageSize = 24 },

    { Time = "12-13 04:13", Title = "方框贴合人物尺寸", Desc = "用相机FOV换算方框大小：高度=人高5.6格、宽度=2.6格，跟随人物移动", Image = "square", ImageSize = 24 },

    { Time = "12-13 04:11", Title = "无队伍也上色", Desc = "没有Team/TeamColor时按玩家名生成固定颜色，一人一色", Image = "palette", ImageSize = 24 },

    { Time = "12-13 04:05", Title = "透视按距离缩放+队伍配色", Desc = "距离改用相机兜底（不再恒定最小/最大值）；无TeamColor的游戏按队名生成不同颜色", Image = "eye", ImageSize = 24 },

    { Time = "12-13 04:03", Title = "自瞄悬浮窗", Desc = "战斗辅助新增自瞄悬浮窗：一键开关自瞄/静默，可拖动", Image = "crosshair", ImageSize = 24 },

    { Time = "12-13 03:50", Title = "透视贴合截图", Desc = "细红线方框贴合身体、彩色名字在上方；去掉高亮发光", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:43", Title = "ESP回退老方案", Desc = "透视恢复为 Highlight描边 + 220x58 名字/距离 + BoxHandleAdornment 方框（最稳版本）", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:35", Title = "方框内文字修复", Desc = "名字/距离/血量原本被裁到画布外，现在上方留 34px 文字区，方框在下", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:34", Title = "方框贴合人物", Desc = "ESP方框尺寸收紧：按人物躯干+四肢高度缩放，不再过大", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:30", Title = "透视兼容性重写", Desc = "ESP改为单一BillboardGui：名字+距离+血量+四边方框同一层，距离缩放、Adornee自动重挂", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:27", Title = "版本检查三源", Desc = "版本检查改为 raw/jsdelivr/gh-proxy 三源尝试，修复线上版本文件为空导致报错", Image = "refresh-cw", ImageSize = 24 },

    { Time = "12-13 03:24", Title = "透视默认2D方框", Desc = "默认改用GUI方框（3D线框常被地图清掉），名字+距离+方框一次到位", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:16", Title = "一键开启提示修正", Desc = "一键开启透视改为明确的开启确认（追踪N人），不再和自检显示一样", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:14", Title = "ESP页重排", Desc = "ESP总开关提到最上，常用开关在前，次级选项往后", Image = "eye", ImageSize = 24 },

    { Time = "12-13 03:13", Title = "悬浮胶囊也换皇冠", Desc = "顶部胶囊与窗口标题的闪电图标统一替换为皇冠", Image = "crown", ImageSize = 24 },

    { Time = "12-13 03:10", Title = "标题斜体+皇冠", Desc = "顶栏 Aiove HUB 改斜体，闪电图标换成皇冠", Image = "crown", ImageSize = 24 },

    { Time = "12-13 03:08", Title = "信息页默认展开", Desc = "信息页「顶栏」分区默认展开", Image = "layout-list", ImageSize = 24 },

    { Time = "12-13 02:50", Title = "透视显示距离", Desc = "距离直接拼在名字后（17m），不再依赖第二行文字是否被遮挡", Image = "eye", ImageSize = 24 },

    { Time = "12-13 02:46", Title = "NPC透视兜底玩家", Desc = "玩家透视没覆盖到的角色（自定义模型/无HRP）由NPC透视兜底显示", Image = "eye", ImageSize = 24 },

    { Time = "12-13 02:43", Title = "透视颜色兜底", Desc = "createESP/刷新循环双重颜色兜底，杜绝 FillColor nil 报错", Image = "eye", ImageSize = 24 },

    { Time = "12-13 02:32", Title = "详细日志", Desc = "新增 AioveDetail.log 记录开关/启停；日志页可查看详细日志，窗口可滑动", Image = "scroll-text", ImageSize = 24 },

    { Time = "12-13 02:30", Title = "救援面板兜底", Desc = "WindUI加载失败或建窗口失败时强制出救援面板，不再什么都看不到", Image = "life-buoy", ImageSize = 24 },

    { Time = "12-13 02:28", Title = "本地带注释", Desc = "发布流程改为：本地源码保留批注，仅上传副本去注释+混淆", Image = "file-code", ImageSize = 24 },

    { Time = "12-13 02:22", Title = "五个新功能", Desc = "地图自动执行/宝箱透视/主题皮肤/音效反馈/更新日志；公告精简到20条", Image = "sparkles", ImageSize = 24 },

    { Time = "12-13 02:15", Title = "移动防回拉", Desc = "移动页新增防回拉：关闭/普通/进阶/究极，究极硬写位置", Image = "move", ImageSize = 24 },
    { Time = "12-13 02:11", Title = "究极防回拉", Desc = "新增究极防回拉（三路写位、从不认输）；修正普通防回拉用错速度变量", Image = "shield", ImageSize = 24 },
    { Time = "12-13 02:06", Title = "安全项归位", Desc = "隐藏他人标签、gethui、隐身延迟等移到「安全与风险」页，反作弊页只留防护", Image = "shield", ImageSize = 24 },
    { Time = "12-13 02:01", Title = "隐藏他人标签", Desc = "清理标记扩展到其他玩家；新增「隐藏他人标签」每秒清扫；透视方框不受影响", Image = "tag", ImageSize = 24 },
    { Time = "12-12 14:44", Title = "全脚本体检修复", Desc = "修贴合跟随调用错误、统计调用固定到文件末尾、新增自动体检项（重复定义/未定义引用/关键函数）", Image = "bug", ImageSize = 24 },
    { Time = "12-12 14:38", Title = "独立两页+滚动修复", Desc = "启动与修复/安全与风险独立成左栏标签；新增重算滚动区，解决页面划不动；移动速度上限恢复2000", Image = "layout-list", ImageSize = 24 },
    { Time = "12-12 14:31", Title = "移动控制修复", Desc = "移动速度上限收紧到500，改完自动恢复镜头/转向；新增「修复控制」按钮", Image = "hand", ImageSize = 24 },
    { Time = "12-12 14:25", Title = "构建期回调保护", Desc = "背景/字体等下拉在界面构建时就回调，函数还没定义会报错；已加空值保护", Image = "bug", ImageSize = 24 },
    { Time = "12-12 14:23", Title = "透视彻底修复", Desc = "createESP 里 esColor 定义丢失导致 FillColor 报错、全部透视失效；已补回", Image = "eye", ImageSize = 24 },
    { Time = "12-12 11:04", Title = "透视显示修复", Desc = "2D方框改用四条细线（透明背景画不出边框）；透视开关一键即可见", Image = "eye", ImageSize = 24 },
    { Time = "12-12 11:02", Title = "透视兼容更多地图", Desc = "锚点兼容无HRP模型、方框3D失效自动转2D、加强制2D开关", Image = "eye", ImageSize = 24 },
    { Time = "12-12 09:58", Title = "统计调用修回", Desc = "trackLaunch 调用再次丢失，补回并用 task.spawn 保证执行", Image = "users", ImageSize = 24 },
    { Time = "12-11 23:25", Title = "通用加防布娃娃", Desc = "新增防布娃娃：禁止 Ragdoll/Physics 状态并自动拉回站立", Image = "person-standing", ImageSize = 24 },
    { Time = "12-11 23:23", Title = "清理死代码hook", Desc = "删除未使用的免摔伤/战斗拦截 hook，脚本默认完全不碰 metatable", Image = "shield-off", ImageSize = 24 },
    { Time = "12-11 23:20", Title = "去掉无条件hook", Desc = "启动不再改写 metatable（Byfron 最敏感点），hook 类功能需手动解锁", Image = "shield-off", ImageSize = 24 },
    { Time = "12-11 23:17", Title = "版本更新归到信息页", Desc = "检查更新/当前版本统一放信息页，扩展到只剩启动与维护", Image = "info", ImageSize = 24 },
    { Time = "12-11 23:16", Title = "UI设置瘦身", Desc = "18 项启动/维护开关移到扩展页「启动与维护」", Image = "layers", ImageSize = 24 },
    { Time = "12-11 23:10", Title = "启动防护加强", Desc = "所有GUI改用随机名、启动加随机抖动，降低特征匹配", Image = "shield-check", ImageSize = 24 },
    { Time = "12-11 23:07", Title = "辅助显示默认关", Desc = "自瞄的FOV/准心/追踪线/预判/锁朝向一律默认关，FPS分区默认折叠", Image = "eye-off", ImageSize = 24 },
    { Time = "12-11 23:01", Title = "静默自瞄", Desc = "新增静默自瞄（hook 鼠标命中点/射线），自瞄加近战锁朝向；瘦身到 588KB", Image = "crosshair", ImageSize = 24 },

}
	local ANN_PREVIEW = 8
	local annExpanded = false
	local AnnParagraph
	local YEAR = os.date("%Y")
	local function fmtTime(t)
		if type(t) ~= "string" then return "" end
		local m, d, hm = t:match("^(%d%d)%-(%d%d)%s+(%d%d:%d%d)$")
		if m then
			return YEAR .. "年" .. tostring(tonumber(m)) .. "月" .. tostring(tonumber(d)) .. "日 " .. hm
		end
		local ym, mm, dd = t:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
		if ym then
			return ym .. "年" .. tostring(tonumber(mm)) .. "月" .. tostring(tonumber(dd)) .. "日"
		end
		return t
	end
	local function renderAnnouncements()
		local lines = {}
		local total = #announcements
		local limit = annExpanded and total or math.min(ANN_PREVIEW, total)
		for i = 1, limit do
			local info = announcements[i]
			local t = info.Time and ("[" .. fmtTime(info.Time) .. "] ") or ""
			table.insert(lines, "• " .. t .. tostring(info.Title) .. " — " .. tostring(info.Desc))
		end
		local title = annExpanded
			and ("更新日志（共 " .. total .. " 条 · 已全部展开）")
			or ("更新日志（共 " .. total .. " 条 · 显示最近 " .. limit .. " 条）")
		pcall(function() AnnParagraph:SetTitle(title) end)
		pcall(function() AnnParagraph:SetDesc(table.concat(lines, "\n")) end)
	end
	AnnParagraph = InfoTopSection:Paragraph({
		Title = "更新日志",
		Desc = "",
		Image = "bell",
		ImageSize = 22,
	})
	renderAnnouncements()
	InfoTopSection:Button({
		Title = "展开 / 收起公告",
		Desc = "默认只显示最近 8 条",
		Icon = "bell",
		Callback = function()
			annExpanded = not annExpanded
			renderAnnouncements()
			pcall(function()
				M.WindUI:Notify({Title="公告", Content = annExpanded and "已展开全部公告" or "已收起，只显示最近 8 条", Duration=2})
			end)
		end
	})
	InfoTab:Paragraph({
		Title = "投稿开源与反馈",
		Desc = "3593722551",
		Image = "message-circle",
		ImageSize = 24
	})
	local InfoFeatures = InfoTab:Section({
		Title = "功能",
		Icon = "settings",
		Opened = true
	})
	InfoFeatures:Paragraph({
		Title = "当前服务器",
		Desc = "PlaceId: " .. tostring(game.PlaceId) .. "\nJobId: " .. tostring(game.JobId ~= "" and game.JobId or "未知")
	})
	InfoFeatures:Button({
		Title = "读取角色信息",
		Icon = "user",
		Callback = function()
			pcall(function() M.WindUI:Notify({Title="角色读取", Content=M.readRoleInfo(), Duration=3}) end)
		end
	})
	local ServerInfoSection = InfoTab:Section({Title = "服务器与账号", Icon = "server", Opened = false})
	local ServerInfoParagraph = ServerInfoSection:Paragraph({Title = "实时信息", Desc = "正在读取..."})
	ServerInfoSection:Button({
		Title = "复制完整信息",
		Icon = "copy",
		Callback = function()
			local text = getAllInfoText()
			if type(setclipboard) == "function" then pcall(setclipboard, text); pcall(function() M.WindUI:Notify({Title="信息", Content="完整信息已复制", Duration=2}) end) end
		end
	})
	ServerInfoSection:Button({
		Title = "重新加入服务器",
		Icon = "refresh-cw",
		Callback = function()
			pcall(function() M.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, M.LocalPlayer) end)
		end
	})
	ServerInfoSection:Button({
		Title = "服务器跳数",
		Icon = "shuffle",
		Callback = function() M.serverHop() end
	})
	ServerInfoSection:Button({
		Title = "复制作业ID",
		Icon = "copy",
		Callback = function()
			pcall(function() setclipboard(tostring(game.JobId)) end)
			pcall(function() M.WindUI:Notify({Title="服务器", Content="作业ID已复制", Duration=2}) end)
		end
	})
	local nextServerRefresh = 0
	local ServerLiveConnection
	ServerLiveConnection = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then pcall(function() ServerLiveConnection:Disconnect() end); return end
		if not (InfoTab.Selected and ServerInfoSection.Opened) then return end
		M.__infoFrames = (M.__infoFrames or 0) + 1
		local now = os.clock()
		if now >= nextServerRefresh then
			nextServerRefresh = now + 1
			local __fps = M.__infoFrames / math.max(now - (M.__infoLast or (now - 1)), 0.01)
			M.__infoFrames = 0
			M.__infoLast = now
			local elapsed = math.floor(os.clock() - SessionStart)
			local h = math.floor(elapsed / 3600); local m = math.floor((elapsed % 3600) / 60); local sec = elapsed % 60
			local text = table.concat({
				"服务器ID：" .. tostring(game.JobId ~= "" and game.JobId or "未知"),
				"游戏ID（PlaceId）：" .. tostring(game.PlaceId),
				"在线人数：" .. tostring(#M.Players:GetPlayers()) .. " / " .. tostring(M.Players.MaxPlayers),
				"延迟：" .. tostring(math.floor((M.LocalPlayer:GetNetworkPing() or 0) * 1000)) .. " ms",
				"帧率：" .. string.format("%.0f", __fps) .. " FPS",
				"内存：" .. tostring(math.floor((collectgarbage("count") or 0) / 1024)) .. " MB",
				"地区：" .. getLocalRegion(),
				"执行器：" .. getExecutorDisplay(),
				"本机设备：" .. getLocalPlatform(),
				"Roblox 商店来源：" .. getRobloxStoreSource(),
				"当前时间：" .. os.date("%Y-%m-%d %H:%M:%S"),
				"账号注册时间（估算）：" .. os.date("%Y-%m-%d", os.time() - M.LocalPlayer.AccountAge * 86400),
				"账号存活时间：" .. tostring(M.LocalPlayer.AccountAge) .. " 天",
				"累计使用脚本次数：" .. tostring(TotalUseCount),
				string.format("启动脚本到现在时间：%02d:%02d:%02d", h, m, sec),
			}, "\n")
			pcall(function() ServerInfoParagraph:SetDesc(text) end)
		end
	end)
	local SelfSection = InfoTab:Section({Title = "读取自己", Icon = "user", Opened = false})
	local SelfParagraph = SelfSection:Paragraph({
		Title = "我",
		Desc = "点下面「读取自己」获取当前角色与设备信息"
	})
	local function detectExecutorName()
		local name = nil
		pcall(function()
			if type(identifyexecutor) == "function" then
				local ok, n = pcall(identifyexecutor)
				if ok and type(n) == "string" and n ~= "" then name = n end
			end
		end)
		if not name then
			pcall(function()
				if type(getexecutorname) == "function" then
					local ok, n = pcall(getexecutorname)
					if ok and type(n) == "string" and n ~= "" then name = n end
				end
			end)
		end
		if not name then
			if type(syn) == "table" then name = "Synapse X"
			elseif type(fluxus) == "table" then name = "Fluxus"
			elseif type(KRNL_LOADED) ~= "nil" then name = "Krnl"
			elseif type(is_sirhurt) == "function" then name = "SirHurt"
			elseif type(getgenv) == "function" then name = "未知执行器（有 getgenv）"
			else name = "标准 Roblox 环境" end
		end
		return name
	end
	local function detectDeviceName(execName)
		local uis = M.UserInputService
		if not uis.TouchEnabled then
			if uis.GamepadEnabled and not uis.KeyboardEnabled then
				return "游戏主机（Xbox / PlayStation）"
			end
			return "Windows / macOS"
		end
		local low = string.lower(tostring(execName or ""))
		if low:find("delta") or low:find("arceus") or low:find("hydrogen") or low:find("codex") then
			return "Android"
		end
		if low:find("ios") or low:find("apple") or low:find("macsploit") then
			return "iOS"
		end
		return "移动端（Android / iOS）"
	end
	local function buildSelfInfo()
		local execName = detectExecutorName()
		local _, hum = M.GetCharacter(M.LocalPlayer)
		local root = M.LocalPlayer.Character and M.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local lp = M.LocalPlayer
		local lines = {
			"执行器：" .. tostring(execName),
			"设备：" .. detectDeviceName(execName),
			"玩家名：" .. tostring(lp.Name),
			"显示名：" .. tostring(lp.DisplayName or lp.Name),
			"UserId：" .. tostring(lp.UserId),
			"账号年龄：" .. tostring(lp.AccountAge) .. " 天",
			"注册时间（估算）：" .. os.date("%Y-%m-%d", os.time() - (tonumber(lp.AccountAge) or 0) * 86400),
			"队伍：" .. tostring(lp.Team and lp.Team.Name or "无"),
		}
		if hum then
			table.insert(lines, string.format("血量：%.0f/%.0f", hum.Health, hum.MaxHealth))
			table.insert(lines, string.format("行走速度：%.0f", hum.WalkSpeed))
			table.insert(lines, string.format("跳跃力：%.0f", hum.JumpPower))
			local st = "-"
			pcall(function() st = tostring(hum:GetState()):gsub("Enum.HumanoidStateType.", "") end)
			table.insert(lines, "状态：" .. st)
		end
		if root then
			local p = root.Position
			table.insert(lines, string.format("位置：%.0f, %.0f, %.0f", p.X, p.Y, p.Z))
			table.insert(lines, string.format("朝向：Y=%.0f  X=%.0f", root.Orientation.Y, root.Orientation.X))
		end
		local tool = lp.Character and lp.Character:FindFirstChildOfClass("Tool")
		table.insert(lines, "手持：" .. tostring(tool and tool.Name or "无"))
		local bp = lp:FindFirstChildOfClass("Backpack")
		if bp then
			local names = {}
			for _, t in ipairs(bp:GetChildren()) do
				if t:IsA("Tool") then table.insert(names, t.Name) end
			end
			table.insert(lines, "背包：" .. (#names > 0 and table.concat(names, ", ") or "空"))
		end
		table.insert(lines, "服务器ID：" .. tostring(game.JobId ~= "" and game.JobId or "未知"))
		table.insert(lines, "地区：" .. getLocalRegion())
		return table.concat(lines, "\n")
	end
	local function refreshSelfInfo()
		local ok, text = pcall(buildSelfInfo)
		if ok then
			pcall(function() SelfParagraph:SetDesc(text) end)
			return text
		end
		return "读取失败：" .. tostring(text)
	end
	SelfSection:Button({
		Title = "读取自己",
		Icon = "refresh-cw",
		Callback = function()
			refreshSelfInfo()
			pcall(function() M.WindUI:Notify({Title="读取自己", Content="已更新", Duration=2}) end)
		end
	})
	SelfSection:Button({
		Title = "复制自己的信息",
		Icon = "copy",
		Callback = function()
			local text = refreshSelfInfo()
			if type(setclipboard) == "function" then
				pcall(setclipboard, text)
				pcall(function() M.WindUI:Notify({Title="读取自己", Content="已复制", Duration=2}) end)
			end
		end
	})
		SelfSection:Button({
			Title = "立即读取角色",
			Icon = "scan",
			Callback = function()
				local info = M.readRoleInfo()
				pcall(function() M.WindUI:Notify({Title="角色读取", Content=info, Duration=3}) end)
			end
		})
		SelfSection:Button({
			Title = "传送到自己保存的位置",
			Icon = "map-pin",
			Callback = function()
				if M.RespawnConfig.lastCFrame then
					local char = M.LocalPlayer.Character
					if char then pcall(function() char:PivotTo(M.RespawnConfig.lastCFrame) end) end
				end
			end
		})
	local OthersSection = InfoTab:Section({Title = "读取其他玩家", Icon = "users", Opened = false})
	local OthersParagraph = OthersSection:Paragraph({
		Title = "其他玩家",
		Desc = "点下面「刷新其他玩家」"
	})
	local function buildOthersInfo()
		local lines = {}
		local count = 0
		for _, plr in ipairs(M.Players:GetPlayers()) do
			if plr ~= M.LocalPlayer then
				count += 1
				table.insert(lines, getPlayerSnapshot(plr))
				table.insert(lines, "")
			end
		end
		if count == 0 then
			return "当前服务器没有其他玩家"
		end
		table.insert(lines, 1, "在线其他玩家：" .. tostring(count) .. " 人")
		return table.concat(lines, "\n")
	end
	local function refreshOthersInfo()
		local ok, text = pcall(buildOthersInfo)
		if ok then
			pcall(function() OthersParagraph:SetDesc(text) end)
			return text
		end
		return "读取失败：" .. tostring(text)
	end
	OthersSection:Button({
		Title = "刷新其他玩家",
		Icon = "refresh-cw",
		Callback = function()
			refreshOthersInfo()
			pcall(function() M.WindUI:Notify({Title="其他玩家", Content="已刷新", Duration=2}) end)
		end
	})
	OthersSection:Button({
		Title = "复制其他玩家信息",
		Icon = "copy",
		Callback = function()
			local text = refreshOthersInfo()
			if type(setclipboard) == "function" then
				pcall(setclipboard, text)
				pcall(function() M.WindUI:Notify({Title="其他玩家", Content="已复制", Duration=2}) end)
			end
		end
	})
	local nextOthersRefresh = 0
	local OthersLiveConnection
	OthersLiveConnection = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then pcall(function() OthersLiveConnection:Disconnect() end); return end
		if not (InfoTab.Selected and OthersSection.Opened) then return end
		local now = os.clock()
		if now >= nextOthersRefresh then
			nextOthersRefresh = now + 2
			refreshOthersInfo()
		end
	end)
	local function resetWindowPosition()
		pcall(function()
			local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
			main = main and main.Main
			if not main then return end
			main.Position = UDim2.new(0.5, -main.AbsoluteSize.X / 2, 0.5, -main.AbsoluteSize.Y / 2)
		end)
	end
	task.spawn(function()
		while M.mainWindow do
			task.wait(2)
			pcall(function()
				local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
				main = main and main.Main
				local cam = M.Workspace.CurrentCamera
				if not main or not cam then return end
				local pos = main.AbsolutePosition
				local size = main.AbsoluteSize
				local vp = cam.ViewportSize
				if pos.X < -size.X * 0.7 or pos.Y < -size.Y * 0.7
					or pos.X > vp.X - 60 or pos.Y > vp.Y - 60 then
					resetWindowPosition()
				end
			end)
		end
	end)
	task.wait()
	local SettingsTab = M.mainWindow:Tab({Title = "UI设置", Icon = "settings", Locked = false})
	local SettingsSection = SettingsTab:Section({
		Title = "UI设置",
		Opened = true
	})
	SettingsSection:Slider({
		Title = "HUD 文字大小",
		Desc = "血量 / 右上角名称 / 功能列表",
		Value = { Min = 0.7, Max = 1.8, Default = tonumber(M.settings.hudScale) or 1 },
		Step = 0.05,
		Callback = function(v) M.applyHudScale(v); M.saveProfile() end
	})
	SettingsSection:Dropdown({
		Title = "HUD 主色",
		Desc = "血量与右上角名称的颜色（彩虹模式下不生效）",
		Values = { "绿色", "蓝色", "紫色", "红色", "金色", "白色" },
		Value = "绿色",
		Callback = function(v)
			local idx = 1
			if v == "蓝色" then idx = 2 elseif v == "紫色" then idx = 3
			elseif v == "红色" then idx = 4 elseif v == "金色" then idx = 5
			elseif v == "白色" then idx = 6 end
			M.applyHudColor(idx)
			M.saveProfile()
		end
	})
	SettingsSection:Button({
		Title = "重置所有 UI 设置",
		Desc = "缩放 / 字体 / 背景 / HUD 全部回默认",
		Icon = "rotate-ccw",
		Callback = function()
			M.settings.extUiScale = 1
			M.settings.fontIndex = 1
			M.settings.hudScale = 1
			M.settings.hudColor = 1
			M.settings.bgIndex = 0
			M.settings.bgGrad = 1
			M.settings.windowTransparency = 15
			M.settings.titleRainbow = true
			M.__titleRainbowPaused = false
			M.settings.showSplash = true
			pcall(function() M.applyHudScale(1); M.applyFont(1); M.applyHudColor(1); M.applyGrad(1) end)
			M.saveProfile()
			pcall(function() M.WindUI:Notify({Title="UI", Content="已恢复默认", Duration=3}) end)
		end
	})
	SettingsSection:Paragraph({
		Title = "保存位置（实时）",
		Desc = "当前：" .. tostring(M.profilePath or "尚未探测") .. "\n相对路径=执行器工作目录，/sdcard=需要存储权限"
	})
	SettingsSection:Paragraph({
		Title = "保存位置",
		Desc = "只保存 UI 设置；优先 /sdcard/Aivoe脚本/配置.json，失败才退回执行器目录；启动和修改时自动保存。"
	})
		M.settings.extUiScale = tonumber(M.settings.extUiScale) or 1
		local function applyScale(percent)
			percent = math.clamp(tonumber(percent) or 100, 70, 115)
			M.settings.extUiScale = percent / 100
			pcall(function()
				local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
				if not main then return end
				if not M.__baseWinSize then
					M.__baseWinSize = { x = main.Size.X, y = main.Size.Y }
				end
				local b = M.__baseWinSize
				main.Size = UDim2.new(b.x.Scale, b.x.Offset * M.settings.extUiScale, b.y.Scale, b.y.Offset * M.settings.extUiScale)
			end)
			M.saveProfile()
		end
		SettingsSection:Slider({
			Title = "界面缩放（%）",
			Desc = "70 ~ 115，超过 100 只稍微变大",
			Value = { Min = 70, Max = 115, Default = math.floor(M.settings.extUiScale * 100) },
			Step = 1,
			Callback = function(v) applyScale(v) end
		})
		SettingsSection:Input({
			Title = "直接输入缩放数字",
			Desc = "填 80 / 95 / 100，回车生效",
			Placeholder = "100",
			Value = tostring(math.floor(M.settings.extUiScale * 100)),
			Callback = function(t) applyScale(t) end
		})
		SettingsSection:Button({
			Title = "还原默认大小",
			Icon = "rotate-ccw",
			Callback = function()
				pcall(function()
					local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
					if main and M.__baseWinSize then
						local b = M.__baseWinSize
						main.Size = UDim2.new(b.x.Scale, b.x.Offset, b.y.Scale, b.y.Offset)
					end
				end)
				M.settings.extUiScale = 1
				M.saveProfile()
			end
		})
	SettingsSection:Toggle({
		Title = "背景图开关",
		Desc = "关掉就是纯色背景，省显存",
		Default = (M.settings.bgEnabled ~= false),
		Callback = function(v)
			M.settings.bgEnabled = v and true or false
			if v then
				pcall(function() M.applyBg(tonumber(M.settings.bgIndex) or 1) end)
			else
				pcall(function() M.mainWindow:SetBackgroundImage("") end)
			end
			M.saveProfile()
		end
	})
	SettingsSection:Dropdown({
		Title = "字体（HUD 用）",
		Desc = "只影响血量/右上角这些；Roblox 不支持外部 ttf",
		Values = (function()
			local t = {}
			for _, f in ipairs(M.FONTS or {}) do table.insert(t, f.name) end
			return t
		end)(),
		Value = (M.FONTS[tonumber(M.settings.fontIndex) or 1] and M.FONTS[tonumber(M.settings.fontIndex) or 1].name) or "Gotham 粗体",
		Callback = function(v)
			for i, f in ipairs(M.FONTS or {}) do
				if f.name == v then M.applyFont(i) end
			end
		end
	})
	SettingsSection:Toggle({
		Title = "作者本机自动更新",
		Desc = "仅作者账号（LFG_Aiove）生效：每次执行脚本时比对 GitHub 版本，有新版自动拉取并切换",
		Default = M.settings.authorAutoUpdate ~= false,
		Callback = function(v)
			M.settings.authorAutoUpdate = v and true or false
			pcall(M.saveProfile)
		end
	})
	SettingsSection:Dropdown({
		Title = "背景图（点一下秒换）",
		Desc = "选中立刻换，下次执行还是这张",
		Values = (function()
			local t = {}
			for _, v in ipairs(M.BG_LIST or {}) do table.insert(t, v.name) end
			return t
		end)(),
		Value = (M.BG_LIST [tonumber(M.settings.bgIndex) or 1] and M.BG_LIST[tonumber(M.settings.bgIndex) or 1].name) or "彩虹线条少女",
		Callback = function(v)
			for i, item in ipairs(M.BG_LIST or {}) do
				if item.name == v then
					M.settings.bgEnabled = true
					if M.applyBg then M.applyBg(i) end
				end
			end
		end
	})
	SettingsSection:Input({
		Title = "背景图 ID（rbxassetid）",
		Desc = "把图片传成 Roblox 贴图后填ID，这个一定显示；外链图片执行器不放行",
		Placeholder = "例如 1234567890",
		Value = tostring(M.settings.bgAssetId or ""),
		Callback = function(t) if M.applyBgAssetId then M.applyBgAssetId(t) end end
	})
	SettingsSection:Dropdown({
		Title = "背景（渐变）",
		Desc = "纯代码渐变，不联网也能显示",
		Values = (function()
			local t = {}
			for _, g in ipairs(M.BG_GRADS or {}) do table.insert(t, g.name) end
			return t
		end)(),
		Value = (M.BG_GRADS[tonumber(M.settings.bgGrad) or 1] and M.BG_GRADS[tonumber(M.settings.bgGrad) or 1].name) or "深夜蓝",
		Callback = function(v)
			for i, g in ipairs(M.BG_GRADS or {}) do
				if g.name == v and M.applyGrad then M.applyGrad(i) end
			end
		end
	})
	SettingsSection:Slider({
		Title = "背景透明度",
		Value = {Min = 0, Max = 1, Default = (tonumber(M.settings.windowTransparency) or 15) / 100},
		Step = 0.05,
		Callback = function(v)
			M.settings.windowTransparency = math.floor(v * 100)
			pcall(function() M.mainWindow:SetBackgroundImageTransparency(v) end)
			M.saveProfile()
		end
	})
	SettingsSection:Dropdown({
		Title = "主题",
		Values = {"Dark", "Light"},
		Value = M.settings.theme or "Dark",
		Callback = function(v)
			M.settings.theme = v
			M.saveSettings()
			pcall(function() M.WindUI:SetTheme(v) end)
		end
	})
	SettingsSection:Toggle({
		Title = "标题彩虹",
		Desc = "窗口顶部 Aiove HUB 标题一直变色",
		Default = (M.settings.titleRainbow ~= false),
		Callback = function(v)
			M.settings.titleRainbow = v and true or false
			M.__titleRainbowPaused = not v
			M.saveProfile()
		end
	})
	SettingsSection:Dropdown({
		Title = "主题皮肤",
		Values = { "暗夜蓝", "纯黑", "亮色" },
		Value = M.settings.themeSkin or "暗夜蓝",
		Callback = function(v)
			M.settings.themeSkin = v
			pcall(M.applyTheme, v)
			M.saveProfile()
		end
	})
	SettingsSection:Slider({
		Title = "窗口透明度",
		Value = {Min = 0, Max = 100, Default = tonumber(M.settings.windowTransparency) or 15},
		Step = 5,
		Callback = function(v)
			M.settings.windowTransparency = tonumber(v) or 15
			M.saveSettings()
			local n = math.clamp((tonumber(v) or 15) / 100, 0, 1)
			pcall(function() M.mainWindow:SetBackgroundTransparency(n) end)
			pcall(function() M.mainWindow:SetBackgroundImageTransparency(n) end)
		end
	})
	SettingsSection:Toggle({
		Title = "面板背景",
		Value = M.settings.panelBackground ~= false,
		Callback = function(v)
			M.settings.panelBackground = v
			M.saveSettings()
			pcall(function() M.mainWindow:SetPanelBackground(v) end)
		end
	})
	SettingsSection:Toggle({
		Title = "允许调整窗口大小",
		Value = M.settings.resizable ~= false,
		Callback = function(v)
			M.settings.resizable = v
			M.saveSettings()
			pcall(function() M.mainWindow:IsResizable(v) end)
		end
	})
	SettingsSection:Dropdown({
		Title = "窗口大小",
		Values = {"小", "中", "大"},
		Value = M.settings.windowSize or "中",
		Callback = function(v)
			local size = ({
				["小"] = UDim2.fromOffset(680, 480),
				["中"] = UDim2.fromOffset(760, 520),
				["大"] = UDim2.fromOffset(840, 560),
			})[v]
			M.settings.windowSize = v
			M.saveSettings()
			if size then pcall(function() M.mainWindow:SetSize(size) end) end
		end
	})
	SettingsSection:Toggle({
		Title = "随机背景图",
		Value = M.settings.randomBg,
		Callback = function(v)
			M.settings.randomBg = v
			M.saveSettings()
			pcall(function() M.mainWindow:SetBackgroundImage(v and M.getRandomBackground() or "") end)
		end
	})
	SettingsSection:Toggle({
		Title = "启用边框",
		Value = M.settings.borderEnabled,
		Callback = function(v)
			M.settings.borderEnabled = v; M.saveSettings()
			local mf = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
			local st = mf and mf:FindFirstChild("MainBorder")
			if st then st.Enabled = v end
		end
	})
	SettingsSection:Dropdown({
		Title = "边框颜色",
		Values = {"默认", "红色", "橙色", "黄色", "绿色", "青色", "蓝色", "紫色", "粉色", "彩虹"},
		Value = M.settings.borderColor or (M.settings.isBorderRainbow and "彩虹" or "默认"),
		Callback = function(v)
			M.settings.isBorderRainbow = (v == "彩虹")
			M.settings.borderColor = v
			M.saveSettings()
			if v == "彩虹" then M.applyBorderColor(nil, true)
			elseif v == "默认" then M.applyBorderColor(Color3.fromRGB(0, 230, 110), false)
			else M.applyBorderColor(M.GetColor(v), false) end
		end
	})
	SettingsSection:Dropdown({
		Title = "文字颜色",
		Values = {"默认", "青色", "粉色", "紫色", "橙色", "红色", "绿色", "蓝色", "黄色", "白色", "彩虹"},
		Value = M.settings.textColor or "默认",
		Callback = function(v)
			M.selectedTextColor = v
			M.settings.textColor = v
			M.saveSettings()
		end
	})
	local function applySavedTextColor()
		local themes = M.WindUI.GetThemes()
		if not themes or not themes.Dark then return end
		if M.rainbowTextConnection then M.rainbowTextConnection:Disconnect(); M.rainbowTextConnection = nil end
		if M.selectedTextColor == "彩虹" then
			M.rainbowTextConnection = M.RunService.Heartbeat:Connect(function()
				local t = os.clock()
				if t - (M.rainbowTextLast or 0) < 0.25 then return end
				M.rainbowTextLast = t
				local c = M.GetRainbowColor(5)
				local currentTheme = themes[M.settings.theme or "Dark"] or themes.Dark
				currentTheme.Text=c; currentTheme.Placeholder=c; currentTheme.Button=c; currentTheme.TabTitle=c
				M.WindUI:SetTheme(M.settings.theme or "Dark")
			end)
		elseif M.selectedTextColor and M.selectedTextColor ~= "默认" then
			local c = M.GetColor(M.selectedTextColor)
			local currentTheme = themes[M.settings.theme or "Dark"] or themes.Dark
			currentTheme.Text=c; currentTheme.Placeholder=c; currentTheme.Button=c; currentTheme.TabTitle=c
			M.WindUI:SetTheme(M.settings.theme or "Dark")
		else
			M.WindUI:SetTheme(M.settings.theme or "Dark")
		end
	end
	SettingsSection:Button({
		Title = "应用文字颜色",
		Icon = "check",
		Callback = applySavedTextColor
	})
	pcall(function()
		M.WindUI:SetTheme(M.settings.theme or "Dark")
		M.mainWindow:SetBackgroundTransparency(math.clamp((tonumber(M.settings.windowTransparency) or 15) / 100, 0, 1))
		M.mainWindow:SetBackgroundImageTransparency(math.clamp((tonumber(M.settings.windowTransparency) or 15) / 100, 0, 1))
		M.mainWindow:SetPanelBackground(M.settings.panelBackground ~= false)
		M.mainWindow:IsResizable(M.settings.resizable ~= false)
		local savedSize = ({["小"] = UDim2.fromOffset(680, 480), ["中"] = UDim2.fromOffset(760, 520), ["大"] = UDim2.fromOffset(840, 560)})[M.settings.windowSize or "中"]
		if savedSize then M.mainWindow:SetSize(savedSize) end
		if M.settings.isBorderRainbow then
			M.applyBorderColor(nil, true)
		elseif M.settings.borderColor and M.settings.borderColor ~= "默认" then
			M.applyBorderColor(M.GetColor(M.settings.borderColor), false)
		else
			M.applyBorderColor(Color3.fromRGB(0, 230, 110), false)
		end
		M.selectedTextColor = M.settings.textColor or "默认"
		applySavedTextColor()
	end)
	local GITHUB_RAW_BASE = "https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/"
	local MODULE_DIR = "AioveModules/"
	local function encodePathPart(value)
		value = tostring(value)
		return (value:gsub("[^%w%._%-]", function(c)
			return string.format("%%%02X", string.byte(c))
		end))
	end
	local function notifyLoadError(displayName, detail)
		warn("[Aiove] " .. tostring(displayName) .. " 加载失败：" .. tostring(detail))
		pcall(function()
			M.WindUI:Notify({
				Title = "Aiove",
				Content = tostring(displayName) .. " 加载失败\n" .. tostring(detail),
				Duration = 5
			})
		end)
	end
	local function runAioveModule(fileName, displayName)
		local source
		local loadedFrom
		local encodedName = encodePathPart(fileName)
		local url = GITHUB_RAW_BASE .. encodedName
		local okHttp, result = pcall(function()
			return game:HttpGet(url)
		end)
		if okHttp and type(result) == "string" and result ~= "" then
			source = result
			loadedFrom = "GitHub"
		else
			if type(readfile) == "function" then
				local path = MODULE_DIR .. fileName
				local okRead, localSource = pcall(readfile, path)
				if okRead and type(localSource) == "string" and localSource ~= "" then
					source = localSource
					loadedFrom = "本地文件"
				end
			end
		end
		if type(source) ~= "string" or source == "" then
			notifyLoadError(displayName, "无法读取：" .. url)
			return
		end
		local fn, compileErr = loadstring(source)
		if type(fn) ~= "function" then
			notifyLoadError(displayName, "源码编译失败：" .. tostring(compileErr))
			return
		end
		local okRun, runErr = pcall(fn)
		if not okRun then
			notifyLoadError(displayName, "运行错误：" .. tostring(runErr))
			return
		end
		pcall(function()
			M.WindUI:Notify({
				Title = "Aiove",
				Content = tostring(displayName) .. " 已从 " .. tostring(loadedFrom) .. " 加载",
				Duration = 2.5
			})
		end)
	end
	local function notifyGeneral(msg)
		pcall(function() M.WindUI:Notify({Title="通用", Content=tostring(msg), Duration=2.2}) end)
	end
	local LocalBlockState = {selecting = false, connection = nil, removed = {}}
	local function restoreLocalBlocks()
		local restored = 0
		for i = #LocalBlockState.removed, 1, -1 do
			local item = LocalBlockState.removed[i]
			if item and item.object and item.object.Parent == nil and item.parent then
				local ok = pcall(function() item.object.Parent = item.parent end)
				if ok then restored += 1 end
			end
			table.remove(LocalBlockState.removed, i)
		end
		return restored
	end
	local function stopLocalBlockSelection()
		LocalBlockState.selecting = false
		if LocalBlockState.connection then pcall(function() LocalBlockState.connection:Disconnect() end); LocalBlockState.connection = nil end
	end
	local function getLocalBlockTarget(hit)
		if not hit or not hit:IsDescendantOf(M.Workspace) then return nil end
		local obj = hit
		while obj.Parent and obj.Parent ~= M.Workspace and not obj.Parent:IsA("Model") do obj = obj.Parent end
		if obj:IsA("BasePart") or obj:IsA("Model") or obj:IsA("Tool") then return obj end
		return hit:IsA("BasePart") and hit or nil
	end
	local function startLocalBlockSelection()
		stopLocalBlockSelection()
		LocalBlockState.selecting = true
		LocalBlockState.connection = M.UserInputService.InputBegan:Connect(function(input, processed)
			if processed or not LocalBlockState.selecting then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local cam = M.Workspace.CurrentCamera
			if not cam then return end
			local pos = input.Position
			local ray = cam:ViewportPointToRay(pos.X, pos.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = {M.LocalPlayer.Character}
			local hitResult = M.Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
			local target = getLocalBlockTarget(hitResult and hitResult.Instance)
			if target then
				local parent = target.Parent
				local ok = pcall(function() target.Parent = nil end)
				if ok then
					LocalBlockState.removed[#LocalBlockState.removed + 1] = {object = target, parent = parent}
					notifyGeneral("已删除选中位置的本地区块对象")
				else
					notifyGeneral("删除失败：该对象不允许本地移除")
				end
			else
				notifyGeneral("没有选中可删除的场景对象")
			end
			stopLocalBlockSelection()
		end)
	end
	local function getVisibleTools()
		local list = {}
		for _, obj in ipairs(M.Workspace:GetDescendants()) do
			if obj:IsA("Tool") then list[#list+1] = obj end
		end
		return list
	end
	local function collectNearestTool()
		local char = M.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local backpack = M.LocalPlayer:FindFirstChildOfClass("Backpack")
		if not root or not backpack then return false, "角色或背包未加载" end
		local best, bestDist
		for _, tool in ipairs(getVisibleTools()) do
			local handle = tool:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				local d = (handle.Position - root.Position).Magnitude
				if d <= 60 and (not bestDist or d < bestDist) then best, bestDist = tool, d end
			end
		end
		if not best then return false, "附近没有可获取的掉落道具" end
		local ok = pcall(function() best.Parent = backpack end)
		return ok, ok and ("已尝试获取：" .. best.Name) or "获取失败"
	end
	local function cloneOwnToolLocal()
		local backpack = M.LocalPlayer:FindFirstChildOfClass("Backpack")
		local char = M.LocalPlayer.Character
		local source = backpack and backpack:FindFirstChildOfClass("Tool") or (char and char:FindFirstChildOfClass("Tool"))
		if not source then return false, "没有找到自己当前可见的道具" end
		local ok = pcall(function()
			local clone = source:Clone()
			clone.Name = source.Name .. "_Aiove本地复制"
			clone.Parent = backpack
		end)
		return ok, ok and "已创建本地复制品（服务器未获得新物品）" or "复制失败"
	end
	local function cloneNearestVisibleToolLocal()
		local char = M.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local backpack = M.LocalPlayer:FindFirstChildOfClass("Backpack")
		if not root or not backpack then return false, "角色或背包未加载" end
		local best, bestDist
		for _, tool in ipairs(getVisibleTools()) do
			local handle = tool:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				local d = (handle.Position - root.Position).Magnitude
				if d <= 60 and (not bestDist or d < bestDist) then best, bestDist = tool, d end
			end
		end
		if not best then return false, "附近没有可复制的可见道具" end
		local ok = pcall(function()
			local clone = best:Clone()
			clone.Name = best.Name .. "_Aiove本地复制"
			clone.Parent = backpack
		end)
		return ok, ok and ("已本地复制：" .. best.Name .. "（服务器未获得新物品）") or "复制失败"
	end
	local function clearLocalVisibleTools()
		local char = M.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return 0 end
		local count = 0
		for _, obj in ipairs(getVisibleTools()) do
			local handle = obj:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") and (handle.Position - root.Position).Magnitude <= 60 then
				local ok = pcall(function() obj:Destroy() end)
				if ok then count += 1 end
			end
		end
		return count
	end
	M.__quickUi = M.__quickUi or {}
	function M.quickBind(key, ctrl)
		M.__quickUi = M.__quickUi or {}
		local list = M.__quickUi[key]
		if not list then list = {}; M.__quickUi[key] = list end
		table.insert(list, ctrl)
		return ctrl
	end
	function M.quickSync(key, value)
		local list = M.__quickUi and M.__quickUi[key]
		if not list then return end
		for _, c in ipairs(list) do
			if c and type(c.Set) == "function" then
				pcall(function() c:Set(value, false, true) end)
			end
		end
	end

	local function __buildGeneral()
		local GeneralTab = M.mainWindow:Tab({
			Title = "通用",
			Icon = "sliders-horizontal",
			Locked = false
		})
		local FwTab = M.mainWindow:Tab({
			Title = "悬浮窗",
			Icon = "layout",
			Locked = false
		})
		M.FwTab = FwTab
		local QuickSection = GeneralTab:Section({Title = "常用", Icon = "zap", Opened = false})
		M.quickBind("esp", QuickSection:Toggle({
			Title = "ESP 总开关（玩家透视）",
			Desc = "玩家透视总开关，和 FPS/视觉 页联动",
			Default = M.ESP.enabled,
			Callback = function(v)
				M.ESP.enabled = v
				if not v then
					for p in pairs(M.ESP.trackers) do M.removeESP(p) end
					M.ESP.trackers = {}
				else
					M.refreshESP()
					task.delay(1.5, function() pcall(M.__espDiagOnce) end)
				end
				pcall(M.quickSync, "esp", v)
			end
		}))
		QuickSection:Button({
			Title = "一键开启透视",
			Desc = "总开关+名字+距离+方框一起打开",
			Icon = "eye",
			Callback = function()
				pcall(function()
					M.ESP.enabled = true
					M.ESP.name = true
					M.ESP.distance = true
					M.ESP.box = true
					M.ESP.highlight = true
					M.ESP.onlyAlive = true
					M.refreshESP()
					pcall(M.quickSync, "esp", true)
					task.delay(0.4, function() pcall(function() M.refreshESP() end) end)
					local n = 0
					for _ in pairs(M.ESP.trackers or {}) do n = n + 1 end
					M.WindUI:Notify({Title = "透视已开启", Content = "名字/距离/方框已打开，当前追踪 " .. tostring(n) .. " 人", Duration = 4})
				end)
			end
		})
		QuickSection:Button({
			Title = "关闭透视",
			Desc = "总开关关掉并清掉所有方框/名字",
			Icon = "eye-off",
			Callback = function()
				pcall(function()
					M.ESP.enabled = false
					for p in pairs(M.ESP.trackers or {}) do M.removeESP(p) end
					M.ESP.trackers = {}
					M.__espSweep = 0
					pcall(M.quickSync, "esp", false)
					M.WindUI:Notify({Title = "透视", Content = "已关闭所有透视", Duration = 4})
				end)
			end
		})
		M.quickBind("npc", QuickSection:Toggle({
			Title = "NPC 透视",
			Desc = "和 FPS/NPC透视 页联动",
			Default = false,
			Callback = function(v)
				M.NpcESP.enabled = v and true or false
				if v then
					M.npcRefresh()
					if not M.NpcESP.conn then
						M.NpcESP.conn = task.spawn(function()
							while M.NpcESP.enabled do
								task.wait(2.5)
								pcall(M.npcRefresh)
							end
						end)
					end
				else
					pcall(M.npcRefresh)
					pcall(function()
						for _, m in ipairs(workspace:GetDescendants()) do
							if m:IsA("Model") then M.npcClear(m) end
						end
					end)
					M.NpcESP.conn = nil
				end
				pcall(M.quickSync, "npc", v)
			end
		}))
		M.quickBind("autoatk", QuickSection:Toggle({
			Title = "自动攻击",
			Desc = "自动挥击最近目标",
			Default = false,
			Callback = function(v)
				M.AutoAtk = M.AutoAtk or { enabled = false, range = 12 }
				M.AutoAtk.enabled = v and true or false
				if v and not M.__atkConn then
					M.__atkConn = M.RunService.Heartbeat:Connect(function()
						if not M.AutoAtk.enabled then return end
						local ch = M.LocalPlayer.Character
						local _, hum, root = M.GetCharacter(M.LocalPlayer)
						if not hum or not root then return end
						local tool = ch and ch:FindFirstChildOfClass("Tool")
						if not tool then return end
						local best, bd
						for _, pl in ipairs(M.Players:GetPlayers()) do
							if pl ~= M.LocalPlayer and pl.Character then
								local hr = pl.Character:FindFirstChild("HumanoidRootPart")
								local hh = pl.Character:FindFirstChildOfClass("Humanoid")
								if hr and hh and hh.Health > 0 then
									local d = (hr.Position - root.Position).Magnitude
									if d <= M.AutoAtk.range and (not bd or d < bd) then best, bd = hr, d end
								end
							end
						end
						if best then
							pcall(function() root.CFrame = CFrame.lookAt(root.Position, Vector3.new(best.Position.X, root.Position.Y, best.Position.Z)) end)
							pcall(function() tool:Activate() end)
						end
					end)
				end
				pcall(M.quickSync, "autoatk", v)
			end
		}))
		M.quickBind("noclip", QuickSection:Toggle({
			Title = "穿墙",
			Desc = "和 移动 页联动",
			Default = M.PlayerConfig.noclip,
			Callback = function(v)
				M.PlayerConfig.noclip = v
				if v then M.startNoclip() else M.stopNoclip() end
				M.updateNoclipQuick()
				pcall(M.quickSync, "noclip", v)
			end
		}))
		M.quickBind("fly", QuickSection:Toggle({
			Title = "飞行",
			Desc = "和 飞行 页联动",
			Default = M.PlayerConfig.flyEnabled,
			Callback = function(v)
				M.PlayerConfig.flyEnabled = v
				if v then M.startPlayerFly() else M.stopPlayerFly() end
				pcall(M.quickSync, "fly", v)
			end
		}))
		M.quickBind("infjump", QuickSection:Toggle({
			Title = "无限跳跃",
			Desc = "和 移动 页联动",
			Default = M.PlayerConfig.infiniteJump,
			Callback = function(v)
				M.PlayerConfig.infiniteJump = v
				M.PlayerConfig.jumpEnabled = v
				if v then M.startJumpHandler() else M.stopJumpHandler() end
				pcall(M.quickSync, "infjump", v)
			end
		}))
		M.makeNumberRow(QuickSection, "移动速度", 1, 2000, math.clamp(tonumber(M.PlayerConfig.walkSpeed) or 16, 1, 2000), 1, function(v)
			M.PlayerConfig.walkSpeed = math.clamp(tonumber(v) or 16, 1, 2000)
			pcall(function() M.notifySpeedOver300(M.PlayerConfig.walkSpeed) end)
		end, 2000)
		local FwSection = FwTab:Section({Title = "悬浮窗", Icon = "layout", Opened = true})
		FwSection:Paragraph({
			Title = "悬浮窗总览",
			Desc = "脚本里所有屏幕小面板的开关，和原开关双向同步（同「常用」）"
		})
		M.quickBind("fw_hud", FwSection:Toggle({
			Title = "HUD（血量 / 右上角 / 账号卡）",
			Desc = "关掉后隐藏全部 HUD 悬浮窗",
			Default = (M.settings.hudHidden ~= true),
			Callback = function(v)
				if v then pcall(M.showAllHud) else pcall(M.hideAllHud) end
				pcall(M.quickSync, "fw_hud", v)
				pcall(M.quickSync, "fw_hud_start", not v)
			end
		}))
		M.quickBind("fw_capsule", FwSection:Toggle({
			Title = "悬浮胶囊",
			Desc = "关掉后界面收起，只留一个小圆点可重开界面",
			Default = not (M.Capsule and M.Capsule.hidden),
			Callback = function(v)
				if v then pcall(M.restoreCapsule) else pcall(M.hideCapsule) end
				pcall(M.quickSync, "fw_capsule", v)
			end
		}))
		M.quickBind("fw_uni", FwSection:Toggle({
			Title = "统一飞行悬浮窗（全部飞行）",
			Desc = "一个面板切换 V1/V2/V3/防回拉/进阶/究极/低检测",
			Default = (M.UniPanel and M.UniPanel.shown) or false,
			Callback = function(v)
				M.UniPanel = M.UniPanel or {}
				M.UniPanel.shown = v and true or false
				if v then M.createUniPanel() else M.destroyUniPanel() end
				pcall(M.quickSync, "fw_uni", v)
			end
		}))
		M.quickBind("fw_aim", FwSection:Toggle({
			Title = "自瞄悬浮窗",
			Desc = "屏幕上一个小面板，直接开关自瞄/静默",
			Default = (M.AimQuick and M.AimQuick.shown) or false,
			Callback = function(v)
				M.AimQuick = M.AimQuick or {}
				M.AimQuick.shown = v and true or false
				if v then M.createAimQuick() else M.destroyAimQuick() end
				pcall(M.quickSync, "fw_aim", v)
			end
		}))
		M.quickBind("fw_noclip", FwSection:Toggle({
			Title = "穿墙控制面板",
			Default = M.noclipQuickShown,
			Callback = function(v)
				M.noclipQuickShown = v and true or false
				if M.createNoclipQuick then M.createNoclipQuick() else M.destroyNoclipQuick() end
				pcall(M.quickSync, "fw_noclip", v)
			end
		}))
		M.quickBind("fw_veh", FwSection:Toggle({
			Title = "飞车控制面板",
			Default = M.vehicleQuickShown,
			Callback = function(v)
				M.vehicleQuickShown = v and true or false
				if M.createVehicleQuick then M.createVehicleQuick() else M.destroyVehicleQuick() end
				pcall(M.quickSync, "fw_veh", v)
			end
		}))
		FwSection:Button({
			Title = "关闭所有悬浮窗",
			Desc = "HUD + 全部快捷面板一起隐藏，主界面不受影响",
			Icon = "eye-closed",
			Callback = function()
				M.hideAllHud()
				for _, fn in ipairs({ "destroyAimQuick", "destroyUniPanel", "destroyAntiFlyPanel", "destroyV3Quick", "destroyVehicleQuick", "destroyNoclipQuick", "destroyPlayerQuick", "destroyPlayerV2Quick" }) do
					pcall(function() if M[fn] then M[fn]() end end)
				end
				for _, k in ipairs({ "fw_uni", "fw_v1", "fw_v2", "fw_v3", "fw_af", "fw_aim", "fw_noclip", "fw_veh", "fw_hud" }) do
					pcall(M.quickSync, k, false)
				end
				pcall(M.quickSync, "fw_hud_start", true)
				pcall(function() M.WindUI:Notify({Title="界面", Content="悬浮窗已全部隐藏", Duration=3}) end)
			end
		})
		FwSection:Button({
			Title = "恢复悬浮窗",
			Desc = "恢复 HUD 显示；快捷面板用上面的开关单独打开",
			Icon = "eye",
			Callback = function()
				M.showAllHud()
				pcall(M.quickSync, "fw_hud", true)
				pcall(M.quickSync, "fw_hud_start", false)
			end
		})
		local BodySection = GeneralTab:Section({Title = "人物与视角", Icon = "user", Opened = false})
		BodySection:Toggle({
			Title = "防布娃娃",
			Desc = "被撞/被击退时不进入瘫痪/物理状态，保持可控",
			Default = false,
			Callback = function(v)
				if v then M.AntiRagdoll.start() else M.AntiRagdoll.stop() end
			end
		})
		BodySection:Slider({
			Title = "人物隐身（本地）",
			Desc = "只在自己屏幕上把自己变透明",
			Value = {Min = 0, Max = 1, Default = tonumber(M.settings.selfTransparency) or 0},
			Step = 0.05,
			Callback = function(v)
				M.settings.selfTransparency = v
				pcall(function()
					local ch = M.LocalPlayer.Character
					if not ch then return end
					for _, p in ipairs(ch:GetChildren()) do
						if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
							p.LocalTransparencyModifier = v
						end
					end
				end)
				M.saveProfile()
			end
		})
		BodySection:Slider({
			Title = "重力倍率",
			Desc = "1 = 正常；0.3 = 月球跳跃；0 = 完全失重",
			Value = {Min = 0, Max = 3, Default = tonumber(M.settings.gravityScale) or 1},
			Step = 0.05,
			Callback = function(v)
				M.settings.gravityScale = v
				pcall(function()
					if not M.__gravityBase then M.__gravityBase = workspace.Gravity end
					workspace.Gravity = M.__gravityBase * v
				end)
				M.saveProfile()
			end
		})
		BodySection:Button({
			Title = "还原重力",
			Icon = "settings",
			Callback = function()
				pcall(function() workspace.Gravity = M.__gravityBase or 196.2 end)
				M.settings.gravityScale = 1
				M.saveProfile()
			end
		})
		M.makeNumberRow(BodySection, "相机距离", 5, 200, tonumber(M.settings.camDistance) or 12, 1, function(v)
			M.settings.camDistance = v
			pcall(function()
				local pl = M.LocalPlayer
				pcall(function() pl.CameraMaxZoomDistance = math.max(v, 12) end)
				pcall(function() pl.CameraMinZoomDistance = math.min(v, 12) end)
			end)
			M.saveProfile()
		end, 200)
		BodySection:Toggle({
			Title = "锁定相机朝向（水平）",
			Desc = "关掉后镜头不再跟着角色自动回正",
			Default = M.settings.lockCam and true or false,
			Callback = function(v)
				M.settings.lockCam = v and true or false
				pcall(function()
					local cam = workspace.CurrentCamera
					if v then
						M.__camConn = M.RunService.RenderStepped:Connect(function()
							local _, hum = M.GetCharacter(M.LocalPlayer)
							if hum then hum.AutoRotate = false end
						end)
					else
						if M.__camConn then M.__camConn:Disconnect(); M.__camConn = nil end
						local _, hum = M.GetCharacter(M.LocalPlayer)
						if hum then hum.AutoRotate = true end
					end
				end)
				M.saveProfile()
			end
		})
		BodySection:Toggle({
			Title = "第一人称",
			Default = M.settings.firstPerson and true or false,
			Callback = function(v)
				if v and M.settings and M.settings.forceThirdPerson then
					v = false
				end
				M.settings.firstPerson = v and true or false
				pcall(function()
					M.LocalPlayer.CameraMode = v and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
				end)
				M.saveProfile()
			end
		})
		BodySection:Button({
			Title = "视角翻转 180°",
			Icon = "eye",
			Callback = function()
				pcall(function()
					local cam = workspace.CurrentCamera
					cam.CFrame = cam.CFrame * CFrame.Angles(0, math.pi, 0)
				end)
			end
		})
		local spectatePlayers = { "自己" }
		local spectateMap = {}
		for _, pl in ipairs(M.Players:GetPlayers()) do
			local label = tostring(pl.DisplayName or pl.Name) .. " (@" .. tostring(pl.Name) .. ")"
			spectatePlayers[#spectatePlayers + 1] = label
			spectateMap[label] = pl
		end
		local spectateDropdown
		local spectateRefreshing = false
		local spectateSig = ""
		local function refreshSpectateValues()
			pcall(function()
				local vals = { "自己" }
				local map = {}
				for _, pl in ipairs(M.Players:GetPlayers()) do
					local label = tostring(pl.DisplayName or pl.Name) .. " (@" .. tostring(pl.Name) .. ")"
					vals[#vals + 1] = label
					map[label] = pl
				end
				local sig = table.concat(vals, "|")
				if sig == spectateSig then return end
				spectateSig = sig
				spectatePlayers = vals
				spectateMap = map
				spectateRefreshing = true
				spectateDropdown.Values = vals
				pcall(function() spectateDropdown:Refresh(vals) end)
				spectateRefreshing = false
			end)
		end
		spectateDropdown = BodySection:Dropdown({
			Title = "查看谁的视角",
			Desc = "选择要观战的玩家（自己 = 返回自己的视角）",
			Values = spectatePlayers,
			Value = "自己",
			Callback = function(v)
				if spectateRefreshing then return end
				if v == "自己" then
					if M.Spec and M.Spec.enabled then
						M.stopSpectate()
						pcall(function() M.WindUI:Notify({Title = "视角", Content = "已恢复自己视角", Duration = 3}) end)
					end
					return
				end
				local pl = spectateMap[v]
				if pl then
					if pl.Character then
						M.startSpectate(pl)
						pcall(function() M.WindUI:Notify({Title = "视角转移", Content = "正在看 " .. pl.DisplayName .. "（选自己返回）", Duration = 4}) end)
					else
						pcall(function() M.WindUI:Notify({Title = "视角", Content = "该玩家角色还没刷新", Duration = 3}) end)
					end
				end
			end
		})
		BodySection:Button({
			Title = "视角转移（看某个人）",
			Desc = "点开后自动选最近的其他玩家，可从他的视角看",
			Icon = "video",
			Callback = function()
				pcall(function()
					if M.Spec and M.Spec.enabled then
						M.stopSpectate()
						M.WindUI:Notify({Title = "视角", Content = "已恢复自己视角", Duration = 3})
						return
					end
					local best, bestD = nil, math.huge
					local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
					for _, pl in ipairs(M.Players:GetPlayers()) do
						if pl ~= M.LocalPlayer and pl.Character then
							local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
							if hrp and myRoot then
								local d = (hrp.Position - myRoot.Position).Magnitude
								if d < bestD then best, bestD = pl, d end
							elseif hrp then
								best = pl
							end
						end
					end
					if not best then
						M.WindUI:Notify({Title = "视角", Content = "场上没有其他玩家", Duration = 3})
						return
					end
					M.startSpectate(best)
					M.WindUI:Notify({Title = "视角转移", Content = "正在看 " .. best.DisplayName .. "（再点一次返回）", Duration = 4})
				end)
			end
		})
		do
			local origOpen = spectateDropdown and spectateDropdown.Open
			if type(origOpen) == "function" then
				spectateDropdown.Open = function(self, ...)
					refreshSpectateValues()
					return origOpen(self, ...)
				end
			end
		end
		pcall(function()
			if spectateDropdown and spectateDropdown.Refresh then
				task.spawn(function()
					while M.mainWindow do
						task.wait(1)
						if spectateDropdown.Opened then refreshSpectateValues() end
					end
				end)
			end
		end)
		BodySection:Button({
			Title = "自杀",
			Desc = "立即把自己的人物弄死（本地生效）",
			Icon = "skull",
			Callback = function()
				local char, hum = M.GetCharacter(M.LocalPlayer)
				if not char or not hum then
					pcall(function() M.WindUI:Notify({Title = "自杀", Content = "角色尚未加载", Duration = 3}) end)
					return
				end
				pcall(function()
					hum.Health = 0
					hum:ChangeState(Enum.HumanoidStateType.Dead)
				end)
				if hum.Health > 0 then
					pcall(function() char:BreakJoints() end)
				end
				pcall(function() M.WindUI:Notify({Title = "自杀", Content = "已倒下", Duration = 2}) end)
			end
		})
		local BoostSection = GeneralTab:Section({Title = "增强", Icon = "zap", Opened = false})
		BoostSection:Toggle({
			Title = "自动奔跑",
			Desc = "一直朝镜头方向前进",
			Default = M.settings.autoRun and true or false,
			Callback = function(v)
				M.settings.autoRun = v and true or false
				if v and not M.__runConn then
					M.__runConn = M.RunService.RenderStepped:Connect(function()
						if not M.settings.autoRun then return end
						local _, hum = M.GetCharacter(M.LocalPlayer)
						local cam = workspace.CurrentCamera
						if not hum or not cam then return end
						local dir = cam.CFrame.LookVector
						hum:Move(Vector3.new(dir.X, 0, dir.Z).Unit, false)
					end)
				end
				if not v and M.__runConn then
					M.__runConn:Disconnect(); M.__runConn = nil
				end
				M.saveProfile()
			end
		})
		BoostSection:Button({
			Title = "向前冲刺（10 格）",
			Icon = "move",
			Callback = function()
				local _, _, root = M.GetCharacter(M.LocalPlayer)
				local cam = workspace.CurrentCamera
				if not root or not cam then return end
				local dir = cam.CFrame.LookVector
				pcall(function()
					root.CFrame = root.CFrame + Vector3.new(dir.X, 0, dir.Z) * 10
				end)
			end
		})
		BoostSection:Slider({
			Title = "人物大小",
			Desc = "0.5 小 / 1 正常 / 2 巨大（R15 模型）",
			Value = {Min = 0.5, Max = 2, Default = tonumber(M.settings.scaleValue) or 1},
			Step = 0.1,
			Callback = function(v)
				M.settings.scaleValue = v
				pcall(function()
					local ch = M.LocalPlayer.Character
					if ch and ch.ScaleTo then ch:ScaleTo(v) end
				end)
				M.saveProfile()
			end
		})
		BoostSection:Toggle({
			Title = "自动站起（防倒地）",
			Desc = "被打倒/摔飞后立刻爬起来",
			Default = M.settings.autoStand and true or false,
			Callback = function(v)
				M.settings.autoStand = v and true or false
				if v and not M.__standConn then
					M.__standConn = task.spawn(function()
						while M.settings.autoStand do
							task.wait(0.3)
							pcall(function()
								local _, hum = M.GetCharacter(M.LocalPlayer)
								if not hum then return end
								local st = hum:GetState()
								if st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Physics
									or st == Enum.HumanoidStateType.Ragdoll then
									hum:ChangeState(Enum.HumanoidStateType.GettingUp)
								end
								hum.PlatformStand = false
							end)
						end
					end)
				end
				M.saveProfile()
			end
		})
		BoostSection:Toggle({
			Title = "空中二段跳",
			Desc = "空中再点一次跳跃，获得一次额外上升",
			Default = M.settings.doubleJump and true or false,
			Callback = function(v)
				M.settings.doubleJump = v and true or false
				if v and not M.__djConn then
					local used = false
					M.__djConn = M.RunService.Heartbeat:Connect(function()
						if not M.settings.doubleJump then return end
						local _, hum, root = M.GetCharacter(M.LocalPlayer)
						if not hum or not root then return end
						local grounded = (hum:GetState() == Enum.HumanoidStateType.Running
							or hum:GetState() == Enum.HumanoidStateType.RunningNoPhysics)
						if grounded then used = false return end
						if used then return end
						if hum.Jump then
							pcall(function()
								root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 60, root.AssemblyLinearVelocity.Z)
							end)
							used = true
						end
					end)
				end
				M.saveProfile()
			end
		})
		BoostSection:Toggle({
			Title = "爬墙",
			Desc = "贴着墙时持续按住方向键就能往上爬",
			Default = M.settings.wallClimb and true or false,
			Callback = function(v)
				M.settings.wallClimb = v and true or false
				if v and not M.__wcConn then
					M.__wcConn = M.RunService.Heartbeat:Connect(function()
						if not M.settings.wallClimb then return end
						local _, hum, root = M.GetCharacter(M.LocalPlayer)
						if not hum or not root then return end
						local moving = hum.MoveDirection.Magnitude > 0.1
						if moving and not (hum:GetState() == Enum.HumanoidStateType.Running) then
							pcall(function()
								root.AssemblyLinearVelocity = Vector3.new(
									root.AssemblyLinearVelocity.X, 30, root.AssemblyLinearVelocity.Z)
							end)
						end
					end)
				end
				M.saveProfile()
			end
		})
		BoostSection:Toggle({
			Title = "相机穿墙（拉远到墙外）",
			Desc = "把可缩放距离放到最大，镜头不会再被墙挡住",
			Default = M.settings.camWall and true or false,
			Callback = function(v)
				M.settings.camWall = v and true or false
				pcall(function()
					local pl = M.LocalPlayer
					pl.CameraMaxZoomDistance = v and 1000 or 128
				end)
				M.saveProfile()
			end
		})
	function M.bgLocalAsset(index)
		local item = M.BG_LIST and M.BG_LIST[index]
		if not item then return nil end
		local fname = "AioveBg" .. tostring(index) .. ".jpg"
		local got = false
		pcall(function()
			if isfile and isfile(fname) then got = true end
		end)
		if not got then
			local ok, body = pcall(function()
				return game:HttpGet(M.backgroundImages[index])
			end)
			if not ok or type(body) ~= "string" or #body < 1000 then return nil end
			pcall(function() writefile(fname, body) end)
		end
		local uri
		pcall(function()
			if getcustomasset then uri = getcustomasset(fname) end
		end)
		return uri
	end
	function M.setBgImage(uri, transparency)
		local done = false
		pcall(function()
			local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
			if not main then return end
			local target
			local bg = main:FindFirstChild("Background", true)
			if bg then
				if bg:IsA("ImageLabel") then
					target = bg
				else
					local il = bg:FindFirstChildOfClass("ImageLabel")
					if il then target = il end
				end
			end
			if not target then
				for _, d in ipairs(main:GetDescendants()) do
					if d:IsA("ImageLabel") and d.AbsoluteSize.X > 200 then target = d break end
				end
			end
			if not target then return end
			target.Image = uri or ""
			target.ImageTransparency = math.clamp(tonumber(transparency) or 0.15, 0, 1)
			target.Visible = (uri ~= nil and uri ~= "")
			done = true
		end)
		return done
	end
	function M.applyGrad(i)
		i = tonumber(i) or 1
		local g = M.BG_GRADS[i] or M.BG_GRADS[1]
		M.settings.bgGrad = i
		local ok = false
		local failReason = nil
		local okP, errP = pcall(function()
			local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
			if not main then failReason = "找不到主窗口节点 UIElements.Main" return end
			local old = main:FindFirstChild("AioveBgOverlay")
			local holder = Instance.new("Frame")
			holder.Name = "AioveBgOverlay"
			holder.Size = UDim2.fromScale(1, 1)
			holder.BackgroundColor3 = g.a
			holder.BorderSizePixel = 0
			holder.ZIndex = 1
			holder.Parent = main
			Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 12)
			local grad = Instance.new("UIGradient")
			grad.Color = ColorSequence.new(g.a, g.b)
			grad.Rotation = 115
			grad.Parent = holder
			if old then pcall(function() old:Destroy() end) end
			ok = true
		end)
		if not okP then
			failReason = "applyGrad 异常: " .. tostring(errP)
		end
		if failReason then
			pcall(M.logErr, "背景切换失败", failReason, 2)
		end
		M.saveProfile()
		return ok
	end
	function M.bgOverlayShow(uri, transparency)
		local failReason = nil
		local okP, resP = pcall(function()
			local function asInstance(x)
				if typeof(x) == "Instance" then return x end
				if type(x) == "table" then
					for _, k in ipairs({ "Main", "Frame", "Root", "Window", "Container", "MainFrame" }) do
						local v = x[k]
						if typeof(v) == "Instance" then return v end
					end
					for _, v in pairs(x) do
						if typeof(v) == "Instance" then return v end
					end
				end
				return nil
			end
			local main
			pcall(function()
				main = asInstance(M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main)
			end)
			if not main then
				pcall(function() main = asInstance(M.mainWindow and M.mainWindow.UIElements) end)
			end
			if M.bootLog then M.bootLog("背景容器: " .. tostring(main and main.ClassName or "nil")) end
			if not main then failReason = "找不到主窗口节点 UIElements.Main" return false end
			local old = main:FindFirstChild("AioveBgOverlay")
			local holder = Instance.new("Frame")
			holder.Name = "AioveBgOverlay"
			holder.Size = UDim2.fromScale(1, 1)
			holder.Position = UDim2.fromScale(0, 0)
			holder.BackgroundColor3 = Color3.fromRGB(20, 26, 38)
			holder.BackgroundTransparency = 0
			holder.BorderSizePixel = 0
			holder.ZIndex = 1
			holder.Parent = main
			Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 12)
			local img = Instance.new("ImageLabel")
			img.Name = "Img"
			img.Size = UDim2.fromScale(1, 1)
			img.BackgroundTransparency = 1
			img.ScaleType = Enum.ScaleType.Crop
			img.ZIndex = 2
			img.Image = uri or ""
			img.ImageTransparency = math.clamp(tonumber(transparency) or 0.2, 0, 1)
			img.Parent = holder
			if not uri or uri == "" then
				local g = Instance.new("UIGradient")
				g.Color = ColorSequence.new(Color3.fromRGB(26, 32, 48), Color3.fromRGB(58, 70, 100))
				g.Rotation = 90
				g.Parent = holder
			end
			if old then pcall(function() old:Destroy() end) end
			return true
		end)
		if not okP then
			failReason = "bgOverlayShow 异常: " .. tostring(resP)
		elseif resP ~= true and not failReason then
			failReason = "bgOverlayShow 返回失败"
		end
		if failReason then
			pcall(M.logErr, "背景切换失败", "url=" .. tostring(uri) .. " 原因=" .. tostring(failReason), 2)
			return false, failReason
		end
		return true
	end
	function M.bgDebug(index)
		local lines = {}
		local item = M.BG_LIST and M.BG_LIST[index]
		if not item then return "没有这个背景" end
		table.insert(lines, "1 图片：" .. item.file)
		local fname = "AioveBg" .. tostring(index) .. ".jpg"
		local haveFile = false
		pcall(function() haveFile = isfile and isfile(fname) or false end)
		if not haveFile then
			local ok, body = pcall(function() return game:HttpGet(M.backgroundImages[index]) end)
			if ok and type(body) == "string" then
				table.insert(lines, "2 下载：" .. #body .. " 字节")
				pcall(function() writefile(fname, body) end)
			else
				table.insert(lines, "2 下载失败：" .. tostring(body))
			end
		else
			table.insert(lines, "2 本地已有缓存")
		end
		local uri
		pcall(function() if getcustomasset then uri = getcustomasset(fname) end end)
		table.insert(lines, "3 资源地址：" .. tostring(uri))
		local found = false
		pcall(function()
			local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
			found = main ~= nil
		end)
		table.insert(lines, "4 窗口节点：" .. tostring(found))
		return table.concat(lines, "\n")
	end
	function M.applyBgAssetId(id)
		id = tostring(id or ""):gsub("%s", "")
		if id == "" then return false end
		local clean = id:gsub("rbxassetid://", "")
		M.settings.bgAssetId = clean
		local uri = "rbxassetid://" .. clean
		local ok, why = M.bgOverlayShow(uri, (tonumber(M.settings.windowTransparency) or 15) / 100)
		if ok then
			pcall(function() M.WindUI:Notify({Title = "背景", Content = "已应用 rbxassetid://" .. clean, Duration = 3}) end)
		else
			pcall(M.logErr, "背景切换失败", "rbxassetid://" .. tostring(clean) .. " 原因=" .. tostring(why or "未知"), 2)
		end
		M.saveProfile()
		return ok
	end
	function M.applyBg(index)
		if not M.BG_LIST or not M.BG_LIST[index] then
			pcall(function() M.mainWindow:SetBackgroundImage("") end)
			return
		end
		M.settings.bgIndex = index
		local tr = (tonumber(M.settings.windowTransparency) or 15) / 100
		local url = M.backgroundImages[index]
		M.settings.bgKind = "image"
		local okShow, errShow = M.bgOverlayShow(url, tr)
		task.delay(3, function()
			pcall(function()
				if M.settings.bgIndex ~= index then return end
				local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
				local holder = main and main:FindFirstChild("AioveBgOverlay")
				local img = holder and holder:FindFirstChild("Img")
				if img then
					img.ImageTransparency = math.clamp(tr, 0, 1)
				end
			end)
		end)
		local applied = okShow
		if not applied then
			for _ = 1, 6 do
				task.wait(0.2)
				applied, errShow = M.bgOverlayShow(url, tr)
				if applied then break end
			end
		end
		if not applied then
			local bgName = tostring(M.BG_LIST[index] and M.BG_LIST[index].name or "?")
			pcall(M.logErr, "背景切换失败", "第" .. tostring(index) .. "张「" .. bgName .. "」url=" .. tostring(url) .. " 原因=" .. tostring(errShow or "未知"), 2)
			local gok = M.applyGrad(index)
			pcall(function()
				M.WindUI:Notify({
					Title = "背景",
					Content = gok and ("图片加载不了，已改用「" .. tostring(M.BG_GRADS[index] and M.BG_GRADS[index].name or "渐变") .. "」渐变") or ("这次没切成功（" .. tostring(errShow or "未知原因") .. "）"),
					Duration = 4,
				})
			end)
			return
		end
		if false then
			pcall(function()
				local mf = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
				mf = mf and mf.Main
				if not mf then return end
				local bg = mf:FindFirstChild("Background") or mf
				pcall(function() bg.BackgroundImage = "" end)
				local old = bg:FindFirstChild("AioveFallbackGrad")
				if old then old:Destroy() end
				local grad = Instance.new("UIGradient")
				grad.Name = "AioveFallbackGrad"
				grad.Color = ColorSequence.new(Color3.fromRGB(24, 30, 44), Color3.fromRGB(52, 64, 92))
				grad.Rotation = 90
				grad.Parent = bg
			end)
			pcall(function()
				M.WindUI:Notify({Title = "背景", Content = "图片没加载出来，已换成渐变（可再点一次）", Duration = 4})
			end)
		end
		M.saveProfile()
	end
		pcall(function() M.mainWindow:Divider() end)
		M.FlightTab = M.FlightTab or M.mainWindow:Tab({Title = "飞行", Icon = "zap", Locked = false})
		M.MoveTab = M.MoveTab or M.mainWindow:Tab({Title = "移动", Icon = "move", Locked = false})
		M.FPSTab = M.FPSTab or M.mainWindow:Tab({Title = "FPS", Icon = "crosshair", Locked = false})
		M.AimTab = M.AimTab or M.mainWindow:Tab({Title = "自瞄", Icon = "crosshair", Locked = false})
		task.wait()
		local VehicleTab = M.mainWindow:Tab({Title = "飞车", Icon = "car", Locked = false})
		local VehicleSection = VehicleTab:Section({Title = "飞车", Icon = "car", Opened = true})
		VehicleSection:Dropdown({
			Title = "飞车版本",
			Values = {"飞车 V1", "飞车 V2", "飞车 V3"},
			Value = M.VehicleFly.version,
			Callback = function(v)
				M.VehicleFly.version = v
				if M.VehicleFly.active then
					M.startVehicleFly()
				else
					M.updateVehicleQuick()
				end
			end
		})
		VehicleSection:Toggle({
			Title = "启动飞车",
			Default = M.VehicleFly.active,
			Callback = function(v)
				if v then M.startVehicleFly() else M.stopVehicleFly() end
				if M.updateVehicleQuick then pcall(M.updateVehicleQuick) end
			end
		})
		VehicleSection:Slider({
			Title = "飞车速度",
			Value = {Min = 1, Max = 2000, Default = math.clamp(M.VehicleFly.speed, 1, 2000)},
			Step = 1,
			Callback = function(v) M.VehicleFly.speed = math.clamp(v, 1, 2000) end
		})
		VehicleSection:Toggle({
			Title = "悬停",
			Desc = "开启后飞车停在原地不前进，只保持朝向",
			Default = M.VehicleFly.hover,
			Callback = function(v)
				M.VehicleFly.hover = v and true or false
				if M.updateVehicleQuick then pcall(M.updateVehicleQuick) end
			end
		})
		VehicleSection:Toggle({
			Title = "低检测飞车",
			Desc = "限速 + 平滑加速 + 贴地限高，降低被服务器检测的概率",
			Default = M.VehicleFly.lowDetect,
			Callback = function(v)
				M.VehicleFly.lowDetect = v and true or false
				M.VehicleFly.lastVelocity = Vector3.zero
				if M.updateVehicleQuick then pcall(M.updateVehicleQuick) end
			end
		})
		VehicleSection:Slider({
			Title = "低检测飞车限速",
			Desc = "低检测模式下飞车最高速度（默认 35）",
			Value = { Min = 1, Max = 80, Default = math.clamp(tonumber(M.VehicleFly.lowCap) or 35, 1, 80) },
			Step = 1,
			Callback = function(v)
				M.VehicleFly.lowCap = math.clamp(tonumber(v) or 35, 1, 80)
			end
		})
		VehicleSection:Toggle({
			Title = "防回拉",
			Desc = "服务器把车拉走时拉回原位，并夺取网络归属",
			Default = M.VehicleFly.antiPull,
			Callback = function(v)
				M.VehicleFly.antiPull = v and true or false
				M.VehicleFly.expected = nil
				if M.updateVehicleQuick then pcall(M.updateVehicleQuick) end
			end
		})
		VehicleSection:Slider({
			Title = "垂直速度",
			Desc = "上升为正、下降为负，0 为水平飞行",
			Value = {Min = -200, Max = 200, Default = math.clamp(M.VehicleFly.vertical or 0, -200, 200)},
			Step = 10,
			Callback = function(v)
				M.VehicleFly.vertical = math.clamp(v, -200, 200)
				if M.updateVehicleQuick then pcall(M.updateVehicleQuick) end
			end
		})
		VehicleSection:Button({
			Title = "把车叫到身边",
			Desc = "把当前/附近车辆直接拉到角色前方",
			Icon = "car",
			Callback = function()
				local root = M.getVehicleRoot()
				local _, _, cr = M.GetCharacter(M.LocalPlayer)
				if not root or not cr or root == cr then
					pcall(function() M.WindUI:Notify({Title="飞车", Content="附近没找到可控制的车辆", Duration=2.5}) end)
					return
				end
				pcall(function()
					root.CFrame = CFrame.new(cr.Position + cr.CFrame.LookVector * 4 + Vector3.new(0, 2, 0))
					root.AssemblyLinearVelocity = Vector3.zero
					M.WindUI:Notify({Title="飞车", Content="车辆已拉到身边", Duration=2})
				end)
			end
		})
		VehicleSection:Button({
			Title = "下车",
			Icon = "log-out",
			Callback = function()
				local _, hum = M.GetCharacter(M.LocalPlayer)
				if hum and hum.Sit then
					pcall(function() hum.Sit = false; hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
				else
					pcall(function() M.WindUI:Notify({Title="飞车", Content="当前不在座位上", Duration=2}) end)
				end
			end
		})
		M.quickBind("fw_veh", VehicleSection:Toggle({
			Title = "显示飞车控制面板",
			Default = M.vehicleQuickShown,
			Callback = function(v)
				M.vehicleQuickShown = v
				M.createVehicleQuick()
				pcall(M.quickSync, "fw_veh", v)
			end
		}))
		VehicleSection:Paragraph({
			Title = "版本说明",
			Desc = "V1 经典兼容｜V2 相机直控｜V3 加速减速。控制面板里也能切版本、悬停、防回拉、升/降、加减速、输入速度、车到身边、下车；无需强制检测座位，优先控制当前/附近车辆。"
		})
		task.wait()
		local TeleportTab = M.mainWindow:Tab({Title = "传送", Icon = "map-pin", Locked = false})
		local WaypointTools = TeleportTab:Section({Title = "标点传送（存点/循环）", Icon = "map-pin", Opened = false})
		WaypointTools:Paragraph({
			Title = "标点传送",
			Desc = "点击“增加标点位置”会保存当前坐标，并按增加次数依次生成：传送标点1、传送标点2、传送标点3……"
		})
		local waypointButtons = {}
		local function waypointNotify(msg)
			pcall(function() M.WindUI:Notify({Title="标点传送", Content=msg, Duration=2}) end)
		end
		local function addWaypointTeleportButton(slot)
			local button = WaypointTools:Button({
				Title = "传送标点" .. tostring(slot),
				Icon = "map-pin",
				Callback = function()
					if M.aioveTeleportWaypoint(slot) then
						waypointNotify("已传送到标点" .. tostring(slot))
					else
						waypointNotify("标点" .. tostring(slot) .. "不存在")
					end
				end
			})
			waypointButtons[slot] = button
		end
		WaypointTools:Button({
			Title = "增加标点位置",
			Icon = "plus",
			Callback = function()
				local slot = M.aioveAddWaypoint()
				if not slot then
					waypointNotify("当前角色未加载")
					return
				end
				addWaypointTeleportButton(slot)
				waypointNotify("已增加标点" .. tostring(slot))
			end
		})
		WaypointTools:Button({
			Title = "清空全部标点",
			Icon = "trash",
			Callback = function()
				M.aioveClearWaypoints()
				for slot, btn in pairs(waypointButtons) do
					pcall(M.killUIElement, btn)
					waypointButtons[slot] = nil
				end
				waypointButtons = {}
				waypointNotify("已清空全部标点（含标记与格子）")
			end
		})
		WaypointTools:Slider({
			Title = "循环间隔（秒，0=无缝贴合）",
			Value = {Min = 0, Max = 5, Default = 0},
			Step = 0.01,
			Callback = function(v)
				M.AioveWaypoint.loopInterval = math.clamp(tonumber(v) or 0, 0, 5)
			end
		})
		WaypointTools:Toggle({
			Title = "循环所有标点",
			Default = false,
			Callback = function(v)
				if v then
					M.aioveStopWaypointLoop()
					if M.AioveWaypoint.count < 1 then
						waypointNotify("请先增加至少一个标点")
						return
					end
					M.AioveWaypoint.cycleEnabled = true
					M.AioveWaypoint.cycleToken += 1
					local token = M.AioveWaypoint.cycleToken
					task.spawn(function()
						local index = 1
						local interval = math.clamp(tonumber(M.AioveWaypoint.loopInterval) or 0, 0, 5)
						while M.AioveWaypoint.cycleEnabled and token == M.AioveWaypoint.cycleToken do
							if M.AioveWaypoint.count < 1 then break end
							if index > M.AioveWaypoint.count then index = 1 end
							if not M.aioveTeleportWaypoint(index) then break end
							index += 1
							if interval <= 0.02 then
								M.RunService.RenderStepped:Wait()
							else
								task.wait(interval)
							end
						end
					end)
				else
					M.AioveWaypoint.cycleEnabled = false
					M.AioveWaypoint.cycleToken += 1
				end
			end
		})
		WaypointTools:Button({
			Title = "获取标点传送道具",
			Icon = "mouse-pointer",
			Callback = function()
				if M.aioveCreateWaypointTool() then
					waypointNotify("已获取道具，装备后点击地图即可传送")
				else
					waypointNotify("背包尚未加载")
				end
			end
		})
		local Interaction = GeneralTab:Section({Title = "快速交互", Icon = "hand", Opened = false})
		Interaction:Toggle({
			Title = "扩大交互范围",
			Desc = "扩大 ProximityPrompt 的触发距离（最多200格）；自动触发请开下面的自动版",
			Default = false,
			Callback = function(v)
				M.FastInteractConfig.rangeOn = v and true or false
				M.setFastInteract(M.FastInteractConfig.rangeOn or M.FastInteractConfig.instant or M.FastInteractConfig.manual, M.FastInteractConfig.distance, M.FastInteractConfig.instant, M.FastInteractConfig.manual)
			end
		})
		M.makeNumberRow(Interaction, "交互范围", 5, 2000, M.FastInteractConfig.distance, 1, function(v)
			M.FastInteractConfig.distance = v
			if M.FastInteractConfig.enabled then M.setFastInteract(true, v, M.FastInteractConfig.instant, M.FastInteractConfig.manual) end
		end)
		Interaction:Button({
			Title = "立即触发范围内所有交互",
			Desc = "按上面的交互范围，把附近的按钮/拾取/门全部按一遍",
			Icon = "zap",
			Callback = function()
				local _, _, root = M.GetCharacter(M.LocalPlayer)
				if not root then
					local _, _, r2 = M.GetPlayerRig(M.LocalPlayer)
					root = r2
				end
				if not root then return end
				local rng = tonumber(M.FastInteractConfig.distance) or 25
				local n = 0
				for _, d in ipairs(M.Workspace:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						local pos = M.getPromptPosition(d)
						if pos and (pos - root.Position).Magnitude <= rng then
							if M.firePrompt(d) then n = n + 1 end
						end
					elseif d:IsA("ClickDetector") then
						local pos = M.getPromptPosition(d)
						if pos and (pos - root.Position).Magnitude <= rng then
							if M.firePrompt(d) then n = n + 1 end
						end
					end
				end
				pcall(function()
					M.WindUI:Notify({Title = "交互", Content = "触发了 " .. n .. " 个", Duration = 3})
				end)
			end
		})
		Interaction:Toggle({
			Title = "快速交互（自动触发）",
			Desc = "开启后自动触发范围内的按钮/拾取/门，不用点击",
			Default = false,
			Callback = function(v)
				M.FastInteractConfig.instant = v and true or false
				M.setFastInteract(M.FastInteractConfig.rangeOn or M.FastInteractConfig.instant or M.FastInteractConfig.manual, M.FastInteractConfig.distance, M.FastInteractConfig.instant, M.FastInteractConfig.manual)
			end
		})
		Interaction:Toggle({
			Title = "快速交互（手动不自动点）",
			Desc = "只取消长按等待并扩大提示距离，仍然需要自己点击/按按钮，不会自动触发",
			Default = false,
			Callback = function(v)
				M.FastInteractConfig.manual = v and true or false
				M.setFastInteract(M.FastInteractConfig.rangeOn or M.FastInteractConfig.instant or M.FastInteractConfig.manual, M.FastInteractConfig.distance, M.FastInteractConfig.instant, M.FastInteractConfig.manual)
			end
		})
		local TeleportTools = TeleportTab:Section({Title = "传送与定位", Icon = "map-pin", Opened = true})
		local TeleportTargetDropdown = TeleportTools:Dropdown({
			Title = "选择玩家",
			Values = (function()
				local values = M.getTeleportPlayers()
				if #values == 0 then values = {"暂无其他玩家"} end
				return values
			end)(),
			Value = (function()
				local values = M.getTeleportPlayers()
				return values[1] or "暂无其他玩家"
			end)(),
			SearchBarEnabled = true,
			Callback = function(v)
				M.TeleportPlayerConfig.targetName = tostring(v or "")
				M.SelectedPlayer = M.findTeleportTarget(M.TeleportPlayerConfig.targetName) or M.SelectedPlayer
			end
		})
		TeleportTools:Button({
			Title = "刷新玩家列表",
			Icon = "refresh-cw",
			Callback = function()
				local values = M.getTeleportPlayers()
				if #values == 0 then values = {"暂无其他玩家"} end
				pcall(function() TeleportTargetDropdown:Refresh(values) end)
				local first = M.getTeleportPlayers()[1]
				if first then
					M.TeleportPlayerConfig.targetName = first
					M.SelectedPlayer = M.findTeleportTarget(first) or M.SelectedPlayer
					pcall(function() TeleportTargetDropdown:Select(first) end)
				end
			end
		})
		TeleportTools:Dropdown({
			Title = "传送位置",
			Values = {"后方", "头顶", "前方"},
			Value = M.TeleportPlayerConfig.offsetMode,
			Callback = function(v) M.TeleportPlayerConfig.offsetMode = tostring(v or "后方") end
		})
		TeleportTools:Slider({
			Title = "距离（1=贴身）",
			Value = {Min = 1, Max = 20, Default = M.TeleportPlayerConfig.offsetDistance},
			Step = 1,
			Callback = function(v) M.TeleportPlayerConfig.offsetDistance = math.clamp(tonumber(v) or 3, 1, 20) end
		})
		TeleportTools:Toggle({
			Title = "贴身跟随（站目标头顶）",
			Desc = "选中目标后开启，逐帧贴在他头顶，不会掉下来",
			Default = false,
			Callback = function(v)
				if v then
					if not M.findTeleportTarget(M.TeleportPlayerConfig.targetName) then
						pcall(function() M.WindUI:Notify({Title="贴身跟随", Content="请先在上方选择目标玩家", Duration=2}) end)
						return
					end
					M.startStickFollow()
					pcall(function() M.WindUI:Notify({Title="贴身跟随", Content="已开启：" .. M.TeleportPlayerConfig.targetName, Duration=2}) end)
				else
					M.stopStickFollow()
				end
			end
		})
		TeleportTools:Button({
			Title = "传送到玩家",
			Icon = "move",
			Callback = function()
				local target = M.findTeleportTarget(M.TeleportPlayerConfig.targetName)
				if target and M.teleportNearPlayer(target, M.TeleportPlayerConfig.offsetMode, M.TeleportPlayerConfig.offsetDistance) then
					pcall(function() M.WindUI:Notify({Title="传送", Content="已传送到 " .. target.Name .. " 附近", Duration=2}) end)
				else
					pcall(function() M.WindUI:Notify({Title="传送", Content="找不到目标玩家或目标太远未加载", Duration=2.5}) end)
				end
			end
		})
		TeleportTools:Toggle({
			Title = "贴合跟随（贴住目标）",
			Desc = "开启后每帧贴住选中的玩家，没有传送后摇；关掉立刻停",
			Default = false,
			Callback = function(v)
				if v then
					local name = M.TeleportPlayerConfig.targetName
					if not name or name == "" or name == "暂无其他玩家" then
						local pl = M.getTeleportPlayers()[1]
						name = pl
					end
					if not name then
						pcall(function() M.WindUI:Notify({Title="贴合", Content="场上没有其他玩家", Duration=3}) end)
						return
					end
					M.startStickFollow(name, M.TeleportPlayerConfig.offsetMode, M.TeleportPlayerConfig.offsetDistance)
					pcall(function() M.WindUI:Notify({Title="贴合跟随", Content="已贴住 " .. tostring(name), Duration=3}) end)
				else
					M.stopStickFollow()
					pcall(function() M.WindUI:Notify({Title="贴合跟随", Content="已停止", Duration=2}) end)
				end
			end
		})
		TeleportTools:Toggle({
			Title = "循环传送",
			Default = false,
			Callback = function(v)
				if v then
					M.startTeleportLoop()
				else
					M.stopTeleportLoop()
				end
			end
		})
		TeleportTools:Slider({
			Title = "循环间隔（秒）",
			Value = {Min = 0.01, Max = 3, Default = M.TeleportPlayerConfig.loopInterval},
			Step = 0.01,
			Callback = function(v) M.TeleportPlayerConfig.loopInterval = math.clamp(tonumber(v) or 0.35, 0.01, 3) end
		})
		task.wait()
		local ReviveTab = M.mainWindow:Tab({Title = "原地复活", Icon = "heart-pulse", Locked = false})
		local ReviveSec = ReviveTab:Section({Title = "原地复活", Icon = "heart-pulse", Opened = true})
		ReviveSec:Toggle({
			Title = "原地复活",
			Default = false,
			Callback = function(v) M.setLocalRespawn(v) end
		})
		M.Revive = M.Revive or { auto = false, delay = 2, point = nil }
		ReviveSec:Button({
			Title = "立即复活",
			Desc = "把角色打死再重生一次",
			Icon = "refresh-cw",
			Callback = function()
				pcall(function()
					local _, hum = M.GetCharacter(M.LocalPlayer)
					if hum then hum.Health = 0 end
					task.wait(0.6)
					pcall(function() M.LocalPlayer:LoadCharacter() end)
				end)
			end
		})
		ReviveSec:Toggle({
			Title = "自动复活",
			Desc = "死了以后等设定秒数自动重生",
			Default = false,
			Callback = function(v)
				M.Revive.auto = v and true or false
				if v and not M.__reviveConn then
					M.__reviveConn = M.LocalPlayer.CharacterAdded:Connect(function() end)
				end
				if v then
					task.spawn(function()
						while M.Revive.auto do
							task.wait(0.5)
							pcall(function()
								local _, hum = M.GetCharacter(M.LocalPlayer)
								if hum and hum.Health <= 0 then
									task.wait(M.Revive.delay or 2)
									M.LocalPlayer:LoadCharacter()
								end
							end)
						end
					end)
				end
			end
		})
		ReviveSec:Slider({
			Title = "设置血量",
			Desc = "直接把当前血量设成这个数（本地生效）",
			Value = { Min = 1, Max = 200, Default = 100 },
			Step = 1,
			Callback = function(v)
				pcall(function()
					local _, hum = M.GetCharacter(M.LocalPlayer)
					if hum then
						if hum.MaxHealth < v then hum.MaxHealth = v end
						hum.Health = v
					end
				end)
			end
		})
		ReviveSec:Input({
			Title = "血量手动输入",
			Desc = "填数字回车，比如 150",
			Placeholder = "100",
			Value = "100",
			Callback = function(t)
				local v = tonumber(t)
				if not v then return end
				pcall(function()
					local _, hum = M.GetCharacter(M.LocalPlayer)
					if hum then
						if hum.MaxHealth < v then hum.MaxHealth = v end
						hum.Health = v
					end
				end)
			end
		})
		ReviveSec:Slider({
			Title = "复活延迟（秒）",
			Value = { Min = 0, Max = 10, Default = 2 },
			Step = 0.5,
			Callback = function(v) M.Revive.delay = tonumber(v) or 2 end
		})
		ReviveSec:Button({
			Title = "保存当前位置为重生存点",
			Icon = "map-pin",
			Callback = function()
				local _, _, root = M.GetCharacter(M.LocalPlayer)
				if not root then return end
				local p = root.Position
				M.Revive.point = { x = p.X, y = p.Y, z = p.Z }
				M.settings.revivePoint = M.Revive.point
				M.saveProfile()
				pcall(function() M.WindUI:Notify({Title="复活", Content="重生点已保存", Duration=3}) end)
			end
		})
		ReviveSec:Button({
			Title = "回到重生存点",
			Icon = "move",
			Callback = function()
				local pt = M.Revive.point or M.settings.revivePoint
				if not pt then
					pcall(function() M.WindUI:Notify({Title="复活", Content="还没保存重生点", Duration=2}) end)
					return
				end
				local _, _, root = M.GetCharacter(M.LocalPlayer)
				if root then
					pcall(function() root.CFrame = CFrame.new(Vector3.new(pt.x, pt.y + 3, pt.z)) end)
				end
			end
		})
		ReviveSec:Toggle({
			Title = "死后自动回到重生点",
			Desc = "复活后立刻传回保存的位置",
			Default = false,
			Callback = function(v)
				M.Revive.backPoint = v and true or false
				if v and not M.__reviveBack then
					M.__reviveBack = M.LocalPlayer.CharacterAdded:Connect(function(ch)
						if not M.Revive.backPoint then return end
						local pt = M.Revive.point or M.settings.revivePoint
						if not pt then return end
						task.wait(0.5)
						pcall(function()
							local r = ch:FindFirstChild("HumanoidRootPart")
							if r then r.CFrame = CFrame.new(Vector3.new(pt.x, pt.y + 3, pt.z)) end
						end)
					end)
				end
			end
		})
		ReviveSec:Paragraph({
			Title = "说明",
			Desc = "原地复活=死了在原地站起来；立即复活=手动重生；自动复活=死了自动重生"
		})
	end
	local function __buildRestTabs()
		local FlightTab = M.FlightTab or M.mainWindow:Tab({Title = "飞行", Icon = "zap", Locked = false})
		local antiFlyToggle
		local Flight = FlightTab:Section({Title = "飞行", Icon = "zap", Opened = true})
		local MoveTab = M.MoveTab or M.mainWindow:Tab({Title = "移动", Icon = "move", Locked = false})
		local Movement = MoveTab:Section({Title = "移动", Icon = "move", Opened = true})
		noclipToggle = M.quickBind("noclip", Movement:Toggle({
			Title = "穿墙",
			Default = M.PlayerConfig.noclip,
			Callback = function(v)
				M.PlayerConfig.noclip = v
				if v then M.startNoclip() else M.stopNoclip() end
				M.updateNoclipQuick()
				pcall(M.quickSync, "noclip", v)
			end
		}))
		M.quickBind("fw_noclip", Movement:Toggle({
			Title = "显示穿墙控制面板",
			Default = M.noclipQuickShown,
			Callback = function(v)
				M.noclipQuickShown = v
				M.createNoclipQuick()
				pcall(M.quickSync, "fw_noclip", v)
			end
		}))
		Movement:Paragraph({
			Title = "穿墙",
			Desc = "开关式穿墙；采用角色部件缓存和低频校正，避免每帧遍历整个角色。"
		})
		local __curWalk = 16
		pcall(function()
			local _, h = M.GetCharacter(M.LocalPlayer)
			if h and tonumber(h.WalkSpeed) then __curWalk = tonumber(h.WalkSpeed) end
		end)
		M.PlayerConfig.walkSpeed = math.clamp(tonumber(M.PlayerConfig.walkSpeed) or __curWalk, 1, 2000)
		local walkSpeedRow, walkSpeedInput = M.makeNumberRow(Movement, "移动速度", 1, 2000, math.min(tonumber(M.PlayerConfig.walkSpeed) or __curWalk, 2000), 1, function(v)
			M.PlayerConfig.walkSpeed = math.clamp(tonumber(v) or __curWalk, 1, 2000)
			M.notifySpeedOver300(M.PlayerConfig.walkSpeed)
		end, 2000)
		Movement:Button({
			Title = "复原速度",
			Desc = "把移动速度恢复为初始默认值，并停止速度覆盖",
			Icon = "rotate-ccw",
			Callback = function()
				local base = math.clamp(tonumber(__curWalk) or 16, 1, 2000)
				pcall(function()
					if walkSpeedRow and walkSpeedRow.Set then walkSpeedRow:Set(base) end
				end)
				pcall(function()
					if walkSpeedInput and walkSpeedInput.SetPlaceholder then
						walkSpeedInput:SetPlaceholder(tostring(math.floor(base * 100 + 0.5) / 100))
					end
				end)
				M.PlayerConfig.walkSpeed = base
				M.PlayerConfig.walkEnabled = false
				if M.stopWalkLoop then pcall(M.stopWalkLoop) end
				local _, h = M.GetCharacter(M.LocalPlayer)
				if h then pcall(function() h.WalkSpeed = base end) end
				pcall(function() M.WindUI:Notify({Title="速度已复原", Content="移动速度已恢复默认", Duration=3}) end)
			end
		})
		Movement:Toggle({
			Title = "低检测移动",
			Desc = "平滑加减速 + 限速，不瞬间改移速；被拉回式低检测移动，配合「移动速度」使用",
			Default = M.LowMove.active,
			Callback = function(v)
				if v then pcall(M.startLowMove) else pcall(M.stopLowMove) end
			end
		})
		Movement:Slider({
			Title = "低检测限速",
			Desc = "低检测模式下最高移速（默认 40，越低越不像挂）",
			Value = { Min = 16, Max = 120, Default = math.clamp(tonumber(M.LowMove.cap) or 40, 16, 120) },
			Step = 1,
			Callback = function(v) M.LowMove.cap = math.clamp(tonumber(v) or 40, 16, 120) end
		})
		Movement:Toggle({
			Title = "踏空行走",
			Default = false,
			Callback = function(v)
				if v then
					if not M.startAirWalk() then notifyGeneral("角色尚未加载") end
				else M.stopAirWalk() end
			end
		})
		Movement:Dropdown({
			Title = "移动防回拉",
			Desc = "关闭 / 普通（只是钉速度）/ 进阶（小纠正）/ 究极（硬写回，不管风险）",
			Values = { "关闭", "普通", "进阶", "究极" },
			Value = M.WalkGuard.mode or "关闭",
			Callback = function(v) pcall(M.WalkGuard.start, v) end
		})
		Movement:Button({
			Title = "修复控制（划不动时点我）",
			Desc = "把镜头切回自动、恢复自动转向、解除站立锁定",
			Icon = "hand",
			Callback = function() M.fixControl() end
		})
		M.quickBind("infjump", Movement:Toggle({
			Title = "无限跳跃",
			Default = M.PlayerConfig.infiniteJump,
			Callback = function(v)
				M.PlayerConfig.infiniteJump = v
				M.PlayerConfig.jumpEnabled = v
				if v then M.startJumpHandler() else M.stopJumpHandler() end
				pcall(M.quickSync, "infjump", v)
			end
		}))
		M.makeNumberRow(Movement, "跳跃力度", 1, 200, tonumber(M.PlayerConfig.jumpPower) or 50, 1, function(v)
			M.PlayerConfig.jumpPower = v
		end)
		Movement:Toggle({
			Title = "疾跑速度300",
			Default = false,
			Callback = function(v)
				if v then
					M.PlayerConfig.walkEnabled = true
					M.PlayerConfig.walkSpeed = math.max(M.PlayerConfig.walkSpeed, 300)
					M.startWalkLoop()
				end
			end
		})

		M.quickBind("fly", Flight:Toggle({
			Title = "飞行",
			Default = M.PlayerConfig.flyEnabled,
			Callback = function(v)
				M.PlayerConfig.flyEnabled = v
				if v then M.startPlayerFly() else M.stopPlayerFly() end
				if antiFlyToggle then
					if type(antiFlyToggle.Set) == "function" then
						pcall(function() antiFlyToggle:Set(M.PlayerConfig.flyAntiEnabled, false, true) end)
					elseif type(antiFlyToggle.SetState) == "function" then
						pcall(function() antiFlyToggle:SetState(M.PlayerConfig.flyAntiEnabled) end)
					end
				end
				pcall(M.quickSync, "fly", v)
			end
		}))
		Flight:Slider({
			Title = "飞行速度",
			Value = {Min = 10, Max = 2000, Default = math.clamp(M.PlayerConfig.flySpeed, 10, 2000)},
			Step = 1,
			Callback = function(v)
				M.setFlySpeedBoth(v)
				M.notifySpeedOver300(M.PlayerConfig.flySpeed)
				pcall(function()
					M.UniPanel.shown = true
					if not (M.UniPanel.gui and M.UniPanel.gui.Parent) then
						if M.createUniPanel then M.createUniPanel() end
					end
				end)
			end
		})
		Flight:Input({
			Title = "飞行速度 · 手动输入",
			Desc = "输入范围 10 ~ 2000",
			Placeholder = tostring(M.PlayerConfig.flySpeed),
			Value = "",
			Callback = function(text)
				local n = tonumber(text)
				if n then
					M.setFlySpeedBoth(n)
					M.notifySpeedOver300(M.PlayerConfig.flySpeed)
				end
			end
		})
		Flight:Dropdown({
			Title = "飞行版本",
			Values = {"飞行 V1", "飞行 V2", "飞行 V3（兼容）", "低检测飞行"},
			Value = M.PlayerConfig.flyVersion,
			Callback = function(v)
				local wasFlying = M.PlayerConfig.flyEnabled
				M.stopPlayerFly()
				M.PlayerConfig.flyVersion = v
				if v == "飞行 V2" then
					M.destroyPlayerQuick()
					if M.playerV2QuickShown then M.createPlayerV2Quick() end
				elseif M.playerQuickShown then
					M.destroyPlayerV2Quick()
					M.createPlayerQuick()
				else
					M.destroyPlayerV2Quick()
				end
				if wasFlying then
					M.startPlayerFly()
				end
			end
		})
		Flight:Paragraph({
			Title = "飞行版本说明",
			Desc = "V1：摇杆控制方向＋悬浮面板控制上升/下降。\nV2：完全使用手机摇杆，镜头俯仰控制上升/下降。\nV3/防回拉/进阶防回拉/究极防回拉/低检测飞行：都在同一个「统一飞行悬浮窗」里切换。\n低检测飞行：贴地限高 3.5 格、限速 60 以内、平滑加速、被拉回自动降速，尽量不触发服务器回拉。"
		})
		Flight:Paragraph({
			Title = "— 悬浮窗 —",
			Desc = "下面这些都是屏幕上的小面板，按需打开"
		})
		M.quickBind("fw_uni", Flight:Toggle({
			Title = "统一飞行悬浮窗（全部飞行）",
			Desc = "面板里可切换 V1/V2/V3/防回拉/进阶/究极/低检测，含开始停止/加减速/输入速度",
			Default = M.UniPanel.shown,
			Callback = function(v)
				M.UniPanel.shown = v and true or false
				if v then M.createUniPanel() else M.destroyUniPanel() end
				pcall(M.quickSync, "fw_uni", v)
			end
		}))
		antiFlyToggle = Flight:Dropdown({
			Title = "防回拉模式",
			Desc = "关闭 / 普通 / 进阶（进阶更硬，风险也更高）",
			Values = { "关闭", "普通", "进阶", "究极" },
			Value = (M.PlayerConfig.flyProEnabled and "进阶") or (M.PlayerConfig.flyAntiEnabled and "普通") or "关闭",
			Callback = function(v)
				pcall(function()
					if v == "究极" then
						M.startAntiFlyUltra()
					elseif v == "进阶" then
						M.startAntiFlyPro()
					elseif v == "普通" then
						if M.stopAntiFlyUltra then M.stopAntiFlyUltra() end
						if M.stopAntiFlyPro then M.stopAntiFlyPro() end
						M.startAntiFly()
					else
						if M.stopAntiFlyUltra then M.stopAntiFlyUltra() end
						if M.stopAntiFlyPro then M.stopAntiFlyPro() end
						M.stopAntiFly()
					end
				end)
			end
		})
		pcall(function() Flight:Divider() end)
		local Adv = FlightTab:Section({ Title = "高级选项", Icon = "settings", Opened = false })
		Adv:Toggle({
			Title = "低速平滑飞行（防拉回）",
			Desc = "把速度压到 120 以内并做平滑插值，服务器看到的是连续小步移动，不容易被拉回",
			Default = M.PlayerConfig.flySmooth,
			Callback = function(v) M.PlayerConfig.flySmooth = v end
		})
		Adv:Toggle({
			Title = "按镜头方向飞（自定义控制兼容）",
			Desc = "游戏换了控制模块、摇杆读不到时打开，抬头就往前飞",
			Default = M.PlayerConfig.flyByCamera,
			Callback = function(v) M.PlayerConfig.flyByCamera = v end
		})
		Adv:Slider({
			Title = "防回拉飞行速度",
			Desc = "与普通飞行速度同步（V1/V2/V3 与防回拉共用一个当前速度）",
			Value = {Min = 10, Max = 2000, Default = math.clamp(tonumber(M.PlayerConfig.flyAntiSpeed) or 30, 10, 2000)},
			Step = 1,
			Callback = function(v)
				M.setFlySpeedBoth(v)
				M.saveProfileSoon()
			end
		})

		task.wait()
		local FPSTab = M.FPSTab or M.mainWindow:Tab({
			Title = "FPS",
			Icon = "crosshair",
			Locked = false
		})
		local Visual = FPSTab:Section({Title = "视觉", Icon = "eye", Opened = false})
		M.quickBind("esp", Visual:Toggle({
			Title = "ESP 总开关",
			Default = M.ESP.enabled,
			Callback = function(v)
				M.ESP.enabled = v
				if not v then
					for p in pairs(M.ESP.trackers) do M.removeESP(p) end
					M.ESP.trackers = {}
				else
					M.refreshESP()
				end
				pcall(M.quickSync, "esp", v)
			end
		}))
		Visual:Button({
			Title = "一键开启透视",
			Desc = "总开关+名字+距离+方框一起打开，直接用",
			Icon = "eye",
			Callback = function()
				pcall(function()
					M.ESP.enabled = true
					M.ESP.name = true
					M.ESP.distance = true
					M.ESP.box = true
					M.ESP.highlight = true
					M.ESP.onlyAlive = true
					M.refreshESP()
					task.delay(0.4, function()
						pcall(function() M.refreshESP() end)
					end)
					local n = 0
					for _ in pairs(M.ESP.trackers or {}) do n = n + 1 end
					M.WindUI:Notify({
						Title = "透视已开启",
						Content = "名字/距离/方框已打开，当前追踪 " .. tostring(n) .. " 人",
						Duration = 4,
					})
					task.delay(1.5, function() pcall(M.__espDiagOnce) end)
				end)
			end
		})
		Visual:Button({
			Title = "关闭透视",
			Desc = "总开关关掉并清掉所有方框/名字",
			Icon = "eye-off",
			Callback = function()
				pcall(function()
					M.ESP.enabled = false
					for p in pairs(M.ESP.trackers or {}) do M.removeESP(p) end
					M.ESP.trackers = {}
					M.__espSweep = 0
					M.WindUI:Notify({Title = "透视", Content = "已关闭所有透视", Duration = 4})
				end)
			end
		})
		Visual:Button({
			Title = "透视诊断（透视不显示时点我）",
			Desc = "把透视状态写进日志并弹通知：追踪几人、谁没被允许、有没有报错",
			Icon = "search",
			Callback = function()
				pcall(function() M.espDiag(true) end)
			end
		})
		Visual:Toggle({Title = "角色名称", Desc = "显示玩家角色名称", Default = M.ESP.name, Callback = function(v) M.ESP.name = v end})
		Visual:Toggle({Title = "ESP 距离", Default = M.ESP.distance, Callback = function(v) M.ESP.distance = v end})
		Visual:Toggle({Title = "ESP 血量", Default = M.ESP.health, Callback = function(v) M.ESP.health = v end})
		Visual:Toggle({Title = "ESP 高亮", Default = M.ESP.highlight, Callback = function(v) M.ESP.highlight = v end})
		Visual:Toggle({Title = "人物轮廓（描边）", Default = M.ESP.outline, Callback = function(v) M.ESP.outline = v; M.refreshESP() end})
		Visual:Toggle({Title = "轮廓填充", Default = M.ESP.fill, Callback = function(v) M.ESP.fill = v; M.refreshESP() end})
		Visual:Dropdown({Title = "轮廓颜色", Values = {"红色", "黄色", "绿色", "蓝色", "紫色", "白色", "黑色", "青色", "橙色"}, Value = M.ESP.color, Callback = function(v) M.ESP.color = v; M.refreshESP() end})
		Visual:Toggle({Title = "ESP 追踪线", Default = M.ESP.tracer, Callback = function(v) M.ESP.tracer = v end})
		Visual:Slider({
			Title = "视觉线上下位置",
			Value = {Min = -500, Max = 200, Default = math.clamp(tonumber(M.ESP.tracerVertical) or 0, -500, 200)},
			Step = 10,
			Callback = function(v) M.ESP.tracerVertical = math.clamp(tonumber(v) or 0, -500, 200) end
		})
		Visual:Toggle({Title = "ESP 仅显示存活", Default = M.ESP.onlyAlive, Callback = function(v) M.ESP.onlyAlive = v; M.refreshESP() end})
		Visual:Toggle({Title = "只显示可见目标", Default = M.ESP.visibleOnly, Callback = function(v) M.ESP.visibleOnly = v; M.refreshESP() end})
		Visual:Toggle({Title = "只显示敌人（非同队）", Default = M.ESP.onlyEnemies, Callback = function(v) M.ESP.onlyEnemies = v; M.refreshESP() end})
		Visual:Toggle({Title = "碰撞箱（方块，默认关）", Default = M.ESP.box, Callback = function(v) M.ESP.box = v; M.refreshESP() end})
		Visual:Toggle({
			Title = "颜色分阵营",
			Desc = "按阵营/职位上色，同阵营同色（关掉则敌人红/好友绿）",
			Default = M.ESP.teamColor ~= false,
			Callback = function(v) M.ESP.teamColor = v and true or false end
		})
		Visual:Toggle({
			Title = "显示角色身份",
			Desc = "名字前显示 [阵营/职位]",
			Default = M.ESP.showTeam ~= false,
			Callback = function(v) M.ESP.showTeam = v and true or false end
		})
		Visual:Toggle({
			Title = "强制 2D 方框",
			Desc = "有些地图会清掉外来部件，导致 3D 线框不显示，打开这个用纯界面方框",
			Default = false,
			Callback = function(v) M.ESP.box2D = v and true or false end
		})
		Visual:Toggle({
			Title = "宝箱/资源透视",
			Desc = "把名字含 chest/宝箱/箱子/矿石 的部件标出来（★ 名字）",
			Default = false,
			Callback = function(v)
				if v then M.chestEspStart() else M.chestEspStop() end
			end
		})
		Visual:Toggle({
			Title = "全亮夜视",
			Desc = "提亮环境光/取消阴影/拉远雾，夜图也看得清",
			Default = M.settings and M.settings.fullBright and true or false,
			Callback = function(v)
				M.settings.fullBright = v and true or false
				pcall(M.fullBrightSet, v)
				pcall(M.saveProfile)
			end
		})
		Visual:Toggle({
			Title = "雷达",
			Desc = "右下角圆盘显示 300 格内玩家、已开启 NPC 追踪的目标",
			Default = M.settings and M.settings.radar and true or false,
			Callback = function(v)
				M.settings.radar = v and true or false
				if v then pcall(M.radarStart) else pcall(M.radarStop) end
				pcall(M.saveProfile)
			end
		})
		Visual:Toggle({
			Title = "跳过过场",
			Desc = "自动点界面上带 跳过 / Skip 的按钮",
			Default = M.settings and M.settings.skipCutscene and true or false,
			Callback = function(v)
				M.settings.skipCutscene = v and true or false
				if v then pcall(M.skipCutsceneStart) else pcall(M.skipCutsceneStop) end
				pcall(M.saveProfile)
			end
		})
		Visual:Input({
			Title = "物品搜索关键词",
			Desc = "输入名字关键词，按搜索高亮地图物品",
			Placeholder = "例如 Chest / 宝箱 / 矿石",
			Value = tostring(M.settings and M.settings.itemSearch or ""),
			Callback = function(text)
				M.settings.itemSearch = tostring(text or "")
				if M.ItemSearch and M.ItemSearch.keyword and M.ItemSearch.keyword ~= "" then
					if M.ItemSearch.on then pcall(M.itemSearchStart, M.settings.itemSearch) end
				end
				pcall(M.saveProfile)
			end
		})
		Visual:Button({
			Title = "搜索并高亮物品",
			Desc = "按关键词搜索地图物体，高亮并显示名字/距离（最多 80 个）",
			Icon = "search",
			Callback = function()
				M.settings.itemSearchOn = true
				pcall(M.itemSearchStart, M.settings.itemSearch or "")
				pcall(M.saveProfile)
			end
		})
		Visual:Button({
			Title = "清除物品高亮",
			Icon = "x",
			Callback = function()
				M.settings.itemSearchOn = false
				pcall(M.itemSearchStop)
				pcall(M.saveProfile)
			end
		})
			Visual:Slider({
				Title = "视野 FOV",
				Desc = "默认 70，越大看得越广",
				Value = {Min = 40, Max = 120, Default = math.clamp(tonumber(M.settings.fovValue) or 70, 40, 120)},
				Step = 1,
				Callback = function(v)
					M.settings.fovValue = v
					pcall(function()
						local cam = workspace.CurrentCamera
						if cam then cam.FieldOfView = v end
					end)
					M.saveProfile()
				end
			})
				Visual:Toggle({
					Title = "雷达（旧版小地图）",
					Desc = "右下角圆盘显示周围 300 格内的玩家，开启 NPC 追踪时也显示 NPC",
					Default = M.settings and M.settings.radar and true or false,
					Callback = function(v)
						M.settings.radar = v and true or false
						if v then pcall(M.radarStart) else pcall(M.radarStop) end
						pcall(M.saveProfile)
					end
				})
				Visual:Slider({
					Title = "透视颜色 R",
					Value = {Min = 0, Max = 255, Default = 255},
					Step = 1,
					Callback = function(v)
						M.__cR = v
						M.setEspColor(v, M.__cG or 70, M.__cB or 70)
					end
				})
				Visual:Slider({
					Title = "透视颜色 G",
					Value = {Min = 0, Max = 255, Default = 70},
					Step = 1,
					Callback = function(v)
						M.__cG = v
						M.setEspColor(M.__cR or 255, v, M.__cB or 70)
					end
				})
				Visual:Slider({
					Title = "透视颜色 B",
					Value = {Min = 0, Max = 255, Default = 70},
					Step = 1,
					Callback = function(v)
						M.__cB = v
						M.setEspColor(M.__cR or 255, M.__cG or 70, v)
					end
				})
				Visual:Button({
					Title = "恢复队伍配色",
					Desc = "取消自定义颜色，回到按队伍/敌友上色",
					Icon = "rotate-ccw",
					Callback = function()
						M.ESP.customColor = nil
						M.ESP.teamColor = true
						pcall(function() M.WindUI:Notify({Title="透视", Content="已恢复队伍配色", Duration=3}) end)
					end
				})
		Visual:Button({
			Title = "透视自检",
			Desc = "显示开关状态/追踪数量/最近错误",
			Icon = "bug",
			Callback = function()
				pcall(function()
					M.WindUI:Notify({Title = "透视自检", Content = M.espDebug(), Duration = 8})
				end)
			end
		})
	local NpcSection = FPSTab:Section({Title = "NPC 透视", Icon = "scan", Opened = false})
	M.NpcESP = { enabled = false, name = true, health = true, glow = true, box = false, conn = nil, fallbackPlayers = true, mode = "npc", models = {} }
	function M.npcFindAnchor(model)
		if not model then return nil end
		local cand = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
		if cand and cand:IsA("BasePart") then return cand end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Parent and hum.Parent:IsA("BasePart") then return hum.Parent end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then return d end
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then return d end
		end
		return nil
	end
	function M.npcClear(model)
		if not model then return end
		for _, name in ipairs({"AioveNpcHl", "AioveNpcBb", "AioveNpcBox"}) do
			local obj = model:FindFirstChild(name)
			if obj then obj:Destroy() end
		end
	end
	function M.npcItemLikely(model)
	-- 背包/衣物/电器/家具这类“可交互物品”：带交互控件的不是 NPC
	if not model then return false end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
			return true
		end
	end
	return false
end
	function M.npcHasHumanoidOrCharacter(model)
	if not model or not model:IsA("Model") then return false end
	local head = model:FindFirstChild("Head")
	local root = model:FindFirstChild("HumanoidRootPart")
	local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
	local okHead = head ~= nil and head:IsA("BasePart")
	local okRoot = root ~= nil and root:IsA("BasePart")
	local okTorso = torso ~= nil and torso:IsA("BasePart")
	local limbs = 0
	for _, n in ipairs({"Left Arm", "Right Arm", "Left Leg", "Right Leg", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg"}) do
		local part = model:FindFirstChild(n)
		if part and part:IsA("BasePart") then limbs = limbs + 1 end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		-- 真正的人形骨架：头 + 至少两条人形肢体，或 头+根/躯干+动画器
		if okHead and limbs >= 2 then return true end
		if okHead and (okRoot or okTorso) and (model:FindFirstChildWhichIsA("Animator", true) or model:FindFirstChildWhichIsA("AnimationController", true)) then return true end
		return false
	end
	-- 无 Humanoid 的人形骨架（R6/R15 命名肢体）
	if okHead then
		local rigParts = limbs
		for _, n in ipairs({"Torso", "UpperTorso", "LowerTorso"}) do
			local part = model:FindFirstChild(n)
			if part and part:IsA("BasePart") then rigParts = rigParts + 1 end
		end
		if rigParts >= 2 then return true end
	end
	-- 无 Humanoid 的纯建模 NPC：必须有动画控制器/动画器，且具备头部和至少两个部件
	if okHead and (model:FindFirstChildWhichIsA("AnimationController", true) or model:FindFirstChildWhichIsA("Animator", true)) then
		local parts = 0
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				parts = parts + 1
				if parts >= 2 then return true end
			end
		end
	end
	return false
end
	function M.npcShouldHighlight(model)
	if not model or not model:IsA("Model") then return false end
	local mode = (M.NpcESP and M.NpcESP.mode) or "npc"
	local item = M.npcItemLikely(model)
	local humanoid = M.npcHasHumanoidOrCharacter(model)
	local broad = humanoid or (model:FindFirstChildOfClass("Humanoid") ~= nil)
	if mode == "item" then
		return item or (broad and not humanoid)
	end
	if mode == "all" then
		return item or broad
	end
	return humanoid and not item
end
	function M.npcApply(model)
		if not M.NpcESP.enabled then
			M.npcClear(model)
			return
		end
		if not model or not M.npcShouldHighlight(model) then
			M.npcClear(model)
			return
		end
		if model == M.LocalPlayer.Character then
			M.npcClear(model)
			return
		end
		local owner = M.Players:GetPlayerFromCharacter(model)
		if owner then
			local hasTracker = M.ESP and M.ESP.trackers and M.ESP.trackers[owner]
			if M.ESP and M.ESP.enabled and hasTracker then
				M.npcClear(model)
				return
			end
			if not M.NpcESP.fallbackPlayers then
				M.npcClear(model)
				return
			end
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local head = M.npcFindAnchor(model)
		if not head then return end
		if M.NpcESP.glow and not model:FindFirstChild("AioveNpcHl") then
			-- Highlight 全场上限 31：NPC 最多占 12 个，给玩家透视留余量
			local npcHl = 0
			for _, tm in pairs(M.NpcESP.models or {}) do
				if tm and tm:FindFirstChild("AioveNpcHl") then npcHl = npcHl + 1 end
				if npcHl >= 12 then break end
			end
			if npcHl < 12 then
				pcall(function()
					local hl = Instance.new("Highlight")
					hl.Name = "AioveNpcHl"
					hl.FillColor = Color3.fromRGB(255, 90, 90)
					hl.FillTransparency = 1
					hl.OutlineColor = Color3.fromRGB(255, 120, 120)
					hl.Parent = model
				end)
			end
		end
		local bb = model:FindFirstChild("AioveNpcBb")
		if (M.NpcESP.name or M.NpcESP.health) and not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = "AioveNpcBb"
			bb.Size = UDim2.fromOffset(120, 34)
			bb.StudsOffset = Vector3.new(0, 2.2, 0)
			bb.AlwaysOnTop = true
			local tl = Instance.new("TextLabel")
			tl.Name = "Name"
			tl.Size = UDim2.fromScale(1, 1)
			tl.BackgroundTransparency = 1
			tl.Font = Enum.Font.GothamBold
			tl.TextSize = 12
			tl.TextColor3 = Color3.fromRGB(255, 140, 140)
			tl.TextStrokeTransparency = 0.4
			tl.Text = tostring(model.Name)
			tl.Parent = bb
			bb.Parent = model
		end
		if bb then
			bb.Adornee = head
			local tl = bb:FindFirstChild("Name")
			if tl then
				tl.Text = tostring(model.Name)
				tl.Visible = M.NpcESP.name ~= false
			end
			local bar = bb:FindFirstChild("AioveNpcHp")
			if not bar then
				bar = Instance.new("Frame")
				bar.Name = "AioveNpcHp"
				bar.Size = UDim2.fromOffset(60, 5)
				bar.Position = UDim2.new(0.5, -30, 1, 2)
				bar.BackgroundColor3 = Color3.fromRGB(30, 32, 40)
				bar.BorderSizePixel = 0
				bar.Parent = bb
				local fill = Instance.new("Frame")
				fill.Name = "Fill"
				fill.Size = UDim2.fromScale(1, 1)
				fill.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
				fill.BorderSizePixel = 0
				fill.Parent = bar
				Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
				Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
			end
			local fill = bar and bar:FindFirstChild("Fill")
			if fill and hum then
				local ratio = (hum.MaxHealth > 0) and (hum.Health / hum.MaxHealth) or 0
				fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
				fill.BackgroundColor3 = (ratio > 0.5) and Color3.fromRGB(120, 240, 140)
					or ((ratio > 0.2) and Color3.fromRGB(250, 215, 90) or Color3.fromRGB(250, 90, 90))
			end
			bar.Visible = M.NpcESP.health ~= false and hum ~= nil
		end
		local bx = model:FindFirstChild("AioveNpcBox")
		if M.NpcESP.box and not bx then
			bx = Instance.new("SelectionBox")
			bx.Name = "AioveNpcBox"
			bx.Color3 = Color3.fromRGB(255, 90, 90)
			bx.Transparency = 0
			bx.SurfaceTransparency = 1
			bx.LineThickness = 0.06
			bx.Adornee = model
			bx.Parent = model
		elseif bx then
			if bx:IsA("SelectionBox") then
				bx.SurfaceTransparency = 1
				bx.LineThickness = 0.06
				bx.Adornee = (M.NpcESP.box == true) and model or nil
			else
				bx.Visible = M.NpcESP.box == true
			end
		end
	end
	function M.npcRefresh()
		local tracked = {}
		for _, m in ipairs(workspace:GetDescendants()) do
			if m:IsA("Model") then
				if M.NpcESP.enabled and M.npcShouldHighlight(m) then
					pcall(M.npcApply, m)
					tracked[m] = true
				elseif m:FindFirstChild("AioveNpcHl") or m:FindFirstChild("AioveNpcBb") or m:FindFirstChild("AioveNpcBox") then
					pcall(M.npcClear, m)
				end
			end
		end
		M.NpcESP.models = tracked
	end
	M.quickBind("npc", NpcSection:Toggle({
		Title = "NPC 透视总开关",
		Default = false,
		Callback = function(v)
			M.NpcESP.enabled = v and true or false
			if v then
				M.npcRefresh()
				if not M.NpcESP.conn then
					M.NpcESP.conn = task.spawn(function()
						while M.NpcESP.enabled do
							task.wait(2.5)
							pcall(M.npcRefresh)
						end
					end)
				end
			else
				pcall(M.npcRefresh)
				pcall(function()
					for _, m in ipairs(workspace:GetDescendants()) do
						if m:IsA("Model") then M.npcClear(m) end
					end
				end)
				M.NpcESP.conn = nil
			end
			pcall(M.quickSync, "npc", v)
		end
	}))
	NpcSection:Dropdown({
		Title = "透视对象",
		Values = {"只看 NPC", "只看物品", "NPC + 物品"},
		Value = "只看 NPC",
		Callback = function(v)
			if v == "只看物品" then
				M.NpcESP.mode = "item"
			elseif v == "NPC + 物品" then
				M.NpcESP.mode = "all"
			else
				M.NpcESP.mode = "npc"
			end
			pcall(M.npcRefresh)
		end
	})
	NpcSection:Toggle({Title = "NPC 高亮", Default = true, Callback = function(v) M.NpcESP.glow = v; pcall(M.npcRefresh) end})
	NpcSection:Toggle({Title = "NPC 名字 / 血量", Default = true, Callback = function(v) M.NpcESP.name = v; M.NpcESP.health = v; pcall(M.npcRefresh) end})
	NpcSection:Toggle({Title = "NPC 方框", Default = false, Callback = function(v) M.NpcESP.box = v; pcall(M.npcRefresh) end})
	local AutoAtk = FPSTab:Section({Title = "自动攻击", Icon = "crosshair", Opened = false})
	M.AutoAtk = { enabled = false, range = 12 }
	M.quickBind("autoatk", AutoAtk:Toggle({
		Title = "自动挥击最近目标",
		Default = false,
		Callback = function(v)
			M.AutoAtk.enabled = v and true or false
			if v and not M.__atkConn then
				M.__atkConn = M.RunService.Heartbeat:Connect(function()
					if not M.AutoAtk.enabled then return end
					local ch = M.LocalPlayer.Character
					local _, hum, root = M.GetCharacter(M.LocalPlayer)
					if not hum or not root then return end
					local tool = ch and ch:FindFirstChildOfClass("Tool")
					if not tool then return end
					local best, bd
					for _, pl in ipairs(M.Players:GetPlayers()) do
						if pl ~= M.LocalPlayer and pl.Character then
							local hr = pl.Character:FindFirstChild("HumanoidRootPart")
							local hh = pl.Character:FindFirstChildOfClass("Humanoid")
							if hr and hh and hh.Health > 0 then
								local d = (hr.Position - root.Position).Magnitude
								if d <= M.AutoAtk.range and (not bd or d < bd) then best, bd = hr, d end
							end
						end
					end
					if best then
						pcall(function() root.CFrame = CFrame.lookAt(root.Position, Vector3.new(best.Position.X, root.Position.Y, best.Position.Z)) end)
						pcall(function() tool:Activate() end)
					end
				end)
			end
			pcall(M.quickSync, "autoatk", v)
		end
	}))
	M.makeNumberRow(AutoAtk, "攻击距离", 4, 40, 12, 1, function(v) M.AutoAtk.range = v end, 40)

		local PerfSection = FPSTab:Section({Title = "帧率", Icon = "activity", Opened = false})
		local fpsGui, fpsLabel, fpsConn
		local function stopFpsMeter()
			if fpsConn then pcall(function() fpsConn:Disconnect() end); fpsConn = nil end
			if fpsGui then pcall(function() fpsGui:Destroy() end); fpsGui = nil end
			fpsLabel = nil
		end
		local function startFpsMeter()
			stopFpsMeter()
			local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
			if not parent then return end
			fpsGui = Instance.new("ScreenGui")
			fpsGui.Name = "AioveFPS"
			fpsGui.ResetOnSpawn = false
			fpsGui.DisplayOrder = 998
			fpsGui.Parent = parent
			local function makeLabel(y)
				local l = Instance.new("TextLabel")
				l.Size = UDim2.fromOffset(190, 22)
				l.Position = UDim2.new(1, -200, 0, y)
				l.BackgroundTransparency = 1
				l.Font = Enum.Font.GothamBold
				l.TextSize = 13
				l.TextColor3 = Color3.fromRGB(120, 255, 160)
				l.TextStrokeTransparency = 0.2
				l.TextXAlignment = Enum.TextXAlignment.Center
				l.Text = ""
				l.Parent = fpsGui
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 6)
				c.Parent = l
				return l
			end
			fpsLabel = makeLabel(8)
			local pingLabel = makeLabel(28)
			local posLabel = makeLabel(48)
			local frames, elapsed = 0, 0
			fpsConn = M.RunService.Heartbeat:Connect(function(dt)
				frames = frames + 1
				elapsed = elapsed + dt
				if elapsed >= 0.5 then
					local fps = math.floor(frames / elapsed + 0.5)
					frames, elapsed = 0, 0
					if fpsLabel then
						fpsLabel.Text = string.format("FPS %d", fps)
						if fps >= 50 then
							fpsLabel.TextColor3 = Color3.fromRGB(120, 255, 160)
						elseif fps >= 30 then
							fpsLabel.TextColor3 = Color3.fromRGB(255, 210, 90)
						else
							fpsLabel.TextColor3 = Color3.fromRGB(255, 110, 110)
						end
					end
					if pingLabel then
						local ping = nil
						pcall(function()
							local stats = game:GetService("Stats")
							ping = stats.Network.ServerStatsItem["Data Ping"]:GetValue()
						end)
						if ping and tonumber(ping) then
							local pv = math.floor(math.clamp(tonumber(ping), 0, 999))
							pingLabel.Text = string.format("PING %d ms", pv)
							if pv < 80 then
								pingLabel.TextColor3 = Color3.fromRGB(120, 255, 160)
							elseif pv < 180 then
								pingLabel.TextColor3 = Color3.fromRGB(255, 210, 90)
							else
								pingLabel.TextColor3 = Color3.fromRGB(255, 110, 110)
							end
						else
						end
					end
					if posLabel then
						local _, _, root = M.GetCharacter(M.LocalPlayer)
						if root then
							local p = root.Position
							posLabel.Text = string.format("X%d Y%d Z%d", math.floor(p.X), math.floor(p.Y), math.floor(p.Z))
						else
						end
					end
				end
			end)
		end
	PerfSection:Toggle({
		Title = "性能模式（省电/提帧）",
		Desc = "降低 ESP 刷新频率、关闭标题彩虹动画、不加载背景图，帧数明显更高",
		Default = M.settings.perfMode and true or false,
		Callback = function(v)
			M.settings.perfMode = v and true or false
			if v then
				pcall(function() M.mainWindow:SetBackgroundImage("") end)
				M.__titleRainbowPaused = true
			else
				M.__titleRainbowPaused = false
			end
			M.saveProfile()
		end
	})
		PerfSection:Toggle({Title = "显示 FPS", Default = true, Callback = function(v)
			if v then startFpsMeter() else stopFpsMeter() end
		end})
		pcall(startFpsMeter)
		PerfSection:Paragraph({Title = "说明", Desc = "显示在屏幕右上角，颜色随帧率变化：绿 ≥50 / 黄 ≥30 / 红 <30。"})
		local RangeSection = FPSTab:Section({Title = "范围", Icon = "scan", Opened = false})
		local function applyRange(v)
			v = tonumber(v) or 0
			M.ESP.maxDistance = math.clamp(v, 0, 20000)
			if M.refreshESP then pcall(M.refreshESP) end
			M.saveProfile()
		end
		RangeSection:Toggle({
			Title = "全图显示（不限制距离）",
			Desc = "开启后不管多远都能看到；关掉后按下面的距离显示",
			Default = (tonumber(M.ESP.maxDistance) or 0) <= 0,
			Callback = function(v)
				if v then applyRange(0) else applyRange(M.ESP.lastRange or 800) end
			end
		})
		RangeSection:Slider({
			Title = "显示距离（格）",
			Value = {Min = 50, Max = 5000, Default = math.clamp(tonumber(M.ESP.maxDistance) or 800, 50, 5000)},
			Step = 50,
			Callback = function(v)
				M.ESP.lastRange = v
				applyRange(v)
			end
		})
		M.makeNumberRow(RangeSection, "精确距离", 0, 20000, math.clamp(tonumber(M.ESP.maxDistance) or 0, 0, 20000), 100, function(v)
			M.ESP.lastRange = (v > 0) and v or M.ESP.lastRange
			applyRange(v)
		end, 20000)
		RangeSection:Paragraph({
			Title = "当前生效",
			Desc = "0 = 全图 · 其余为距离（格）。改完立即生效，不需要重开开关。"
		})
		local HitBoxSection = FPSTab:Section({Title = "攻击范围（碰撞箱）", Icon = "crosshair", Opened = false})
		local function hbRefresh()
			if M.refreshHitboxes then pcall(M.refreshHitboxes) end
		end
		HitBoxSection:Toggle({
			Title = "启用碰撞箱放大",
			Desc = "把对方所有肢体放大，让近战/射线类攻击打得到",
			Default = M.HitboxConfig.active and true or false,
			Callback = function(v)
				M.HitboxConfig.active = v and true or false
				M.saveProfile()
				hbRefresh()
			end
		})
		HitBoxSection:Slider({
			Title = "碰撞箱大小",
			Value = {Min = 2, Max = 40, Default = math.clamp(M.HitboxConfig.size, 2, 40)},
			Step = 1,
			Callback = function(v)
				M.HitboxConfig.size = v
				M.saveProfile()
				hbRefresh()
			end
		})
		M.makeNumberRow(HitBoxSection, "精确大小", 2, 80, math.clamp(M.HitboxConfig.size, 2, 80), 1, function(v)
			M.HitboxConfig.size = v
			M.saveProfile()
			hbRefresh()
		end, 80)
		HitBoxSection:Slider({
			Title = "碰撞箱透明度",
			Value = {Min = 0, Max = 1, Default = M.HitboxConfig.transparency},
			Step = 0.05,
			Callback = function(v) M.HitboxConfig.transparency = v; hbRefresh() end
		})
		HitBoxSection:Toggle({
			Title = "队伍检测（不打自己队）",
			Default = M.HitboxConfig.teamCheck and true or false,
			Callback = function(v) M.HitboxConfig.teamCheck = v; hbRefresh() end
		})
		HitBoxSection:Toggle({
			Title = "也作用于 NPC",
			Default = M.HitboxConfig.affectNPC and true or false,
			Callback = function(v) M.HitboxConfig.affectNPC = v; hbRefresh() end
		})
		HitBoxSection:Toggle({
			Title = "只放大活人",
			Default = M.HitboxConfig.checkCorpses and true or false,
			Callback = function(v) M.HitboxConfig.checkCorpses = v; hbRefresh() end
		})
		HitBoxSection:Button({
			Title = "刀战 / 决斗 一键预设",
			Desc = "碰撞箱 7 格 + 命中距离钳制 12 格 + 关飞行/穿墙，专治刀战类游戏",
			Icon = "crosshair",
			Callback = function()
				M.HitboxConfig.active = true
				M.HitboxConfig.size = 7
				M.HitboxConfig.transparency = 0.6
				M.HitboxConfig.checkCorpses = true
				M.HitboxConfig.teamCheck = false
				if M.refreshHitboxes then pcall(M.refreshHitboxes) end
				M.SwordGuard.enabled = true
				M.SwordGuard.maxRange = 12
				M.SwordGuard.Start()
				M.PlayerConfig.flyEnabled = false
				M.PlayerConfig.noclip = false
				M.PlayerConfig.walkSpeed = 16
				M.saveProfile()
				pcall(function()
					M.WindUI:Notify({Title="刀战预设", Content="碰撞箱 7 格 · 命中钳制 12 格 · 已关飞行/穿墙", Duration=4})
				end)
			end
		})
		M.makeNumberRow(HitBoxSection, "命中距离上限（格）", 3, 60, 12, 1, function(v)
			M.SwordGuard.maxRange = v
			M.SwordGuard.enabled = true
			M.SwordGuard.Start()
		end, 60)
		HitBoxSection:Paragraph({
			Title = "刀战判定说明",
			Desc = "刀战类游戏的命中流程一般是：客户端挥刀 → 远程上报『打到谁 + 命中坐标』→ 服务器验距离。\n所以「命中距离上限」是把上报坐标压回合法距离，服务器怎么算都不会超距。"
		})
		HitBoxSection:Paragraph({
			Title = "说明",
			Desc = "放大的是「对方」的判定体积（本地视角）。服务器按自己那套判定，所以能不能打中取决于游戏是否信任客户端 —— 近战/Touched/射线类通常有效，纯服务器命中判定无效。"
		})
		local CombatQuick = (M.AimTab or FPSTab):Section({Title = "自瞄", Icon = "crosshair", Opened = true})
		M.quickBind("aim", CombatQuick:Toggle({Title = "自瞄总开关", Desc = "开启后按下面的设置自动锁定目标", Default = M.AimConfig.enabled, Callback = function(v) M.AimConfig.enabled = v and true or false; pcall(M.quickSync, "aim", v) end}))
		M.quickBind("fw_aim", CombatQuick:Toggle({
			Title = "自瞄悬浮窗",
			Desc = "屏幕上一个小面板，可直接开关自瞄/静默",
			Default = M.AimQuick and M.AimQuick.shown or false,
			Callback = function(v)
				M.AimQuick = M.AimQuick or {}
				M.AimQuick.shown = v and true or false
				if v then M.createAimQuick() else M.destroyAimQuick() end
				pcall(M.quickSync, "fw_aim", v)
			end
		}))
		CombatQuick:Toggle({
			Title = "静默自瞄（不改镜头）",
			Desc = "把鼠标命中点直接改到目标身上，镜头不动；部分执行器不支持 hook 会自动提示",
			Default = false,
			Callback = function(v) pcall(M.SilentAim.setEnabled, v) end
		})
		CombatQuick:Toggle({Title = "近战锁朝向", Desc = "刀战/决斗必开：把人转向目标，不只是转镜头", Default = false, Callback = function(v) M.AimConfig.faceTarget = v and true or false end})
		CombatQuick:Dropdown({Title = "瞄准部位", Values = {"头","胸","左手","右手","左腿","右腿"}, Value = M.AimConfig.targetPart, Callback = function(v) M.AimConfig.targetPart = v end})
		CombatQuick:Dropdown({
			Title = "静默瞄准部位",
			Values = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" },
			Value = M.SilentAim.part or "Head",
			Callback = function(v) M.SilentAim.part = tostring(v) end
		})
		CombatQuick:Dropdown({
			Title = "触发方式",
			Desc = "始终：一直自瞄；按住：只在按住按键时自瞄",
			Values = { "始终", "按住 E", "按住鼠标左键" },
			Value = M.AimConfig.triggerMode or "始终",
			Callback = function(v) M.AimConfig.triggerMode = v end
		})
		CombatQuick:Toggle({
			Title = "智能选部位",
			Desc = "近处锁头、远处锁胸（距离由下面的智能切换距离决定）",
			Default = M.AimConfig.smartPart and true or false,
			Callback = function(v) M.AimConfig.smartPart = v and true or false end
		})
		M.makeNumberRow(CombatQuick, "智能切换距离", 10, 500, tonumber(M.AimConfig.smartPartDist) or 120, 5, function(v) M.AimConfig.smartPartDist = v end, 500)
		CombatQuick:Dropdown({Title = "目标模式", Values = {"准心最近", "距离最近", "血量最低", "威胁优先"}, Value = M.AimConfig.targetMode, Callback = function(v) M.AimConfig.targetMode = v end})
		M.makeNumberRow(CombatQuick, "锁定距离", 10, 2000, M.AimConfig.maxDistance, 10, function(v) M.AimConfig.maxDistance = v end)
		CombatQuick:Slider({Title = "平滑度", Value = {Min = 1, Max = 10, Default = math.floor(M.AimConfig.smoothness * 10)}, Step = 1, Callback = function(v) M.AimConfig.smoothness = v / 10 end})
		CombatQuick:Slider({Title = "目标粘性", Desc = "越高越不容易被旁边的人抢走准心（0=关）", Value = {Min = 0, Max = 10, Default = tonumber(M.AimConfig.stickiness) or 0}, Step = 1, Callback = function(v) M.AimConfig.stickiness = v end})
		CombatQuick:Slider({Title = "换目标冷却", Desc = "刚切完目标这段时间内不再换人（单位 0.1 秒，0=关）", Value = {Min = 0, Max = 20, Default = math.floor((tonumber(M.AimConfig.switchDelay) or 0) * 10 + 0.5)}, Step = 1, Callback = function(v) M.AimConfig.switchDelay = v / 10 end})
		CombatQuick:Slider({Title = "准心死区", Desc = "目标已经贴近准心这个像素内就不再拽镜头，防抖动（0=关）", Value = {Min = 0, Max = 50, Default = tonumber(M.AimConfig.deadzone) or 0}, Step = 1, Callback = function(v) M.AimConfig.deadzone = v end})
		CombatQuick:Toggle({Title = "预判", Default = M.AimConfig.prediction, Callback = function(v) M.AimConfig.prediction = v end})
		CombatQuick:Slider({Title = "预判强度", Desc = "预判提前量倍率（15 = 1.5 倍）", Value = {Min = 0, Max = 40, Default = tonumber(M.AimConfig.predictionScale) or 15}, Step = 1, Callback = function(v) M.AimConfig.predictionScale = v end})
		CombatQuick:Toggle({Title = "忽略死亡目标", Default = M.AimConfig.ignoreDead, Callback = function(v) M.AimConfig.ignoreDead = v end})
		CombatQuick:Toggle({Title = "队伍检测", Default = M.AimConfig.teamCheck, Callback = function(v) M.AimConfig.teamCheck = v end})
		CombatQuick:Toggle({Title = "好友检测", Default = M.AimConfig.friendCheck, Callback = function(v) M.AimConfig.friendCheck = v end})
		CombatQuick:Toggle({Title = "墙壁检测", Default = M.AimConfig.wallCheck, Callback = function(v) M.AimConfig.wallCheck = v end})
		CombatQuick:Toggle({Title = "自瞄 FOV", Default = M.AimConfig.showFov, Callback = function(v) M.AimConfig.showFov = v end})
		M.makeNumberRow(CombatQuick, "FOV大小", 1, 500, M.AimConfig.fov, 1, function(v) M.AimConfig.fov = v end)
		CombatQuick:Dropdown({Title = "FOV 颜色", Values = {"红色", "黄色", "绿色", "蓝色", "紫色", "白色", "黑色", "青色", "橙色"}, Value = M.AimConfig.color, Callback = function(v) M.AimConfig.color = v end})
		CombatQuick:Slider({Title = "FOV 线宽", Value = {Min = 1, Max = 8, Default = M.AimConfig.fovThickness}, Step = 1, Callback = function(v) M.AimConfig.fovThickness = v end})
		CombatQuick:Toggle({Title = "显示准心", Default = M.AimConfig.showCrosshair, Callback = function(v) M.AimConfig.showCrosshair = v end})
		CombatQuick:Slider({Title = "准心左右偏移", Desc = "红准心/自瞄 FOV 左右挪（默认 0 = 屏幕正中）", Value = {Min = -200, Max = 200, Default = tonumber(M.AimConfig.centerOffX) or 0}, Step = 1, Callback = function(v) M.AimConfig.centerOffX = v end})
		CombatQuick:Slider({Title = "准心上下偏移", Desc = "红准心/自瞄 FOV 上下挪（默认 0 = 屏幕正中）", Value = {Min = -200, Max = 200, Default = tonumber(M.AimConfig.centerOffY) or 0}, Step = 1, Callback = function(v) M.AimConfig.centerOffY = v end})
		CombatQuick:Toggle({Title = "显示追踪线", Default = M.AimConfig.showTracer, Callback = function(v) M.AimConfig.showTracer = v end})
			CombatQuick:Toggle({
				Title = "屏幕准星",
				Desc = "屏幕正中出现一个十字，方便瞄准",
				Default = M.settings.crosshair and true or false,
				Callback = function(v)
					M.settings.crosshair = v and true or false
					pcall(function()
						if v then
							if M.crosshairGui then M.crosshairGui:Destroy() end
							local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
							if not parent then return end
							local g = Instance.new("ScreenGui")
							g.Name = M.randName("AioveCrosshair_")
							g.ResetOnSpawn = false
							g.IgnoreGuiInset = true
							g.DisplayOrder = 999
							g.Parent = parent
							local h = Instance.new("Frame")
							h.Size = UDim2.fromOffset(18, 2)
							h.Position = UDim2.new(0.5, -9, 0.5, -1)
							h.BackgroundColor3 = Color3.fromRGB(120, 255, 160)
							h.BorderSizePixel = 0
							h.Parent = g
							local vbar = Instance.new("Frame")
							vbar.Size = UDim2.fromOffset(2, 18)
							vbar.Position = UDim2.new(0.5, -1, 0.5, -9)
							vbar.BackgroundColor3 = Color3.fromRGB(120, 255, 160)
							vbar.BorderSizePixel = 0
							vbar.Parent = g
							M.crosshairGui = g
						else
							if M.crosshairGui then M.crosshairGui:Destroy(); M.crosshairGui = nil end
						end
					end)
					M.saveProfile()
				end
			})
		CombatQuick:Paragraph({
			Title = "自瞄说明",
			Desc = "瞄准部位/目标模式/预判/FOV 等都在这里设置。\n智能选部位=近头远胸；目标粘性/换目标冷却=防止准心被旁边的人抢走；准心死区=贴近后不再动镜头，防抖。"
		})
		pcall(function() M.mainWindow:Divider() end)

		task.wait()
		local OtherTab = M.mainWindow:Tab({
			Title = "其他服务器脚本",
			Icon = "gamepad-2",
			Locked = false
		})
		local OtherSection = OtherTab:Section({
			Title = "其他服务器脚本",
			Opened = true
		})
		local function addOtherServerScript(parent, fileName, displayName)
			parent:Button({
				Title = displayName,
				Desc = "Aiove · 独立源码：" .. fileName,
				Icon = "play",
				Callback = function()
					runAioveModule(fileName, displayName)
				end
			})
		end
		addOtherServerScript(OtherSection, "01_Aiove_DOORS.lua", "封了 别怪我DOORS")
		addOtherServerScript(OtherSection, "02_Aiove_GB.lua", "GB封了 别怪我")
		addOtherServerScript(OtherSection, "03_Aiove_七日生存.lua", "七日生存")
		addOtherServerScript(OtherSection, "04_Aiove_不要离开圈子.lua", "不要离开圈子")
		addOtherServerScript(OtherSection, "05_Aiove_中国人能飞.lua", "中国人能飞")
		addOtherServerScript(OtherSection, "06_Aiove_亡命速递.lua", "亡命速递")
		addOtherServerScript(OtherSection, "07_Aiove_伐木大亨2.lua", "伐木大亨2")
		addOtherServerScript(OtherSection, "08_Aiove_俄亥俄州.lua", "俄亥俄州")
		addOtherServerScript(OtherSection, "09_Aiove_偷一个蛋.lua", "偷一个蛋")
		addOtherServerScript(OtherSection, "10_Aiove_决斗场.lua", "决斗场")
		addOtherServerScript(OtherSection, "11_Aiove_出售柠檬.lua", "出售柠檬")
		addOtherServerScript(OtherSection, "12_Aiove_力量传奇.lua", "力量传奇")
		addOtherServerScript(OtherSection, "13_Aiove_动物医院.lua", "动物医院")
		addOtherServerScript(OtherSection, "14_Aiove_南极探险队.lua", "南极探险队")
		addOtherServerScript(OtherSection, "15_Aiove_变形升级.lua", "变形升级")
		addOtherServerScript(OtherSection, "16_Aiove_变身躲猫猫.lua", "变身躲猫猫")
		addOtherServerScript(OtherSection, "17_Aiove_吃吃世界.lua", "吃吃世界")
		addOtherServerScript(OtherSection, "18_Aiove_吃掉其他人来成长.lua", "吃掉其他人来成长")
		addOtherServerScript(OtherSection, "19_Aiove_合成一个核弹.lua", "合成一个核弹")
		addOtherServerScript(OtherSection, "20_Aiove_国人电梯.lua", "国人电梯")
		addOtherServerScript(OtherSection, "21_Aiove_圣地亚哥边境.lua", "圣地亚哥边境")
		addOtherServerScript(OtherSection, "22_Aiove_在末日中生存.lua", "在末日中生存")
		addOtherServerScript(OtherSection, "23_Aiove_在超市生活一周.lua", "在超市生活一周")
		addOtherServerScript(OtherSection, "24_Aiove_地铁冲浪.lua", "地铁冲浪")
		addOtherServerScript(OtherSection, "25_Aiove_墨水游戏.lua", "墨水游戏")
		addOtherServerScript(OtherSection, "26_Aiove_巨剑骑士.lua", "巨剑骑士")
		addOtherServerScript(OtherSection, "27_Aiove_忍者传奇.lua", "忍者传奇")
		addOtherServerScript(OtherSection, "28_Aiove_恶魔学.lua", "恶魔学")
		addOtherServerScript(OtherSection, "29_Aiove_戒网瘾中心.lua", "戒网瘾中心")
		addOtherServerScript(OtherSection, "30_Aiove_战斗砖块.lua", "战斗砖块")
		addOtherServerScript(OtherSection, "31_Aiove_手枪竞技场.lua", "手枪竞技场")
		addOtherServerScript(OtherSection, "32_Aiove_找出谁打了一巴掌.lua", "找出谁打了一巴掌")
		addOtherServerScript(OtherSection, "33_Aiove_找到按钮.lua", "找到按钮")
		addOtherServerScript(OtherSection, "34_Aiove_找到菜鸟的变形形态.lua", "找到菜鸟的变形形态")
		addOtherServerScript(OtherSection, "35_Aiove_捕捉并驯服吧.lua", "捕捉并驯服吧")
		addOtherServerScript(OtherSection, "36_Aiove_最强战场.lua", "最强战场")
		addOtherServerScript(OtherSection, "37_Aiove_最终战场.lua", "最终战场")
		addOtherServerScript(OtherSection, "38_Aiove_木筏101天生存.lua", "木筏101天生存")
		addOtherServerScript(OtherSection, "39_Aiove_极速传奇.lua", "极速传奇")
		addOtherServerScript(OtherSection, "40_Aiove_森林中的99夜.lua", "森林中的99夜")
		addOtherServerScript(OtherSection, "41_Aiove_模仿者.lua", "模仿者")
		addOtherServerScript(OtherSection, "42_Aiove_死亡避难所.lua", "死亡避难所")
		addOtherServerScript(OtherSection, "43_Aiove_死铁轨.lua", "死铁轨")
		addOtherServerScript(OtherSection, "44_Aiove_沉默的刺客.lua", "沉默的刺客")
		addOtherServerScript(OtherSection, "45_Aiove_泰坦钓鱼.lua", "泰坦钓鱼")
		addOtherServerScript(OtherSection, "46_Aiove_烤或死.lua", "烤或死")
		addOtherServerScript(OtherSection, "47_Aiove_生存与杀手.lua", "生存与杀手")
		addOtherServerScript(OtherSection, "48_Aiove_画我.lua", "画我")
		addOtherServerScript(OtherSection, "49_Aiove_疯狂电梯.lua", "疯狂电梯")
		addOtherServerScript(OtherSection, "50_Aiove_盲射.lua", "盲射")
		addOtherServerScript(OtherSection, "51_Aiove_破坏者谜团2.lua", "破坏者谜团2")
		addOtherServerScript(OtherSection, "52_Aiove_种植花园.lua", "种植花园")
		addOtherServerScript(OtherSection, "53_Aiove_种植花园2.lua", "种植花园2")
		addOtherServerScript(OtherSection, "54_Aiove_紧急汉堡.lua", "紧急汉堡")
		addOtherServerScript(OtherSection, "55_Aiove_能量爆炸幸运方块.lua", "能量爆炸幸运方块")
		addOtherServerScript(OtherSection, "56_Aiove_自然灾害.lua", "自然灾害")
		addOtherServerScript(OtherSection, "57_Aiove_血腥的游乐场.lua", "血腥的游乐场")
		addOtherServerScript(OtherSection, "58_Aiove_被遗弃.lua", "被遗弃")
		addOtherServerScript(OtherSection, "59_Aiove_踢出幸运方块.lua", "踢出幸运方块")
		addOtherServerScript(OtherSection, "60_Aiove_通用血布娃娃战斗.lua", "通用血布娃娃战斗")
		addOtherServerScript(OtherSection, "61_Aiove_通缉.lua", "封了 别怪我 通缉")
		addOtherServerScript(OtherSection, "62_Aiove_造船寻宝.lua", "造船寻宝")
		addOtherServerScript(OtherSection, "63_Aiove_键盘速度逃脱.lua", "键盘速度逃脱")
		addOtherServerScript(OtherSection, "64_Aiove_闪光.lua", "闪光")
		addOtherServerScript(OtherSection, "65_Aiove_鲨口求生.lua", "鲨口求生")
		task.wait()
		local ExecuteTab = M.mainWindow:Tab({
			Title = "执行其它脚本",
			Icon = "terminal",
			Locked = false
		})
		task.wait()
		local BypassTab = M.mainWindow:Tab({
			Title = "绕过反作弊",
			Icon = "shield",
			Locked = false
		})
		local AcSection = BypassTab:Section({Title = "绕过反作弊", Icon = "shield", Opened = true})
		-- 强制第三人称：属性监听 + 相机更新前守护 + 重生重绑；尽量不覆盖正常相机
		M.ForceThirdPerson = { conns = {}, hook = nil, bindId = "AioveForceThirdPerson" }
		function M.stopForceThirdPerson()
			for _, c in ipairs(M.ForceThirdPerson.conns or {}) do pcall(function() c:Disconnect() end) end
			M.ForceThirdPerson.conns = {}
			pcall(function() M.RunService:UnbindFromRenderStep(M.ForceThirdPerson.bindId) end)
		end
		function M.forceThirdPersonEnforce()
			if not (M.settings and M.settings.forceThirdPerson) then return end
			local lp = M.LocalPlayer
			if not lp or not lp.Parent then return end
			pcall(function()
				if lp.CameraMode ~= Enum.CameraMode.Classic then
					lp.CameraMode = Enum.CameraMode.Classic
				end
			end)
			pcall(function()
				if lp.CameraMinZoomDistance and lp.CameraMinZoomDistance > 2 then lp.CameraMinZoomDistance = 0.5 end
				if lp.CameraMaxZoomDistance and lp.CameraMaxZoomDistance < 12 then lp.CameraMaxZoomDistance = 25 end
			end)
			local cam = M.Workspace and M.Workspace.CurrentCamera
			if not cam then return end
			pcall(function()
				local ct = cam.CameraType
				local ch, hum = M.GetCharacter(lp)
				if ct == Enum.CameraType.LockFirstPerson then
					cam.CameraType = Enum.CameraType.Custom
					if hum then cam.CameraSubject = hum end
				elseif ct == Enum.CameraType.Scriptable then
					-- 只处理贴近头部的脚本第一人称相机，其他 Scriptable 过场不动
					if ch and hum then
						local head = ch:FindFirstChild("Head") or (M.GetPlayerRig and select(3, M.GetPlayerRig(lp)))
						if head and (cam.CFrame.Position - head.Position).Magnitude < 6 then
							cam.CameraType = Enum.CameraType.Custom
							cam.CameraSubject = hum
						end
					end
				elseif ct == Enum.CameraType.Custom then
					if hum and cam.CameraSubject == nil then cam.CameraSubject = hum end
				end
			end)
		end
		function M.setForceThirdPerson(on)
			M.settings.forceThirdPerson = on and true or false
			M.stopForceThirdPerson()
			pcall(function()
				M.LocalPlayer.CameraMode = Enum.CameraMode.Classic
			end)
			if on then
				M.ForceThirdPerson.conns[#M.ForceThirdPerson.conns + 1] = M.LocalPlayer:GetPropertyChangedSignal("CameraMode"):Connect(function()
					if M.settings.forceThirdPerson then M.forceThirdPersonEnforce() end
				end)
				pcall(function()
					M.RunService:BindToRenderStep(M.ForceThirdPerson.bindId, Enum.RenderPriority.Camera.Value - 1, function()
						if M.settings.forceThirdPerson then M.forceThirdPersonEnforce() end
					end)
				end)
				M.ForceThirdPerson.conns[#M.ForceThirdPerson.conns + 1] = M.LocalPlayer.CharacterAdded:Connect(function()
					task.wait(0.1)
					M.forceThirdPersonEnforce()
				end)
				M.forceThirdPersonEnforce()
			end
			pcall(M.saveProfile)
		end
		BypassTab:Toggle({
			Title = "强制第三人称",
			Desc = "尽量强制第三人称：属性监听+每帧守护+重生拉回，游戏强制第一人称时也拉回",
			Default = M.settings.forceThirdPerson and true or false,
			Callback = function(v)
				if v then
					-- 关闭第一人称锁定，避免互相覆盖
					if M.settings and M.settings.firstPerson then
						M.settings.firstPerson = false
						pcall(function() M.LocalPlayer.CameraMode = Enum.CameraMode.Classic end)
					end
				end
				M.setForceThirdPerson(v)
			end
		})
		AcSection:Paragraph({
			Title = "［基础七项］常开 · 不可关闭",
			Desc = "① 过滤可疑远程上报（anticheat / flag / detect / report…）\n② 关停本地反作弊 LocalScript\n③ GUI 隐身（悬浮窗收进 gethui，主面板保留）\n④ 自建实例随机命名（物理体 / ESP / 标点）\n⑤ 启动不创建多余 GUI（哨兵按需）\n⑥ 关闭时自动清理自建对象\n⑦ 游戏保护（只禁用不销毁对方脚本、退出还原数值、限制瞬移频率）\n⑧ 防护 data 检查（定期清除 ac/flag/detect 标记）\n⑨ 防踢 / 防封（拦截本地踢人调用与带 kick/ban 字样的远程）"
		})
		AcSection:Button({
			Title = "［FPS预设］一键低风险",
			Desc = "零痕迹 + gethui + 不做全图扫描（不延迟，启动不受影响）",
			Icon = "crosshair",
			Callback = function()
				M.settings.safeMode = true
				M.settings.stealthStart = false
				M.settings.stealthDelay = 0
				M.settings.stealthGethui = true
				M.settings.stealthScan = false
				M.AC.extra = false
				for k in pairs(M.AC.flags) do M.AC.flags[k] = false end
				M.saveProfile()
				pcall(function()
					M.WindUI:Notify({Title="FPS 预设", Content="已应用：零痕迹 + gethui，启动速度不受影响", Duration=4})
				end)
			end
		})
		AcSection:Toggle({
			Title = "［全局保护］推荐开启",
			Desc = "任何功能生效时都自动：抢网络所有权 / 限速 / 清掉游戏挂你身上的标记",
			Default = (M.settings.guardOn == nil) and true or (M.settings.guardOn and true or false),
			Callback = function(v)
				M.settings.guardOn = v and true or false
				M.Guard.enabled = M.settings.guardOn
				if v then M.Guard.Start() else M.Guard.Stop() end
				M.saveProfile()
			end
		})
		M.makeNumberRow(AcSection, "移动速度上限", 1, 1000, tonumber(M.settings.guardWalk) or 300, 10, function(v)
			M.settings.guardWalk = v
			M.Guard.maxWalkSpeed = v
			M.saveProfile()
		end)
		M.makeNumberRow(AcSection, "飞行速度上限", 10, 2500, tonumber(M.settings.guardFly) or 2000, 10, function(v)
			M.settings.guardFly = v
			M.Guard.maxFlySpeed = v
			M.saveProfile()
		end)
		local AcAdv = BypassTab:Section({ Title = "高级防护开关", Icon = "settings", Opened = false })
		AcSection:Dropdown({
			Title = "防护强度",
			Desc = "一键选择，不用逐个开关",
			Values = { "标准（推荐）", "极简（少特征）", "全力（最强拦截）" },
			Value = "标准（推荐）",
			Callback = function(v)
				pcall(function()
					if v == "极简（少特征）" then
						M.AC.extra = false
						for k in pairs(M.AC.flags) do M.AC.flags[k] = false end
						M.settings.stealthGethui = true
						M.settings.safeMode = true
					elseif v == "全力（最强拦截）" then
						M.AC.extra = true
						for k in pairs(M.AC.flags) do M.AC.flags[k] = true end
						M.AC.Enable(true)
						M.AC.Refresh()
					else
						M.AC.extra = true
						for k in pairs(M.AC.flags) do M.AC.flags[k] = false end
						M.AC.flags.speedFix = true
						M.AC.flags.stripMarks = true
						M.AC.Enable(true)
						M.AC.Refresh()
					end
					M.saveProfile()
					M.WindUI:Notify({Title="防护强度", Content= "已切换：" .. tostring(v), Duration=3})
				end)
			end
		})
		AcAdv:Paragraph({ Title = "说明", Desc = "这里的开关按需开，一般保持默认即可" })
		AcAdv:Toggle({
			Title = "［零痕迹］推荐",
			Desc = "不 hook __namecall、不扫描/销毁别的脚本、不动 GUI 归属。关掉才会启用基础三项的主动行为",
			Default = M.AC.IsSafeMode(),
			Callback = function(v)
				M.settings.safeMode = (not v)
				M.saveProfile()
				if v then
					M.AC.enabled = true
				else
					M.AC.Enable(true)
				end
				pcall(function()
					M.WindUI:Notify({
						Title = "绕过反作弊",
						Content = v and "已切到零痕迹：只保留被动功能" or "已启用主动拦截（特征更明显）",
						Duration = 3,
					})
				end)
			end
		})
		AcAdv:Toggle({
			Title = "［扫描］关停检测脚本",
			Desc = "遍历整个 game，禁用名字含 anticheat/guard/detect/protect 的脚本",
			Default = M.settings.stealthScan and true or false,
			Callback = function(v)
				M.settings.stealthScan = v and true or false
				M.saveProfile()
				if v then pcall(M.AC.DisableLocalChecks) end
			end
		})
		AcAdv:Toggle({
			Title = "［总防回拉］速度+传送+所有权",
			Desc = "一键开启三项回拉保护，关掉则全部关闭",
			Default = (M.AC.flags.speedFix and M.AC.flags.teleportFix and M.AC.flags.keepOwner) and true or false,
			Callback = function(v) M.AC.SetMasterRubberband(v) end
		})
		AcAdv:Toggle({
			Title = "［终极］防拉回（飞行被拉回 / 半路暴毙）",
			Desc = "飞行期间不插手，只在落地移动被拉回时纠正（0.6 秒冷却）；非飞行掉血可抢救一次",
			Default = (M.settings.ultra == true),
			Callback = function(v)
				M.settings.ultra = v and true or false
				M.Ultra.enabled = v and true or false
				if v then M.Ultra.Start() else M.Ultra.Stop() end
				M.saveProfile()
			end
		})
		AcAdv:Paragraph({
			Title = "［终极］统计",
			Desc = "已纠正拉回 " .. tostring(M.Ultra.corrections or 0) .. " 次 · 掉血抢救 " .. tostring(M.Ultra.saves or 0) .. " 次"
		})
		AcAdv:Toggle({
			Title = "［锁血］不死（血量顶满 + 禁死亡状态）",
			Desc = "客户端结算伤害的游戏里完全锁死；纯服务器判定的游戏只能保本地视角。开启后本地血量显示为天文数字属正常",
			Default = (M.settings.godMode == true),
			Callback = function(v)
				M.settings.godMode = v and true or false
				M.God.enabled = v and true or false
				if v then M.God.Start() else M.God.Stop() end
				M.saveProfile()
				pcall(function()
					M.WindUI:Notify({Title="锁血", Content = v and "已开启（切角色后自动续上）" or "已关闭", Duration = 3})
				end)
			end
		})
		AcAdv:Paragraph({
			Title = "［刀战］统计",
			Desc = "已拦截踢人调用 " .. tostring(M.KickGuard.blocked or 0) .. " 次 · 清除 data 标记 " .. tostring(M.DataGuard.cleaned or 0) .. " 个"
		})
		AcAdv:Toggle({
			Title = "［额外］总开关（默认关）",
			Default = M.AC.extra,
			Callback = function(v) M.AC.SetExtra(v) end
		})
		local ExtraFlagList = {
			{ key = "speedProtect", title = "［速度］跳跃保护", desc = "被游戏改回就锁回去" },
			{ key = "speedFix", title = "［防回拉］速度", desc = "记住自己的移速/跳跃力，服务器改掉立刻写回" },
			{ key = "loopDisable", title = "［清理］反作弊脚本", desc = "每 2 秒重新扫描并禁用" },
			{ key = "hideGuis", title = "［隐身］悬浮窗", desc = "自建 GUI 全部收进 gethui" },
			{ key = "teleportFix", title = "［回拉］位置纠正", desc = "被服务器拉回时补回原位" },
			{ key = "stripMarks", title = "［标记］清理身上", desc = "销毁游戏挂在你角色上的高亮/标签" },
			{ key = "keepOwner", title = "［所有权］保持", desc = "每帧抢回角色物理控制权" },
			{ key = "muteTelemetry", title = "［遥测］屏蔽上报", desc = "拦截 log/stats/telemetry 类远程" },
			{ key = "antiKick", title = "［踢人］拦截远程", desc = "名字/参数里带 kick、ban 的远程直接丢弃" },
			{ key = "hideCharacter", title = "［名称］角色随机", desc = "把自己的角色模型改名，降低被脚本检索概率" },
		}
		for _, item in ipairs(ExtraFlagList) do
			AcAdv:Toggle({
				Title = item.title,
				Desc = item.desc,
				Default = M.AC.flags[item.key] and true or false,
				Callback = function(v) M.AC.SetFlag(item.key, v) end
			})
		end
		AcAdv:Button({
			Title = "［全开］额外绕过",
			Icon = "check",
			Callback = function()
				M.AC.SetAllExtra(true)
				pcall(function() M.WindUI:Notify({Title="绕过反作弊", Content="额外项已全部开启", Duration=2}) end)
			end
		})
		AcAdv:Button({
			Title = "［全关］额外绕过",
			Icon = "circle-x",
			Callback = function()
				M.AC.SetAllExtra(false)
				pcall(function() M.WindUI:Notify({Title="绕过反作弊", Content="额外项已全部关闭", Duration=2}) end)
			end
		})
		local AbSection = BypassTab:Section({ Title = "反作弊绕过（行为）", Icon = "shield-off", Opened = false })
		local AbList = {
			{ key = "adonis", title = "绕过阿多尼斯", desc = "禁用本地 Adonis 客户端脚本与界面" },
			{ key = "prankSpeed", title = "恶搞速度和跳跃", desc = "移速 120 / 跳跃 220（仅客户端）" },
			{ key = "spoofSpeed", title = "欺骗移动速度", desc = "WalkSpeed 保持默认值，用 CFrame 走额外位移" },
			{ key = "antiSeat", title = "抗坐", desc = "被强制坐下时自动站起" },
			{ key = "antiRagdoll", title = "反布偶", desc = "被布偶化/倒地时立刻恢复站立" },
			{ key = "fakeOwner", title = "假游戏所有者 ID", desc = "把本地 UserId 显示成游戏创建者（hook __index）" },
			{ key = "staffWatch", title = "员工和管理人员观察", desc = "检测到游戏所有者/管理员时通知" },
		}
		for _, item in ipairs(AbList) do
			AbSection:Toggle({
				Title = item.title,
				Desc = item.desc,
				Default = M.AB.IsOn(item.key),
				Callback = function(v) M.AB.SetFlag(item.key, v) end,
			})
		end
		AbSection:Toggle({
			Title = "删除反作弊脚本",
			Desc = "每 2 秒扫描并禁用名字含 anticheat/detect 的本地脚本",
			Default = M.AC.flags.loopDisable and true or false,
			Callback = function(v) M.AC.SetFlag("loopDisable", v) end,
		})
		AbSection:Toggle({
			Title = "屏蔽 Anticheat Logs",
			Desc = "拦截 log/stats/telemetry 类远程上报",
			Default = M.AC.flags.muteTelemetry and true or false,
			Callback = function(v) M.AC.SetFlag("muteTelemetry", v) end,
		})
		AbSection:Toggle({
			Title = "防踢",
			Desc = "名字/参数带 kick、ban 的远程直接丢弃",
			Default = M.AC.flags.antiKick and true or false,
			Callback = function(v) M.AC.SetFlag("antiKick", v) end,
		})
		AbSection:Toggle({
			Title = "反传送",
			Desc = "被服务器传送/拉回时补回原位",
			Default = M.AC.flags.teleportFix and true or false,
			Callback = function(v) M.AC.SetFlag("teleportFix", v) end,
		})
		AbSection:Toggle({
			Title = "上帝模式循环",
			Desc = "持续锁血（等同安全页锁血）",
			Default = M.settings.godMode == true,
			Callback = function(v)
				M.settings.godMode = v and true or false
				M.God.enabled = M.settings.godMode
				if v then M.God.Start() else M.God.Stop() end
				M.saveProfile()
			end,
		})
		task.wait()
		local DemonTab = M.mainWindow:Tab({
			Title = "恶魔😈",
			Icon = "flame",
			Locked = false
		})
		local DemonSection = DemonTab:Section({Title = "恶魔😈", Icon = "flame", Opened = true})
		DemonSection:Paragraph({
			Title = "恶魔模式",
			Desc = "把所有绕过项一次性拉满，并每 3 秒强制重新应用。效果最强，但特征也最明显，容易被判定。仅在其它方式都无效时使用。"
		})
		DemonSection:Toggle({
			Title = "关闭游戏保护（激进）",
			Desc = "关掉后：对方反作弊脚本会被直接销毁、不再还原数值、不再限制瞬移频率",
			Default = (M.GameGuard.enabled == false),
			Callback = function(v)
				M.settings.aggressive = v and true or false
				M.GameGuard.enabled = not v
				M.saveProfile()
				pcall(function()
					M.WindUI:Notify({
						Title = "恶魔😈",
						Content = v and "已关闭游戏保护：会直接销毁对方脚本" or "已恢复游戏保护：只禁用不销毁",
						Duration = 3,
					})
				end)
			end
		})
		DemonSection:Toggle({
			Title = "恶魔模式（全开 · 高检测风险）",
			Default = M.settings.demonMode and true or false,
			Callback = function(v) M.AC.SetDemon(v) end
		})
		DemonSection:Button({
			Title = "立即强制生效一次",
			Icon = "zap",
			Callback = function()
				for k in pairs(M.AC.flags) do M.AC.flags[k] = true end
				M.AC.extra = true
				M.AC.Enable(true)
				pcall(M.AC.DisableLocalChecks)
				M.AC.Refresh()
				pcall(function()
					M.WindUI:Notify({Title="恶魔😈", Content="已强制应用全部绕过项", Duration=3})
				end)
			end
		})
		DemonSection:Paragraph({
			Title = "影响他人",
			Desc = "目标沿用「通用 → 传送」里选中的玩家。多数游戏由服务器掌管物理，只有能抢到网络所有权时才真正生效。"
		})
		DemonSection:Button({
			Title = "甩飞目标",
			Icon = "wind",
			Callback = function()
				local ok, msg = M.Grief.fling()
				pcall(function() M.WindUI:Notify({Title="恶魔😈", Content=msg, Duration=3}) end)
			end
		})
		DemonSection:Button({
			Title = "冻结目标",
			Icon = "snowflake",
			Callback = function()
				local ok, msg = M.Grief.freeze()
				pcall(function() M.WindUI:Notify({Title="恶魔😈", Content=msg, Duration=3}) end)
			end
		})
		DemonSection:Button({
			Title = "解除冻结",
			Icon = "sun",
			Callback = function()
				M.Grief.unfreeze()
				pcall(function() M.WindUI:Notify({Title="恶魔😈", Content="已解除冻结", Duration=2}) end)
			end
		})
		DemonSection:Button({
			Title = "把目标拉到手边",
			Icon = "magnet",
			Callback = function()
				local ok, msg = M.Grief.pull()
				pcall(function() M.WindUI:Notify({Title="恶魔😈", Content=msg, Duration=3}) end)
			end
		})
		DemonSection:Button({
			Title = "隐藏 / 显示目标",
			Icon = "eye-closed",
			Callback = function()
				M.Grief._hidden = not M.Grief._hidden
				local ok, msg = M.Grief.vanish(M.Grief._hidden)
				pcall(function() M.WindUI:Notify({Title="恶魔😈", Content=msg, Duration=3}) end)
			end
		})
		DemonSection:Paragraph({
			Title = "当前统计",
			Desc = "拦截可疑远程：" .. tostring(M.AC.blocked) .. " 次"
		})
		M.Ext = M.Ext or {}
		M.Ext.version = "1.0"
		M.Ext.logs = {}
		M.Ext.logCap = 300
		M.Ext.white = M.Ext.white or {}
		M.Ext.friends = M.Ext.friends or {}
		M.Ext.cool = {}
		M.Ext.coolDefault = 350
		M.Ext.lastHealth = nil
		M.Ext.healthWarn = false
		M.Ext.sessionStart = os.clock()
		M.Ext.tickCount = 0
		M.Ext.presets = M.Ext.presets or {}
		M.Ext.selfCheckCache = nil
		M.Ext.uiScale = tonumber(M.settings.extUiScale) or 1
		function M.Ext.log(tag, msg)
			pcall(function()
				local line = string.format("[%s] %s  %s", os.date("%H:%M:%S"), tostring(tag), tostring(msg))
				table.insert(M.Ext.logs, 1, line)
				while #M.Ext.logs > M.Ext.logCap do
					table.remove(M.Ext.logs)
				end
			end)
		end
		function M.Ext.notify(title, content)
			pcall(function()
				M.WindUI:Notify({ Title = tostring(title), Content = tostring(content), Duration = 3 })
			end)
		end
		function M.Ext.clamp(v, min, max, def)
			local n = tonumber(v)
			if not n or n ~= n then
				return def or min
			end
			if n == math.huge then return max end
			if n == -math.huge then return min end
			if n < min then n = min end
			if n > max then n = max end
			return n
		end
		function M.Ext.coolOk(name, ms)
			local now = os.clock() * 1000
			local last = M.Ext.cool[name]
			local gap = tonumber(ms) or M.Ext.coolDefault
			if last and (now - last) < gap then
				return false
			end
			M.Ext.cool[name] = now
			return true
		end
		function M.Ext.isWhite(name)
			local n = tostring(name or "")
			for _, v in pairs(M.Ext.white) do
				if v == n then return true end
			end
			return false
		end
		function M.Ext.toggleWhite(name)
			local n = tostring(name or "")
			if n == "" then return false end
			if M.Ext.isWhite(n) then
				for i = #M.Ext.white, 1, -1 do
					if M.Ext.white[i] == n then table.remove(M.Ext.white, i) end
				end
				return false
			end
			table.insert(M.Ext.white, n)
			return true
		end
		function M.Ext.isFriend(player)
			if not player then return false end
			pcall(function()
				if M.Ext.friends[tostring(player.UserId)] then return end
			end)
			return M.Ext.friends[tostring(player.UserId)] == true
		end
		function M.Ext.selfCheck()
			local rows = {}
			local function add(name, ok, note)
				table.insert(rows, { name = name, ok = ok and true or false, note = note or "" })
			end
			add("WindUI 界面库", M.WindUI ~= nil, M.WindUI and "已就绪" or "未加载（走兼容面板）")
			add("PlayerGui", M.LocalPlayer ~= nil and M.LocalPlayer:FindFirstChildOfClass("PlayerGui") ~= nil, "界面父级")
			add("HttpService", type(M.HttpService) == "userdata", "JSON 编解码")
			add("反作弊模块", type(M.AC) == "table", "绕过反作弊")
			add("飞行模块", type(M.Ultra) == "table", "飞行 V1/V2")
			add("ESP 模块", type(M.ESP) == "table", "透视")
			add("配置保存", type(M.saveProfile) == "function", "自动存盘")
			add("文件写入", type(writefile) == "function", "日志/配置")
			add("剪贴板", type(setclipboard) == "function", "导出配置")
			M.Ext.selfCheckCache = rows
			return rows
		end
		function M.Ext.markBoot()
			pcall(function()
				if type(writefile) == "function" then
					writefile("AioveRunning.flag", tostring(os.time()))
				end
			end)
		end
		function M.Ext.clearBoot()
			pcall(function()
				if type(delfile) == "function" then
					delfile("AioveRunning.flag")
				end
			end)
		end
		function M.Ext.checkCrash()
			local left = nil
			pcall(function()
				if type(isfile) == "function" and isfile("AioveRunning.flag") then
					left = true
				end
			end)
			return left
		end
		function M.Ext.exportConfig()
			local ok, text = pcall(function()
				local snap = {
					settings = M.settings,
					esp = M.ESP,
					ext = { white = M.Ext.white, uiScale = M.Ext.uiScale },
				}
				return M.HttpService:JSONEncode(snap)
			end)
			if ok then return text end
			return ""
		end
		function M.Ext.importConfig(text)
			local ok, snap = pcall(function()
				return M.HttpService:JSONDecode(tostring(text or ""))
			end)
			if not ok or type(snap) ~= "table" then
				return false, "内容不是合法 JSON"
			end
			pcall(function()
				if type(snap.settings) == "table" then
					for k, v in pairs(snap.settings) do
						if type(v) ~= "table" then M.settings[k] = v end
					end
				end
				if type(snap.esp) == "table" and type(M.ESP) == "table" then
					for k, v in pairs(snap.esp) do
						if type(v) ~= "table" then M.ESP[k] = v end
					end
				end
				if type(snap.ext) == "table" then
					if type(snap.ext.white) == "table" then M.Ext.white = snap.ext.white end
					M.Ext.uiScale = M.Ext.clamp(snap.ext.uiScale, 0.6, 1.6, 1)
				end
				if type(M.saveProfile) == "function" then M.saveProfile() end
			end)
			return true
		end
		function M.Ext.safeMode()
			local done = {}
			pcall(function()
				if type(M.stopAntiFly) == "function" then M.stopAntiFly(); table.insert(done, "防回拉飞行") end
			end)
			pcall(function()
				if type(M.Ultra) == "table" and type(M.Ultra.Stop) == "function" then M.Ultra.Stop() end
			end)
			pcall(function()
				if type(M.God) == "table" and type(M.God.Stop) == "function" then M.God.Stop() end
			end)
			pcall(function()
				if type(M.AC) == "table" and type(M.AC.SetDemon) == "function" then M.AC.SetDemon(false) end
			end)
			pcall(function()
				if M.PlayerConfig then
					M.PlayerConfig.noclip = false
					M.PlayerConfig.flyAntiEnabled = false
				end
			end)
			pcall(function()
				local hum = M.LocalPlayer and M.LocalPlayer.Character and M.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end
			end)
			pcall(function()
				if type(M.saveProfile) == "function" then M.saveProfile() end
			end)
			return done
		end
		function M.Ext.placeKey()
			local ok, id = pcall(function() return tostring(game.PlaceId) end)
			if ok and id and id ~= "" then return id end
			return "unknown"
		end
		function M.Ext.savePreset()
			local key = M.Ext.placeKey()
			local ok, snap = pcall(function()
				local t = { settings = {} }
				for k, v in pairs(M.settings) do
					if type(v) ~= "table" then t.settings[k] = v end
				end
				return t
			end)
			if ok then
				M.Ext.presets[key] = snap
				M.Ext.notify("预设", "已保存当前配置到地图 " .. key)
			else
				M.Ext.notify("预设", "保存失败")
			end
		end
		function M.Ext.loadPreset()
			local key = M.Ext.placeKey()
			local snap = M.Ext.presets[key]
			if not snap then
				M.Ext.notify("预设", "地图 " .. key .. " 还没有保存过配置")
				return
			end
			pcall(function()
				if type(snap.settings) == "table" then
					for k, v in pairs(snap.settings) do
						if type(v) ~= "table" then M.settings[k] = v end
					end
				end
				if type(M.saveProfile) == "function" then M.saveProfile() end
			end)
			M.Ext.notify("预设", "已加载地图 " .. key .. " 的配置（部分项需重开面板生效）")
		end
		M.Ext.index = {
			{ key = "飞行", page = "通用 · 飞行与移动" },
			{ key = "飞车", page = "通用 · 飞车" },
			{ key = "穿墙", page = "通用 · 飞行与移动" },
			{ key = "传送", page = "通用 · 传送" },
			{ key = "标点", page = "通用 · 标点传送" },
			{ key = "玩家功能", page = "通用 · 玩家功能" },
			{ key = "网络", page = "通用 · 网络 / 服务器" },
			{ key = "透视", page = "FPS · 视觉" },
			{ key = "ESP", page = "FPS · 视觉" },
			{ key = "范围", page = "FPS · 范围" },
			{ key = "碰撞箱", page = "FPS · 攻击范围（碰撞箱）" },
			{ key = "帧率", page = "FPS · 帧率" },
			{ key = "锁血", page = "绕过反作弊" },
			{ key = "防踢", page = "绕过反作弊" },
			{ key = "数据防护", page = "绕过反作弊" },
			{ key = "恶魔", page = "恶魔😈" },
			{ key = "甩飞", page = "恶魔😈" },
			{ key = "冻结", page = "恶魔😈" },
			{ key = "配置", page = "信息 · 设置" },
			{ key = "公告", page = "信息" },
		}
		function M.Ext.search(word)
			local w = tostring(word or ""):lower()
			if w == "" then return "输入关键词" end
			local hit = {}
			for _, item in ipairs(M.Ext.index) do
				if string.find(string.lower(item.key), w, 1, true) then
					table.insert(hit, item.key .. " → " .. item.page)
				end
			end
			if #hit == 0 then return "没有匹配项" end
			return table.concat(hit, " ｜ ")
		end
		M.Ext.deps = {
			{ name = "飞行", need = "防回拉", check = function() return M.PlayerConfig and M.PlayerConfig.flyAntiEnabled end },
			{ name = "碰撞箱", need = "ESP 打开", check = function() return M.ESP and M.ESP.enabled end },
			{ name = "恶魔模式", need = "绕过反作弊", check = function() return M.AC ~= nil end },
		}
		function M.Ext.checkDeps()
			local miss = {}
			for _, d in ipairs(M.Ext.deps) do
				local ok = false
				pcall(function() ok = d.check() end)
				if not ok then table.insert(miss, d.name .. " 需要先开 " .. d.need) end
			end
			if #miss == 0 then return "全部前置已满足" end
			return table.concat(miss, " ｜ ")
		end
		function M.Ext.statsText()
			local sec = math.floor(os.clock() - M.Ext.sessionStart)
			local mm = math.floor(sec / 60)
			local ss = sec % 60
			local players = 0
			pcall(function() players = #M.Players:GetPlayers() end)
			return string.format("本次 %02d:%02d ｜ 在线 %d ｜ 日志 %d 条 ｜ 冷却拦截 %d 次",
				mm, ss, players, #M.Ext.logs, M.Ext.coolHits or 0)
		end
		task.spawn(function()
			while true do
				task.wait(1)
				M.Ext.tickCount = M.Ext.tickCount + 1
				pcall(function()
					local ch = M.LocalPlayer and M.LocalPlayer.Character
					local hum = ch and ch:FindFirstChildOfClass("Humanoid")
					if hum then
						local hp = hum.Health
						local last = M.Ext.lastHealth
						if last and hp < last - 10 and not M.Ext.healthWarn then
							M.Ext.healthWarn = true
							M.Ext.notify("血量告警", string.format("%d → %d", math.floor(last), math.floor(hp)))
							task.delay(3, function() M.Ext.healthWarn = false end)
						end
						M.Ext.lastHealth = hp
					end
				end)
				pcall(function()
					if M.Ext.track then
						M.Ext.trackBuf = M.Ext.trackBuf or {}
						for _, p in ipairs(M.Players:GetPlayers()) do
							if p ~= M.LocalPlayer and p.Character then
								local hrp = p.Character:FindFirstChild("HumanoidRootPart")
								if hrp then
									local pos = hrp.Position
									table.insert(M.Ext.trackBuf, string.format("%s %d,%d,%d", p.Name, math.floor(pos.X), math.floor(pos.Y), math.floor(pos.Z)))
									while #M.Ext.trackBuf > 400 do table.remove(M.Ext.trackBuf, 1) end
								end
							end
						end
					end
					if M.Ext.antiIdle and M.Ext.tickCount % 20 == 0 then
						if M.Ext.coolOk("idle", 15000) then
							local ch = M.LocalPlayer.Character
							local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
							if hrp then
								hrp.CFrame = hrp.CFrame * CFrame.new(math.random(-2, 2) * 0.05, 0, math.random(-2, 2) * 0.05)
							end
						end
					end
					if M.Ext.nearby and M.Ext.tickCount % 3 == 0 then
						local ch = M.LocalPlayer.Character
						local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
						if hrp then
							local n = 0
							for _, obj in ipairs(workspace:GetDescendants()) do
								if n >= 8 then break end
								if obj:IsA("Tool") then
									local handle = obj:FindFirstChild("Handle")
									if handle and (handle.Position - hrp.Position).Magnitude < 60 then
										M.Ext.log("附近", obj.Name)
										n = n + 1
									end
								end
							end
						end
					end
					if M.Ext.hitPredict and M.Ext.tickCount % 2 == 0 then
						local cam = workspace.CurrentCamera
						local target = M.SelectedPlayer or (M.findTeleportTarget and M.TeleportPlayerConfig and M.findTeleportTarget(M.TeleportPlayerConfig.targetName))
						if cam and target and target.Character then
							local hrp = target.Character:FindFirstChild("HumanoidRootPart")
							if hrp then
								local dist = (hrp.Position - cam.CFrame.Position).Magnitude
								local ping = 0
								pcall(function()
									ping = tonumber(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) or 0
								end)
								local lead = dist / 300 * (ping / 1000)
								if lead > 0.5 then
									M.Ext.log("预判", string.format("%s 距离 %.0f 建议提前 %.2f 秒", target.Name, dist, lead))
								end
							end
						end
					end
				end)
				if M.Ext.tickCount % 30 == 0 then
					M.Ext.log("tick", M.Ext.statsText())
				end
			end
		end)
		function M.buildExtTab(ExtTab)
			local EX = M.Ext
			local sec1 = ExtTab:Section({ Title = "快捷与安全", Icon = "shield", Opened = true })
			sec1:Paragraph({
				Title = "扩展包 v" .. EX.version,
				Desc = "全部为纯客户端功能，不新增逐帧循环，不影响帧率。"
			})
			sec1:Button({
				Title = "一键安全模式（拉回默认值）",
				Icon = "power",
				Callback = function()
					local done = EX.safeMode()
					EX.log("安全模式", "已执行")
					EX.notify("安全模式", "已恢复：" .. (#done > 0 and table.concat(done, "、") or "基础数值"))
				end
			})
			sec1:Button({
				Title = "运行启动自检",
				Icon = "activity",
				Callback = function()
					local rows = EX.selfCheck()
					local bad = 0
					for _, r in ipairs(rows) do if not r.ok then bad = bad + 1 end end
					EX.notify("自检", string.format("%d 项检查，%d 项异常", #rows, bad))
					for _, r in ipairs(rows) do
						EX.log("自检", r.name .. (r.ok and " ✓ " or " ✗ ") .. r.note)
					end
				end
			})
			sec1:Button({
				Title = "检查功能前置依赖",
				Icon = "link",
				Callback = function()
					EX.notify("依赖检查", EX.checkDeps())
				end
			})
			local sec2 = ExtTab:Section({ Title = "配置预设 / 导入导出", Icon = "save", Opened = false })
			sec2:Paragraph({
				Title = "当前地图",
				Desc = "PlaceId " .. EX.placeKey() .. "（每张地图可存一套独立配置）"
			})
			sec2:Button({
				Title = "保存本图预设",
				Icon = "bookmark",
				Callback = function() EX.savePreset() end
			})
			sec2:Button({
				Title = "加载本图预设",
				Icon = "download",
				Callback = function() EX.loadPreset() end
			})
			sec2:Button({
				Title = "导出配置到剪贴板",
				Icon = "copy",
				Callback = function()
					local text = EX.exportConfig()
					if text == "" then
						EX.notify("导出", "生成失败")
						return
					end
					if type(setclipboard) == "function" then
						pcall(function() setclipboard(text) end)
						EX.notify("导出", "已复制 " .. tostring(#text) .. " 字符")
					else
						EX.log("导出", text)
						EX.notify("导出", "无剪贴板，已写入日志")
					end
				end
			})
			sec2:Input({
				Title = "导入配置（粘贴 JSON 后回车）",
				Desc = "会覆盖同名设置项，导入后自动保存",
				Placeholder = '{"settings":{...}}',
				Value = "",
				Callback = function(text)
					local ok, err = EX.importConfig(text)
					EX.notify("导入", ok and "成功" or ("失败：" .. tostring(err)))
				end
			})
			local sec3 = ExtTab:Section({ Title = "搜索 / 日志 / 统计", Icon = "search", Opened = false })
			sec3:Input({
				Title = "功能搜索",
				Desc = "输入关键词，告诉你在哪个页面",
				Placeholder = "例如：飞行 / 碰撞箱 / 传送",
				Value = "",
				Callback = function(text)
					EX.notify("搜索", EX.search(text))
				end
			})
			sec3:Button({
				Title = "查看日志（最近 10 条）",
				Icon = "file-text",
				Callback = function()
					local n = math.min(10, #EX.logs)
					if n == 0 then
						EX.notify("日志", "还没有记录")
						return
					end
					for i = n, 1, -1 do
						EX.log("查看", EX.logs[i])
					end
					EX.notify("日志", "最新：" .. tostring(EX.logs[1]))
				end
			})
			sec3:Button({
				Title = "打印使用统计",
				Icon = "chart-bar",
				Callback = function()
					EX.notify("统计", EX.statsText())
					EX.log("统计", EX.statsText())
				end
			})
			sec3:Button({
				Title = "清空日志",
				Icon = "trash",
				Callback = function()
					EX.logs = {}
					EX.notify("日志", "已清空")
				end
			})
			local sec4 = ExtTab:Section({ Title = "ESP 白名单 / 好友", Icon = "users", Opened = false })
			sec4:Input({
				Title = "加入白名单（玩家名）",
				Desc = "白名单内玩家不会被 ESP 绘制 / 不会被恶魔页选中",
				Placeholder = "玩家显示名",
				Value = "",
				Callback = function(text)
					local n = tostring(text or ""):gsub("%s+$", "")
					if n == "" then return end
					local added = EX.toggleWhite(n)
					EX.notify("白名单", (added and "已加入 " or "已移出 ") .. n)
				end
			})
			sec4:Button({
				Title = "清空白名单",
				Icon = "circle-x",
				Callback = function()
					EX.white = {}
					EX.notify("白名单", "已清空")
				end
			})
			sec4:Button({
				Title = "把当前目标加为好友",
				Icon = "heart",
				Callback = function()
					local t = M.SelectedPlayer or (M.findTeleportTarget and M.TeleportPlayerConfig and M.findTeleportTarget(M.TeleportPlayerConfig.targetName))
					if not t and type(M.Target) == "function" then
						pcall(function() t = M.Target() end)
					end
					if not t then
						EX.notify("好友", "没有选中玩家")
						return
					end
					pcall(function()
						EX.friends[tostring(t.UserId)] = true
					end)
					EX.notify("好友", "已标记 " .. tostring(t.Name))
				end
			})
			sec4:Button({
				Title = "清空好友标记",
				Icon = "circle-x",
				Callback = function()
					EX.friends = {}
					EX.notify("好友", "已清空")
				end
			})
			local secB = ExtTab:Section({ Title = "进阶（默认关闭）", Icon = "circle-alert", Opened = false })
			secB:Paragraph({
				Title = "说明",
				Desc = "以下功能默认全部关闭，只有你手动打开才会运行。都加了冷却与限流，但涉及移动/远程的操作仍有被判定异常的可能，自行取舍。"
			})
			EX.points = EX.points or {}
			secB:Input({
				Title = "保存传送点（输入名字后回车）",
				Desc = "记录当前位置，之后可一键回去",
				Placeholder = "例如：出生点 / B点",
				Value = "",
				Callback = function(text)
					local n = tostring(text or ""):gsub("%s+$", "")
					if n == "" then return end
					pcall(function()
						local ch = M.LocalPlayer.Character
						if not ch then return end
						local hrp = ch:FindFirstChild("HumanoidRootPart")
						if not hrp then return end
						EX.points[n] = hrp.CFrame
						EX.notify("传送点", "已保存 " .. n)
					end)
				end
			})
			secB:Input({
				Title = "传送到传送点（输入名字）",
				Desc = "两次传送间隔至少 1.5 秒，避免连续瞬移被判定",
				Placeholder = "已保存的名字",
				Value = "",
				Callback = function(text)
					local n = tostring(text or ""):gsub("%s+$", "")
					local cf = EX.points[n]
					if not cf then
						EX.notify("传送点", "没有叫 " .. n .. " 的点")
						return
					end
					if not EX.coolOk("tp", 1500) then
						EX.coolHits = (EX.coolHits or 0) + 1
						EX.notify("传送点", "冷却中，稍等")
						return
					end
					pcall(function()
						local hrp = M.LocalPlayer.Character and M.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						if hrp then hrp.CFrame = cf end
					end)
					EX.notify("传送点", "已传送 " .. n)
				end
			})
			secB:Button({
				Title = "清空所有传送点",
				Icon = "trash",
				Callback = function()
					EX.points = {}
					EX.notify("传送点", "已清空")
				end
			})
			secB:Toggle({
				Title = "玩家轨迹记录",
				Desc = "每秒记录其他玩家位置，最多 400 条，仅本地内存",
				Default = false,
				Callback = function(v)
					EX.track = v and true or false
					EX.trackBuf = EX.trackBuf or {}
					EX.notify("轨迹", v and "开始记录" or "已停止")
				end
			})
			secB:Button({
				Title = "导出轨迹到日志",
				Icon = "file-text",
				Callback = function()
					local n = 0
					for _, row in ipairs(EX.trackBuf or {}) do
						EX.log("轨迹", row)
						n = n + 1
					end
					EX.notify("轨迹", "导出 " .. n .. " 条")
				end
			})
			secB:Input({
				Title = "观战（输入玩家名，留空取消）",
				Desc = "把镜头锁到目标身上；取消时恢复自己的角色",
				Placeholder = "玩家显示名",
				Value = "",
				Callback = function(text)
					local n = tostring(text or ""):gsub("%s+$", "")
					pcall(function()
						local cam = workspace.CurrentCamera
						if n == "" then
							if M.LocalPlayer.Character then cam.CameraSubject = M.LocalPlayer.Character:FindFirstChildOfClass("Humanoid") end
							EX.notify("观战", "已取消")
							return
						end
						for _, p in ipairs(M.Players:GetPlayers()) do
							if p.Name == n or p.DisplayName == n then
								local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
								if hum then
									cam.CameraSubject = hum
									EX.notify("观战", "锁定 " .. p.Name)
									return
								end
							end
						end
						EX.notify("观战", "找不到该玩家")
					end)
				end
			})
			secB:Toggle({
				Title = "反挂机微动",
				Desc = "每 20 秒做一次极小幅度位移抖动，避免长时间静止被踢",
				Default = false,
				Callback = function(v)
					EX.antiIdle = v and true or false
					EX.notify("反挂机", v and "已开启（20 秒一次）" or "已关闭")
				end
			})
			secB:Toggle({
				Title = "命中预测提示",
				Desc = "只计算并提示预判落点，不自动开火",
				Default = false,
				Callback = function(v)
					EX.hitPredict = v and true or false
					EX.notify("命中预测", v and "已开启" or "已关闭")
				end
			})
			secB:Toggle({
				Title = "远程监听日志",
				Desc = "记录游戏发给你的 Remote 名称与频率，只读不改；每秒最多 20 条",
				Default = false,
				Callback = function(v)
					EX.remoteLog = v and true or false
					if v then
						EX.installRemoteLog()
					end
					EX.notify("远程监听", v and "已开启" or "已关闭")
				end
			})
			secB:Toggle({
				Title = "附近物品提示",
				Desc = "每 3 秒列出周边 60 格内的 Tool/模型，不自动拾取",
				Default = false,
				Callback = function(v)
					EX.nearby = v and true or false
					EX.notify("附近物品", v and "已开启" or "已关闭")
				end
			})
			secB:Toggle({
				Title = "截图/录屏检测告警",
				Desc = "只检测游戏是否在尝试截图，弹提示；不做任何反制",
				Default = false,
				Callback = function(v)
					EX.shotWarn = v and true or false
					EX.notify("截图告警", v and "已开启" or "已关闭")
				end
			})
			secB:Paragraph({
				Title = "统计",
				Desc = "冷却拦截：" .. tostring(EX.coolHits or 0) .. " 次 ｜ 轨迹缓冲：" .. tostring(#(EX.trackBuf or {})) .. " 条"
			})
			function M.Ext.installRemoteLog()
				if M.Ext.remoteInstalled then return end
				M.Ext.remoteInstalled = true
				M.Ext.remoteCount = 0
				M.Ext.remoteWindow = 0
				pcall(function()
					for _, obj in ipairs(M.ReplicatedStorage:GetDescendants()) do
						if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
							local name = obj.Name
							if obj:IsA("RemoteEvent") then
								pcall(function()
									obj.OnClientEvent:Connect(function()
										if not M.Ext.remoteLog then return end
										local now = math.floor(os.clock())
										if now ~= M.Ext.remoteWindow then
											M.Ext.remoteWindow = now
											M.Ext.remoteCount = 0
										end
										M.Ext.remoteCount = M.Ext.remoteCount + 1
										if M.Ext.remoteCount <= 20 then
											M.Ext.log("远程", name)
										end
									end)
								end)
							end
						end
					end
				end)
			end
			EX.log("扩展包", "已加载 v" .. EX.version)
			if EX.checkCrash() then
				EX.notify("恢复", "上次未正常退出，建议先跑一次自检")
			end
		end
		pcall(function()
			local okTab, extTab = pcall(function()
				return M.mainWindow:Tab({
					Title = "扩展",
					Icon = "sparkles",
					Locked = false
				})
			end)
			if okTab and extTab then
				M.ExtTabRef = extTab
				M.buildExtTab(extTab)
			else
				M.Ext.log("扩展包", "扩展页创建失败，已跳过（不影响其它页）")
			end
		end)
		local ExecuteSection = ExecuteTab:Section({Title = "独立脚本", Icon = "play", Opened = true})
		local function addExternalScript(parent, displayName, code)
			local source = tostring(code)
			parent:Button({
				Title = displayName .. " · 执行",
				Icon = "play",
				Callback = function()
					local fn, compileErr = loadstring(source)
					if type(fn) ~= "function" then
						pcall(function() M.WindUI:Notify({Title="执行失败", Content=displayName .. "：" .. tostring(compileErr), Duration=4}) end)
						return
					end
					local ok, err = pcall(fn)
					pcall(function() M.WindUI:Notify({Title=displayName, Content=ok and "独立脚本已执行" or ("执行失败：" .. tostring(err)), Duration=3}) end)
				end
			})
		end
		ExecuteSection:Button({
			Title = "扫描 Delta 本地脚本",
			Desc = "列出 /sdcard/Delta/Scripts 里的脚本，点一个执行一个",
			Icon = "folder",
			Callback = function()
				if type(listfiles) ~= "function" then
					pcall(function() M.WindUI:Notify({Title="本地脚本", Content="执行器不支持 listfiles", Duration=3}) end)
					return
				end
				local dirs = { "/sdcard/Delta/Scripts", "/sdcard/Delta/scripts", "/storage/emulated/0/Delta/Scripts" }
				local files, dir = nil, nil
				for _, d in ipairs(dirs) do
					local ok, list = pcall(listfiles, d)
					if ok and type(list) == "table" and #list > 0 then files, dir = list, d break end
				end
				if not files then
					pcall(function() M.WindUI:Notify({Title="本地脚本", Content="没找到 Delta 脚本目录", Duration=3}) end)
					return
				end
				local n = 0
				for _, path in ipairs(files) do
					if type(path) == "string" and path:lower():match("%.lua$") then
						local name = path:match("([^/]+)%.lua$") or "未知"
						n = n + 1
						ExecuteSection:Button({
							Title = "本地：" .. name,
							Icon = "file-code",
							Callback = function()
								local ok, code = pcall(readfile, path)
								if not ok or type(code) ~= "string" then
									pcall(function() M.WindUI:Notify({Title="读取失败", Content=name, Duration=3}) end)
									return
								end
								local fn, err = loadstring(code, name)
								if not fn then
									pcall(function() M.WindUI:Notify({Title="编译失败", Content=name .. "：" .. tostring(err), Duration=4}) end)
									return
								end
								local ok2, err2 = pcall(fn)
								pcall(function() M.WindUI:Notify({Title=name, Content=ok2 and "已执行" or ("运行出错：" .. tostring(err2)), Duration=4}) end)
							end
						})
					end
				end
				pcall(function() M.WindUI:Notify({Title="本地脚本", Content="已加入 " .. n .. " 个", Duration=4}) end)
			end
		})
		addExternalScript(ExecuteSection, "夜脚本", [[loadstring(game:HttpGet("https://raw.githubusercontent.com/ylt410/roblox-Script/refs/heads/main/yejiaoben"))()]])
		addExternalScript(ExecuteSection, "Bs脚本", [[BS="\104\116\116\112\115\58\47\47\103\105\116\101\101\46\99\111\109\47\66\83\95\115\99\114\105\112\116\47\115\99\114\105\112\116\47\114\97\119\47\109\97\115\116\101\114\47\66\83\95\83\99\114\105\112\116\46\76\117\97\117"
	loadstring(game:HttpGet(BS))()]])
		addExternalScript(ExecuteSection, "Bs黑洞中心", [[loadstring(utf8.char((function() return table.unpack({108,111,97,100,115,116,114,105,110,103,40,103,97,109,101,58,72,116,116,112,71,101,116,40,34,104,116,116,112,115,58,47,47,114,97,119,46,103,105,116,104,117,115,101,114,99,111,110,116,101,110,116,46,99,111,109,47,67,104,105,110,97,81,89,47,45,47,109,97,105,110,47,37,69,54,37,56,51,37,56,53,37,69,52,37,66,65,37,57,49,34,41,41,40,41})end)()))() ]])
		addExternalScript(ExecuteSection, "roblox沙脚本", [[loadstring(game:HttpGet("https://raw.githubusercontent.com/114514lzkill/ShaHUB/refs/heads/main/ShaHUB"))()]])
		addExternalScript(ExecuteSection, "［开采一座山］", [[loadstring(game:HttpGet("https://gist.githubusercontent.com/2RanmaChan2/d85484e7ff26eadee63e20f9069d8581/raw/16e477562ae8918a8471b7dcf23700f048d045c9/Mine%2520a%2520Mountain%2520by%2520DonnieAzoff"))()]])
		addExternalScript(ExecuteSection, "自瞄", [[loadstring(game:HttpGet("https://raw.githubusercontent.com/kongbaNB/9178/refs/heads/main/自瞄"))()]])
		addExternalScript(ExecuteSection, "［XC脚本］", [[loadstring(game:HttpGet("\104\116\116\112\115\58\47\47\112\97\115\116\101\98\105\110\46\99\111\109\47\114\97\119\47\103\101\109\120\72\119\65\49"))()]])
		addExternalScript(ExecuteSection, "Tx翻译（下面的全段都要复制）", [[TX = "TX Script"
	Script = "全自动翻译"
	loadstring(game:HttpGet("https://raw.githubusercontent.com/JsYb666/Item/refs/heads/main/Auto-language"))()]])
		addExternalScript(ExecuteSection, "［Vape］", [[loadstring(game:HttpGet("https://raw.githubusercontent.com/VapeVoidware/VWRewrite/main/NewMainScript.lua", true))()]])
		addExternalScript(ExecuteSection, "［LSH］", [[loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-LuaSploit-Script-Hub-48779"))()]])
		addExternalScript(ExecuteSection, "［皮脚本］", [[loadstring(game:HttpGet("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/QQ1002100032-Roblox-Pi-script.lua"))()]])
		addExternalScript(ExecuteSection, "黑白脚本", [[loadstring(game:HttpGet('https://raw.githubusercontent.com/tfcygvunbind/Apple/main/黑白脚本加载器'))()]])
	    addExternalScript(ExecuteSection, "沙脚本",[[loadstring(game:HttpGet("https://raw.githubusercontent.com/114514lzkill/ShaHUB/refs/heads/main/ShaHUB"))()]])
		pcall(function() M.mainWindow:SelectTab(1) end)
		M.mainWindow:OnClose(function()
			M.isWindowOpen = false
		end)
			task.wait()
			local ExtraTab = M.ExtTabRef or M.mainWindow:Tab({Title = "扩展", Icon = "plus", Locked = false})
			pcall(function()
				task.wait()
				local MaintTab = M.mainWindow:Tab({ Title = "启动与修复", Icon = "wrench", Locked = false })
				local Maint = MaintTab:Section({ Title = "启动与修复", Icon = "wrench", Opened = true })
	Maint:Button({
		Title = "立即保存配置",
		Desc = "只保存 UI 设置（主题/背景/缩放/字体等）；功能开关不再记忆",
		Icon = "save",
		Callback = function()
			M.saveProfile()
			pcall(function()
				M.WindUI:Notify({
					Title = "配置",
					Content = "已保存到：" .. tostring(M.profilePath or "执行器工作目录（/sdcard 不可写）"),
					Duration = 4,
				})
			end)
		end
	})
	Maint:Button({
		Title = "一键全部关闭",
		Desc = "飞行/加速/穿墙/ESP/NPC透视/锁血 全部归零",
		Icon = "power",
		Callback = function() M.allOff() end
	})
	Maint:Button({
		Title = "重建界面",
		Desc = "某个页面空白/加载一半时点这个，重新构建一次",
		Icon = "refresh-cw",
		Callback = function()
			pcall(function()
				if M.mainWindow then M.mainWindow:Destroy() end
				M.mainWindow = nil
				if M.WindUI then M.createMainWindow() end
			end)
		end
	})
	Maint:Button({
		Title = "修复页面滚动",
		Desc = "页面划不动时点一下（重算所有滚动区）",
		Icon = "move-vertical",
		Callback = function()
			local n = M.fixScroll()
			pcall(function() M.WindUI:Notify({Title="滚动", Content="已重算 " .. tostring(n) .. " 个滚动区", Duration=3}) end)
		end
	})
	Maint:Button({
		Title = "重置窗口位置",
		Icon = "refresh-cw",
		Callback = function()
			resetWindowPosition()
			pcall(function() M.WindUI:Notify({Title="窗口", Content="已回到屏幕中央", Duration=2}) end)
		end
	})
	Maint:Button({
		Title = "打开救援面板",
		Desc = "WindUI 界面之外的内置面板，功能一样能用（救援模式用）",
		Icon = "box",
		Callback = function()
			pcall(function()
				if M.createFallbackUI and M.settings and M.settings.autoRescue == true then M.createFallbackUI() end
			end)
		end
	})
	Maint:Button({
		Title = "关闭救援面板",
		Icon = "circle-x",
		Callback = function()
			pcall(function()
				if M.fallbackGui then M.fallbackGui:Destroy(); M.fallbackGui = nil end
			end)
		end
	})
	Maint:Button({
		Title = "关闭所有悬浮窗",
		Desc = "血量 / 右上角功能与名称 / 左下角账号卡 全部隐藏，主界面不受影响",
		Icon = "eye-closed",
		Callback = function()
			M.hideAllHud()
			pcall(function() M.WindUI:Notify({Title="界面", Content="悬浮窗已隐藏，点「恢复悬浮窗」再显示", Duration=3}) end)
		end
	})
	Maint:Button({
		Title = "恢复悬浮窗",
		Icon = "eye",
		Callback = function() M.showAllHud() end
	})
	Maint:Button({
		Title = "查看更新日志",
		Desc = "最近 30 条版本公告",
		Icon = "history",
		Callback = function()
			local lines = {}
			for i = 1, math.min(30, #announcements) do
				local a = announcements[i]
				table.insert(lines, tostring(a.Time or "") .. "  " .. tostring(a.Title or "") .. " — " .. tostring(a.Desc or ""))
			end
			M.showLogViewer("更新日志", table.concat(lines, "\n"))
		end
	})
		Maint:Button({
			Title = "一键恢复所有改动",
			Desc = "重力 / FOV / 透明 / 大小 / 相机 / 第一人称 全部还原",
			Icon = "settings",
			Callback = function()
				pcall(function()
					workspace.Gravity = M.__gravityBase or 196.2
					local cam = workspace.CurrentCamera
					if cam then cam.FieldOfView = 70 end
					M.LocalPlayer.CameraMode = Enum.CameraMode.Classic
					local ch = M.LocalPlayer.Character
					if ch then
						if ch.ScaleTo then ch:ScaleTo(1) end
						for _, p in ipairs(ch:GetChildren()) do
							if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end
						end
						local hum = ch:FindFirstChildOfClass("Humanoid")
						if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end
					end
				end)
				M.settings.autoRun = false
				M.settings.autoStand = false
				M.settings.autoGrab = false
				M.settings.firstPerson = false
				M.settings.forceThirdPerson = false
				if M.stopForceThirdPerson then pcall(M.stopForceThirdPerson) end
				M.settings.selfTransparency = 0
				M.settings.gravityScale = 1
				M.settings.scaleValue = 1
				M.saveProfile()
				pcall(function()
					M.WindUI:Notify({Title = "恢复", Content = "所有改动已还原", Duration = 3})
				end)
			end
		})
			Maint:Button({
				Title = "测试背景（排查用）",
				Icon = "circle-alert",
				Callback = function()
					local idx = tonumber(M.settings.bgIndex) or 1
					local info = M.bgDebug and M.bgDebug(idx) or "无调试函数"
					M.applyBg(idx)
					pcall(function()
						M.WindUI:Notify({Title = "背景调试", Content = info, Duration = 8})
					end)
				end
			})
	Maint:Input({
		Title = "错误上报地址",
		Desc = "救援触发时把错误包 POST 到这里；留空只写本地 AioveError.log",
		Placeholder = "https://formsubmit.co/ajax/你的邮箱",
		Value = tostring(M.settings.errorReportURL or ""),
		Callback = function(text)
			M.settings.errorReportURL = tostring(text or ""):gsub("%s+$", "")
			M.saveProfile()
			pcall(function()
				M.WindUI:Notify({ Title = "上报地址", Content = (#M.settings.errorReportURL > 8) and "已保存" or "已清空", Duration = 2 })
			end)
		end
	})
	Maint:Button({
		Title = "发送一次测试错误包",
		Desc = "验证上报地址是否可用",
		Icon = "send",
		Callback = function()
			local pkg = M.rescueReport and M.rescueReport("测试错误包 test")
			pcall(function()
				M.WindUI:Notify({ Title = "测试", Content = pkg and "已生成并尝试发送" or "生成失败", Duration = 3 })
			end)
		end
	})
	Maint:Slider({
		Title = "通知停留时长（秒）",
		Value = { Min = 2, Max = 10, Default = tonumber(M.settings.notifyDur) or 4 },
		Step = 1,
		Callback = function(v) M.settings.notifyDur = v; M.saveProfile() end
	})

			end)
			pcall(function()
				task.wait()
				local SafeTab = M.mainWindow:Tab({ Title = "安全与风险", Icon = "shield", Locked = false })
				local SafeSec = SafeTab:Section({ Title = "安全与风险", Icon = "shield", Opened = true })
	SafeSec:Toggle({
		Title = "低风险模式",
		Desc = "严格反作弊的图（如喂养黑洞）开了它就只留透视，别用飞行/传送/自瞄",
		Default = (M.settings and M.settings.lowRisk) and true or false,
		Callback = function(v) pcall(M.applyLowRisk, v) end
	})
		SafeSec:Toggle({
			Title = "隐藏他人标签",
			Desc = "把别的玩家头顶的「标签/名字」牌清掉（游戏会重建，所以每秒扫一次）",
			Default = false,
			Callback = function(v)
				if v then M.hideTagsStart() else M.hideTagsStop() end
			end
		})
		SafeSec:Toggle({
			Title = "［GUI］放进 gethui",
			Desc = "面板不再出现在 PlayerGui，降低被遍历发现概率",
			Default = M.settings.stealthGethui and true or false,
			Callback = function(v)
				M.settings.stealthGethui = v and true or false
				M.saveProfile()
				if M.createFallbackUI then
					if M.fallbackGui then pcall(function() M.fallbackGui:Destroy() end); M.fallbackGui = nil end
					M.createFallbackUI()
				end
			end
		})
		SafeSec:Toggle({
			Title = "［隐身］延迟出界面",
			Desc = "执行后先不出任何 UI，等到设定时间再显示，避开刚注入就被扫",
			Default = M.settings.stealthStart and true or false,
			Callback = function(v)
				M.settings.stealthStart = v and true or false
				if v and not (tonumber(M.settings.stealthDelay) or 0) > 0 then
					M.settings.stealthDelay = 5
				end
				M.saveProfile()
			end
		})
		SafeSec:Slider({
			Title = "［隐身］延迟秒数",
			Value = {Min = 0, Max = 60, Default = math.clamp(tonumber(M.settings.stealthDelay) or 0, 0, 60)},
			Step = 1,
			Callback = function(v)
				M.settings.stealthDelay = math.clamp(tonumber(v) or 0, 0, 60)
				M.saveProfile()
			end
		})
		SafeSec:Toggle({
			Title = "只允许被动功能（安全模式）",
			Desc = "打开后强制关闭 飞行/加速/穿墙/自动交互 等主动功能",
			Default = M.settings.passiveOnly and true or false,
			Callback = function(v)
				M.settings.passiveOnly = v and true or false
				if v then
					M.PlayerConfig.flyEnabled = false
					M.PlayerConfig.walkEnabled = false
					M.PlayerConfig.noclip = false
					M.settings.autoRun = false
					M.settings.autoGrab = false
					if M.stopAntiFly then pcall(M.stopAntiFly) end
				end
				M.saveProfile()
			end
		})
	SafeSec:Toggle({
		Title = "允许 hook 类功能（高风险）",
		Desc = "静默自瞄需要改写 metatable；这类操作正是 Byfron 检测的重点，默认禁止",
		Default = (M.settings and M.settings.blockHooks == false),
		Callback = function(v)
			M.settings.blockHooks = not v
			M.settings.allowHooks = v and true or false
			pcall(M.saveProfile)
			pcall(function()
				M.WindUI:Notify({
					Title = "hook 类功能",
					Content = v and "已允许（自己承担风险）" or "已禁止（推荐）",
					Duration = 4,
				})
			end)
		end
	})

			end)
			pcall(function()
				task.wait()
				local ToolTab = M.mainWindow:Tab({Title = "工具", Icon = "wrench", Locked = false})
				local TS = ToolTab:Section({Title = "实用工具", Icon = "wrench", Opened = true})
				TS:Toggle({
					Title = "低画质模式",
					Desc = "所有部件改塑料材质并关阴影，帧数明显提升",
					Default = M.Quality and M.Quality.off or false,
					Callback = function(v) pcall(M.lowQuality, v) end
				})
				TS:Toggle({
					Title = "自动点击（按文字）",
					Desc = "界面上出现包含指定文字的按钮就自动点它，比如 +20 / 领取 / 投喂",
					Default = false,
					Callback = function(v)
						if v then
							if #(M.AutoTap.patterns or {}) == 0 then M.autoTapSetText("+20,领取,投喂,CLAIM") end
							M.autoTapStart()
							pcall(function() M.WindUI:Notify({Title="自动点击", Content="已开始匹配：" .. table.concat(M.AutoTap.patterns, " / "), Duration=4}) end)
						else
							M.autoTapStop()
						end
					end
				})
				TS:Input({
					Title = "自动点击关键词",
					Desc = "多个用逗号分隔",
					Placeholder = "+20,领取,投喂",
					Value = "",
					Callback = function(txt)
						M.autoTapSetText(txt)
						pcall(function() M.WindUI:Notify({Title="自动点击", Content="关键词：" .. table.concat(M.AutoTap.patterns, " / "), Duration=3}) end)
					end
				})
				TS:Button({
					Title = "导出游戏脚本",
					Desc = "把地图里的 LocalScript/ModuleScript 源码写到 AioveDump 文件夹",
					Icon = "download",
					Callback = function()
						local n, fail = M.dumpGameScripts()
						pcall(function()
							M.WindUI:Notify({Title = "导出", Content = "成功 " .. n .. " 个，跳过 " .. fail .. " 个（受保护）", Duration = 5})
						end)
					end
				})
		TS:Toggle({
			Title = "自动交互附近物品",
			Desc = "自动触发 25 格内的交互提示（拾取/开门/采集）",
			Default = M.settings.autoGrab and true or false,
			Callback = function(v)
				M.settings.autoGrab = v and true or false
				if v and not M.__grabConn then
					M.__grabConn = task.spawn(function()
						while M.settings.autoGrab do
							task.wait(0.8)
							pcall(function()
								local _, _, root = M.GetCharacter(M.LocalPlayer)
								if not root then return end
								for _, d in ipairs(workspace:GetDescendants()) do
									if d:IsA("ProximityPrompt") and d.Enabled then
										local pos = M.getPromptPosition(d)
										if pos and (pos - root.Position).Magnitude <= 25 then
											M.firePrompt(d)
										end
									end
								end
							end)
						end
					end)
				end
				M.saveProfile()
			end
		})
	local Interact = ToolTab:Section({Title = "一键互动", Icon = "hand", Opened = false})
	Interact:Button({
		Title = "触发附近所有交互",
		Icon = "zap",
		Callback = function()
			local _, _, root = M.GetCharacter(M.LocalPlayer)
			if not root then return end
			local n = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled then
					local pos = M.getPromptPosition(d)
					if pos and (pos - root.Position).Magnitude <= 30 then
						M.firePrompt(d)
						n = n + 1
					end
				elseif d:IsA("ClickDetector") then
					local part = d.Parent
					local pos = part and part:IsA("BasePart") and part.Position
					if pos and (pos - root.Position).Magnitude <= 30 then
						pcall(function() fireclickdetector(d) end)
						n = n + 1
					end
				end
			end
			pcall(function() M.WindUI:Notify({Title="互动", Content="触发了 "..n.." 个", Duration=3}) end)
		end
	})
		local PlayerTools = ToolTab:Section({Title = "玩家功能", Icon = "user", Opened = false})
		PlayerTools:Button({
		Title = "甩人 (加载外部全部甩飞)",
		Icon = "download",
		Callback = function()
			pcall(function()
				M.WindUI:Notify({Title="甩人", Content="正在加载外部脚本...", Duration=2})
			end)
			task.spawn(function()
				local ok, err = pcall(function()
					local code = game:HttpGet("https://pastebin.com/raw/zqyDSUWX")
					local func = loadstring(code)
					if func then func() else error("编译失败") end
				end)
				if not ok then
					pcall(function()
						M.WindUI:Notify({Title="加载失败", Content="无法获取或执行外部甩人脚本", Duration=3})
					end)
				end
			end)
		end
})
		local GetSection = ToolTab:Section({Title = "获取", Icon = "package", Opened = false})
		GetSection:Button({
			Title = "复制道具",
			Icon = "copy",
			Callback = function()
				local ok, msg = cloneNearestVisibleToolLocal(); notifyGeneral(msg)
			end
		})
		GetSection:Button({
			Title = "复制自己的道具（本地）",
			Icon = "copy",
			Callback = function()
				local ok, msg = cloneOwnToolLocal(); notifyGeneral(msg)
			end
		})
		GetSection:Button({
			Title = "复制附近可见道具（本地）",
			Icon = "copy",
			Callback = function()
				local ok, msg = cloneNearestVisibleToolLocal(); notifyGeneral(msg)
			end
		})
		GetSection:Button({
			Title = "复制他人可见道具",
			Icon = "copy",
			Callback = function()
				local ok, msg = cloneNearestVisibleToolLocal(); notifyGeneral(msg)
			end
		})
		GetSection:Button({
			Title = "删除本地区块 · 选择位置",
			Icon = "mouse-pointer-2",
			Callback = function()
				startLocalBlockSelection()
				notifyGeneral("请点击要删除的本地区块/对象")
			end
		})
		GetSection:Button({
			Title = "取消删除选择",
			Icon = "circle-x",
			Callback = function()
				stopLocalBlockSelection(); notifyGeneral("已取消选择")
			end
		})
		GetSection:Button({
			Title = "恢复本地区块",
			Icon = "undo-2",
			Callback = function()
				stopLocalBlockSelection()
				local count = restoreLocalBlocks()
				notifyGeneral("已恢复 " .. tostring(count) .. " 个本地对象")
			end
		})
		GetSection:Paragraph({
			Title = "说明",
			Desc = "复制、删除和恢复均为客户端本地操作，不修改服务器库存，也不删除服务器地图数据。"
		})
		local ServerTools = ToolTab:Section({Title = "网络 / 服务器", Icon = "server", Opened = true})
		ServerTools:Paragraph({Title = "说明", Desc = "部分功能依赖游戏自身的服务器权限；客户端功能无法保证绕过服务器校验。"})
		ServerTools:Button({Title = "重新加入当前服务器", Icon = "refresh-cw", Callback = function() pcall(function() M.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, M.LocalPlayer) end) end})
		ServerTools:Button({Title = "重新加入游戏", Icon = "rotate-ccw", Callback = function() pcall(function() M.TeleportService:Teleport(game.PlaceId, M.LocalPlayer) end) end})
		ServerTools:Paragraph({
			Title = "服务器信息",
			Desc = "点下面按钮刷新当前服务器玩家与延迟"
		})
		ServerTools:Button({
			Title = "刷新玩家列表",
			Icon = "users",
			Callback = function()
				local lines = {}
				for _, pl in ipairs(M.Players:GetPlayers()) do
					local ping = "?"
					pcall(function()
						ping = tostring(math.floor(pl:GetNetworkPing() * 1000)) .. "ms"
					end)
					table.insert(lines, pl.Name .. " · " .. ping)
				end
				pcall(function()
					M.WindUI:Notify({
						Title = "服务器（" .. #lines .. " 人）",
						Content = table.concat(lines, "\n"),
						Duration = 6,
					})
				end)
			end
		})
		ServerTools:Paragraph({
			Title = "延迟提示",
			Desc = "PING 超过 180ms 时建议降低速度/关闭 ESP，否则容易被服务器判定异常"
		})

			end)
			pcall(function()
				task.wait()
				local LogTab = M.mainWindow:Tab({Title = "日志", Icon = "file-text", Locked = false})
				local LogSec = LogTab:Section({Title = "错误与启动日志", Icon = "file-text", Opened = true})
				LogSec:Paragraph({Title = "说明", Desc = "这里只读本地文件，不会上传任何数据"})
				LogSec:Button({
					Title = "查看错误日志",
					Desc = "AioveError.log（脚本报错原文）",
					Icon = "alert-triangle",
					Callback = function()
						pcall(function()
							local txt = M.readLog("AioveError.log", 1000)
							M.showLogViewer("AioveError.log", txt)
						end)
					end
				})
				LogSec:Button({
					Title = "查看详细日志",
					Desc = "开关操作/功能启停记录（AioveDetail.log），可上下滑动",
					Icon = "scroll-text",
					Callback = function()
						pcall(function()
							local txt = M.readLog(M.DETAIL_LOG, 3000)
							M.showLogViewer("详细日志", txt)
						end)
					end
				})
				LogSec:Button({
					Title = "查看启动日志",
					Desc = "AioveBoot.log（各阶段耗时/失败原因）",
					Icon = "list",
					Callback = function()
						pcall(function()
							local txt = M.readLog("AioveBoot.log", 1000)
							M.showLogViewer("AioveBoot.log", txt)
						end)
					end
				})
				LogSec:Button({
					Title = "清空错误日志",
					Desc = "清掉旧的报错，重新开始记录",
					Icon = "trash-2",
					Callback = function()
						pcall(function()
							if type(writefile) == "function" then writefile("AioveError.log", "") end
							M.__errSeen = {}
							M.WindUI:Notify({Title = "日志", Content = "已清空 AioveError.log", Duration = 3})
						end)
					end
				})
			end)

	task.wait()
	local StartTab = M.mainWindow:Tab({Title = "启动", Icon = "play", Locked = false})
	M.StartTab = StartTab
	local StartSection = StartTab:Section({Title = "启动设置", Icon = "play", Opened = true})
	StartSection:Toggle({
		Title = "启动时询问（正常/安全模式）",
		Desc = "开启后每次启动先弹模式选择页；默认关闭，直接进入正常加载，启动更快",
		Default = (M.settings.askMode == true),
		Callback = function(v)
			M.settings.askMode = v and true or false
			M.saveProfile()
			pcall(function() if M.saveSettings then M.saveSettings() end end)
		end
	})
	StartSection:Toggle({
		Title = "启动时显示引导页",
		Desc = "关掉就不出现加载卡片",
		Default = (M.settings.showSplash ~= false),
		Callback = function(v)
			M.settings.showSplash = v and true or false
			pcall(function() if M.saveSettings then M.saveSettings() end end)
			M.saveProfile()
		end
	})
	StartSection:Toggle({
		Title = "启动时同时显示救援面板",
		Desc = "即使 WindUI 正常，也额外显示内置面板",
		Default = M.settings.alwaysCompat and true or false,
		Callback = function(v)
			M.settings.alwaysCompat = v and true or false
			pcall(function() if M.saveSettings then M.saveSettings() end end)
			M.saveProfile()
		end
	})
	StartSection:Toggle({
		Title = "极速启动（内置面板）",
		Desc = "跳过 WindUI，0.2 秒出界面；功能一样，只是样式朴素",
		Default = M.settings.skipWindUI and true or false,
		Callback = function(v)
			M.settings.skipWindUI = v and true or false
			pcall(function() if M.saveSettings then M.saveSettings() end end)
			M.saveProfile()
		end
	})
	StartSection:Toggle({
		Title = "极速启动（跳过 WindUI）",
		Desc = "不加载 300KB 的 WindUI 库，直接用内置面板，启动最快",
		Default = M.settings.fastBoot and true or false,
		Callback = function(v)
			M.settings.fastBoot = v and true or false
			pcall(function() if M.saveSettings then M.saveSettings() end end)
			M.saveProfile()
			pcall(function()
				M.WindUI:Notify({Title="极速启动", Content="下次启动生效", Duration=3})
			end)
		end
	})
	StartSection:Toggle({
		Title = "进图自动执行对应脚本",
		Desc = "当前地图名匹配「其它服务器脚本」里的名字时自动运行它",
		Default = (M.settings and M.settings.autoMap) and true or false,
		Callback = function(v)
			M.settings.autoMap = v and true or false
			pcall(function() if M.saveSettings then M.saveSettings() end end)
			M.saveProfile()
			if v then task.delay(2, function() pcall(M.autoRunByMap) end) end
		end
	})
	StartSection:Toggle({
		Title = "启动时播放提示音",
		Desc = "进入游戏完成加载后播放女声语音「欢迎您！主人喵～」",
		Default = (M.settings.startupDing ~= false),
		Callback = function(v)
			M.settings.startupDing = v and true or false
			pcall(function() if M.saveSettings then M.saveSettings() end end)
			M.saveProfile()
			if v then pcall(function() M.playStartupDing(true) end) end
		end
	})
	StartSection:Button({
		Title = "试听启动提示音",
		Desc = "立即播放一次启动语音，用来确认设备能出声",
		Icon = "bell",
		Callback = function()
			pcall(function() M.playStartupDing(true) end)
		end
	})
	StartSection:Toggle({
		Title = "启动时播放欢迎语音",
		Desc = "首次打开界面时播放启动语音（与「启动提示音」同一句，不会重复播）",
		Default = (M.settings.welcomeVoice ~= false),
		Callback = function(v)
			M.settings.welcomeVoice = v and true or false
			pcall(function() if M.saveSettings then M.saveSettings() end end)
			M.saveProfile()
		end
	})
	M.quickBind("fw_hud_start", StartSection:Toggle({
		Title = "启动时隐藏全部 HUD",
		Desc = "血量、右上角信息和账号卡默认隐藏，可在「启动与修复」里点「恢复悬浮窗」打开",
		Default = (M.settings.hudHidden == true),
		Callback = function(v)
			if v then pcall(M.hideAllHud) else pcall(M.showAllHud) end
			pcall(M.quickSync, "fw_hud", not v)
		end
	}))
	StartSection:Button({
		Title = "仅关闭脚本 UI（功能不关闭）",
		Desc = "收起主窗口、HUD 和快捷悬浮窗，透视/飞行/自瞄等功能继续运行；手机端点悬浮球可重新打开窗口",
		Icon = "power",
		Callback = function()
			pcall(M.closeUIOnly)
			pcall(function() M.WindUI:Notify({Title="界面", Content="脚本 UI 已关闭，功能保持运行", Duration=3}) end)
		end
	})
	StartSection:Button({
		Title = "关闭胶囊",
		Desc = "隐藏悬浮胶囊并收起界面，只留一个小圆点，点它可重新打开界面；功能继续运行",
		Icon = "circle",
		Callback = function()
			pcall(M.hideCapsule)
		end
	})
	StartSection:Button({
		Title = "恢复胶囊",
		Desc = "重新显示悬浮胶囊，并去掉关闭胶囊后留下的小圆点",
		Icon = "rotate-ccw",
		Callback = function()
			pcall(M.restoreCapsule)
		end
	})
	end
	task.spawn(function()
		task.wait(0.05)
		local gok, gerr = pcall(__buildGeneral)
		if not gok then
			M.__buildErr = "通用页: " .. tostring(gerr)
			pcall(M.logErr, "通用页", gerr, 3)
		end
		task.wait(0.05)
		local ok, err = pcall(__buildRestTabs)
		if not ok then
			M.__buildErr = "其余标签: " .. tostring(err)
			pcall(M.logErr, "其余标签", err, 3)
		end
		task.wait(0.3)
		pcall(function()
			local sb = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.SideBar
			local holder = sb and sb:FindFirstChild("Frame")
			if not holder then return end
			local seen, removed, names = {}, 0, {}
			for _, c in ipairs(holder:GetChildren()) do
				if c:IsA("GuiObject") then
					local fr = c:FindFirstChild("Frame")
					local lbl = fr and fr:FindFirstChild("TextLabel")
					local title = lbl and lbl.Text
					if title and title ~= "" then
						if seen[title] then
							removed = removed + 1
							pcall(function() c:Destroy() end)
						else
							seen[title] = c
							table.insert(names, title)
						end
					end
				end
			end
			if M.bootLog then
				M.bootLog("侧栏标签: " .. table.concat(names, " / ") .. (removed > 0 and ("  去掉重复 " .. removed) or ""))
			end
		end)
	end)
		task.wait()
		local FeedbackTab = M.mainWindow:Tab({
			Title = "投稿反馈",
			Icon = "message-circle",
			Locked = false
		})
		pcall(function()
			-- 只给「启动」「投稿反馈」设 LayoutOrder，其余标签保持创建顺序（不再整表重排，避免顺序被打乱）
			local fb = FeedbackTab and FeedbackTab.UIElements and FeedbackTab.UIElements.Main
			if fb then fb.LayoutOrder = 100000 end
			local st = M.StartTab and M.StartTab.UIElements and M.StartTab.UIElements.Main
			if st then st.LayoutOrder = 99990 end
		end)
		local FeedbackSection = FeedbackTab:Section({Title = "投稿 / 反馈", Icon = "message-circle", Opened = true})
		FeedbackSection:Paragraph({
			Title = "说明",
			Desc = "写下建议 / BUG / 想投稿的脚本名。点提交会保存到本地 AioveHUB_Feedback.txt 并复制到剪贴板，直接发给作者即可。"
		})
		local fbType = "反馈"
		FeedbackSection:Dropdown({
			Title = "类型",
			Values = {"反馈", "投稿", "BUG", "建议"},
			Value = "反馈",
			Callback = function(v) fbType = tostring(v or "反馈") end
		})
		local fbContent = ""
		FeedbackSection:Input({
			Title = "内容",
			Placeholder = "想说的话…",
			Value = "",
			Callback = function(t) fbContent = tostring(t or "") end
		})
		local fbContact = ""
		FeedbackSection:Input({
			Title = "联系方式（可选）",
			Placeholder = "QQ / 群号",
			Value = "",
			Callback = function(t) fbContact = tostring(t or "") end
		})
		local fbEmail = tostring(M.settings.feedbackEmail or "")
		FeedbackSection:Input({
			Title = "收件邮箱（填了就自动发送）",
			Desc = "走 formsubmit.co 免费转发，第一次需要去邮箱点一次确认",
			Placeholder = "yourname@qq.com",
			Value = fbEmail,
			Callback = function(t)
				fbEmail = tostring(t or ""):gsub("%s", "")
				M.settings.feedbackEmail = fbEmail
			end
		})
		FeedbackSection:Button({
			Title = "提交",
			Icon = "send",
			Callback = function()
				local body = string.format("【Aiove HUB %s】%s\n时间：%s\n联系方式：%s",
					fbType, fbContent ~= "" and fbContent or "（空）",
					os.date("%Y-%m-%d %H:%M:%S"),
					fbContact ~= "" and fbContact or "未填写")
				local saved = pcall(function()
					local old = ""
					pcall(function() old = readfile("AioveHUB_Feedback.txt") or "" end)
					writefile("AioveHUB_Feedback.txt", old .. "\n" .. body .. "\n")
				end)
				if type(setclipboard) == "function" then pcall(setclipboard, body) end
				local mailInfo = ""
				if fbEmail and fbEmail ~= "" and string.find(fbEmail, "@", 1, true) then
					local payload = M.HttpService:JSONEncode({
						_subject = "Aiove HUB " .. fbType,
						message = body,
						_captcha = "false",
						_template = "table",
					})
					local okSend = M.httpPost("https://formsubmit.co/ajax/" .. fbEmail, payload)
					mailInfo = okSend and "，已自动发送到邮箱" or "，邮箱发送失败（见下）"
				end
				pcall(function()
					M.WindUI:Notify({
						Title = "投稿反馈",
						Content = (saved and "已保存并复制到剪贴板" or "已复制到剪贴板") .. mailInfo,
						Duration = 4,
					})
				end)
			end
		})
		FeedbackSection:Button({
			Title = "作者联系方式",
			Icon = "user",
			Callback = function()
				pcall(function() M.WindUI:Notify({Title="作者", Content="QQ 3593722551", Duration=4}) end)
			end
		})
		pcall(function() M.mainWindow:Divider() end)
	M.mainWindow:OnDestroy(function()
		M.stopTeleportLoop()
		M.aioveStopWaypointLoop()
		M.aioveDestroyWaypointTool()
		M.destroyPlayerQuick()
		M.destroyNoclipQuick()
		if clockConnection then pcall(function() clockConnection:Disconnect() end); clockConnection = nil end
		pcall(function() if InfoLiveConnection then InfoLiveConnection:Disconnect() end end)
		pcall(function() if ServerLiveConnection then ServerLiveConnection:Disconnect() end end)
		pcall(M.stopAirWalk)
		M.isWindowOpen = false
		M.mainWindow = nil
	end)
end
        function M.clearBootSentinel()
	if M.__bootSentinel then
		pcall(function() M.__bootSentinel:Destroy() end)
		M.__bootSentinel = nil
	end
end
        M.fallbackGui = nil
        function M.showBootToast(text)
	local ok = false
	pcall(function()
		if M.bootToast and M.bootToast.Parent then M.bootToast:Destroy() end
		local function bestParent()
			local p
			pcall(function()
				if type(gethui) == "function" then p = gethui() end
			end)
			if p then return p end
			pcall(function() p = game:GetService("CoreGui") end)
			if p then return p end
			return M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		end
		local function build()
			local parent = bestParent()
			if not parent then return nil end
			local g = Instance.new("ScreenGui")
			g.Name = M.randName("AioveBootTip_") .. tostring(math.random(1000, 9999))
			g.ResetOnSpawn = false
			g.DisplayOrder = 2147483000
			g.IgnoreGuiInset = true
			g.Parent = parent
			local t = Instance.new("TextLabel")
			t.AnchorPoint = Vector2.new(0, 0)
			t.Size = UDim2.fromOffset(260, 34)
			t.Position = UDim2.new(0, 14, 0, 10)
			t.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			t.BackgroundTransparency = 0.35
			t.Font = Enum.Font.GothamBold
			t.TextSize = 16
			t.TextColor3 = Color3.fromRGB(120, 255, 160)
			t.TextStrokeTransparency = 0.1
			t.TextXAlignment = Enum.TextXAlignment.Center
			t.Text = text or "Aiove HUB 启动中…"
			t.ZIndex = 10
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0, 6)
			cr.Parent = t
			t.Parent = g
			return g
		end
		local g = build()
		if not g then return end
		M.bootToast = g
		ok = true
		task.spawn(function()
			for i = 1, 20 do
				task.wait(0.5)
				if not M.bootToast then return end
				if not g.Parent then
					g = build()
					if g then M.bootToast = g end
				end
			end
			pcall(function() if g and g.Parent then g:Destroy() end end)
			M.bootToast = nil
		end)
	end)
	return ok
end
        function M.createFallbackUI()
	M.clearBootSentinel()
	if M.fallbackGui and M.fallbackGui.Parent then
		if M.fallbackGui.Panel then M.fallbackGui.Panel.Visible = true else M.fallbackGui.Enabled = true end
		return
	end
	local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not parent then
		pcall(function() parent = M.LocalPlayer:WaitForChild("PlayerGui", 5) end)
	end
	if not parent then
		pcall(function()
			if type(gethui) == "function" then parent = gethui() end
		end)
	end
	if not parent then parent = M.resolveGuiParent() end
	if not parent then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = (M.settings and (M.settings.stealthStart or M.settings.stealthGethui))
		and ("AioveHUB_Compat_" .. tostring(math.random(1000, 9999)))
		or "AioveHUB_Compat"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 999
	local attached = false
	for _, cand in ipairs({ parent, M.LocalPlayer:FindFirstChildOfClass("PlayerGui"), game:GetService("CoreGui") }) do
		if cand then
			local ok = pcall(function() gui.Parent = cand end)
			if ok and gui.Parent then attached = true break end
		end
	end
	if not attached then
		warn("[Aiove HUB] 所有 GUI 父级都失败了，改用角色头顶提示")
		pcall(function()
			local char = M.LocalPlayer.Character
			local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
			if not head then return end
			local bill = Instance.new("BillboardGui")
			bill.Name = "AioveFallbackTip"
			bill.Size = UDim2.fromOffset(260, 60)
			bill.AlwaysOnTop = true
			bill.Parent = head
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.TextColor3 = Color3.fromRGB(120, 255, 160)
			t.TextStrokeTransparency = 0.3
			t.Font = Enum.Font.GothamBold
			t.TextSize = 14
			t.Text = "Aiove HUB 已载入\n但 UI 无法创建（游戏屏蔽了 GUI）"
			t.Parent = bill
		end)
		return
	end
	M.fallbackGui = gui
	local frame = Instance.new("Frame")
	frame.Name = "Panel"
	frame.Size = UDim2.fromOffset(236, 470)
	frame.Position = UDim2.new(0, 16, 0, 70)
	frame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	frame.BackgroundTransparency = 0.05
	frame.BorderSizePixel = 0
	frame.Active = true
	M.enableSafeDrag(frame)
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame
	local compatClose = Instance.new("TextButton")
	compatClose.Name = "AioveCompatClose"
	compatClose.Size = UDim2.fromOffset(28, 28)
	compatClose.Position = UDim2.new(1, -34, 0, 4)
	compatClose.BackgroundTransparency = 1
	compatClose.Text = "×"
	compatClose.Font = Enum.Font.GothamBold
	compatClose.TextSize = 20
	compatClose.TextColor3 = Color3.fromRGB(235, 235, 240)
	compatClose.Parent = frame
	compatClose.MouseButton1Click:Connect(function()
		frame.Visible = false
	end)
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 34)
	title.Position = UDim2.fromOffset(8, 6)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextColor3 = Color3.fromRGB(120, 255, 160)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "Aiove HUB · 救援模式"
	title.Parent = frame
	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(1, -16, 0, 26)
	hint.Position = UDim2.fromOffset(8, 38)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 10
	hint.TextWrapped = true
	hint.TextColor3 = Color3.fromRGB(180, 180, 190)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Text = "WindUI 未加载：" .. tostring(M.WINDU_LOAD_ERR or "原因未知")
		.. "（功能全可用）。若是旧版本请更新到 v.LFG.0.1.135 以上，新版已内嵌界面库，断网也能出完整界面"
	hint.Parent = frame
	local list = Instance.new("ScrollingFrame")
	list.Name = "AioveCompatList"
	list.Size = UDim2.new(1, -16, 1, -80)
	list.Position = UDim2.fromOffset(8, 70)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.ScrollBarImageColor3 = Color3.fromRGB(120, 255, 160)
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = frame
	local layoutY = 4
	local buttons = {}
	local function refresh()
		for _, item in ipairs(buttons) do
			item.btn.Text = item.label .. "：" .. item.state()
			item.btn.TextColor3 = item.on() and Color3.fromRGB(120, 255, 160) or Color3.fromRGB(255, 140, 140)
		end
	end
	local function makeButton(label, state, on, action)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -20, 0, 30)
		b.Position = UDim2.fromOffset(2, layoutY)
		b.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamSemibold
		b.TextSize = 12
		b.TextColor3 = Color3.fromRGB(230, 230, 235)
		b.Text = label .. "：" .. state()
		b.Parent = list
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = b
		layoutY = layoutY + 34
		b.MouseButton1Click:Connect(function()
			local ok, err = pcall(action)
			if not ok then warn("[Aiove HUB] 按钮执行失败: " .. tostring(err)) end
			refresh()
		end)
		table.insert(buttons, { btn = b, label = label, state = state, on = on })
		return b
	end
	makeButton("飞行", function()
		return M.PlayerConfig.flyEnabled and "开" or "关"
	end, function()
		return M.PlayerConfig.flyEnabled
	end, function()
		if M.PlayerConfig.flyEnabled then
			M.stopPlayerFly()
		else
			M.startPlayerFly()
		end
	end)
	makeButton("防回拉飞行", function()
		return M.PlayerConfig.flyAntiEnabled and "开" or "关"
	end, function()
		return M.PlayerConfig.flyAntiEnabled
	end, function()
		if M.PlayerConfig.flyAntiEnabled then
			M.stopAntiFly()
		else
			M.startAntiFly()
		end
	end)
	makeButton("穿墙", function()
		return M.PlayerConfig.noclip and "开" or "关"
	end, function()
		return M.PlayerConfig.noclip
	end, function()
		if M.PlayerConfig.noclip then
			M.stopNoclip()
			M.PlayerConfig.noclip = false
		else
			M.PlayerConfig.noclip = true
			M.startNoclip()
		end
	end)
	makeButton("踏空行走", function()
		return M.AirWalk.enabled and "开" or "关"
	end, function()
		return M.AirWalk.enabled
	end, function()
		if M.AirWalk.enabled then
			M.stopAirWalk()
		else
			M.startAirWalk()
		end
	end)
	makeButton("飞行速度 -30", function()
		return tostring(math.floor(M.getActiveFlySpeed()))
	end, function()
		return false
	end, function()
		M.setActiveFlySpeed(M.getActiveFlySpeed() - 30)
		M.notifySpeedOver300(M.getActiveFlySpeed())
	end)
	makeButton("飞行速度 +30", function()
		return tostring(math.floor(M.getActiveFlySpeed()))
	end, function()
		return false
	end, function()
		M.setActiveFlySpeed(M.getActiveFlySpeed() + 30)
		M.notifySpeedOver300(M.getActiveFlySpeed())
	end)
	makeButton("移动速度 -20", function()
		return tostring(math.floor(M.PlayerConfig.walkSpeed))
	end, function()
		return false
	end, function()
		M.PlayerConfig.walkSpeed = math.clamp(M.PlayerConfig.walkSpeed - 20, 1, 2000)
		M.notifySpeedOver300(M.PlayerConfig.walkSpeed)
		M.PlayerConfig.walkEnabled = true
		M.startWalkLoop()
	end)
	makeButton("移动速度 +20", function()
		return tostring(math.floor(M.PlayerConfig.walkSpeed))
	end, function()
		return false
	end, function()
		M.PlayerConfig.walkSpeed = math.clamp(M.PlayerConfig.walkSpeed + 20, 1, 2000)
		M.notifySpeedOver300(M.PlayerConfig.walkSpeed)
		M.PlayerConfig.walkEnabled = true
		M.startWalkLoop()
	end)
	makeButton("玩家透视", function()
		return (M.ESP and M.ESP.enabled) and "开" or "关"
	end, function()
		return M.ESP and M.ESP.enabled
	end, function()
		if not M.ESP then return end
		M.ESP.enabled = not M.ESP.enabled
		if not M.ESP.enabled then
			for pl in pairs(M.ESP.trackers or {}) do
				pcall(function() M.removeESP(pl) end)
			end
		end
	end)
	makeButton("NPC透视", function()
		return (M.NpcESP and M.NpcESP.enabled) and "开" or "关"
	end, function()
		return M.NpcESP and M.NpcESP.enabled
	end, function()
		if not M.NpcESP then return end
		M.NpcESP.enabled = not M.NpcESP.enabled
		pcall(function() if M.npcRefresh then M.npcRefresh() end end)
	end)
	makeButton("锁血", function()
		return (M.God and M.God.enabled) and "开" or "关"
	end, function()
		return M.God and M.God.enabled
	end, function()
		if not M.God then return end
		M.God.enabled = not M.God.enabled
		pcall(function()
			if M.God.enabled then M.God.Start() else M.God.Stop() end
		end)
	end)
	makeButton("穿墙(备用)", function()
		return (M.PlayerConfig and M.PlayerConfig.noclip) and "开" or "关"
	end, function()
		return M.PlayerConfig and M.PlayerConfig.noclip
	end, function()
		M.PlayerConfig.noclip = not M.PlayerConfig.noclip
		if M.PlayerConfig.noclip then M.startNoclip() else M.stopNoclip() end
	end)
	makeButton("碰撞箱", function()
		return (M.HitboxConfig and M.HitboxConfig.active) and "开" or "关"
	end, function()
		return M.HitboxConfig and M.HitboxConfig.active
	end, function()
		if not M.HitboxConfig then return end
		M.HitboxConfig.active = not M.HitboxConfig.active
		if not M.HitboxConfig.active then
			pcall(function()
				for ch in pairs(M.hitboxParts or {}) do
					M.resetHitbox(ch)
				end
			end)
		end
	end)
	makeButton("自瞄", function()
		return (M.AimConfig and M.AimConfig.enabled) and "开" or "关"
	end, function()
		return M.AimConfig and M.AimConfig.enabled
	end, function()
		if not M.AimConfig then return end
		M.AimConfig.enabled = not M.AimConfig.enabled
	end)
	makeButton("FPS 视角", function()
		return "切换"
	end, function()
		return false
	end, function()
		local cam = M.Workspace.CurrentCamera
		if cam then
			cam.FieldOfView = (cam.FieldOfView >= 100) and 70 or (cam.FieldOfView + 15)
		end
	end)
	makeButton("快速交互(自动)", function()
		return (M.FastInteractConfig and M.FastInteractConfig.instant) and "开" or "关"
	end, function()
		return M.FastInteractConfig and M.FastInteractConfig.instant
	end, function()
		if not M.setFastInteract or not M.FastInteractConfig then return end
		local cfg = M.FastInteractConfig
		if cfg.instant then
			M.setFastInteract(cfg.rangeOn or cfg.manual, cfg.distance, false, cfg.manual)
		else
			M.setFastInteract(true, cfg.distance > 25 and cfg.distance or 60, true, false)
		end
	end)
	makeButton("快速交互范围 -25", function()
		return tostring(M.FastInteractConfig and M.FastInteractConfig.distance or 25)
	end, function()
		return false
	end, function()
		if not M.setFastInteract or not M.FastInteractConfig then return end
		local cfg = M.FastInteractConfig
		local d = math.clamp((tonumber(cfg.distance) or 25) - 25, 5, 2000)
		M.setFastInteract(cfg.enabled or cfg.instant, d, cfg.instant, cfg.manual)
	end)
	makeButton("快速交互范围 +25", function()
		return tostring(M.FastInteractConfig and M.FastInteractConfig.distance or 25)
	end, function()
		return false
	end, function()
		if not M.setFastInteract or not M.FastInteractConfig then return end
		local cfg = M.FastInteractConfig
		local d = math.clamp((tonumber(cfg.distance) or 25) + 25, 5, 2000)
		M.setFastInteract(cfg.enabled or cfg.instant, d, cfg.instant, cfg.manual)
	end)
	makeButton("隐藏面板", function()
		return ""
	end, function()
		return false
	end, function()
		frame.Visible = false
	end)
	refresh()
	local reopen = Instance.new("TextButton")
	reopen.Size = UDim2.fromOffset(38, 18)
	reopen.Position = UDim2.new(0, 16, 0, 46)
	reopen.BackgroundColor3 = Color3.fromRGB(30, 30, 34)
	reopen.TextColor3 = Color3.fromRGB(120, 255, 160)
	reopen.Font = Enum.Font.GothamBold
	reopen.TextSize = 10
	reopen.Text = "Aiove"
	reopen.BorderSizePixel = 0
	reopen.Parent = gui
	reopen.MouseButton1Click:Connect(function()
		frame.Visible = true
	end)
end
        function M.launchMainUI()
	M.clearBootSentinel()
	if not M.WindUI then
		M.createFallbackUI()
		return
	end
	local ok, err = pcall(M.createMainWindow)
	if not ok then
		M.__buildErr = tostring(err)
		pcall(M.logErr, "主界面异常", tostring(err), 3)
		if not M.mainWindow then
			pcall(M.createFallbackUI)
		else
			pcall(function()
				if M.WindUI and M.WindUI.Notify then
					M.WindUI:Notify({Title = "界面异常", Content = tostring(err), Duration = 10})
				end
			end)
		end
	end
end
pcall(function()
	M.loadProfile()
	pcall(function() if M.AB and M.AB.SyncSettings then M.AB.SyncSettings(); if M.AB.AnyOn() then M.AB.Refresh() end end end)
	M.settings.totalUses = (tonumber(M.settings.totalUses) or 0) + 1
	pcall(M.saveProfile)
	task.spawn(function()
		while true do
			task.wait(30)
			pcall(M.saveProfile)
		end
	end)
	pcall(function() if M.normalizeSettings then M.normalizeSettings() end end)
	pcall(function() if M.startWatchdog then M.startWatchdog() end end)
end)
pcall(function()
	M.UserInputService.WindowFocusReleased:Connect(function()
		pcall(M.saveProfile)
	end)
end)
function M.startDeferredBoot()
	if M.__deferredBootDone then return end
	M.__deferredBootDone = true
	M.bootQuiet = true
	pcall(function()
		if M.settings then
			if M.settings.aggressive then M.GameGuard.enabled = false end
		end
	end)
	pcall(function()
		local _, hum = M.GetCharacter(M.LocalPlayer)
		if hum then
			M.GameGuard.Remember("walk", hum.WalkSpeed)
			M.GameGuard.Remember("jump", hum.JumpPower)
		end
		M.GameGuard.Remember("gravity", M.Workspace.Gravity)
	end)
	pcall(function()
		if M.settings and M.settings.demonMode then
			if M.settings.safeMode == nil then M.settings.safeMode = false end
			M.settings.stealthScan = true
			M.AC.extra = true
			for k in pairs(M.AC.flags) do M.AC.flags[k] = true end
			M.AC.flags.loopDisable = false
			pcall(function() M.AC.Enable(true) end)
			pcall(function() M.AC.Refresh() end)
		end
	end)
	pcall(function() M.AC.Enable(true) end)
	pcall(function()
		if M.ESP and M.ESP.enabled then M.refreshESP() end
		if M.PlayerConfig and M.PlayerConfig.walkEnabled then M.startWalkLoop() end
		if M.PlayerConfig and M.PlayerConfig.jumpEnabled then M.startJumpHandler() end
		if M.AC and M.AC.extra then M.AC.Refresh() end
	end)
	pcall(function()
		M.KickGuard.enabled = (M.settings.kickGuard ~= false)
		if M.KickGuard.enabled then M.KickGuard.Start() end
	end)
	pcall(function()
		M.DataGuard.enabled = (M.settings.dataGuard ~= false)
		if M.DataGuard.enabled then M.DataGuard.Start() end
	end)
	pcall(function()
		M.God.enabled = (M.settings.godMode == true)
		if M.God.enabled then M.God.Start() end
	end)
	pcall(function()
		M.Ultra.enabled = (M.settings.ultra == true)
		if M.Ultra.enabled then M.Ultra.Start() end
	end)
	pcall(function()
		if M.settings.guardOn == nil then M.settings.guardOn = true end
		M.Guard.enabled = M.settings.guardOn and true or false
		M.Guard.maxWalkSpeed = tonumber(M.settings.guardWalk) or 300
		M.Guard.maxFlySpeed = tonumber(M.settings.guardFly) or 2000
		M.Guard.Start()
	end)
	pcall(function()
		if M.PlayerNotify and M.PlayerNotify.start then M.PlayerNotify.start() end
	end)
	M.bootQuiet = false
end
local function AioveShowUI()
	M.bootLog("开始创建界面")
	local toastOK = false
	if type(M.showBootToast) == "function" then
		toastOK = M.showBootToast("Aiove HUB 启动中…") and true or false
	end
	M.bootLog("提示条: " .. (toastOK and "已创建" or "创建失败"))
	M.createFallbackUI()
	M.bootLog("创建界面返回")
end
	M.HealthHud = { gui = nil, label = nil }
	function M.healthHudStart()
		pcall(function()
			if M.HealthHud.gui then return end
			local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = M.randName("AioveHealthHud_")
			g.ResetOnSpawn = false
			g.DisplayOrder = 900
			g.Parent = parent
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromOffset(170, 20)
			lbl.Position = UDim2.new(0, 14, 0, 44)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 13
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextColor3 = Color3.fromRGB(120, 240, 140)
			lbl.TextStrokeColor3 = Color3.fromRGB(0, 60, 20)
			lbl.TextStrokeTransparency = 0.35
			lbl.Text = "血量: 100 / 100"
			pcall(M.registerFontTarget, lbl)
			lbl.Parent = g
			M.HealthHud.gui, M.HealthHud.label = g, lbl
			task.spawn(function()
				while M.HealthHud.gui and M.HealthHud.gui.Parent do
					task.wait(0.5)
					pcall(function()
						local _, hum = M.GetCharacter(M.LocalPlayer)
						if not hum then return end
						lbl.Text = "血量: " .. math.floor(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
						local r = (hum.MaxHealth > 0) and (hum.Health / hum.MaxHealth) or 0
						lbl.TextColor3 = (r > 0.5) and Color3.fromRGB(120, 240, 140)
							or ((r > 0.2) and Color3.fromRGB(250, 215, 90) or Color3.fromRGB(250, 90, 90))
					end)
				end
			end)
		end)
	end
	M.TopRight = { gui = nil, list = nil, dismissed = {} }
	function M.topRightStart()
		pcall(function()
			if M.TopRight.gui then return end
			local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = M.randName("AioveTopRight_")
			g.ResetOnSpawn = false
			g.DisplayOrder = 901
			g.Parent = parent
			local holder = Instance.new("Frame")
			holder.AnchorPoint = Vector2.new(1, 0)
			holder.Position = UDim2.new(1, -12, 0, 130)
			holder.Size = UDim2.fromOffset(64, 14)
			holder.BackgroundColor3 = Color3.fromRGB(10, 12, 16)
			holder.BackgroundTransparency = 0.35
			holder.BorderSizePixel = 0
			holder.Parent = g
			Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 4)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -6, 1, -2)
			lbl.Position = UDim2.fromOffset(3, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 8
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextYAlignment = Enum.TextYAlignment.Top
			lbl.TextColor3 = Color3.fromRGB(135, 250, 165)
			lbl.TextWrapped = true
			lbl.Text = ""
			lbl.Parent = holder
			local brand = Instance.new("Frame")
			brand.AnchorPoint = Vector2.new(1, 0)
			brand.Position = UDim2.new(1, -12, 0, 96)
			brand.Size = UDim2.fromOffset(96, 24)
			brand.BackgroundTransparency = 1
			brand.Parent = g
			local logo = Instance.new("Frame")
			logo.Size = UDim2.fromOffset(20, 20)
			logo.Position = UDim2.new(0, 0, 0.5, -10)
			logo.BackgroundColor3 = Color3.fromRGB(120, 255, 160)
			logo.BorderSizePixel = 0
			logo.Parent = brand
			Instance.new("UICorner", logo).CornerRadius = UDim.new(1, 0)
			local lt = Instance.new("TextLabel")
			lt.Size = UDim2.fromScale(1, 1)
			lt.BackgroundTransparency = 1
			lt.Font = Enum.Font.GothamBlack
			lt.TextSize = 7
			lt.TextColor3 = Color3.fromRGB(12, 14, 20)
			lt.Text = "AVH"
			pcall(M.registerFontTarget, lt)
			lt.Parent = logo
			local name = Instance.new("TextLabel")
			name.Size = UDim2.fromOffset(74, 20)
			name.Position = UDim2.fromOffset(24, 2)
			name.BackgroundTransparency = 1
			name.Font = Enum.Font.GothamBold
			name.TextSize = 12
			name.TextXAlignment = Enum.TextXAlignment.Right
			name.TextColor3 = Color3.fromRGB(120, 255, 160)
			name.TextStrokeTransparency = 0.5
			name.Text = "Aiove HUB"
			pcall(M.registerFontTarget, name)
			name.Parent = brand
			task.spawn(function()
				local hue = 0
				while brand.Parent do
					hue = (hue + 0.02) % 1
					local c = Color3.fromHSV(hue, 0.85, 1)
					pcall(function()
						name.TextColor3 = c
						logo.BackgroundColor3 = c
					end)
					task.wait(0.15)
				end
			end)
			M.TopRight.gui, M.TopRight.list, M.TopRight.label = g, holder, lbl
			task.spawn(function()
				local lastSig = ""
				while M.TopRight.gui and M.TopRight.gui.Parent do
					task.wait(1)
					pcall(function()
						if M.syncFeatures then M.syncFeatures() end
						local names = {}
						for name in pairs(M.ActiveFeatures or {}) do
							if not M.TopRight.dismissed[name] then table.insert(names, name) end
						end
						table.sort(names)
						local sig = table.concat(names, "|")
						if sig ~= lastSig then
							lastSig = sig
							if #names == 0 then
								holder.Visible = false
							else
								holder.Visible = true
								local short = {}
								for _, n in ipairs(names) do
									table.insert(short, (utf8.len(n) or 0) > 5 and M.utf8Sub(n, 5) or n)
								end
								lbl.Text = table.concat(short, "\n")
								holder.Size = UDim2.fromOffset(64, math.max(12, #short * 9 + 3))
							end
						end
					end)
				end
			end)
		end)
	end
	M.ActiveFeatures = {}
	function M.syncFeatures()
		local on = {}
		local function p(n, v) if v then on[n] = true end end
		p("飞行", M.PlayerConfig and M.PlayerConfig.flyEnabled)
		p("加速", M.PlayerConfig and M.PlayerConfig.walkEnabled)
		p("穿墙", M.PlayerConfig and M.PlayerConfig.noclip)
		p("无限跳", M.PlayerConfig and M.PlayerConfig.infiniteJump)
		p("飞行防回拉", M.PlayerConfig and M.PlayerConfig.flyAntiEnabled)
		p("自动奔跑", M.settings and M.settings.autoRun)
		p("自动站起", M.settings and M.settings.autoStand)
		p("二段跳", M.settings and M.settings.doubleJump)
		p("爬墙", M.settings and M.settings.wallClimb)
		p("第一人称", M.settings and M.settings.firstPerson)
		p("相机穿墙", M.settings and M.settings.camWall)
		p("自动交互", M.settings and M.settings.autoGrab)
		if M.ESP then
			p("玩家透视", M.ESP.enabled)
			if M.ESP.enabled then
				p("透视名字", M.ESP.name)
				p("透视血量", M.ESP.health)
				p("透视距离", M.ESP.distance)
				p("透视方框", M.ESP.box)
				p("透视追踪", M.ESP.tracer)
			end
		end
		p("NPC透视", M.NpcESP and M.NpcESP.enabled)
		p("自动攻击", M.AutoAtk and M.AutoAtk.enabled)
		p("锁血", M.God and M.God.enabled)
		p("防拉回", M.Ultra and M.Ultra.enabled)
		p("通用防回拉", M.GeneralPull and M.GeneralPull.enabled)
		p("绕反作弊", M.AC and M.AC.enabled)
		p("刀战防护", M.SwordGuard and M.SwordGuard.enabled)
		p("防踢", M.KickGuard and M.KickGuard.enabled)
		p("数据防护", M.DataGuard and M.DataGuard.enabled)
		if M.PlayerConfig and M.PlayerConfig.flyEnabled and M.PlayerConfig.flyVersion then
			on["飞行"] = nil
			p(tostring(M.PlayerConfig.flyVersion), true)
		end
		M.ActiveFeatures = on
	end
	function M.featureMark(name, on)
		if type(name) ~= "string" or name == "" then return end
		if on then M.ActiveFeatures[name] = true else M.ActiveFeatures[name] = nil end
	end
	function M.resetRuntimeFeatures()
		pcall(function()
			if M.PlayerConfig then
				M.PlayerConfig.flyEnabled = false
				M.PlayerConfig.walkEnabled = false
				M.PlayerConfig.noclip = false
				M.PlayerConfig.flyAntiEnabled = false
				M.PlayerConfig.infiniteJump = false
			end
			if M.settings then
				M.settings.autoRun = false
				M.settings.autoStand = false
				M.settings.autoGrab = false
				M.settings.firstPerson = false
				M.settings.doubleJump = false
				M.settings.wallClimb = false
				M.settings.camWall = false
				M.settings.lockCam = false
				M.settings.generalPull = false
				M.settings.passiveOnly = false
				M.settings.selfTransparency = 0
				M.settings.gravityScale = 1
				M.settings.bgPreset = 1
			end
			if M.God then M.God.enabled = false end
			if M.Ultra then M.Ultra.enabled = false end
			if M.GeneralPull then M.GeneralPull.enabled = false end
			if M.NpcESP then M.NpcESP.enabled = false end
			if M.AutoAtk then M.AutoAtk.enabled = false end
			if M.AC then M.AC.enabled = false; M.AC.extra = false end
			if M.SwordGuard then M.SwordGuard.enabled = false end
			if M.KickGuard then M.KickGuard.enabled = false end
			if M.DataGuard then M.DataGuard.enabled = false end
			M.ActiveFeatures = {}
		end)
	end
pcall(M.resetRuntimeFeatures)
local startMode = "normal"
if M.askStartMode and M.settings.askMode == true then
	local ok, mode = pcall(M.askStartMode)
	if ok and mode == "safe" then startMode = "safe" end
end
M.SafeMode = (startMode == "safe")
if M.SafeMode then
	if M.settings.showSplash ~= false then
		pcall(M.splashShow)
		pcall(M.splashStep, 100, "安全模式：已跳过 UI 加载")
		task.wait(0.12)
		pcall(M.splashHide)
	end
	if M.bootLog then M.bootLog("安全模式：已跳过 UI 加载") end
	do return end
end
if M.settings.showSplash ~= false then pcall(M.splashShow) end
pcall(function() if M.startBinds then M.startBinds() end end)
if M.bootLog then M.bootLog("引导页: " .. (M.Splash.gui and "已创建" or "创建失败")) end
pcall(M.splashStep, 12, "正在准备…")
local windOK = false
local skipWind = M.settings and (M.settings.skipWindUI or M.settings.fastBoot)
if skipWind then
	pcall(M.splashStep, 90, "极速启动：使用内置面板")
else
pcall(M.splashStep, 30, "正在加载 UI 库…")
pcall(function() windOK = M.loadWindUIAsync() end)
if M.shutdown then do return end end
end
pcall(M.splashStep, 85, "正在创建界面…")
if windOK then
	if M.shutdown then do return end end
	local okWin, errWin = pcall(function()
		if M.createMainWindow then M.createMainWindow() end
	end)
	if not okWin then
		M.__buildErr = "建窗口: " .. tostring(errWin)
		if M.bootLog then M.bootLog("建窗口失败: " .. tostring(errWin)) end
	end
	task.delay(1.5, function()
		if M.shutdown then return end
		pcall(function()
			if M.__buildErr then
				M.WINDU_LOAD_ERR = tostring(M.__buildErr)
				local hasWin = false
				pcall(function()
					local g = M.mainWindow and M.mainWindow.Parent
					hasWin = g ~= nil and g.Parent ~= nil
				end)
				-- 完全没窗口时，无条件给救援面板（否则用户什么都看不到）
				if not hasWin and M.createFallbackUI then
					pcall(M.createFallbackUI)
					if M.bootLog then M.bootLog("无窗口，强制启用救援面板") end
				end
			end
		end)
	end)
	if M.bootLog then M.bootLog("已用 WindUI 建窗口") end
	if M.settings and M.settings.forceThirdPerson and M.setForceThirdPerson then
		pcall(M.setForceThirdPerson, true)
	end
	if M.settings then
		if M.settings.fullBright and M.fullBrightSet then pcall(M.fullBrightSet, true) end
		if M.settings.radar and M.radarStart then pcall(M.radarStart) end
		if M.settings.itemSearchOn and M.itemSearchStart then pcall(M.itemSearchStart, tostring(M.settings.itemSearch or "")) end
		if M.settings.skipCutscene and M.skipCutsceneStart then pcall(M.skipCutsceneStart) end
	end
	pcall(M.splashStep, 100, "完成")
	task.delay(2, function() pcall(M.fixScroll) end)
	task.delay(2, function() pcall(M.fixScroll) end)
	M.splashWatchdog = false
	task.delay(0.15, function()
		if M.shutdown then return end
		pcall(M.splashHide)
		if M.settings.startupDing ~= false then pcall(M.playStartupDing) end
		task.spawn(function()
			if M.shutdown then return end
			local ok = false
			for _ = 1, 40 do
				pcall(function()
					local mf = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
					if mf and mf.Parent and mf.Visible ~= false and M.isWindowOpen then ok = true end
				end)
				if ok then break end
				task.wait(0.15)
			end
			if M.shutdown then return end
			if M.settings.welcomeVoice ~= false then pcall(M.playWelcomeVoice) end
			pcall(M.healthHudStart)
			pcall(M.topRightStart)
			pcall(M.accountCard)
			if M.settings.hudHidden then pcall(M.hideAllHud) end
			pcall(M.startDeferredBoot)
		end)
	end)
else
	pcall(function() M.rescueReport(M.WINDU_LOAD_ERR or "unknown") end)
	if M.bootLog then M.bootLog("救援模式：发送错误包并启用兼容版") end
end
if windOK then
	if M.shutdown then do return end end
	if M.settings.alwaysCompat then
		pcall(AioveShowUI)
		if M.bootLog then M.bootLog("WindUI 正常，按设置额外显示兼容面板") end
	else
		if M.bootLog then M.bootLog("跳过兼容面板") end
	end
else
	local stealthDelay = tonumber(M.settings.stealthDelay) or 0
	if M.settings.stealthStart and stealthDelay > 0 then
		task.delay(stealthDelay, AioveShowUI)
	else
		AioveShowUI()
	end
	task.delay(0.5, function() pcall(M.startDeferredBoot) end)
end
task.delay(0.6, function() if not M.shutdown and M.settings.startupDing ~= false then pcall(M.playStartupDing) end end)
print("[Aiove] 载入完成：如果看到这行但没界面，说明游戏屏蔽了 ScreenGui")
task.delay(6, function() if not M.shutdown and M.settings and M.settings.autoMap then pcall(M.autoRunByMap) end end)
task.delay(5, function() if not M.shutdown then pcall(M.authorAutoUpdate) end end)
pcall(M.trackLaunch)