-- ============================================================
-- 兼容层 0/5：执行器原语（跨执行器）
-- 适用：Delta / Wave / Codex / Fluxus / Arceus X 等
-- 原则：只补"不存在"的，绝不覆盖执行器原生实现
-- 作用：某个执行器缺 hookmetamethod / setclipboard / request 时，
--       脚本降级运行而不是直接报错退出
-- ============================================================
do
	-- 记下真实全局表（部分执行器会把 _G 换成沙箱）
	local G = _G
	-- 只在缺失时定义，永远不覆盖原生实现
	local function def(n, f)
		if G[n] == nil then
			G[n] = f
		end
	end

	-- 全局环境
	def("getgenv", function()
		return G
	end)

	-- 剪贴板：有的执行器只有 toclipboard，没有 setclipboard
	def("setclipboard", function(s)
		s = tostring(s or "")
		if type(G.toclipboard) == "function" then
			pcall(G.toclipboard, s)
			return
		end
		-- 退化：落盘，用户可以从文件取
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

	-- 执行器身份
	def("identifyexecutor", function()
		return "Unknown", "0"
	end)
	def("getexecutorname", function()
		return "Unknown"
	end)

	-- 元表 / hook 原语：不支持的执行器降级为"不 hook"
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
	-- HTTP：只在这两个接口全部缺失时才兜底，返回空 body
	def("request", function(o)
		return { StatusCode = 0, Body = "", Success = false }
	end)
	def("http_request", function(o)
		return { StatusCode = 0, Body = "", Success = false }
	end)
end

print("[Aiove] 载入开始（如果你的控制台看不到这行，说明执行器没跑起来）")
local M = {}
M.VERSION = "v.LFG.0.1.147"
M.BUILD = "b1244" -- 顶层变量集中存放（规避 200 局部变量上限）
--Aiove HUB 开源版本
--请各位开发者不要用于付费项目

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

-- 父级优先级：PlayerGui 一定可见；CoreGui 次之；gethui 放最后
-- （部分执行器的 gethui() 返回的是不渲染的隐藏容器，UI 建在那儿就"完全没反应"）
        -- 启动计时日志：每过一个阶段写一行，出问题能直接定位卡在哪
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
        -- 单实例保护：重复执行时先清理上一份，避免多份界面/循环叠在一起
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
	-- ===== 启动引导页（照视频样式）=====
	M.Splash = { gui = nil, bar = nil, pct = nil, tip = nil, sub = nil, done = false, step = 0 }
	function M.splashShow()
		pcall(function()
			if M.Splash.gui and M.Splash.gui.Parent then return end
			-- 父级多路兜底，最多等 2 秒：PlayerGui → M.UI_PARENT → gethui → CoreGui
			local function resolveParent()
				local p
				-- 优先放到最上层（CoreGui/gethui），保证不被别的东西盖住
				pcall(function() p = gethui and gethui() end)
				if not p then pcall(function() p = game:GetService("CoreGui") end) end
				if not p then pcall(function() p = M.LocalPlayer and M.LocalPlayer:FindFirstChildOfClass("PlayerGui") end) end
				if not p then pcall(function() p = M.UI_PARENT end) end
				return p
			end
			local parent
			for i = 1, 40 do
				parent = resolveParent()
				if parent then break end
				task.wait(0.05)
			end
			if not parent then
				if M.bootLog then M.bootLog("引导页: 没有可用父级") end
				return
			end
			local g = Instance.new("ScreenGui")
			g.Name = "AioveSplash"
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
			card.Size = UDim2.fromOffset(300, 260)
			card.BackgroundColor3 = Color3.fromRGB(24, 30, 42)
			card.BackgroundTransparency = 0.12
			card.BorderSizePixel = 0
			card.Parent = g
			local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 20); cc.Parent = card
			local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(120, 160, 200); stroke.Transparency = 0.6; stroke.Thickness = 1; stroke.Parent = card

			-- 圆形 logo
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
			mono.Text = "AIEH"
			mono.Parent = ring

			local title = Instance.new("TextLabel")
			title.Size = UDim2.new(1, 0, 0, 30)
			title.Position = UDim2.fromOffset(0, 116)
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.GothamBlack
			title.TextSize = 20
			title.TextColor3 = Color3.fromRGB(240, 245, 250)
			title.Text = "Aiove HUB"
			title.Parent = card

			local sub = Instance.new("TextLabel")
			sub.Size = UDim2.new(1, -32, 0, 34)
			sub.Position = UDim2.fromOffset(16, 146)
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
			track.Position = UDim2.new(0, 16, 0, 196)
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
			pct.Position = UDim2.new(1, -74, 0, 190)
			pct.BackgroundTransparency = 1
			pct.Font = Enum.Font.GothamBold
			pct.TextSize = 12
			pct.TextXAlignment = Enum.TextXAlignment.Right
			pct.TextColor3 = Color3.fromRGB(225, 232, 240)
			pct.Text = "5%"
			pct.Parent = card

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.fromOffset(150, 30)
			btn.Position = UDim2.new(0.5, -75, 0, 214)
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
			-- 右上角关闭按钮：卡住时能手动收掉引导页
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
				-- 次数按进度算，保证 100% 时正好是 5/5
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
	-- 按"字符"截断，不能按字节，否则中文会被切一半变成 ?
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
			M.settings.doubleJump = false
			M.settings.wallClimb = false
			M.settings.camWall = false
			M.settings.generalPull = false
		end)
		M.ActiveFeatures = {}
		pcall(function()
			if M.WindUI and M.WindUI.Notify then
				M.WindUI:Notify({Title = "全部关闭", Content = "所有功能已归零", Duration = 3})
			end
		end)
	end
	function M.checkUpdate()
		pcall(function()
			local url = "https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/Aiove.version?t=" .. tostring(os.time())
			local ok, body = pcall(function() return game:HttpGet(url) end)
			if not ok or type(body) ~= "string" then
				pcall(function() M.WindUI:Notify({Title="更新", Content="检查失败（网络不通）", Duration=4}) end)
				return
			end
			local remote = body:match("%S+")
			local local_ = tostring(M.VERSION or "")
			if not remote or remote == "" then return end
			if remote == local_ then
				pcall(function() M.WindUI:Notify({Title="更新", Content="已是最新版 " .. local_, Duration=4}) end)
			else
				pcall(function()
					M.WindUI:Notify({Title="有新版本", Content = "当前 " .. local_ .. "\n最新 " .. tostring(remote), Duration=8})
				end)
			end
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

	function M.accountCard()
		pcall(function()
			if M.AccCard and M.AccCard.Parent then return end
			local parent = gethui and gethui() or M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = "AioveAccount"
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
			-- 3 秒还没加载出来就换官方缩略图接口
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



        pcall(M.splashShow)   -- 父级一就绪立刻显示引导页
        M.bootLog("UI 父级就绪: " .. tostring(M.UI_PARENT))
-- 提示条等函数定义完之后再调用（见 AioveShowUI）

-- ============================================================
-- 基础反检测（客户端侧，常开，不可关闭；额外项可在面板里自选）
-- 只做三件"低强度"的事，不改任何游戏数据：
--   1) 过滤可疑远程上报（名字/参数里带 anticheat、flag、detect、report 之类）
--   2) 关停名字明显是本地反作弊的 LocalScript
--   3) 把自己创建的 GUI 收进 gethui，避免游戏扫描 PlayerGui 发现
-- ============================================================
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

-- ===== 安全拖拽：不用 Roblox 自带的 Draggable，避免和 WindUI 的全局拖拽互相打架 =====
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

	-- 任何时候手指松开都结束，不依赖某个 InputObject 的 End
	M.UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then stopDrag() end
	end)

	frame.Draggable = false
	return frame
end

-- ===== 数字行：滑条拖动 + 输入框直接输入 =====
function M.makeNumberRow(section, title, min, max, def, step, cb, inputMax)
	local inMax = tonumber(inputMax) or max
	local value = math.clamp(tonumber(def) or min, min, max)
	section:Slider({
		Title = title,
		Value = { Min = min, Max = max, Default = value },
		Step = step,
		Callback = function(v)
			value = math.clamp(tonumber(v) or value, min, max)
			pcall(cb, value)
		end
	})
	section:Input({
		Title = title .. " · 手动输入",
		Desc = "输入范围 " .. tostring(min) .. " ~ " .. tostring(inMax),
		Placeholder = tostring(value),
		Value = "",
		Callback = function(text)
			local n = tonumber(text)
			if not n then return end
			value = math.clamp(n, min, inMax)
			pcall(cb, value)
		end
	})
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
	-- 全图扫描：不止 PlayerScripts，连 ReplicatedStorage / 角色里的检测脚本一起关
	if M.settings and M.settings.stealthScan then
		pcall(function()
			local keywords = { "anticheat", "anti_cheat", "anti-cheat", "acguard", "guard", "detector", "detect", "protect", "hackcheck" }
			for _, obj in ipairs(game:GetDescendants()) do
				if obj:IsA("LocalScript") or obj:IsA("Script") then
					local nm = string.lower(obj.Name)
					for _, kw in ipairs(keywords) do
						if string.find(nm, kw, 1, true) then
							pcall(function() obj.Disabled = true end)
							-- 游戏保护：默认只禁用不销毁，避免把游戏拆坏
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
			-- 主面板 / 兼容面板不移走，避免"界面消失"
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

-- ===== 刀战 / 决斗类防护 =====
-- 这类游戏典型判定：客户端挥刀 -> Remote 上报"我打到了谁 + 命中位置" -> 服务器验距离/冷却
-- 能做的三件事：
--   ① 放大对方判定体积（Touched / 客户端射线更容易命中）
--   ② 命中位置钳制：把上报的坐标压回合法距离，服务器算出来的距离就永远合规
--   ③ 命中频率保护：不让你在冷却内狂发，避免"攻击过快"判定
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

-- ===== 防踢 / 防封（客户端能拦的部分）=====
-- 能拦：本地脚本调用 Player:Kick、本地发起的"踢人/封禁"远程
-- 拦不住：服务器直接踢你（服务器一句 Kick 就走，客户端无法阻止）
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

	-- 1) hook 自己的 Player:Kick（本地脚本想踢你时拦下）
	pcall(function()
		if type(hookfunction) == "function" and M.LocalPlayer then
			local oldKick = M.LocalPlayer.Kick
			hookfunction(oldKick, function() end)
		end
	end)

	-- 2) namecall hook：只拦 FireServer / InvokeServer 里带踢人字样的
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
	-- 零痕迹模式（默认）下不挂钩子：hookmetamethod 是最容易被扫到的特征
	if M.AC and M.AC.IsSafeMode and M.AC.IsSafeMode() then
		M.KickGuard.skipped = true
		return
	end
	M.KickGuard.Install()
end

-- ===== 防护 data 检查（部分 FPS 会给玩家挂属性/实例做标记）=====
-- 做法：定期扫自己身上、LocalPlayer、PlayerGui 上带 ac/cheat/detect/flag/report/data 字样的
-- 属性与实例，把标记抹掉；不删除游戏功能，只清"标记"类对象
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
		-- 清属性标记
		pcall(function()
			local attrs = obj:GetAttributes()
			for key in pairs(attrs) do
				if M.DataGuard.IsSuspect(key) then
					obj:SetAttribute(key, nil)
					M.DataGuard.cleaned = M.DataGuard.cleaned + 1
				end
			end
		end)
		-- 清游戏挂上的标记实例（只清名字可疑、且不是我们自己的）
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

-- ===== 游戏保护：别把自己的脚本搞成"破坏游戏" =====
-- ① 只禁用不销毁别人的脚本  ② 关闭时把改过的数值还原  ③ 限制瞬移频率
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

-- 限制瞬移频率：同一秒内超过上限就丢帧，避免把服务器搞崩
function M.GameGuard.AllowTeleport()
	if not M.GameGuard.enabled then return true end
	local now = math.floor(os.clock())
	local c = M.GameGuard.teleports[now] or 0
	if c >= 30 then return false end
	M.GameGuard.teleports[now] = c + 1
	-- 清理旧秒
	for k in pairs(M.GameGuard.teleports) do
		if k ~= now then M.GameGuard.teleports[k] = nil end
	end
	return true
end

-- ===== 通用防回拉：速度 / 跳跃 / 位置 一起管，不限于飞行 =====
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
		-- 速度被改回去就写回（只在自己没开加速时生效）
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

-- ===== 锁血（不死）：把自己的血量顶到天文数字并持续压制 =====
-- 注意：血量是"服务器说了算"的字段。能不能真的不死，取决于这游戏：
--   · 伤害在客户端结算 / 信任客户端血量  -> 完全锁死，别人也看你打不死
--   · 伤害纯服务器结算                    -> 本地视角不死，服务器仍可能判死
-- 所以它做的是"把本地血量一直顶满 + 禁掉死亡状态"，能做到的前提下尽可能硬
M.God = { enabled = false, conn = nil, charConn = nil, acc = 0 }

function M.God.Apply()
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if not hum then return end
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
end

function M.God.Stop()
	if M.God.conn then pcall(function() M.God.conn:Disconnect() end); M.God.conn = nil end
	if M.God.charConn then pcall(function() M.God.charConn:Disconnect() end); M.God.charConn = nil end
	-- 关掉锁血：血量与上限恢复成 100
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
	M.God.Apply()

	-- 重生后自动重新上锁
	pcall(function()
		M.God.charConn = M.LocalPlayer.CharacterAdded:Connect(function()
			task.wait(0.4)
			if M.God.enabled then M.God.Apply() end
		end)
	end)

	-- 持续压制血量（每 0.05 秒一次，避免每帧写属性）
	M.God.conn = M.RunService.Heartbeat:Connect(function(dt)
		if not M.God.enabled then return end
		M.God.acc = M.God.acc + dt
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

-- ===== 终极防拉回 v2：专治被拉回，但不再干扰飞行 =====
-- 之前的问题：飞行时每帧硬写 CFrame + 反复 ChangeState(Physics)
-- → 和飞行循环互相拉扯，角色被瞬移/穿地，表现就是"一飞就疯狂死亡"
-- 现在：飞行期间完全不插手；只在落地移动被拉回时纠正，且有冷却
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

	-- 掉血抢救：仅在没在飞时生效，1.5 秒最多一次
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

-- ===== 全局功能保护：不管用哪个功能，都自动套一层反检测 =====
-- 作用：① 每帧抢回网络所有权 ② 移动/飞行速度自动限速 ③ 清掉游戏挂在自己角色上的标记
M.Guard = { enabled = true, conn = nil, maxWalkSpeed = 300, maxFlySpeed = 600 }

function M.Guard.SpeedCap(v)
	-- 不再强制限速，只做提示（见 CheckSpeed）
	return v
end

function M.Guard.WalkCap(v)
	-- 不再强制限速，只做提示（见 CheckSpeed）
	return v
end

M.Guard.warned = {}

-- 超过安全阈值 → 弹窗提示，用户可以选「恢复」或「继续」
function M.Guard.CheckSpeed(kind, value)
	if not M.Guard.enabled then return end
	local limit = kind == "walk"
		and (tonumber(M.settings.guardWalk) or 300)
		or (tonumber(M.settings.guardFly) or 600)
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
	-- 降频到 4Hz：每帧 GetDescendants 是主要的卡顿来源
	task.spawn(function()
		while M.Guard.enabled do
			task.wait(0.25)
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

-- ===== 绕过反作弊：基础三项（默认常开） + 额外多选项（可单独或多选）=====
M.AC.extra = false
M.AC.extraConn = nil
M.AC.loopConn = nil
M.AC.flags = {
	speedProtect = false,   -- 速度/跳跃保护
	speedFix = false,       -- 速度防回拉（被服务器改回就立刻写回）
	loopDisable = false,    -- 持续清理反作弊脚本
	hideGuis = false,       -- 悬浮窗隐身
	teleportFix = false,    -- 回拉纠正
	stripMarks = false,     -- 清理身上标记
	keepOwner = false,      -- 保持网络所有权
	muteTelemetry = false,  -- 屏蔽遥测/日志上报
	antiKick = false,       -- 拦截 kick/ban 类远程
	hideCharacter = false,  -- 角色名随机，降低被别的脚本盯上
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
	-- 额外项关闭时把 GUI 放回可见位置（基础三项的隐身由基础开关决定）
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
			if M.AC.extraAcc % 6 ~= 0 then return end   -- 约 10Hz，别每帧扫
			local _, hum, root = M.GetCharacter(M.LocalPlayer)
			if not hum or not root then return end
			local F2 = M.AC.flags

			-- 速度防回拉：记住我们自己的速度，被游戏改掉就写回去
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

			-- 速度 / 跳跃保护
			if F2.speedProtect then
				if M.PlayerConfig.walkEnabled and hum.WalkSpeed ~= M.PlayerConfig.walkSpeed then
					hum.WalkSpeed = M.Guard.WalkCap(M.PlayerConfig.walkSpeed)
				end
				if M.PlayerConfig.jumpEnabled and hum.JumpPower ~= M.PlayerConfig.jumpPower then
					hum.JumpPower = M.PlayerConfig.jumpPower
				end
			end

			-- 回拉纠正：不是自己飞过去的瞬移，才认为是被服务器拉回
			if F2.teleportFix then
				local pos = root.Position
				if M.AC.lastPos and (pos - M.AC.lastPos).Magnitude > 60
					and root.AssemblyLinearVelocity.Magnitude < 5 then
					pcall(function()
						root.CFrame = CFrame.new(M.AC.lastPos) * (root.CFrame - root.CFrame.Position)
					end)
				else
					M.AC.lastPos = pos
				end
			end

			-- 保持网络所有权
			if F2.keepOwner then
				pcall(function() root:SetNetworkOwner(M.LocalPlayer) end)
			end

			-- 角色名随机（降低被观战/脚本检索的概率）
			if F2.hideCharacter then
				local ch = M.LocalPlayer.Character
				if ch and not ch:GetAttribute("AioveHidden") then
					pcall(function()
						ch.Name = M.AC.RandomName()
						ch:SetAttribute("AioveHidden", true)
					end)
				end
			end

			-- 清理游戏给自己挂的标记（Highlight / BillboardGui / Beam）
			if F2.stripMarks then
				local char = M.LocalPlayer.Character
				if char then
					for _, d in ipairs(char:GetDescendants()) do
						if d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("Beam") then
							pcall(function() d:Destroy() end)
						end
					end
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
	-- 单项打开时自动把「额外绕过」总闸也打开，否则改了不生效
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

-- 总防回拉：速度防回拉 + 回拉纠正 + 保持所有权 一起开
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

-- 零痕迹模式：默认开启。开启时不做任何 hook / 全图扫描 / 移 GUI，
-- 因为 getrawmetatable + __namecall 替换 + Destroy 别人脚本 都是强特征，很多游戏靠这个秒封。
function M.AC.IsSafeMode()
	return not (M.settings and M.settings.safeMode == false)
end

-- ===== 恶魔模式：把所有绕过项一次性拉满（最强，也最容易被检测）=====
M.AC.demonConn = nil

function M.AC.SetDemon(on)
	M.settings.demonMode = on and true or false
	if M.AC.demonConn then
		pcall(function() M.AC.demonConn:Disconnect() end)
		M.AC.demonConn = nil
	end
	if on then
		-- 关掉零痕迹，允许 hook 与扫描
		M.settings.safeMode = false
		M.settings.stealthScan = true
		M.AC.extra = true
		for k in pairs(M.AC.flags) do M.AC.flags[k] = true end
		M.AC.Enable(true)
		pcall(M.AC.DisableLocalChecks)
		M.AC.Refresh()
		-- 每 3 秒重新拉满一次，防止被游戏改回去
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
		M.AC.InstallHook()
		M.AC.DisableLocalChecks()
		-- 基础三项之三：GUI 隐身（只收悬浮窗类，主面板保留）
		if M.AC.hideBase ~= false then M.AC.HideGuis(true) end
	else
		M.AC.HideGuis(false)
	end
end

-- ============================================================
-- 踏空行走（顶层模块，面板与主界面共用）
-- 实现方式：每帧锁垂直位置，只清竖速、保留水平速度。
-- 不依赖客户端 Part，避免碰撞组 / 流式加载导致平台失效。
-- ============================================================
M.AirWalk = { enabled = false, conn = nil, floorY = nil }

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

	-- 踏空状态下没有真实地面，Humanoid 的跳跃会被拦；自己接管"跳一下抬一层"
	M.AirWalk.jumpConn = M.UserInputService.InputBegan:Connect(function(input, processed)
		if not M.AirWalk.enabled then return end
		if processed then return end
		local isJump = input.KeyCode == Enum.KeyCode.Space
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
		if isJump then
			M.AirWalk.floorY = (M.AirWalk.floorY or 0) + 8   -- 每次跳抬高 8 格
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

		-- 上升时把"空气地面"抬到新的最高点：一跳上一层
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

-- 启动哨兵：改成按需创建（默认不建，减少注入瞬间的特征）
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
        function M.SafeCall(fn, ...)
	local args = {
		...
	}
	local ok, result = pcall(function()
		return fn(unpack(args))
	end)
	if ok then
		return result
	end
end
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
        function M.GetPlayerJob(player)
	return player and player.Team and player.Team.Name or "Civilian"
end
        function M.EquipWeapon()
	local character, humanoid = M.GetCharacter(M.LocalPlayer)
	if not character or not humanoid then
		return
	end
	local current = character:FindFirstChildOfClass("Tool")
	if current then
		return current
	end
	local backpack = M.LocalPlayer:FindFirstChild("Backpack")
	if not backpack then
		return
	end
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then
			humanoid:EquipTool(item)
			task.wait(0.1)
			return character:FindFirstChildOfClass("Tool")
		end
	end
end

-- ============================================================
-- 兼容层 1/5：HTTP 抓取（执行器差异 / GitHub 被墙 / 限流）
-- 任何一步成功即返回，全部失败返回 nil，绝不抛错
-- ============================================================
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

-- 文件读写在不同执行器上可能缺失，统一包成安全版本
        -- POST 助手：执行器差异全兼容，返回 (ok, bodyOrStatus)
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
	-- 退化：用 Roblox 的 HttpService（需要游戏允许 HttpEnabled，通常不行，但先试）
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

-- ============================================================
-- 兼容层 2/5：Drawing（没有 Drawing 的执行器用占位对象，不报错）
-- ============================================================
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

-- ============================================================
-- 兼容层 3/5：WindUI 加载（多源 + 本地缓存 + 失败不中断脚本）
-- ============================================================
        M.WindUI = nil
        M.WINDUI_CACHE = "AioveHUB_WindUI.lua"
        M.WINDUI_SOURCES = {
	"https://gh-proxy.com/https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/AioveUI.lua",
	"https://ghproxy.net/https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/AioveUI.lua",
	"https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/AioveUI.lua",
	"https://raw.githubusercontent.com/LumiereSeren/UI/refs/heads/main/cyyWind.lua",
	"https://cdn.jsdelivr.net/gh/LumiereSeren/UI@main/cyyWind.lua"
}
        -- [Aiove] 修补 WindUI 拖拽：
-- 原库用 InputChanged 全局事件推窗口位置，手指在别的悬浮窗上松开时收不到 End，
-- 拖拽状态 F 会一直挂着，之后每次点悬浮窗都把窗口当作被拖动 -> 窗口一路往下飘出屏幕。
function M.PatchWindUI(src)
	if type(src) ~= "string" then return src end
	pcall(function()
		-- 1) 单帧位移过大视为残留状态，直接复位
		src = src:gsub("local M=L%.Position%-G",
			"local M=L.Position-G do local ax,ay=math.abs(M.X),math.abs(M.Y) if ax>220 or ay>220 then F=false C=nil return end end", 1)
		-- 2) 手指一抬起就强制结束拖拽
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
	src = M.PatchWindUI(src)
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

        function M.CompatLoadWindUI()
	-- 0) 内嵌库优先：不联网，SSL 失败也能用
	M.__embedErr = nil
	pcall(function()
		if M.WINDUI_B64 and M.b64decode then
			local src0 = M.b64decode(M.WINDUI_B64)
			M.__embedLen = type(src0) == "string" and #src0 or -1
			if type(src0) == "string" and #src0 > 10000 then
				local ui0, err0 = M.CompatCompileWindUI(src0)
				if ui0 then return ui0 end
				M.__embedErr = "内嵌编译失败: " .. tostring(err0)
			else
				M.__embedErr = "内嵌解码长度异常: " .. tostring(M.__embedLen)
			end
		else
			M.__embedErr = "内嵌数据或解码函数缺失"
		end
	end)

	-- 1) 再试本地缓存（命中后秒开，弱网/被墙也能用）
	local cached = M.CompatReadFile(M.WINDUI_CACHE)
	if cached and #cached >= 200 then
		local ui, err = M.CompatCompileWindUI(cached)
		if ui then
			return ui
		end
		warn("[Aiove HUB] 本地 UI 缓存失效（" .. tostring(err) .. "），改为联网获取")
	end
	-- 2) 多源联网获取
	local src = M.CompatFetchWindUISource()
	if not src then
		local extra = M.__embedErr and ("｜" .. tostring(M.__embedErr) .. "（解码 " .. tostring(M.__embedLen or "?") .. " 字节）") or ""
		return nil, "无法获取 UI 库源码（网络受限 / 无 HttpGet）" .. extra
	end
	return M.CompatCompileWindUI(src)
end
        -- 预取 WindUI 源码：脚本一开始就后台下载，与后续初始化并行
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
-- 后台加载 WindUI：网络卡住也不会挡住内置面板
-- 极速启动：跳过 WindUI（省掉 300KB+ 的下载与编译）
-- 后台加载 WindUI（编译 233KB 会阻塞主线程约 6 秒，所以推迟到界面出来之后再跑）
-- 直接同步加载 WindUI：启动即用完整界面
function M.loadWindUIAsync()
	if M.__windLoading then return end
	M.__windLoading = true
	if M.bootLog then M.bootLog("开始加载 WindUI") end
	local ok, ui, err = pcall(M.CompatLoadWindUI)
	if ok and ui then
		M.WindUI = ui
		if M.bootLog then M.bootLog("WindUI 就绪") end
		return true
	end
	M.WINDU_LOAD_ERR = tostring(ok and err or ui)
	if M.bootLog then M.bootLog("WindUI 失败: " .. tostring(M.WINDU_LOAD_ERR)) end
	return false
end

-- 错误包：救援模式启用时生成并上报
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
			for k, v in pairs(decoded) do
				M.settings[k] = v
			end
		end
	end
end
        function M.saveSettings()
	pcall(function()
		writefile(M.SETTINGS_FILE, M.HttpService:JSONEncode(M.settings))
	end)
end

-- ===== 完整配置快照（主题之外还包括 ESP / 自瞄 / 移动 / 绕过反作弊）=====
-- 顺序很重要：执行器自己的工作目录几乎一定可写；/sdcard 需要额外授权才写得了
M.PROFILE_FILES = { "AioveHUB_Profile.json", "/sdcard/Aivoe脚本/配置.json" }
M.profilePath = nil

function M.buildProfile()
	local p = { settings = {}, esp = {}, aim = {}, player = {}, ac = { flags = {} } }
	pcall(function() for k, v in pairs(M.settings) do if type(v) ~= "table" then p.settings[k] = v end end end)
	pcall(function() for k, v in pairs(M.ESP) do if type(v) ~= "table" then p.esp[k] = v end end end)
	pcall(function() for k, v in pairs(M.AimConfig) do if type(v) ~= "table" then p.aim[k] = v end end end)
	pcall(function() for k, v in pairs(M.PlayerConfig) do if type(v) ~= "table" then p.player[k] = v end end end)
	pcall(function()
		p.ac.extra = M.AC.extra and true or false
		for k, v in pairs(M.AC.flags) do p.ac.flags[k] = v and true or false end
	end)
	return p
end

function M.applyProfile(p)
	if type(p) ~= "table" then return end
	local function merge(dst, src)
		if type(dst) ~= "table" or type(src) ~= "table" then return end
		for k, v in pairs(src) do
			if type(v) ~= "table" and dst[k] ~= nil then dst[k] = v end
		end
	end
	merge(M.settings, p.settings)
	merge(M.ESP, p.esp)
	merge(M.AimConfig, p.aim)
	merge(M.PlayerConfig, p.player)
	if type(p.ac) == "table" then
		M.AC.extra = p.ac.extra and true or false
		merge(M.AC.flags, p.ac.flags)
	end
end

-- 探测哪个路径真的能写，存进 M.profilePath
function M.pickProfilePath()
	for _, path in ipairs(M.PROFILE_FILES) do
		local ok = pcall(function() writefile(path, '{"probe":1}') end)
		if ok then
			local back
			pcall(function() back = readfile(path) end)
			if type(back) == "string" and #back > 0 then
				M.profilePath = path
				return path
			end
		end
	end
	return nil
end

function M.saveProfile()
	pcall(function()
		local encoded = M.HttpService:JSONEncode(M.buildProfile())
		local saved = false
		for _, path in ipairs(M.PROFILE_FILES) do
			local ok = pcall(function() writefile(path, encoded) end)
			if ok then
				-- 写后读回校验，确认真的落盘
				local back = nil
				pcall(function() back = readfile(path) end)
				if type(back) == "string" and #back > 10 then
					saved = true
					M.profilePath = path
					break
				end
			end
		end
		if not saved then
			M.profileFallback = M.buildProfile()
			pcall(function() getgenv().AioveProfile = M.profileFallback end)
		end
		pcall(M.saveSettings)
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
		pcall(function() M.applyProfile(M.HttpService:JSONDecode(data)) end)
		return
	end
	-- 退路：本次会话内 getgenv 存的
	pcall(function()
		if type(getgenv().AioveProfile) == "table" then
			M.applyProfile(getgenv().AioveProfile)
		end
	end)
	if type(M.settings.profile) == "table" then
		M.applyProfile(M.settings.profile)
	end
end

-- 先恢复上次保存的设置，再计一次使用次数
M.loadSettings()
pcall(M.pickProfilePath)
M.settings.totalUses = (tonumber(M.settings.totalUses) or 0) + 1
M.saveProfile()

-- 自动保存：每 8 秒写一次，关窗时再写一次
task.spawn(function()
	while true do
		task.wait(3)
		pcall(M.saveProfile)
	end
end)
        -- 背景图（本项目仓库镜像，国内可加载）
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
        -- 使用统计：只上报"启动一次"，不含账号信息
M.COUNTER_NS = "aiove-hub"
M.COUNTER_KEY = "launch"
function M.trackLaunch()
	pcall(function()
		task.spawn(function()
			local base = "https://abacus.jasoncameron.dev/hit/" .. M.COUNTER_NS .. "/"
			-- 每次都 +1：累计启动
			pcall(function() game:HttpGet(base .. "launch?t=" .. tostring(os.time())) end)
			-- 每天一个 key：当天启动
			local d = os.date("%Y%m%d")
			pcall(function() game:HttpGet(base .. "day-" .. d .. "?t=" .. tostring(os.time())) end)
			-- 今日设备：每台设备每天只算一次
			local dflag = "AioveDayUser_" .. d .. ".dat"
			local done = false
			pcall(function() done = isfile and isfile(dflag) or false end)
			if not done then
				pcall(function() game:HttpGet(base .. "dayusers-" .. d .. "?t=" .. tostring(os.time())) end)
				pcall(function() writefile(dflag, os.date("%H:%M:%S")) end)
			end
			-- 每台设备只算一次：估算使用人数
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

-- 内嵌 WindUI 库（base64），避免网络 SSL 失败
M.WINDUI_B64 = table.concat({
"X19FTUJFRF9JQ09OUyA9IFs9PT09PVsKbG9jYWwgX19FTUJFRF9MVUNJREUgPSBbPT09WwotLSBUaGlzIGZpbGUgaXMgYXV0b21hdGljYWxseSBAZ2VuZXJhdGVkIGJ5IFRyZWUgSHViIENMSS4KCnJldHVybiB7CglbImEtYXJyb3ctZG93biJdID0gInJieGFzc2V0",
"aWQ6Ly85Mjg2NzU4MzYxMDA3MSIsCglbImEtYXJyb3ctdXAiXSA9ICJyYnhhc3NldGlkOi8vMTMyMzE4NTA0OTk5NzMzIiwKCVsiYS1sYXJnZS1zbWFsbCJdID0gInJieGFzc2V0aWQ6Ly8xMTE0OTE0OTY2NjAyMTYiLAoJWyJhY2Nlc3NpYmlsaXR5Il0gPSAicmJ4",
"YXNzZXRpZDovLzExNDAyOTk0NTMwMjAxNyIsCglbImFjdGl2aXR5Il0gPSAicmJ4YXNzZXRpZDovLzk0MjEyMDE2ODYxOTM2IiwKCVsiYWlyLXZlbnQiXSA9ICJyYnhhc3NldGlkOi8vODE1MTcyMjYwMTIzMjkiLAoJWyJhaXJwbGF5Il0gPSAicmJ4YXNzZXRpZDov",
"LzExNTAyMDc1OTMwOTE3OSIsCglbImFsYXJtLWNsb2NrLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzc2NDM3MzUyMDk5MTU3IiwKCVsiYWxhcm0tY2xvY2stbWludXMiXSA9ICJyYnhhc3NldGlkOi8vNzczNjQxNzk4NjMyMDUiLAoJWyJhbGFybS1jbG9jay1vZmYi",
"XSA9ICJyYnhhc3NldGlkOi8vOTc5MDQ4ODU4NzQ4MjMiLAoJWyJhbGFybS1jbG9jay1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzgwNDY4ODIyOTc5MjE0IiwKCVsiYWxhcm0tY2xvY2siXSA9ICJyYnhhc3NldGlkOi8vMTI2MjU5MDMyOTA3NTM1IiwKCVsiYWxhcm0t",
"c21va2UiXSA9ICJyYnhhc3NldGlkOi8vOTY5NjU0NDg0MTk2ODUiLAoJWyJhbGJ1bSJdID0gInJieGFzc2V0aWQ6Ly8xMjczNTgzMzExNjM2MDIiLAoJWyJhbGlnbi1jZW50ZXItaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly84MTU3MDU0OTIwOTQzNCIsCglb",
"ImFsaWduLWNlbnRlci12ZXJ0aWNhbCJdID0gInJieGFzc2V0aWQ6Ly8xMTg0NzA0NjM3NTI0NjYiLAoJWyJhbGlnbi1lbmQtaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly8xMzk1MDI5MDk3NDU0MjciLAoJWyJhbGlnbi1lbmQtdmVydGljYWwiXSA9ICJyYnhh",
"c3NldGlkOi8vOTY1Mjg4NjkwNTk1NTQiLAoJWyJhbGlnbi1ob3Jpem9udGFsLWRpc3RyaWJ1dGUtY2VudGVyIl0gPSAicmJ4YXNzZXRpZDovLzk3MjIwMDg2MTI2NjU2IiwKCVsiYWxpZ24taG9yaXpvbnRhbC1kaXN0cmlidXRlLWVuZCJdID0gInJieGFzc2V0aWQ6",
"Ly8xMDYxMjg1OTA3MDIwMjIiLAoJWyJhbGlnbi1ob3Jpem9udGFsLWRpc3RyaWJ1dGUtc3RhcnQiXSA9ICJyYnhhc3NldGlkOi8vNzYwNzQ2NjAwMDI5OTciLAoJWyJhbGlnbi1ob3Jpem9udGFsLWp1c3RpZnktY2VudGVyIl0gPSAicmJ4YXNzZXRpZDovLzc1NzMy",
"MzAyNzcyNDI3IiwKCVsiYWxpZ24taG9yaXpvbnRhbC1qdXN0aWZ5LWVuZCJdID0gInJieGFzc2V0aWQ6Ly8xMjkxNjc2MjY0MDIyODMiLAoJWyJhbGlnbi1ob3Jpem9udGFsLWp1c3RpZnktc3RhcnQiXSA9ICJyYnhhc3NldGlkOi8vMTMwMTYxODMwMzI1MjgxIiwK",
"CVsiYWxpZ24taG9yaXpvbnRhbC1zcGFjZS1hcm91bmQiXSA9ICJyYnhhc3NldGlkOi8vOTE2NDYxMDY3ODI5NTAiLAoJWyJhbGlnbi1ob3Jpem9udGFsLXNwYWNlLWJldHdlZW4iXSA9ICJyYnhhc3NldGlkOi8vMTAzODg2MDkzMDQ2OTkwIiwKCVsiYWxpZ24tc3Rh",
"cnQtaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly8xMjU2NzQ4MDQ2OTc3MjkiLAoJWyJhbGlnbi1zdGFydC12ZXJ0aWNhbCJdID0gInJieGFzc2V0aWQ6Ly8xMDUwMjAyMzAxNTQ4MjMiLAoJWyJhbGlnbi12ZXJ0aWNhbC1kaXN0cmlidXRlLWNlbnRlciJdID0g",
"InJieGFzc2V0aWQ6Ly85Mzc5MTE4MzYzNTUyNSIsCglbImFsaWduLXZlcnRpY2FsLWRpc3RyaWJ1dGUtZW5kIl0gPSAicmJ4YXNzZXRpZDovLzEzOTM1NDIyMzUxMTQzMyIsCglbImFsaWduLXZlcnRpY2FsLWRpc3RyaWJ1dGUtc3RhcnQiXSA9ICJyYnhhc3NldGlk",
"Oi8vNzQ5NjE5OTc4MjIxMjYiLAoJWyJhbGlnbi12ZXJ0aWNhbC1qdXN0aWZ5LWNlbnRlciJdID0gInJieGFzc2V0aWQ6Ly8xMzQ3NTQ2OTYxNjY1NjkiLAoJWyJhbGlnbi12ZXJ0aWNhbC1qdXN0aWZ5LWVuZCJdID0gInJieGFzc2V0aWQ6Ly85MjU2OTM4MTQ0MTk2",
"OSIsCglbImFsaWduLXZlcnRpY2FsLWp1c3RpZnktc3RhcnQiXSA9ICJyYnhhc3NldGlkOi8vOTk2OTI4NDQ1NzI3MTgiLAoJWyJhbGlnbi12ZXJ0aWNhbC1zcGFjZS1hcm91bmQiXSA9ICJyYnhhc3NldGlkOi8vOTYyMDYwMTI0NTkxOTAiLAoJWyJhbGlnbi12ZXJ0",
"aWNhbC1zcGFjZS1iZXR3ZWVuIl0gPSAicmJ4YXNzZXRpZDovLzEyNDk5ODA3NzM0OTcwNiIsCglbImFtYnVsYW5jZSJdID0gInJieGFzc2V0aWQ6Ly83ODU5OTk5NTE5MDY1MSIsCglbImFtcGVyc2FuZCJdID0gInJieGFzc2V0aWQ6Ly83NTI3MjkxNTczOTIwOSIs",
"CglbImFtcGVyc2FuZHMiXSA9ICJyYnhhc3NldGlkOi8vMTI2OTQ3MTkzNDU1OTk2IiwKCVsiYW1waG9yYSJdID0gInJieGFzc2V0aWQ6Ly8xMzczNzAzODk2MDQzNjQiLAoJWyJhbmNob3IiXSA9ICJyYnhhc3NldGlkOi8vOTIxODExNzIxMjM2MTgiLAoJWyJhbmdy",
"eSJdID0gInJieGFzc2V0aWQ6Ly83NDIzNzA1NjAwMDEwMyIsCglbImFubm95ZWQiXSA9ICJyYnhhc3NldGlkOi8vODAwNjQzNjkwNTIwMTEiLAoJWyJhbnRlbm5hIl0gPSAicmJ4YXNzZXRpZDovLzk5NjI4OTIzNTQwOTU2IiwKCVsiYW52aWwiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTAwMjAzMDI5ODQ1OTE5IiwKCVsiYXBlcnR1cmUiXSA9ICJyYnhhc3NldGlkOi8vODMzOTYxNTQ0NDk5NzIiLAoJWyJhcHAtd2luZG93LW1hYyJdID0gInJieGFzc2V0aWQ6Ly83OTU4NzIxNjExMzgxMSIsCglbImFwcC13aW5kb3ciXSA9ICJyYnhhc3Nl",
"dGlkOi8vOTMxNDIxNzY3NTcxODkiLAoJWyJhcHBsZSJdID0gInJieGFzc2V0aWQ6Ly8xMDQzNDkyNDI5MDI0NDIiLAoJWyJhcmNoaXZlLXJlc3RvcmUiXSA9ICJyYnhhc3NldGlkOi8vNzg5NTY2ODE5NDIxODgiLAoJWyJhcmNoaXZlLXgiXSA9ICJyYnhhc3NldGlk",
"Oi8vNzU4MzAxMTUwODgzOTUiLAoJWyJhcmNoaXZlIl0gPSAicmJ4YXNzZXRpZDovLzEyMjE4MDAyMDgxNDU3NCIsCglbImFybWNoYWlyIl0gPSAicmJ4YXNzZXRpZDovLzEwNTM4NDM1ODM3Mzk3MyIsCglbImFycm93LWJpZy1kb3duLWRhc2giXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTM3OTg3MjI5NTgyMDAyIiwKCVsiYXJyb3ctYmlnLWRvd24iXSA9ICJyYnhhc3NldGlkOi8vODEwODExNjQxNTg4ODUiLAoJWyJhcnJvdy1iaWctbGVmdC1kYXNoIl0gPSAicmJ4YXNzZXRpZDovLzk3ODI3NjIxMzU0Njc3IiwKCVsiYXJyb3ctYmlnLWxl",
"ZnQiXSA9ICJyYnhhc3NldGlkOi8vODU5NzMwOTI0OTI2NDEiLAoJWyJhcnJvdy1iaWctcmlnaHQtZGFzaCJdID0gInJieGFzc2V0aWQ6Ly8xMTc4MjU4MzQ5NzI0MDMiLAoJWyJhcnJvdy1iaWctcmlnaHQiXSA9ICJyYnhhc3NldGlkOi8vODI5NjA2NzY3NTU1OTAi",
"LAoJWyJhcnJvdy1iaWctdXAtZGFzaCJdID0gInJieGFzc2V0aWQ6Ly85OTI2MDE5NDMyNzQ4MyIsCglbImFycm93LWJpZy11cCJdID0gInJieGFzc2V0aWQ6Ly85MzEzNjk1NDc1NjE0OSIsCglbImFycm93LWRvd24tMC0xIl0gPSAicmJ4YXNzZXRpZDovLzEyMDk2",
"MTg5NjIxNzg3NSIsCglbImFycm93LWRvd24tMS0wIl0gPSAicmJ4YXNzZXRpZDovLzkzNDc0MjU1ODkxODUwIiwKCVsiYXJyb3ctZG93bi1hLXoiXSA9ICJyYnhhc3NldGlkOi8vOTk1NTQ1OTYyMDc5MDAiLAoJWyJhcnJvdy1kb3duLWZyb20tbGluZSJdID0gInJi",
"eGFzc2V0aWQ6Ly8xMzIwNDU4NDU4MDc3OTgiLAoJWyJhcnJvdy1kb3duLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vMTAyODk5MzI1MjM3MzY0IiwKCVsiYXJyb3ctZG93bi1uYXJyb3ctd2lkZSJdID0gInJieGFzc2V0aWQ6Ly8xMjkxMDUyNjE2NTUwNjEiLAoJWyJh",
"cnJvdy1kb3duLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzEyMzEwOTkyODYyNDk3NCIsCglbImFycm93LWRvd24tdG8tZG90Il0gPSAicmJ4YXNzZXRpZDovLzEwMTY3NTM1NTkzMTIyMSIsCglbImFycm93LWRvd24tdG8tbGluZSJdID0gInJieGFzc2V0aWQ6Ly84",
"NzA1MDQ3ODkzMTI1NCIsCglbImFycm93LWRvd24tdXAiXSA9ICJyYnhhc3NldGlkOi8vODU3ODAyNTg1NDk1NzciLAoJWyJhcnJvdy1kb3duLXdpZGUtbmFycm93Il0gPSAicmJ4YXNzZXRpZDovLzg4NDYxNzMzNDI1OTkxIiwKCVsiYXJyb3ctZG93bi16LWEiXSA9",
"ICJyYnhhc3NldGlkOi8vNzYxMTUyNzkzNjIyMzIiLAoJWyJhcnJvdy1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzk4NzY0OTYzNjIxNDM5IiwKCVsiYXJyb3ctbGVmdC1mcm9tLWxpbmUiXSA9ICJyYnhhc3NldGlkOi8vODc4NTc5MTQ0Mzc2MDMiLAoJWyJhcnJvdy1s",
"ZWZ0LXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzEzMTMyNDczMzA0ODQ0NyIsCglbImFycm93LWxlZnQtdG8tbGluZSJdID0gInJieGFzc2V0aWQ6Ly8xMTg2NDUxMzYwMjY5NzAiLAoJWyJhcnJvdy1sZWZ0Il0gPSAicmJ4YXNzZXRpZDovLzEwMjUzMTk0MTg0Mzcz",
"MyIsCglbImFycm93LXJpZ2h0LWZyb20tbGluZSJdID0gInJieGFzc2V0aWQ6Ly83NDA3MzYzOTgwOTM1NSIsCglbImFycm93LXJpZ2h0LWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vNzcwMTU3NTQzMDQzMDAiLAoJWyJhcnJvdy1yaWdodC10by1saW5lIl0gPSAicmJ4",
"YXNzZXRpZDovLzc4NjMyNTEwMzI5ODUyIiwKCVsiYXJyb3ctcmlnaHQiXSA9ICJyYnhhc3NldGlkOi8vMTEzNjkyMDA3MjQ0NjU0IiwKCVsiYXJyb3ctdXAtMC0xIl0gPSAicmJ4YXNzZXRpZDovLzEwNTI1NzgyMzk0MzAxNiIsCglbImFycm93LXVwLTEtMCJdID0g",
"InJieGFzc2V0aWQ6Ly8xMzQxNzU1MjE2OTM3OTgiLAoJWyJhcnJvdy11cC1hLXoiXSA9ICJyYnhhc3NldGlkOi8vNzc3NjM0MTY1OTUxNjAiLAoJWyJhcnJvdy11cC1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzgxMDE5ODg3NjQxNTI3IiwKCVsiYXJyb3ctdXAtZnJv",
"bS1kb3QiXSA9ICJyYnhhc3NldGlkOi8vMTI0NDA4NDk2NjczMjc1IiwKCVsiYXJyb3ctdXAtZnJvbS1saW5lIl0gPSAicmJ4YXNzZXRpZDovLzk1Nzc3NjY0NjI2NDUzIiwKCVsiYXJyb3ctdXAtbGVmdCJdID0gInJieGFzc2V0aWQ6Ly8xMjM0OTA1OTgyMzEyNjEi",
"LAoJWyJhcnJvdy11cC1uYXJyb3ctd2lkZSJdID0gInJieGFzc2V0aWQ6Ly83MzAwNjAyNDY3MjYzNiIsCglbImFycm93LXVwLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzEyOTI4MDYwODUzNTUyMyIsCglbImFycm93LXVwLXRvLWxpbmUiXSA9ICJyYnhhc3NldGlk",
"Oi8vMTA4ODE4MjA3ODEzNTM3IiwKCVsiYXJyb3ctdXAtd2lkZS1uYXJyb3ciXSA9ICJyYnhhc3NldGlkOi8vODc0Mzc0MjY5NTE1NjgiLAoJWyJhcnJvdy11cC16LWEiXSA9ICJyYnhhc3NldGlkOi8vMTA3NTQ2MTczNjExODg0IiwKCVsiYXJyb3ctdXAiXSA9ICJy",
"Ynhhc3NldGlkOi8vODkyODIzNzgyMzUzMTciLAoJWyJhcnJvd3MtdXAtZnJvbS1saW5lIl0gPSAicmJ4YXNzZXRpZDovLzEzMzcxMDAxNjkzODYyMSIsCglbImFzdGVyaXNrIl0gPSAicmJ4YXNzZXRpZDovLzg4NTUyNzUyMTA2NzIzIiwKCVsiYXQtc2lnbiJdID0g",
"InJieGFzc2V0aWQ6Ly83OTA1OTE1Mjg4OTE0NiIsCglbImF0b20iXSA9ICJyYnhhc3NldGlkOi8vNzMxNjc2OTY5ODE2NDgiLAoJWyJhdWRpby1saW5lcyJdID0gInJieGFzc2V0aWQ6Ly83MDkzMDY0MTgxOTI0MiIsCglbImF1ZGlvLXdhdmVmb3JtIl0gPSAicmJ4",
"YXNzZXRpZDovLzg2NDYyMDM2NjY1MjA5IiwKCVsiYXdhcmQiXSA9ICJyYnhhc3NldGlkOi8vMTMyNzQwMDg4MTU4NDE5IiwKCVsiYXhlIl0gPSAicmJ4YXNzZXRpZDovLzEzMjQwNTE5Nzg2MzI5NCIsCglbImF4aXMtM2QiXSA9ICJyYnhhc3NldGlkOi8vMTIyNDM4",
"Njc2NTQ2ODA0IiwKCVsiYmFieSJdID0gInJieGFzc2V0aWQ6Ly85MzQ3MjkyNjkzMzQ0MCIsCglbImJhY2twYWNrIl0gPSAicmJ4YXNzZXRpZDovLzE0MDQyMDIyNTM4NjAxOCIsCglbImJhZGdlLWFsZXJ0Il0gPSAicmJ4YXNzZXRpZDovLzEwMTgyOTIwMDA4MTk1",
"MSIsCglbImJhZGdlLWNlbnQiXSA9ICJyYnhhc3NldGlkOi8vMTMzMzQ1MDE4ODczMTU0IiwKCVsiYmFkZ2UtY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vNzYwNzg0OTUxNzgxNDkiLAoJWyJiYWRnZS1kb2xsYXItc2lnbiJdID0gInJieGFzc2V0aWQ6Ly8xMjcxMzk4",
"MDM1ODExNDEiLAoJWyJiYWRnZS1ldXJvIl0gPSAicmJ4YXNzZXRpZDovLzEyMDAxNjQ3NzY3NDY1OSIsCglbImJhZGdlLWluZGlhbi1ydXBlZSJdID0gInJieGFzc2V0aWQ6Ly83NTY1OTY4MjMwOTk4MSIsCglbImJhZGdlLWluZm8iXSA9ICJyYnhhc3NldGlkOi8v",
"MTMxOTk1MzczMjAxNDcyIiwKCVsiYmFkZ2UtamFwYW5lc2UteWVuIl0gPSAicmJ4YXNzZXRpZDovLzk5MDgxNTc0NTg4NjE1IiwKCVsiYmFkZ2UtbWludXMiXSA9ICJyYnhhc3NldGlkOi8vMTQwMzIxNTYxMTgzODgxIiwKCVsiYmFkZ2UtcGVyY2VudCJdID0gInJi",
"eGFzc2V0aWQ6Ly8xMjEzNTkyMjQyOTQ4ODUiLAoJWyJiYWRnZS1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzEwMDMyNTU3ODU2MTg2NiIsCglbImJhZGdlLXBvdW5kLXN0ZXJsaW5nIl0gPSAicmJ4YXNzZXRpZDovLzExOTY4ODIxNzI3OTQ0NCIsCglbImJhZGdlLXF1",
"ZXN0aW9uLW1hcmsiXSA9ICJyYnhhc3NldGlkOi8vMTIxNDY0OTYzNzM3NTAyIiwKCVsiYmFkZ2UtcnVzc2lhbi1ydWJsZSJdID0gInJieGFzc2V0aWQ6Ly8xMDg4Mzk0NjM2NTk4NjQiLAoJWyJiYWRnZS1zd2lzcy1mcmFuYyJdID0gInJieGFzc2V0aWQ6Ly85MTQ0",
"NzYwODM3Mjc0MCIsCglbImJhZGdlLXR1cmtpc2gtbGlyYSJdID0gInJieGFzc2V0aWQ6Ly8xMzc4Mzk5NjU4NzM1MjkiLAoJWyJiYWRnZS14Il0gPSAicmJ4YXNzZXRpZDovLzEyMjkzMTQzNDczMzg0MiIsCglbImJhZGdlIl0gPSAicmJ4YXNzZXRpZDovLzExNjYy",
"MDMxMjkxNzA4NCIsCglbImJhZ2dhZ2UtY2xhaW0iXSA9ICJyYnhhc3NldGlkOi8vODY5MjIyMTMwNTE5NTciLAoJWyJiYW4iXSA9ICJyYnhhc3NldGlkOi8vOTA3NjcwNDMwMTUyNDYiLAoJWyJiYW5hbmEiXSA9ICJyYnhhc3NldGlkOi8vMTQwNzEzNDIwMDU2MTc5",
"IiwKCVsiYmFuZGFnZSJdID0gInJieGFzc2V0aWQ6Ly8xMjk2NjAxMjk1OTA3NzAiLAoJWyJiYW5rbm90ZS1hcnJvdy1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzEzOTM2NjQ0OTM0NTE5OSIsCglbImJhbmtub3RlLWFycm93LXVwIl0gPSAicmJ4YXNzZXRpZDovLzEz",
"Mzc1ODM0MzA4MjUyOSIsCglbImJhbmtub3RlLXgiXSA9ICJyYnhhc3NldGlkOi8vOTUzNDg3MDE0MzgwNjUiLAoJWyJiYW5rbm90ZSJdID0gInJieGFzc2V0aWQ6Ly8xMDQ4NDAyMzE1MzY2NjgiLAoJWyJiYXJjb2RlIl0gPSAicmJ4YXNzZXRpZDovLzExODQ3MzAx",
"ODE0MzY4OSIsCglbImJhcnJlbCJdID0gInJieGFzc2V0aWQ6Ly8xMzA2NDcxMTU2MjI3NzQiLAoJWyJiYXNlbGluZSJdID0gInJieGFzc2V0aWQ6Ly8xMjQ2NzcxMzI1MTEyNzAiLAoJWyJiYXRoIl0gPSAicmJ4YXNzZXRpZDovLzc2MDMxNDAwMjk3OTQyIiwKCVsi",
"YmF0dGVyeS1jaGFyZ2luZyJdID0gInJieGFzc2V0aWQ6Ly84MDEzOTM1NzQ3MDA0NyIsCglbImJhdHRlcnktZnVsbCJdID0gInJieGFzc2V0aWQ6Ly83MDkwNjcxODI2ODk3MiIsCglbImJhdHRlcnktbG93Il0gPSAicmJ4YXNzZXRpZDovLzEzOTY1OTI1Njk4NDMx",
"NCIsCglbImJhdHRlcnktbWVkaXVtIl0gPSAicmJ4YXNzZXRpZDovLzEwNTkzNDA3OTM5ODkxNSIsCglbImJhdHRlcnktcGx1cyJdID0gInJieGFzc2V0aWQ6Ly85MTkzMTM0MTQ4Njk2NiIsCglbImJhdHRlcnktd2FybmluZyJdID0gInJieGFzc2V0aWQ6Ly8xMTUy",
"MzAwODM4MTcyNTciLAoJWyJiYXR0ZXJ5Il0gPSAicmJ4YXNzZXRpZDovLzcwNzY1ODAwMzQ2MTg5IiwKCVsiYmVha2VyIl0gPSAicmJ4YXNzZXRpZDovLzgwOTAyNTM5OTk1NTIwIiwKCVsiYmVhbi1vZmYiXSA9ICJyYnhhc3NldGlkOi8vOTgxNjQ0MzY2MDg3MTQi",
"LAoJWyJiZWFuIl0gPSAicmJ4YXNzZXRpZDovLzg5NDkxOTY3MDc2ODY5IiwKCVsiYmVkLWRvdWJsZSJdID0gInJieGFzc2V0aWQ6Ly83MzgyMDE5MzIxMjkxMSIsCglbImJlZC1zaW5nbGUiXSA9ICJyYnhhc3NldGlkOi8vMTEzNDIzOTQwODgwNjM0IiwKCVsiYmVk",
"Il0gPSAicmJ4YXNzZXRpZDovLzk3NzI2NTI5MDMyOTI1IiwKCVsiYmVlZiJdID0gInJieGFzc2V0aWQ6Ly8xMDU4NTAxNjIzMTg5MTUiLAoJWyJiZWVyLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMjAzMzMxMzQ3MzYzNjEiLAoJWyJiZWVyIl0gPSAicmJ4YXNzZXRp",
"ZDovLzExNjQwNDk3ODgwNzc0NCIsCglbImJlbGwtZG90Il0gPSAicmJ4YXNzZXRpZDovLzkzMTYxMjc3MTE4ODEwIiwKCVsiYmVsbC1lbGVjdHJpYyJdID0gInJieGFzc2V0aWQ6Ly8xMDAyNzc3NjcyNjY5ODMiLAoJWyJiZWxsLW1pbnVzIl0gPSAicmJ4YXNzZXRp",
"ZDovLzEyNjMzNDg5MDQ0OTcyNyIsCglbImJlbGwtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzc4NTYwMDQ2MTE4OTMwIiwKCVsiYmVsbC1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzc3MDE0MzMzNzk1ODM2IiwKCVsiYmVsbC1yaW5nIl0gPSAicmJ4YXNzZXRpZDovLzk0",
"NjEyMTI4OTEzOTQxIiwKCVsiYmVsbCJdID0gInJieGFzc2V0aWQ6Ly85NzM5MjY5NjMxMTkwMiIsCglbImJldHdlZW4taG9yaXpvbnRhbC1lbmQiXSA9ICJyYnhhc3NldGlkOi8vODE2MDI3NzQ3OTQzMjIiLAoJWyJiZXR3ZWVuLWhvcml6b250YWwtc3RhcnQiXSA9",
"ICJyYnhhc3NldGlkOi8vNzYxMTIzODQ5Mjk4NDYiLAoJWyJiZXR3ZWVuLXZlcnRpY2FsLWVuZCJdID0gInJieGFzc2V0aWQ6Ly83MjgxNzYxMjU3MTYzMSIsCglbImJldHdlZW4tdmVydGljYWwtc3RhcnQiXSA9ICJyYnhhc3NldGlkOi8vODUyNzgzMTIxOTAzMDEi",
"LAoJWyJiaWNlcHMtZmxleGVkIl0gPSAicmJ4YXNzZXRpZDovLzgyMDA0NDYyMDAzOTM2IiwKCVsiYmlrZSJdID0gInJieGFzc2V0aWQ6Ly8xMDI5MzAzMjIyNDYwMzUiLAoJWyJiaW5hcnkiXSA9ICJyYnhhc3NldGlkOi8vOTE3NTE5NTM5NTAwODgiLAoJWyJiaW5v",
"Y3VsYXJzIl0gPSAicmJ4YXNzZXRpZDovLzEwMTQ2MDAwMzI2Nzg5NiIsCglbImJpb2hhemFyZCJdID0gInJieGFzc2V0aWQ6Ly85NTk1NjUzMjkwMDQzMiIsCglbImJpcmQiXSA9ICJyYnhhc3NldGlkOi8vMTMyMjg0MTQ1MTE3MzcxIiwKCVsiYmlyZGhvdXNlIl0g",
"PSAicmJ4YXNzZXRpZDovLzgzOTk5MTU3NDAxNDMzIiwKCVsiYml0Y29pbiJdID0gInJieGFzc2V0aWQ6Ly85NTQ1OTI0MDQ0MjkzOCIsCglbImJsZW5kIl0gPSAicmJ4YXNzZXRpZDovLzExMTY3OTYxMjE4NTI1NyIsCglbImJsaW5kcyJdID0gInJieGFzc2V0aWQ6",
"Ly83MTE2NDE2NTI4MzkyNSIsCglbImJsb2NrcyJdID0gInJieGFzc2V0aWQ6Ly83MjIxMjY5MzM1NzczNyIsCglbImJsdWV0b290aC1jb25uZWN0ZWQiXSA9ICJyYnhhc3NldGlkOi8vOTYzMTUxMzQwMDI5ODUiLAoJWyJibHVldG9vdGgtb2ZmIl0gPSAicmJ4YXNz",
"ZXRpZDovLzgwNjAwMDQ0MjE4MTE3IiwKCVsiYmx1ZXRvb3RoLXNlYXJjaGluZyJdID0gInJieGFzc2V0aWQ6Ly8xMDA2NzMwMTk2MDY0MjYiLAoJWyJibHVldG9vdGgiXSA9ICJyYnhhc3NldGlkOi8vOTA1MDY1NzMxMzk0NDMiLAoJWyJib2xkIl0gPSAicmJ4YXNz",
"ZXRpZDovLzExNjE0MTQ3MDAxOTE2NiIsCglbImJvbHQiXSA9ICJyYnhhc3NldGlkOi8vMTAyODgxMjUxNDE3NDg0IiwKCVsiYm9tYiJdID0gInJieGFzc2V0aWQ6Ly8xMzkyMjM4MDA5MjQ2MzYiLAoJWyJib25lIl0gPSAicmJ4YXNzZXRpZDovLzExMTI0MjE1MzQ3",
"NDExNSIsCglbImJvb2stYSJdID0gInJieGFzc2V0aWQ6Ly8xMDQwNjcyNzU2NTg0NjUiLAoJWyJib29rLWFsZXJ0Il0gPSAicmJ4YXNzZXRpZDovLzEyNDE1OTkyODA0NDg1MyIsCglbImJvb2stYXVkaW8iXSA9ICJyYnhhc3NldGlkOi8vMTA5MjA4MTQ4MzE3MDM3",
"IiwKCVsiYm9vay1jaGVjayJdID0gInJieGFzc2V0aWQ6Ly8xMTU5OTk2NTYwODE2OTYiLAoJWyJib29rLWNvcHkiXSA9ICJyYnhhc3NldGlkOi8vMTA4NTQzNDA3NDkyMDA1IiwKCVsiYm9vay1kYXNoZWQiXSA9ICJyYnhhc3NldGlkOi8vMTI3NDMwNzg0Nzk1OTU4",
"IiwKCVsiYm9vay1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzEwMTAxMTczMDEyODIyMiIsCglbImJvb2staGVhZHBob25lcyJdID0gInJieGFzc2V0aWQ6Ly8xMDg2NzAyMDA3OTk1NzQiLAoJWyJib29rLWhlYXJ0Il0gPSAicmJ4YXNzZXRpZDovLzExMjc4ODg0NTEz",
"NTI4NCIsCglbImJvb2staW1hZ2UiXSA9ICJyYnhhc3NldGlkOi8vODA4MDgyODU3NTcyMjYiLAoJWyJib29rLWtleSJdID0gInJieGFzc2V0aWQ6Ly8xMTYwMjQ0MjYxNzA3MDUiLAoJWyJib29rLWxvY2siXSA9ICJyYnhhc3NldGlkOi8vMTE4NzY1MDYxMjIwNTcx",
"IiwKCVsiYm9vay1tYXJrZWQiXSA9ICJyYnhhc3NldGlkOi8vNzMyMTEwMjQyNTE3ODAiLAoJWyJib29rLW1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzExMjcyNDk2MjA0NjI4MiIsCglbImJvb2stb3Blbi1jaGVjayJdID0gInJieGFzc2V0aWQ6Ly8xMzA4NDgzNjI0",
"OTI2NjciLAoJWyJib29rLW9wZW4tdGV4dCJdID0gInJieGFzc2V0aWQ6Ly8xMDA2Mjk1Mjg2NzIxOTUiLAoJWyJib29rLW9wZW4iXSA9ICJyYnhhc3NldGlkOi8vMTI5ODQ1MzI2ODEwMzkyIiwKCVsiYm9vay1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzE0MDI2Nzc4",
"NTA1MTIzMyIsCglbImJvb2stdGV4dCJdID0gInJieGFzc2V0aWQ6Ly85NDAxMTc3MjQ4NDIzMiIsCglbImJvb2stdHlwZSJdID0gInJieGFzc2V0aWQ6Ly85NzgxNzMwNDcyNTQ0MyIsCglbImJvb2stdXAtMiJdID0gInJieGFzc2V0aWQ6Ly8xMzAxNjE2MjA4NTM2",
"NjUiLAoJWyJib29rLXVwIl0gPSAicmJ4YXNzZXRpZDovLzk4NjQwMTc0MDc5MTkwIiwKCVsiYm9vay11c2VyIl0gPSAicmJ4YXNzZXRpZDovLzEyODQ4OTE4OTI0MDUyMyIsCglbImJvb2steCJdID0gInJieGFzc2V0aWQ6Ly8xMTg3NTQ1NDgxODY1MzciLAoJWyJi",
"b29rIl0gPSAicmJ4YXNzZXRpZDovLzEyNTM4MzI3OTY5NTY3MiIsCglbImJvb2ttYXJrLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzkzOTQwNDQzMzQ3OTg2IiwKCVsiYm9va21hcmstbWludXMiXSA9ICJyYnhhc3NldGlkOi8vOTY4MDcwOTYwMzk5MTAiLAoJWyJi",
"b29rbWFyay1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzEyMTQ2OTcyNDQ5MTYxNSIsCglbImJvb2ttYXJrLXgiXSA9ICJyYnhhc3NldGlkOi8vMTEyMjcyMzQyNTg0NzA2IiwKCVsiYm9va21hcmsiXSA9ICJyYnhhc3NldGlkOi8vMTIxMDkzMTQ5MzI2MjM5IiwKCVsi",
"Ym9vbS1ib3giXSA9ICJyYnhhc3NldGlkOi8vOTk5MDEzMjI1MzU4NjgiLAoJWyJib3QtbWVzc2FnZS1zcXVhcmUiXSA9ICJyYnhhc3NldGlkOi8vOTYxNDUzMzAyOTI0NzgiLAoJWyJib3Qtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzE0MDQxNzY5MDU2MDAxMyIsCglb",
"ImJvdCJdID0gInJieGFzc2V0aWQ6Ly84MDQ1MTY4Njc0NDg2MCIsCglbImJvdHRsZS13aW5lIl0gPSAicmJ4YXNzZXRpZDovLzEzMTY3NTQwMzE5NjkyMSIsCglbImJvdy1hcnJvdyJdID0gInJieGFzc2V0aWQ6Ly8xMjQwODk2NTUxNTAzNzUiLAoJWyJib3giXSA9",
"ICJyYnhhc3NldGlkOi8vMTAxNzY4MTU1NTk5NzAwIiwKCVsiYm94ZXMiXSA9ICJyYnhhc3NldGlkOi8vMTM2MzcyNjE3NTc4MzU1IiwKCVsiYnJhY2VzIl0gPSAicmJ4YXNzZXRpZDovLzExNzc2MTA5NDcwNDA0MSIsCglbImJyYWNrZXRzIl0gPSAicmJ4YXNzZXRp",
"ZDovLzc0MzY4OTk1NzI4MDk5IiwKCVsiYnJhaW4tY2lyY3VpdCJdID0gInJieGFzc2V0aWQ6Ly83MDU0Nzk2MjQxMDIwMiIsCglbImJyYWluLWNvZyJdID0gInJieGFzc2V0aWQ6Ly8xMzIwMzkyMDU1MDE1MzgiLAoJWyJicmFpbiJdID0gInJieGFzc2V0aWQ6Ly85",
"MjQyNDEwNzMwMzE3NyIsCglbImJyaWNrLXdhbGwtZmlyZSJdID0gInJieGFzc2V0aWQ6Ly85Mjk4MDU4ODcwNTUyMCIsCglbImJyaWNrLXdhbGwtc2hpZWxkIl0gPSAicmJ4YXNzZXRpZDovLzc1OTU0NDMyNzc1MDcxIiwKCVsiYnJpY2std2FsbCJdID0gInJieGFz",
"c2V0aWQ6Ly8xMTI4Nzg1MjIyNTg4MjEiLAoJWyJicmllZmNhc2UtYnVzaW5lc3MiXSA9ICJyYnhhc3NldGlkOi8vMTI5MTM1MTI1MjA3MjgzIiwKCVsiYnJpZWZjYXNlLWNvbnZleW9yLWJlbHQiXSA9ICJyYnhhc3NldGlkOi8vMTA4NjY1NzI1NjUzNzE0IiwKCVsi",
"YnJpZWZjYXNlLW1lZGljYWwiXSA9ICJyYnhhc3NldGlkOi8vMTE5OTE3NzU2MzM0MDg3IiwKCVsiYnJpZWZjYXNlIl0gPSAicmJ4YXNzZXRpZDovLzk2NzU0MTg4MTY0MjI1IiwKCVsiYnJpbmctdG8tZnJvbnQiXSA9ICJyYnhhc3NldGlkOi8vMTMyOTc1OTAzNTUz",
"NzQ4IiwKCVsiYnJ1c2gtY2xlYW5pbmciXSA9ICJyYnhhc3NldGlkOi8vNzE3Mjg5Nzc0NDg4MDUiLAoJWyJicnVzaCJdID0gInJieGFzc2V0aWQ6Ly8xMjcwMzU1MzU3OTk2NDAiLAoJWyJidWJibGVzIl0gPSAicmJ4YXNzZXRpZDovLzEwNjE4MzQyNDE2ODIyNyIs",
"CglbImJ1Zy1vZmYiXSA9ICJyYnhhc3NldGlkOi8vODgwMjAwMjUwNDkyNDUiLAoJWyJidWctcGxheSJdID0gInJieGFzc2V0aWQ6Ly84MDEwNzk1NTg4ODA5MiIsCglbImJ1ZyJdID0gInJieGFzc2V0aWQ6Ly84MzYyNjQwODkyNTQzOCIsCglbImJ1aWxkaW5nLTIi",
"XSA9ICJyYnhhc3NldGlkOi8vNzc4NzM3NzU2MTE5NTEiLAoJWyJidWlsZGluZyJdID0gInJieGFzc2V0aWQ6Ly8xMTA2MTYyNTg5ODMwODIiLAoJWyJidXMtZnJvbnQiXSA9ICJyYnhhc3NldGlkOi8vODk4NjM0MzI0NTYwNDUiLAoJWyJidXMiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTMzNzk4NDY5NzE3NDYzIiwKCVsiY2FibGUtY2FyIl0gPSAicmJ4YXNzZXRpZDovLzEyODY0MzY4MjIwNTU5NiIsCglbImNhYmxlIl0gPSAicmJ4YXNzZXRpZDovLzEyODQ0OTk0NDUwNDkwMSIsCglbImNha2Utc2xpY2UiXSA9ICJyYnhhc3NldGlkOi8v",
"MTM2NzY5ODI4NDEzMjQyIiwKCVsiY2FrZSJdID0gInJieGFzc2V0aWQ6Ly8xMDMxMzE1OTA1MDMyNzUiLAoJWyJjYWxjdWxhdG9yIl0gPSAicmJ4YXNzZXRpZDovLzc0OTE1NzE2NTI5NjQ2IiwKCVsiY2FsZW5kYXItMSJdID0gInJieGFzc2V0aWQ6Ly85ODQ1ODM2",
"NDE3MTA0NCIsCglbImNhbGVuZGFyLWFycm93LWRvd24iXSA9ICJyYnhhc3NldGlkOi8vMTA4NDE1NzM2NTQzNDM3IiwKCVsiY2FsZW5kYXItYXJyb3ctdXAiXSA9ICJyYnhhc3NldGlkOi8vNzA1NzQ2NTQxMDkxMTgiLAoJWyJjYWxlbmRhci1jaGVjay0yIl0gPSAi",
"cmJ4YXNzZXRpZDovLzEyMDIzMTE3MDI0ODI3NiIsCglbImNhbGVuZGFyLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzcxNTUxMDE5NDY1NzQ4IiwKCVsiY2FsZW5kYXItY2xvY2siXSA9ICJyYnhhc3NldGlkOi8vMTE5MTMyMTUyNTk0NTk1IiwKCVsiY2FsZW5kYXIt",
"Y29nIl0gPSAicmJ4YXNzZXRpZDovLzEyMjQwMjE3MjM2MDI4NyIsCglbImNhbGVuZGFyLWRheXMiXSA9ICJyYnhhc3NldGlkOi8vOTkwNzIwMTc1Njg1OTUiLAoJWyJjYWxlbmRhci1mb2xkIl0gPSAicmJ4YXNzZXRpZDovLzExNzM2ODg3MTI3MDM5NCIsCglbImNh",
"bGVuZGFyLWhlYXJ0Il0gPSAicmJ4YXNzZXRpZDovLzg4ODM5MDA4MTAzNjc2IiwKCVsiY2FsZW5kYXItbWludXMtMiJdID0gInJieGFzc2V0aWQ6Ly85ODg0NjE3MDI3OTg5MSIsCglbImNhbGVuZGFyLW1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzEzNzM1NDMxODky",
"NDM4MyIsCglbImNhbGVuZGFyLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMDk3MjYxNTE3NDkyMTciLAoJWyJjYWxlbmRhci1wbHVzLTIiXSA9ICJyYnhhc3NldGlkOi8vMTEyMjY0NTYyMDkzODgzIiwKCVsiY2FsZW5kYXItcGx1cyJdID0gInJieGFzc2V0aWQ6Ly8x",
"MjUyNjYxMTUyNDk4NDMiLAoJWyJjYWxlbmRhci1yYW5nZSJdID0gInJieGFzc2V0aWQ6Ly8xMDM2NDE4NDkyNDc1NzYiLAoJWyJjYWxlbmRhci1zZWFyY2giXSA9ICJyYnhhc3NldGlkOi8vOTIwMTAwODMyMjM2MzQiLAoJWyJjYWxlbmRhci1zeW5jIl0gPSAicmJ4",
"YXNzZXRpZDovLzc4MDgyMjE4NDk5Njk3IiwKCVsiY2FsZW5kYXIteC0yIl0gPSAicmJ4YXNzZXRpZDovLzEwNzUxODA1MTA2MTE0NyIsCglbImNhbGVuZGFyLXgiXSA9ICJyYnhhc3NldGlkOi8vMTA2NzAzMzc0ODA2NTAwIiwKCVsiY2FsZW5kYXIiXSA9ICJyYnhh",
"c3NldGlkOi8vMTE0NzkyNzAwODE0MDM1IiwKCVsiY2FtZXJhLW9mZiJdID0gInJieGFzc2V0aWQ6Ly84MTA1NzYzNjgzNTI1NiIsCglbImNhbWVyYSJdID0gInJieGFzc2V0aWQ6Ly83OTk1MDMzOTk0MzA2NyIsCglbImNhbmR5LWNhbmUiXSA9ICJyYnhhc3NldGlk",
"Oi8vNzE2ODk0Njg3NzI0OTIiLAoJWyJjYW5keS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTEwMjMyNzUyMzE0ODMyIiwKCVsiY2FuZHkiXSA9ICJyYnhhc3NldGlkOi8vMTA3ODEyMTI5MTU0Njc4IiwKCVsiY2FubmFiaXMiXSA9ICJyYnhhc3NldGlkOi8vOTg3OTIw",
"MDY1Mzg2MDEiLAoJWyJjYXB0aW9ucy1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTA1MjIzNTQ1MzY0MTkzIiwKCVsiY2FwdGlvbnMiXSA9ICJyYnhhc3NldGlkOi8vMTA0OTYwMjI1MDMxNDQ1IiwKCVsiY2FyLWZyb250Il0gPSAicmJ4YXNzZXRpZDovLzg3MzgwOTQy",
"NzM5MDYzIiwKCVsiY2FyLXRheGktZnJvbnQiXSA9ICJyYnhhc3NldGlkOi8vMTIyNDU1NDAzMzg0MDU3IiwKCVsiY2FyIl0gPSAicmJ4YXNzZXRpZDovLzEyMTA2NTkzMzQ2MjU4MiIsCglbImNhcmF2YW4iXSA9ICJyYnhhc3NldGlkOi8vMTIwMDcwOTc5NDcxNzgz",
"IiwKCVsiY2FyZC1zaW0iXSA9ICJyYnhhc3NldGlkOi8vMTM0NDkwNTUwMDk1NzcxIiwKCVsiY2Fycm90Il0gPSAicmJ4YXNzZXRpZDovLzExOTExODIyMTQ0NDMwNCIsCglbImNhc2UtbG93ZXIiXSA9ICJyYnhhc3NldGlkOi8vMTI5MzAzMTMwNjAzMjQxIiwKCVsi",
"Y2FzZS1zZW5zaXRpdmUiXSA9ICJyYnhhc3NldGlkOi8vMTI1NDEwMjczMjkzMDU2IiwKCVsiY2FzZS11cHBlciJdID0gInJieGFzc2V0aWQ6Ly8xMTE2MzM0MzM1MzEzMjUiLAoJWyJjYXNzZXR0ZS10YXBlIl0gPSAicmJ4YXNzZXRpZDovLzEzNzA2NTc4ODkzNDE1",
"NyIsCglbImNhc3QiXSA9ICJyYnhhc3NldGlkOi8vOTgyMDIyNDU5MjIwNzEiLAoJWyJjYXN0bGUiXSA9ICJyYnhhc3NldGlkOi8vMTE5Mjc1MDc3MTg3Nzg0IiwKCVsiY2F0Il0gPSAicmJ4YXNzZXRpZDovLzEyNDI1MjE1MzQwNDkzMSIsCglbImNjdHYiXSA9ICJy",
"Ynhhc3NldGlkOi8vOTk5Nzk4OTQ3NjY2MjQiLAoJWyJjaGFydC1hcmVhIl0gPSAicmJ4YXNzZXRpZDovLzEyMzQ0NjQzNjc2MjM2NiIsCglbImNoYXJ0LWJhci1iaWciXSA9ICJyYnhhc3NldGlkOi8vNzIzMzY4MjQ5ODYwNDQiLAoJWyJjaGFydC1iYXItZGVjcmVh",
"c2luZyJdID0gInJieGFzc2V0aWQ6Ly8xMDcyMTc0NTkwNDQ5NjMiLAoJWyJjaGFydC1iYXItaW5jcmVhc2luZyJdID0gInJieGFzc2V0aWQ6Ly84ODI2ODkwNTk5ODU3MSIsCglbImNoYXJ0LWJhci1zdGFja2VkIl0gPSAicmJ4YXNzZXRpZDovLzk4NDc4NzUxMTEz",
"MDI0IiwKCVsiY2hhcnQtYmFyIl0gPSAicmJ4YXNzZXRpZDovLzEwNTM4OTgxNjM4NDEwOCIsCglbImNoYXJ0LWNhbmRsZXN0aWNrIl0gPSAicmJ4YXNzZXRpZDovLzEyNTY3Njg5ODYxNTY5NyIsCglbImNoYXJ0LWNvbHVtbi1iaWciXSA9ICJyYnhhc3NldGlkOi8v",
"OTg1OTg3MzMyMTA3ODciLAoJWyJjaGFydC1jb2x1bW4tZGVjcmVhc2luZyJdID0gInJieGFzc2V0aWQ6Ly83MzU4NjEzNzM3MzU2MyIsCglbImNoYXJ0LWNvbHVtbi1pbmNyZWFzaW5nIl0gPSAicmJ4YXNzZXRpZDovLzEyMDQyMTYxNTA2ODYwMSIsCglbImNoYXJ0",
"LWNvbHVtbi1zdGFja2VkIl0gPSAicmJ4YXNzZXRpZDovLzg2MDMxNDQ5Njc1MTA1IiwKCVsiY2hhcnQtY29sdW1uIl0gPSAicmJ4YXNzZXRpZDovLzk3OTE1OTk1NTM4NTgwIiwKCVsiY2hhcnQtZ2FudHQiXSA9ICJyYnhhc3NldGlkOi8vODg4MTE2NjA1NTU5NDAi",
"LAoJWyJjaGFydC1saW5lIl0gPSAicmJ4YXNzZXRpZDovLzEwMTgzMzE1NjA1NTYxOCIsCglbImNoYXJ0LW5ldHdvcmsiXSA9ICJyYnhhc3NldGlkOi8vMTA0MDI3ODgyNjkzNTYxIiwKCVsiY2hhcnQtbm8tYXhlcy1jb2x1bW4tZGVjcmVhc2luZyJdID0gInJieGFz",
"c2V0aWQ6Ly8xMjMzNzE3MTcxOTI1NDIiLAoJWyJjaGFydC1uby1heGVzLWNvbHVtbi1pbmNyZWFzaW5nIl0gPSAicmJ4YXNzZXRpZDovLzE0MDM4MzgzMDk0MzA0OSIsCglbImNoYXJ0LW5vLWF4ZXMtY29sdW1uIl0gPSAicmJ4YXNzZXRpZDovLzk0MDc4NzUxMTcw",
"MzUxIiwKCVsiY2hhcnQtbm8tYXhlcy1jb21iaW5lZCJdID0gInJieGFzc2V0aWQ6Ly8xMjE0MjQyMzMxNjE5MTIiLAoJWyJjaGFydC1uby1heGVzLWdhbnR0Il0gPSAicmJ4YXNzZXRpZDovLzEzMTkzNjU0MTEwNjM2OCIsCglbImNoYXJ0LXBpZSJdID0gInJieGFz",
"c2V0aWQ6Ly8xMTM0MTIyNjE2MzAxMzYiLAoJWyJjaGFydC1zY2F0dGVyIl0gPSAicmJ4YXNzZXRpZDovLzEwODIxNzU4NTAxNDU3MSIsCglbImNoYXJ0LXNwbGluZSJdID0gInJieGFzc2V0aWQ6Ly85MDMwNzQ2MDc0MjQ5NCIsCglbImNoZWNrLWNoZWNrIl0gPSAi",
"cmJ4YXNzZXRpZDovLzk1MTgzMzEyMTczODU4IiwKCVsiY2hlY2stbGluZSJdID0gInJieGFzc2V0aWQ6Ly8xMTUxMjIzNDM0ODUyOTAiLAoJWyJjaGVjayJdID0gInJieGFzc2V0aWQ6Ly85Mzg5ODg3MzMwMjY5NCIsCglbImNoZWYtaGF0Il0gPSAicmJ4YXNzZXRp",
"ZDovLzEyMTc0NDAxNTAwMjU3MyIsCglbImNoZXJyeSJdID0gInJieGFzc2V0aWQ6Ly8xMzk1MTkxODI0MDMxODMiLAoJWyJjaGVzcy1iaXNob3AiXSA9ICJyYnhhc3NldGlkOi8vMTIxNzAxNzA1NTgwMjM4IiwKCVsiY2hlc3Mta2luZyJdID0gInJieGFzc2V0aWQ6",
"Ly85MDg4NTY4NzIyMzQ2MiIsCglbImNoZXNzLWtuaWdodCJdID0gInJieGFzc2V0aWQ6Ly85NjQ2NzcwNzA0MjE2OSIsCglbImNoZXNzLXBhd24iXSA9ICJyYnhhc3NldGlkOi8vMTExMzE4NTc0NjUyNzUxIiwKCVsiY2hlc3MtcXVlZW4iXSA9ICJyYnhhc3NldGlk",
"Oi8vOTgzMDQ3MDIwOTk3NDkiLAoJWyJjaGVzcy1yb29rIl0gPSAicmJ4YXNzZXRpZDovLzc2MjIzOTI1ODMwMjYyIiwKCVsiY2hldnJvbi1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzEzNDI0MzI3MzEwMTAxNSIsCglbImNoZXZyb24tZmlyc3QiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTA1MjQzMzYzNzkwMjM4IiwKCVsiY2hldnJvbi1sYXN0Il0gPSAicmJ4YXNzZXRpZDovLzg5MjY4NDUyNjAzNzMxIiwKCVsiY2hldnJvbi1sZWZ0Il0gPSAicmJ4YXNzZXRpZDovLzczNzgwMzc3NjkyMTQ4IiwKCVsiY2hldnJvbi1yaWdodCJdID0gInJi",
"eGFzc2V0aWQ6Ly85MjQ3MzU4MzUxMTcyNCIsCglbImNoZXZyb24tdXAiXSA9ICJyYnhhc3NldGlkOi8vMTIyNDQ0ODgzMTI3NDU1IiwKCVsiY2hldnJvbnMtZG93bi11cCJdID0gInJieGFzc2V0aWQ6Ly8xMzk0MDQ3MTYwMTMyMDUiLAoJWyJjaGV2cm9ucy1kb3du",
"Il0gPSAicmJ4YXNzZXRpZDovLzEwMDUyNDYxMjIwNTk1NiIsCglbImNoZXZyb25zLWxlZnQtcmlnaHQtZWxsaXBzaXMiXSA9ICJyYnhhc3NldGlkOi8vMTI1MDM1ODE3NzQxNTI2IiwKCVsiY2hldnJvbnMtbGVmdC1yaWdodCJdID0gInJieGFzc2V0aWQ6Ly84Nzkx",
"MDY4NTk0NTIwNCIsCglbImNoZXZyb25zLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vODI2MTcyMDE3NDQzNDciLAoJWyJjaGV2cm9ucy1yaWdodC1sZWZ0Il0gPSAicmJ4YXNzZXRpZDovLzg3MTQ5NTQ2Njg2NTY5IiwKCVsiY2hldnJvbnMtcmlnaHQiXSA9ICJyYnhh",
"c3NldGlkOi8vMTM5MTIxMjc2NDkwNDgzIiwKCVsiY2hldnJvbnMtdXAtZG93biJdID0gInJieGFzc2V0aWQ6Ly8xMzE4MzMxMjAyMDk2NDYiLAoJWyJjaGV2cm9ucy11cCJdID0gInJieGFzc2V0aWQ6Ly8xMDA0Njc0NTIzNjQ2NzIiLAoJWyJjaHJvbWl1bSJdID0g",
"InJieGFzc2V0aWQ6Ly8xMjgxNjUxNDM3MzkwMDYiLAoJWyJjaHVyY2giXSA9ICJyYnhhc3NldGlkOi8vMTEzNzE0NzQ0MzUwNjY2IiwKCVsiY2lnYXJldHRlLW9mZiJdID0gInJieGFzc2V0aWQ6Ly83Nzc5Nzg4MzA3ODQ1MiIsCglbImNpcmNsZS1hbGVydCJdID0g",
"InJieGFzc2V0aWQ6Ly84Mzg5ODE2MDU5MDExNiIsCglbImNpcmNsZS1hcnJvdy1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzk1OTAxODYwMjYxMzQ0IiwKCVsiY2lyY2xlLWFycm93LWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vMTAyMTQ4ODc2OTY4OTg4IiwKCVsiY2ly",
"Y2xlLWFycm93LW91dC1kb3duLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vMTQwNTk4MDk3ODU2Njk0IiwKCVsiY2lyY2xlLWFycm93LW91dC1kb3duLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzExOTk1MjgwMTM3OTMwNSIsCglbImNpcmNsZS1hcnJvdy1vdXQtdXAt",
"bGVmdCJdID0gInJieGFzc2V0aWQ6Ly8xMzI4NTgyMTI2ODgzMDMiLAoJWyJjaXJjbGUtYXJyb3ctb3V0LXVwLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzgxNzgzNzQzNzUzMTczIiwKCVsiY2lyY2xlLWFycm93LXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzcwNzg2",
"NzY3OTk5NTU5IiwKCVsiY2lyY2xlLWFycm93LXVwIl0gPSAicmJ4YXNzZXRpZDovLzg0Mzk1MTI4NTQ2NDk0IiwKCVsiY2lyY2xlLWNoZWNrLWJpZyJdID0gInJieGFzc2V0aWQ6Ly85MzIwMjkyNzIyMTczMCIsCglbImNpcmNsZS1jaGVjayJdID0gInJieGFzc2V0",
"aWQ6Ly84NTI2MjE3ODgxNjUzNyIsCglbImNpcmNsZS1jaGV2cm9uLWRvd24iXSA9ICJyYnhhc3NldGlkOi8vMTM3MDY5NDkwMzQ1NzE4IiwKCVsiY2lyY2xlLWNoZXZyb24tbGVmdCJdID0gInJieGFzc2V0aWQ6Ly8xMzAyNTAwMDk3NDA4MjciLAoJWyJjaXJjbGUt",
"Y2hldnJvbi1yaWdodCJdID0gInJieGFzc2V0aWQ6Ly8xMjU5NDM2OTY5NTg0OTUiLAoJWyJjaXJjbGUtY2hldnJvbi11cCJdID0gInJieGFzc2V0aWQ6Ly8xMTEyMjM1NzQwMjYzMjEiLAoJWyJjaXJjbGUtZGFzaGVkIl0gPSAicmJ4YXNzZXRpZDovLzEyNjc5OTQ0",
"Mzg4Mzc0NiIsCglbImNpcmNsZS1kaXZpZGUiXSA9ICJyYnhhc3NldGlkOi8vMTA2Mzk4OTk3NzU0MjA4IiwKCVsiY2lyY2xlLWRvbGxhci1zaWduIl0gPSAicmJ4YXNzZXRpZDovLzkxMTA2MjM4ODkwMzg3IiwKCVsiY2lyY2xlLWRvdC1kYXNoZWQiXSA9ICJyYnhh",
"c3NldGlkOi8vMTExNDUxMjMyODI3MTgwIiwKCVsiY2lyY2xlLWRvdCJdID0gInJieGFzc2V0aWQ6Ly84Mjk0NzAzMzYxOTIwMSIsCglbImNpcmNsZS1lbGxpcHNpcyJdID0gInJieGFzc2V0aWQ6Ly85MTY4NzE1MDg4NDc3OSIsCglbImNpcmNsZS1lcXVhbCJdID0g",
"InJieGFzc2V0aWQ6Ly85NTEzMzk2Mzc1MTQzOCIsCglbImNpcmNsZS1mYWRpbmctYXJyb3ctdXAiXSA9ICJyYnhhc3NldGlkOi8vMTA0NjQ4MjEyOTEwMzM2IiwKCVsiY2lyY2xlLWZhZGluZy1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzkxODQ3ODkwNDQzNDkwIiwK",
"CVsiY2lyY2xlLWdhdWdlIl0gPSAicmJ4YXNzZXRpZDovLzEwODE1NzU0OTQ3Mzc2NSIsCglbImNpcmNsZS1taW51cyJdID0gInJieGFzc2V0aWQ6Ly8xMzM1NTYxNTk1NzY4MDkiLAoJWyJjaXJjbGUtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzk3OTIzNDU2OTE4ODg2",
"IiwKCVsiY2lyY2xlLXBhcmtpbmctb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzEyODM2OTQxMDk4MTI1MiIsCglbImNpcmNsZS1wYXJraW5nIl0gPSAicmJ4YXNzZXRpZDovLzEyNDAzNDk2MjkxNTE5NiIsCglbImNpcmNsZS1wYXVzZSJdID0gInJieGFzc2V0aWQ6Ly8x",
"MzkzMzc3Mzk3MDA4NzkiLAoJWyJjaXJjbGUtcGVyY2VudCJdID0gInJieGFzc2V0aWQ6Ly8xMzMzMTE5MTI4NjAyNTYiLAoJWyJjaXJjbGUtcGxheSJdID0gInJieGFzc2V0aWQ6Ly8xMjA0MDg5MTcyNDk3MzkiLAoJWyJjaXJjbGUtcGx1cyJdID0gInJieGFzc2V0",
"aWQ6Ly8xMTMxNTcxMzYzNTAzODQiLAoJWyJjaXJjbGUtcG91bmQtc3RlcmxpbmciXSA9ICJyYnhhc3NldGlkOi8vMTA1NDc2MTUzMDgzODI4IiwKCVsiY2lyY2xlLXBvd2VyIl0gPSAicmJ4YXNzZXRpZDovLzE0MDY3NjAzMDE1NTA5OCIsCglbImNpcmNsZS1xdWVz",
"dGlvbi1tYXJrIl0gPSAicmJ4YXNzZXRpZDovLzk3NTE2Njk4NjY0MzI1IiwKCVsiY2lyY2xlLXNsYXNoLTIiXSA9ICJyYnhhc3NldGlkOi8vMTM2NzY2OTAyMTg2NTQ5IiwKCVsiY2lyY2xlLXNsYXNoIl0gPSAicmJ4YXNzZXRpZDovLzEyNTIwNjQzOTkxMzA0OSIs",
"CglbImNpcmNsZS1zbWFsbCJdID0gInJieGFzc2V0aWQ6Ly83MzY4NTQwMjg0MzYwMCIsCglbImNpcmNsZS1zdGFyIl0gPSAicmJ4YXNzZXRpZDovLzEyMDMxODQxNDk1NzEwNCIsCglbImNpcmNsZS1zdG9wIl0gPSAicmJ4YXNzZXRpZDovLzg3NDAwNTAzOTQyNjU5",
"IiwKCVsiY2lyY2xlLXVzZXItcm91bmQiXSA9ICJyYnhhc3NldGlkOi8vOTU0ODk0NjUzOTk4ODAiLAoJWyJjaXJjbGUtdXNlciJdID0gInJieGFzc2V0aWQ6Ly8xMzYyMjA1MTE2NzEzMTEiLAoJWyJjaXJjbGUteCJdID0gInJieGFzc2V0aWQ6Ly83NjgyMTk1Mzg0",
"NjI0OCIsCglbImNpcmNsZSJdID0gInJieGFzc2V0aWQ6Ly8xMzAzNTk4MjM1ODA1MzQiLAoJWyJjaXJjdWl0LWJvYXJkIl0gPSAicmJ4YXNzZXRpZDovLzEwNzY5NTI2NDM2OTMxMiIsCglbImNpdHJ1cyJdID0gInJieGFzc2V0aWQ6Ly8xMzkwMTgyMjI5NzY0MzMi",
"LAoJWyJjbGFwcGVyYm9hcmQiXSA9ICJyYnhhc3NldGlkOi8vMTMyNjYwNjY3MDcwMjAwIiwKCVsiY2xpcGJvYXJkLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzkyNjQ5Nzk4NTc3MTcwIiwKCVsiY2xpcGJvYXJkLWNsb2NrIl0gPSAicmJ4YXNzZXRpZDovLzEyMzk1",
"NzUxNTY4Nzc0NSIsCglbImNsaXBib2FyZC1jb3B5Il0gPSAicmJ4YXNzZXRpZDovLzEyNTg1MTg5NzcxODQ5MyIsCglbImNsaXBib2FyZC1saXN0Il0gPSAicmJ4YXNzZXRpZDovLzk2NDYwMjE1OTU4OTA4IiwKCVsiY2xpcGJvYXJkLW1pbnVzIl0gPSAicmJ4YXNz",
"ZXRpZDovLzEwNzk2ODAwODQ4NTY3MSIsCglbImNsaXBib2FyZC1wYXN0ZSJdID0gInJieGFzc2V0aWQ6Ly83NDM4MjA2ODg0OTk4MyIsCglbImNsaXBib2FyZC1wZW4tbGluZSJdID0gInJieGFzc2V0aWQ6Ly83NzcxMTU4OTc5MTYxNSIsCglbImNsaXBib2FyZC1w",
"ZW4iXSA9ICJyYnhhc3NldGlkOi8vNzUyOTA5NjY4MjI5NTMiLAoJWyJjbGlwYm9hcmQtcGx1cyJdID0gInJieGFzc2V0aWQ6Ly8xMzQyODUzMTg2NzU2NjIiLAoJWyJjbGlwYm9hcmQtdHlwZSJdID0gInJieGFzc2V0aWQ6Ly84OTk0OTM3NDMxODAyOCIsCglbImNs",
"aXBib2FyZC14Il0gPSAicmJ4YXNzZXRpZDovLzEwMjIyMjQ1Njg5MDEwMyIsCglbImNsaXBib2FyZCJdID0gInJieGFzc2V0aWQ6Ly84OTYwMTk5NTgyODQyMyIsCglbImNsb2NrLTEiXSA9ICJyYnhhc3NldGlkOi8vMTI5MzYzMjI1NDIyMDQ1IiwKCVsiY2xvY2st",
"MTAiXSA9ICJyYnhhc3NldGlkOi8vMTA0MzMyNjk1ODU1NTQxIiwKCVsiY2xvY2stMTEiXSA9ICJyYnhhc3NldGlkOi8vMTE5MDIzMjA1MTg2MTA1IiwKCVsiY2xvY2stMTIiXSA9ICJyYnhhc3NldGlkOi8vMTE3Nzg5NjE4NzIzMDY4IiwKCVsiY2xvY2stMiJdID0g",
"InJieGFzc2V0aWQ6Ly8xMzQ3MTA3NzcyMDk0MTMiLAoJWyJjbG9jay0zIl0gPSAicmJ4YXNzZXRpZDovLzEzNjM4NTYzMTE4OTMyNyIsCglbImNsb2NrLTQiXSA9ICJyYnhhc3NldGlkOi8vMTIxODA4ODM5ODMyMTQ0IiwKCVsiY2xvY2stNSJdID0gInJieGFzc2V0",
"aWQ6Ly84NTA4MjAxOTk1OTQ1NyIsCglbImNsb2NrLTYiXSA9ICJyYnhhc3NldGlkOi8vNzEwMDk3MzM1MDU1OTMiLAoJWyJjbG9jay03Il0gPSAicmJ4YXNzZXRpZDovLzEwMzExMTE4ODU0NjIyNSIsCglbImNsb2NrLTgiXSA9ICJyYnhhc3NldGlkOi8vMTEwMDU5",
"MjcyMTI1MzM3IiwKCVsiY2xvY2stOSJdID0gInJieGFzc2V0aWQ6Ly83NzYxMDAyNzEyNjQzNyIsCglbImNsb2NrLWFsZXJ0Il0gPSAicmJ4YXNzZXRpZDovLzk3MTU3MzQ0NDY1MTYyIiwKCVsiY2xvY2stYXJyb3ctZG93biJdID0gInJieGFzc2V0aWQ6Ly85MjM0",
"OTMxNDQxNjA0MiIsCglbImNsb2NrLWFycm93LXVwIl0gPSAicmJ4YXNzZXRpZDovLzExMTQ4NDI4NjMzMjYyOSIsCglbImNsb2NrLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzg1MjMxNjMwMjE4ODU3IiwKCVsiY2xvY2stZmFkaW5nIl0gPSAicmJ4YXNzZXRpZDov",
"LzkzMjA1Mjk3Mjg1MjQ1IiwKCVsiY2xvY2stcGx1cyJdID0gInJieGFzc2V0aWQ6Ly85MzM2NzcwOTI2MzE1MCIsCglbImNsb2NrIl0gPSAicmJ4YXNzZXRpZDovLzEyMTgwODgzOTgzMjE0NCIsCglbImNsb3NlZC1jYXB0aW9uIl0gPSAicmJ4YXNzZXRpZDovLzk5",
"ODMyNjQ0MDMwNzg4IiwKCVsiY2xvdWQtYWxlcnQiXSA9ICJyYnhhc3NldGlkOi8vOTE5NjcyNzM2NTg2MjYiLAoJWyJjbG91ZC1jaGVjayJdID0gInJieGFzc2V0aWQ6Ly85NzMxODU5ODIwMjQzMiIsCglbImNsb3VkLWNvZyJdID0gInJieGFzc2V0aWQ6Ly85NjQ5",
"Nzc2NDA2NTc0OSIsCglbImNsb3VkLWRvd25sb2FkIl0gPSAicmJ4YXNzZXRpZDovLzEyMTQzNTU4MTk5MzU2NiIsCglbImNsb3VkLWRyaXp6bGUiXSA9ICJyYnhhc3NldGlkOi8vMTM5NTI1MzE1NzUyNjA1IiwKCVsiY2xvdWQtZm9nIl0gPSAicmJ4YXNzZXRpZDov",
"Lzc2NjUwMjMzMTQ4Nzc2IiwKCVsiY2xvdWQtaGFpbCJdID0gInJieGFzc2V0aWQ6Ly83MjMyMDQ2Mjc0ODI0MiIsCglbImNsb3VkLWxpZ2h0bmluZyJdID0gInJieGFzc2V0aWQ6Ly8xMzM1MTcwODg5MjQ4NDkiLAoJWyJjbG91ZC1tb29uLXJhaW4iXSA9ICJyYnhh",
"c3NldGlkOi8vMTI3NjY3ODM3ODI3MDE4IiwKCVsiY2xvdWQtbW9vbiJdID0gInJieGFzc2V0aWQ6Ly83MTkzODExNDczNzkxNCIsCglbImNsb3VkLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMzE5MDcxNTQ1MDE0NDQiLAoJWyJjbG91ZC1yYWluLXdpbmQiXSA9ICJy",
"Ynhhc3NldGlkOi8vMTA3NDE0NTgzNzM2NzIxIiwKCVsiY2xvdWQtcmFpbiJdID0gInJieGFzc2V0aWQ6Ly8xMDU1NDcwODE5Njc0MDgiLAoJWyJjbG91ZC1zbm93Il0gPSAicmJ4YXNzZXRpZDovLzcyMzA3MTI2MjcwMjI2IiwKCVsiY2xvdWQtc3VuLXJhaW4iXSA9",
"ICJyYnhhc3NldGlkOi8vOTkwNDE2MDQ0MjU3MDUiLAoJWyJjbG91ZC1zdW4iXSA9ICJyYnhhc3NldGlkOi8vODYxMTQyMDgxNDg3MjciLAoJWyJjbG91ZC11cGxvYWQiXSA9ICJyYnhhc3NldGlkOi8vOTMzMDc0NzMyMTcwMDUiLAoJWyJjbG91ZCJdID0gInJieGFz",
"c2V0aWQ6Ly8xMjEyMjY0OTcwNTAzNTIiLAoJWyJjbG91ZHkiXSA9ICJyYnhhc3NldGlkOi8vMTA1MzYwNDc5MDIzMzQ2IiwKCVsiY2xvdmVyIl0gPSAicmJ4YXNzZXRpZDovLzc0OTI1NTUwNDM2NzUwIiwKCVsiY2x1YiJdID0gInJieGFzc2V0aWQ6Ly8xMDg0OTAz",
"NjU4MTY2MjgiLAoJWyJjb2RlLXhtbCJdID0gInJieGFzc2V0aWQ6Ly8xMzAxNTA0NzczNTE3MzQiLAoJWyJjb2RlIl0gPSAicmJ4YXNzZXRpZDovLzEwNzM4MDIwNzY4MTI0OSIsCglbImNvZGVwZW4iXSA9ICJyYnhhc3NldGlkOi8vMTM1NjQzOTY1OTcxODg1IiwK",
"CVsiY29kZXNhbmRib3giXSA9ICJyYnhhc3NldGlkOi8vMTA2OTExODUyOTY0ODIzIiwKCVsiY29mZmVlIl0gPSAicmJ4YXNzZXRpZDovLzEwNjg2NDQwMzIzMTA5MyIsCglbImNvZyJdID0gInJieGFzc2V0aWQ6Ly8xMTY1NDQ1MDE3MTYyOTkiLAoJWyJjb2lucyJd",
"ID0gInJieGFzc2V0aWQ6Ly8xMTY1MTA5Nzk2NDE5MzAiLAoJWyJjb2x1bW5zLTIiXSA9ICJyYnhhc3NldGlkOi8vMTEzMDA0MTAwMjIxODUwIiwKCVsiY29sdW1ucy0zLWNvZyJdID0gInJieGFzc2V0aWQ6Ly8xMjE1ODk2OTE5ODEwNjQiLAoJWyJjb2x1bW5zLTMi",
"XSA9ICJyYnhhc3NldGlkOi8vMTE1MjIzMzU3Mzk5Mzc1IiwKCVsiY29sdW1ucy00Il0gPSAicmJ4YXNzZXRpZDovLzEzMDgwNzk5MTk2ODQxOSIsCglbImNvbWJpbmUiXSA9ICJyYnhhc3NldGlkOi8vNzk5MDg0NzYzMzQwNDgiLAoJWyJjb21tYW5kIl0gPSAicmJ4",
"YXNzZXRpZDovLzkzNjQ4MjIxOTA2MzMwIiwKCVsiY29tcGFzcyJdID0gInJieGFzc2V0aWQ6Ly8xMTUxMjM0MTEwMjgzODIiLAoJWyJjb21wb25lbnQiXSA9ICJyYnhhc3NldGlkOi8vMTEwMDI3Nzg4ODc1MDgwIiwKCVsiY29tcHV0ZXIiXSA9ICJyYnhhc3NldGlk",
"Oi8vNzc0ODAwNTY0NTk0MDciLAoJWyJjb25jaWVyZ2UtYmVsbCJdID0gInJieGFzc2V0aWQ6Ly8xNDAzODQyNTkzMTA0MzYiLAoJWyJjb25lIl0gPSAicmJ4YXNzZXRpZDovLzk3NzU5NTUwNjg4NDM3IiwKCVsiY29uc3RydWN0aW9uIl0gPSAicmJ4YXNzZXRpZDov",
"LzEwNjUzOTQ4OTk2ODE3MyIsCglbImNvbnRhY3Qtcm91bmQiXSA9ICJyYnhhc3NldGlkOi8vNzE5MDc2MjQxMTIyMjkiLAoJWyJjb250YWN0Il0gPSAicmJ4YXNzZXRpZDovLzc1ODY4Mjk3NzE5MDEyIiwKCVsiY29udGFpbmVyIl0gPSAicmJ4YXNzZXRpZDovLzkx",
"NTA3MjM3NTczNDk5IiwKCVsiY29udHJhc3QiXSA9ICJyYnhhc3NldGlkOi8vMTEyNzk2NjQzOTgxNDk3IiwKCVsiY29va2llIl0gPSAicmJ4YXNzZXRpZDovLzczMTU5NTA0NTQwMDAyIiwKCVsiY29va2luZy1wb3QiXSA9ICJyYnhhc3NldGlkOi8vOTQ5NTk3ODMx",
"Mjk3OTkiLAoJWyJjb3B5LWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzkxMTc3MjQ3OTg4ODkyIiwKCVsiY29weS1taW51cyJdID0gInJieGFzc2V0aWQ6Ly8xMDk1MjQ1MDk5MzMwMzUiLAoJWyJjb3B5LXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTEzNjE4Mzc5NjE2",
"OTUyIiwKCVsiY29weS1zbGFzaCJdID0gInJieGFzc2V0aWQ6Ly85MzgwNTc4NzgxMDM5MCIsCglbImNvcHkteCJdID0gInJieGFzc2V0aWQ6Ly8xMDY1NTc1NTc5NzgwNjEiLAoJWyJjb3B5Il0gPSAicmJ4YXNzZXRpZDovLzc4OTc5NTcyNDM0NTQ1IiwKCVsiY29w",
"eWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vNzg1NTkwNTU2OTg1OTMiLAoJWyJjb3B5cmlnaHQiXSA9ICJyYnhhc3NldGlkOi8vMTI5NDMzNjM1NzQ3MTExIiwKCVsiY29ybmVyLWRvd24tbGVmdCJdID0gInJieGFzc2V0aWQ6Ly85MDQ3MzU2MTE3NzgzMiIsCglbImNv",
"cm5lci1kb3duLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzg2NTEyNzY3NzAyMDg1IiwKCVsiY29ybmVyLWxlZnQtZG93biJdID0gInJieGFzc2V0aWQ6Ly8xMzk4NzY5ODkxNTA2MzAiLAoJWyJjb3JuZXItbGVmdC11cCJdID0gInJieGFzc2V0aWQ6Ly8xMjYyMjgy",
"NjgwOTYwOTkiLAoJWyJjb3JuZXItcmlnaHQtZG93biJdID0gInJieGFzc2V0aWQ6Ly84OTIzNzAzNTU1MTMwMiIsCglbImNvcm5lci1yaWdodC11cCJdID0gInJieGFzc2V0aWQ6Ly8xMTI4NTEyMzcwMjY3MDUiLAoJWyJjb3JuZXItdXAtbGVmdCJdID0gInJieGFz",
"c2V0aWQ6Ly84NDY2OTI3OTc2MzAyNCIsCglbImNvcm5lci11cC1yaWdodCJdID0gInJieGFzc2V0aWQ6Ly8xMTUwOTk4ODk2OTMxNDUiLAoJWyJjcHUiXSA9ICJyYnhhc3NldGlkOi8vNzc1NDkzMDk4NzAyNDciLAoJWyJjcmVhdGl2ZS1jb21tb25zIl0gPSAicmJ4",
"YXNzZXRpZDovLzkwNDA4MjEwNzM1MzEyIiwKCVsiY3JlZGl0LWNhcmQiXSA9ICJyYnhhc3NldGlkOi8vOTkxNjMzNTI4NzIzNDYiLAoJWyJjcm9pc3NhbnQiXSA9ICJyYnhhc3NldGlkOi8vMTMwNzEwNDg1NTU5NDIwIiwKCVsiY3JvcCJdID0gInJieGFzc2V0aWQ6",
"Ly8xMTYzNDQ2MDExMDE0MTMiLAoJWyJjcm9zcyJdID0gInJieGFzc2V0aWQ6Ly8xMDE4MzMzNzc4NjM1ODgiLAoJWyJjcm9zc2hhaXIiXSA9ICJyYnhhc3NldGlkOi8vMTM0MjQyODE4MTY0MDU0IiwKCVsiY3Jvd24iXSA9ICJyYnhhc3NldGlkOi8vMTI3ODQzNDAz",
"Mjk1NTM4IiwKCVsiY3Vib2lkIl0gPSAicmJ4YXNzZXRpZDovLzc1NjE4ODA3OTQ2MTExIiwKCVsiY3VwLXNvZGEiXSA9ICJyYnhhc3NldGlkOi8vMTIxMDk4NjQwODI5NTYyIiwKCVsiY3VycmVuY3kiXSA9ICJyYnhhc3NldGlkOi8vOTA1NTEyNTAxMTk5NzIiLAoJ",
"WyJjeWxpbmRlciJdID0gInJieGFzc2V0aWQ6Ly85MDU2OTY3NzE3OTE2OSIsCglbImRhbSJdID0gInJieGFzc2V0aWQ6Ly83Njg3NDQ4NjIzMTM5MyIsCglbImRhdGFiYXNlLWJhY2t1cCJdID0gInJieGFzc2V0aWQ6Ly8xMDM0MDMyMTA5ODQ2OTkiLAoJWyJkYXRh",
"YmFzZS16YXAiXSA9ICJyYnhhc3NldGlkOi8vMTMxMTk5OTIxMjU4NDE4IiwKCVsiZGF0YWJhc2UiXSA9ICJyYnhhc3NldGlkOi8vMTI2NzkxNTI1NjIzODQ2IiwKCVsiZGVjaW1hbHMtYXJyb3ctbGVmdCJdID0gInJieGFzc2V0aWQ6Ly8xMjAxOTg1MDA2Mzg3NDki",
"LAoJWyJkZWNpbWFscy1hcnJvdy1yaWdodCJdID0gInJieGFzc2V0aWQ6Ly8xMTgyNjMwNDcxNDY3OTciLAoJWyJkZWxldGUiXSA9ICJyYnhhc3NldGlkOi8vMTI2Mjc5NDI2MzcyMzQyIiwKCVsiZGVzc2VydCJdID0gInJieGFzc2V0aWQ6Ly83MTUwODEzMzI3ODgz",
"MCIsCglbImRpYW1ldGVyIl0gPSAicmJ4YXNzZXRpZDovLzk3NDI5MDUxNTAzNzgzIiwKCVsiZGlhbW9uZC1taW51cyJdID0gInJieGFzc2V0aWQ6Ly8xMjg5ODkwNzE0MzgyOTAiLAoJWyJkaWFtb25kLXBlcmNlbnQiXSA9ICJyYnhhc3NldGlkOi8vMTA3NzE3ODYw",
"MTA1OTU5IiwKCVsiZGlhbW9uZC1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzEzNDcwMTE2MzcyMzY3NSIsCglbImRpYW1vbmQiXSA9ICJyYnhhc3NldGlkOi8vMTA1ODQ2OTk2MzA0ODkwIiwKCVsiZGljZS0xIl0gPSAicmJ4YXNzZXRpZDovLzExMjY1MDE0OTU5MTAz",
"OCIsCglbImRpY2UtMiJdID0gInJieGFzc2V0aWQ6Ly8xMTIyNzgyNzQ1NjY3OTMiLAoJWyJkaWNlLTMiXSA9ICJyYnhhc3NldGlkOi8vMTE4NTI2MjcwNjI2MzEyIiwKCVsiZGljZS00Il0gPSAicmJ4YXNzZXRpZDovLzExMzM2NTY1MDM2NDAwNCIsCglbImRpY2Ut",
"NSJdID0gInJieGFzc2V0aWQ6Ly83Mjc2ODMxMjQzMDU5MyIsCglbImRpY2UtNiJdID0gInJieGFzc2V0aWQ6Ly84NTM3NjIzOTE4MjU0MyIsCglbImRpY2VzIl0gPSAicmJ4YXNzZXRpZDovLzgxMjY4MTIwMzAyODY1IiwKCVsiZGlmZiJdID0gInJieGFzc2V0aWQ6",
"Ly8xMzUwNTI3MDg2MDk3MTUiLAoJWyJkaXNjLTIiXSA9ICJyYnhhc3NldGlkOi8vOTE0MTk0MjA0MDQxODUiLAoJWyJkaXNjLTMiXSA9ICJyYnhhc3NldGlkOi8vMTM1NDcwNTU0NzM2MDQ4IiwKCVsiZGlzYy1hbGJ1bSJdID0gInJieGFzc2V0aWQ6Ly83NDY5MzQ2",
"MDQwNDM0NCIsCglbImRpc2MiXSA9ICJyYnhhc3NldGlkOi8vMTAxOTA4MTIwMTIwNzc3IiwKCVsiZGl2aWRlIl0gPSAicmJ4YXNzZXRpZDovLzEzNjY3ODE5MTg3ODI3OCIsCglbImRuYS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vODk2MTI0MjYzNjE1NDAiLAoJWyJk",
"bmEiXSA9ICJyYnhhc3NldGlkOi8vNzQwMDc5ODI5ODE3NDEiLAoJWyJkb2NrIl0gPSAicmJ4YXNzZXRpZDovLzEyMTk5NzQyNzE2MDI1MiIsCglbImRvZyJdID0gInJieGFzc2V0aWQ6Ly83MTkyMDEwNTU1ODU3MCIsCglbImRvbGxhci1zaWduIl0gPSAicmJ4YXNz",
"ZXRpZDovLzEyNzMyMDk2MTIyNDAxOSIsCglbImRvbnV0Il0gPSAicmJ4YXNzZXRpZDovLzcyMjA0OTIyNzQyNjU3IiwKCVsiZG9vci1jbG9zZWQtbG9ja2VkIl0gPSAicmJ4YXNzZXRpZDovLzc0MDI3NjEzMjY3NTUxIiwKCVsiZG9vci1jbG9zZWQiXSA9ICJyYnhh",
"c3NldGlkOi8vMTM2MjQ5MDk5OTQ5MDczIiwKCVsiZG9vci1vcGVuIl0gPSAicmJ4YXNzZXRpZDovLzkxMzA2MzU2NTAxNzM2IiwKCVsiZG90Il0gPSAicmJ4YXNzZXRpZDovLzEzNzMyMTA1NjY0MzkxNiIsCglbImRvd25sb2FkIl0gPSAicmJ4YXNzZXRpZDovLzEz",
"NDgxNDY0ODA4MjM5MyIsCglbImRyYWZ0aW5nLWNvbXBhc3MiXSA9ICJyYnhhc3NldGlkOi8vOTk3MDE5NzYxODI4NDEiLAoJWyJkcmFtYSJdID0gInJieGFzc2V0aWQ6Ly8xMTAyOTc3OTU4MDE1NzciLAoJWyJkcmliYmJsZSJdID0gInJieGFzc2V0aWQ6Ly84MDIz",
"MTgwOTY2Mzg0OSIsCglbImRyaWxsIl0gPSAicmJ4YXNzZXRpZDovLzEwODY0NDgyMTQxMjc5NiIsCglbImRyb25lIl0gPSAicmJ4YXNzZXRpZDovLzExNzI5OTA5NTc5NDc4MyIsCglbImRyb3BsZXQtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzExOTM2NTAwMjIyNTE3",
"MiIsCglbImRyb3BsZXQiXSA9ICJyYnhhc3NldGlkOi8vMTAwNTk3NDU1MDE1MDk4IiwKCVsiZHJvcGxldHMiXSA9ICJyYnhhc3NldGlkOi8vMTQwMTExODQ2MDI1MTgwIiwKCVsiZHJ1bSJdID0gInJieGFzc2V0aWQ6Ly8xMzY5NzkwNjAzNDQ4OTAiLAoJWyJkcnVt",
"c3RpY2siXSA9ICJyYnhhc3NldGlkOi8vMTA0NjYyNDYyNTIxNzA5IiwKCVsiZHVtYmJlbGwiXSA9ICJyYnhhc3NldGlkOi8vODAyNzcyMzY3NzYyMTIiLAoJWyJlYXItb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzg3NDIxOTE2MTkyODA3IiwKCVsiZWFyIl0gPSAicmJ4",
"YXNzZXRpZDovLzEyMTg5NDk0OTkzNDIwOSIsCglbImVhcnRoLWxvY2siXSA9ICJyYnhhc3NldGlkOi8vODg4MTQxNDcwNzM3NDUiLAoJWyJlYXJ0aCJdID0gInJieGFzc2V0aWQ6Ly83NjIzMTU5Nzc1MTA3NiIsCglbImVjbGlwc2UiXSA9ICJyYnhhc3NldGlkOi8v",
"MTE0ODI5NjIyMTE4MjIyIiwKCVsiZWdnLWZyaWVkIl0gPSAicmJ4YXNzZXRpZDovLzkwNjIyNTM4MjEwNTQ1IiwKCVsiZWdnLW9mZiJdID0gInJieGFzc2V0aWQ6Ly85MjI4ODMyMTMwOTI4NSIsCglbImVnZyJdID0gInJieGFzc2V0aWQ6Ly8xMTc4NTE0OTM0MDAy",
"MjIiLAoJWyJlbGxpcHNpcy12ZXJ0aWNhbCJdID0gInJieGFzc2V0aWQ6Ly8xMTc5Nzg3MDg1NzM3ODEiLAoJWyJlbGxpcHNpcyJdID0gInJieGFzc2V0aWQ6Ly8xNDAwMTk1NTA2NDU4MjUiLAoJWyJlcXVhbC1hcHByb3hpbWF0ZWx5Il0gPSAicmJ4YXNzZXRpZDov",
"LzEwNTM4MjY4OTY5ODMyMyIsCglbImVxdWFsLW5vdCJdID0gInJieGFzc2V0aWQ6Ly83Njg2NDQ0OTQ1ODAzMiIsCglbImVxdWFsIl0gPSAicmJ4YXNzZXRpZDovLzEyMzQ2Nzc4MDcxNTYyNCIsCglbImVyYXNlciJdID0gInJieGFzc2V0aWQ6Ly8xMzM5NTc3NzMx",
"MTI0MTAiLAoJWyJldGhlcm5ldC1wb3J0Il0gPSAicmJ4YXNzZXRpZDovLzc1MzkxNzE1MTQ5MzE0IiwKCVsiZXVybyJdID0gInJieGFzc2V0aWQ6Ly83MjIyOTY0NjUyNDQ1NiIsCglbImV2LWNoYXJnZXIiXSA9ICJyYnhhc3NldGlkOi8vOTc5MDYxNTg4NTk2MjMi",
"LAoJWyJleHBhbmQiXSA9ICJyYnhhc3NldGlkOi8vMTM3NDkyODg3NzU0NTM3IiwKCVsiZXh0ZXJuYWwtbGluayJdID0gInJieGFzc2V0aWQ6Ly8xMjkzMzE4MzA3NzM4MzIiLAoJWyJleWUtY2xvc2VkIl0gPSAicmJ4YXNzZXRpZDovLzExMTA2MzI2ODYyNTc4OSIs",
"CglbImV5ZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTM1OTI4Nzg2Nzg4Mzc4IiwKCVsiZXllIl0gPSAicmJ4YXNzZXRpZDovLzEwMDAzMzY4MDM4MTM2NSIsCglbImZhY2Vib29rIl0gPSAicmJ4YXNzZXRpZDovLzcyMDk4NTI4NjMyMTkyIiwKCVsiZmFjdG9yeSJd",
"ID0gInJieGFzc2V0aWQ6Ly8xMDIxNzAwMjQzMTgwMzkiLAoJWyJmYW4iXSA9ICJyYnhhc3NldGlkOi8vNzgzOTE0MDA0NDA2OTYiLAoJWyJmYXN0LWZvcndhcmQiXSA9ICJyYnhhc3NldGlkOi8vMTIxNjE1NTQwMTY3OTA5IiwKCVsiZmVhdGhlciJdID0gInJieGFz",
"c2V0aWQ6Ly85MTg3MjkyNzYwNjQwNiIsCglbImZlbmNlIl0gPSAicmJ4YXNzZXRpZDovLzEyMzQ1MTU2NTU3ODAyOSIsCglbImZlcnJpcy13aGVlbCJdID0gInJieGFzc2V0aWQ6Ly83OTcyOTIwNTc5NjE3NiIsCglbImZpZ21hIl0gPSAicmJ4YXNzZXRpZDovLzEz",
"NDE4MjEyMjg1MjMwMSIsCglbImZpbGUtYXJjaGl2ZSJdID0gInJieGFzc2V0aWQ6Ly83NzAxODEwNjg2OTk2NyIsCglbImZpbGUtYXhpcy0zZCJdID0gInJieGFzc2V0aWQ6Ly8xMzM5MTIzMjgwMDk4ODUiLAoJWyJmaWxlLWJhZGdlIl0gPSAicmJ4YXNzZXRpZDov",
"Lzc0NTY0ODk1Mzk0NDc3IiwKCVsiZmlsZS1ib3giXSA9ICJyYnhhc3NldGlkOi8vMTE5MjY0MDA0MDcxNjkwIiwKCVsiZmlsZS1icmFjZXMtY29ybmVyIl0gPSAicmJ4YXNzZXRpZDovLzc3MjUzMzM3OTg2MTA5IiwKCVsiZmlsZS1icmFjZXMiXSA9ICJyYnhhc3Nl",
"dGlkOi8vOTUzMTQxMjg2MjEyMzQiLAoJWyJmaWxlLWNoYXJ0LWNvbHVtbi1pbmNyZWFzaW5nIl0gPSAicmJ4YXNzZXRpZDovLzEzNDQ0OTQ4MTE3MjA2NyIsCglbImZpbGUtY2hhcnQtY29sdW1uIl0gPSAicmJ4YXNzZXRpZDovLzgyMDQ4NDgxMjUyNTYwIiwKCVsi",
"ZmlsZS1jaGFydC1saW5lIl0gPSAicmJ4YXNzZXRpZDovLzcxOTU0MzYwNTUxMzQ1IiwKCVsiZmlsZS1jaGFydC1waWUiXSA9ICJyYnhhc3NldGlkOi8vODEwNzIxOTM1NjQ0OTciLAoJWyJmaWxlLWNoZWNrLWNvcm5lciJdID0gInJieGFzc2V0aWQ6Ly83NjI5NTU1",
"Mjg1OTE3MSIsCglbImZpbGUtY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vODI2MDQwMDE0NTI0NTUiLAoJWyJmaWxlLWNsb2NrIl0gPSAicmJ4YXNzZXRpZDovLzEwMjMyNTIwODgzMDk5MCIsCglbImZpbGUtY29kZS1jb3JuZXIiXSA9ICJyYnhhc3NldGlkOi8vNzgy",
"OTM4NDExODQzNzEiLAoJWyJmaWxlLWNvZGUiXSA9ICJyYnhhc3NldGlkOi8vMTMwOTc4MDM2ODk1NTA0IiwKCVsiZmlsZS1jb2ciXSA9ICJyYnhhc3NldGlkOi8vMTAxMzg1MzQ3MTUxMzY4IiwKCVsiZmlsZS1kaWZmIl0gPSAicmJ4YXNzZXRpZDovLzk2MTQ3MjE2",
"NzcyMjQxIiwKCVsiZmlsZS1kaWdpdCJdID0gInJieGFzc2V0aWQ6Ly84OTIyMDIyMDM1NDU4MCIsCglbImZpbGUtZG93biJdID0gInJieGFzc2V0aWQ6Ly8xMjA2NTAxNTQxNzgyOTAiLAoJWyJmaWxlLWV4Y2xhbWF0aW9uLXBvaW50Il0gPSAicmJ4YXNzZXRpZDov",
"LzEwMjgyMTg2NTg4OTYzNSIsCglbImZpbGUtaGVhZHBob25lIl0gPSAicmJ4YXNzZXRpZDovLzEwMDUzMzczNTkwMTk4NiIsCglbImZpbGUtaGVhcnQiXSA9ICJyYnhhc3NldGlkOi8vMTMyMjE0OTE2NDAxNjk2IiwKCVsiZmlsZS1pbWFnZSJdID0gInJieGFzc2V0",
"aWQ6Ly8xMjMzMzQwNTc1MTE3ODIiLAoJWyJmaWxlLWlucHV0Il0gPSAicmJ4YXNzZXRpZDovLzEyNDcyODYwNDE2NjA0NCIsCglbImZpbGUta2V5Il0gPSAicmJ4YXNzZXRpZDovLzExODc5MDI1NTkyMTEwMCIsCglbImZpbGUtbG9jayJdID0gInJieGFzc2V0aWQ6",
"Ly83MjE3MDIyODY5MTI0MiIsCglbImZpbGUtbWludXMtY29ybmVyIl0gPSAicmJ4YXNzZXRpZDovLzExOTI2MzI3MTczNTEyNCIsCglbImZpbGUtbWludXMiXSA9ICJyYnhhc3NldGlkOi8vMTExMDE0Nzk4NDU5MjIyIiwKCVsiZmlsZS1tdXNpYyJdID0gInJieGFz",
"c2V0aWQ6Ly8xMzQ5NDgwNTE1MzY2NzEiLAoJWyJmaWxlLW91dHB1dCJdID0gInJieGFzc2V0aWQ6Ly85MjE0NjgzMjU3MjkxMSIsCglbImZpbGUtcGVuLWxpbmUiXSA9ICJyYnhhc3NldGlkOi8vMTA0NjIyOTM2MzQ1MDA2IiwKCVsiZmlsZS1wZW4iXSA9ICJyYnhh",
"c3NldGlkOi8vNzk1NTYxNzk3MzAyNDAiLAoJWyJmaWxlLXBsYXkiXSA9ICJyYnhhc3NldGlkOi8vODkwMDY4MjE1Njc4MzgiLAoJWyJmaWxlLXBsdXMtY29ybmVyIl0gPSAicmJ4YXNzZXRpZDovLzc2NTQ0NjA0MDQzOTc0IiwKCVsiZmlsZS1wbHVzIl0gPSAicmJ4",
"YXNzZXRpZDovLzc4ODgxNzEwODAwMDYwIiwKCVsiZmlsZS1xdWVzdGlvbi1tYXJrIl0gPSAicmJ4YXNzZXRpZDovLzEyNzYxNzQyMjg1OTU3NiIsCglbImZpbGUtc2NhbiJdID0gInJieGFzc2V0aWQ6Ly8xMjk0ODAxMDUyMjgyMTMiLAoJWyJmaWxlLXNlYXJjaC1j",
"b3JuZXIiXSA9ICJyYnhhc3NldGlkOi8vOTA5NzQxNjUyMzQwMDgiLAoJWyJmaWxlLXNlYXJjaCJdID0gInJieGFzc2V0aWQ6Ly85Nzc4MDIzNTk3NDkzMyIsCglbImZpbGUtc2lnbmFsIl0gPSAicmJ4YXNzZXRpZDovLzEyMjA3MDI1MjUzODE2NSIsCglbImZpbGUt",
"c2xpZGVycyJdID0gInJieGFzc2V0aWQ6Ly84NTc4Nzc3MTczMjQzOSIsCglbImZpbGUtc3ByZWFkc2hlZXQiXSA9ICJyYnhhc3NldGlkOi8vMTM0NTAxODY5MzU5MjcwIiwKCVsiZmlsZS1zdGFjayJdID0gInJieGFzc2V0aWQ6Ly8xMzg5Mjk5Mjk4NjI2MDUiLAoJ",
"WyJmaWxlLXN5bWxpbmsiXSA9ICJyYnhhc3NldGlkOi8vOTE4NjU3MjIwMzY1MTAiLAoJWyJmaWxlLXRlcm1pbmFsIl0gPSAicmJ4YXNzZXRpZDovLzExNjc1NzQ1NDc1NTQ3NiIsCglbImZpbGUtdGV4dCJdID0gInJieGFzc2V0aWQ6Ly85MDQ5NjQwNTcwNzI4MSIs",
"CglbImZpbGUtdHlwZS1jb3JuZXIiXSA9ICJyYnhhc3NldGlkOi8vMTI0OTAyMjMwMjc1MjA5IiwKCVsiZmlsZS10eXBlIl0gPSAicmJ4YXNzZXRpZDovLzExNTI3MjU1Mjc5OTM2MSIsCglbImZpbGUtdXAiXSA9ICJyYnhhc3NldGlkOi8vMTMxMTczMDM5MzEyNzQ4",
"IiwKCVsiZmlsZS11c2VyIl0gPSAicmJ4YXNzZXRpZDovLzk5NTUyMDE4NDU1MDA5IiwKCVsiZmlsZS12aWRlby1jYW1lcmEiXSA9ICJyYnhhc3NldGlkOi8vODE3MTkwNTYxNzM5NjAiLAoJWyJmaWxlLXZvbHVtZSJdID0gInJieGFzc2V0aWQ6Ly8xMTEyNjQ3NjQ0",
"Mzg5NTgiLAoJWyJmaWxlLXgtY29ybmVyIl0gPSAicmJ4YXNzZXRpZDovLzg3NTU0MTM2NzczNjA5IiwKCVsiZmlsZS14Il0gPSAicmJ4YXNzZXRpZDovLzEwNzMzMzc3NTUxNTE1NCIsCglbImZpbGUiXSA9ICJyYnhhc3NldGlkOi8vNzQ3NDg0OTIwNzkzMjkiLAoJ",
"WyJmaWxlcyJdID0gInJieGFzc2V0aWQ6Ly8xMDI4MDYzMzYyMzMyMDIiLAoJWyJmaWxtIl0gPSAicmJ4YXNzZXRpZDovLzEyMDk3ODk0NTYwOTcwNiIsCglbImZpbmdlcnByaW50Il0gPSAicmJ4YXNzZXRpZDovLzExMjE3MzMwNTIzMjgxMSIsCglbImZpcmUtZXh0",
"aW5ndWlzaGVyIl0gPSAicmJ4YXNzZXRpZDovLzExMTY0MzQ5MzAwNjk2MCIsCglbImZpc2gtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzg5NzU2NzI0ODg3NTA4IiwKCVsiZmlzaC1zeW1ib2wiXSA9ICJyYnhhc3NldGlkOi8vMTE4NDc1MTc3NjgxNjE4IiwKCVsiZmlz",
"aCJdID0gInJieGFzc2V0aWQ6Ly8xMjQzNjA2NjM3ODU3OTYiLAoJWyJmbGFnLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMTI5NDQ1Mjg4NTY3OTkiLAoJWyJmbGFnLXRyaWFuZ2xlLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vODgwNDUyMjEyODUyNzIiLAoJWyJmbGFn",
"LXRyaWFuZ2xlLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzEwODI5MjQ4MDMwNDU2NiIsCglbImZsYWciXSA9ICJyYnhhc3NldGlkOi8vNzgxODMzODMyMzYxOTYiLAoJWyJmbGFtZS1raW5kbGluZyJdID0gInJieGFzc2V0aWQ6Ly8xMzk3Mjg5NzY5MTc5MjgiLAoJ",
"WyJmbGFtZSJdID0gInJieGFzc2V0aWQ6Ly85ODIxODAzNDQzNjQ1NiIsCglbImZsYXNobGlnaHQtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzc5NzgwMzYyODcxNzQwIiwKCVsiZmxhc2hsaWdodCJdID0gInJieGFzc2V0aWQ6Ly8xMDAyODY5ODU2MDA0NDQiLAoJWyJm",
"bGFzay1jb25pY2FsLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMTI1OTc5NzAwMjUyOTgiLAoJWyJmbGFzay1jb25pY2FsIl0gPSAicmJ4YXNzZXRpZDovLzEyODQwNjY4MDkwMTE2NSIsCglbImZsYXNrLXJvdW5kIl0gPSAicmJ4YXNzZXRpZDovLzEyNzUwODI4NzMy",
"NDk0MCIsCglbImZsaXAtaG9yaXpvbnRhbC0yIl0gPSAicmJ4YXNzZXRpZDovLzEwMzcyNjk5MzU5ODE4NiIsCglbImZsaXAtaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly8xMjI5Mzc1MzAxMDc4MzciLAoJWyJmbGlwLXZlcnRpY2FsLTIiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTAzODM2MzU4OTU2MzI4IiwKCVsiZmxpcC12ZXJ0aWNhbCJdID0gInJieGFzc2V0aWQ6Ly8xMDgwMDM5MTczNDY4ODgiLAoJWyJmbG93ZXItMiJdID0gInJieGFzc2V0aWQ6Ly83MjkzNDU3NDI0NTE0NSIsCglbImZsb3dlciJdID0gInJieGFzc2V0aWQ6",
"Ly84NjEyOTQzODI3Mjc2MiIsCglbImZvY3VzIl0gPSAicmJ4YXNzZXRpZDovLzg3NDkzOTczMTUzMzE3IiwKCVsiZm9sZC1ob3Jpem9udGFsIl0gPSAicmJ4YXNzZXRpZDovLzkyODM1NzEyNDQyMjQwIiwKCVsiZm9sZC12ZXJ0aWNhbCJdID0gInJieGFzc2V0aWQ6",
"Ly8xMDg4NzM3MjcyNTM2NTYiLAoJWyJmb2xkZXItYXJjaGl2ZSJdID0gInJieGFzc2V0aWQ6Ly85NzMxMjAwOTQ2MDIwNiIsCglbImZvbGRlci1jaGVjayJdID0gInJieGFzc2V0aWQ6Ly8xMjg0OTI5MjA5MDQ1NTciLAoJWyJmb2xkZXItY2xvY2siXSA9ICJyYnhh",
"c3NldGlkOi8vMTExOTY0ODM2NzM4NTQ1IiwKCVsiZm9sZGVyLWNsb3NlZCJdID0gInJieGFzc2V0aWQ6Ly8xMTgyODYyMDkzNTA4NDMiLAoJWyJmb2xkZXItY29kZSJdID0gInJieGFzc2V0aWQ6Ly83MDYyNDA5NjM0OTM3MCIsCglbImZvbGRlci1jb2ciXSA9ICJy",
"Ynhhc3NldGlkOi8vODUyOTk1MTk0NjI4NDYiLAoJWyJmb2xkZXItZG90Il0gPSAicmJ4YXNzZXRpZDovLzEzODY4Nzc3MjcyNTI3OCIsCglbImZvbGRlci1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzExODA0NDEwODQ1OTIyNSIsCglbImZvbGRlci1naXQtMiJdID0g",
"InJieGFzc2V0aWQ6Ly8xMDEzOTQwNTQxNDExNjYiLAoJWyJmb2xkZXItZ2l0Il0gPSAicmJ4YXNzZXRpZDovLzEyMTg4NTc3ODA5NTE1OCIsCglbImZvbGRlci1oZWFydCJdID0gInJieGFzc2V0aWQ6Ly83OTEwNDc0NzIxMTEwNSIsCglbImZvbGRlci1pbnB1dCJd",
"ID0gInJieGFzc2V0aWQ6Ly85MDY5OTkyMDY5Nzg3MSIsCglbImZvbGRlci1rYW5iYW4iXSA9ICJyYnhhc3NldGlkOi8vNzgzMTMyODUxMDQwNzIiLAoJWyJmb2xkZXIta2V5Il0gPSAicmJ4YXNzZXRpZDovLzg1MjcwNDA3NTk2NzkxIiwKCVsiZm9sZGVyLWxvY2si",
"XSA9ICJyYnhhc3NldGlkOi8vMTE5MjAxNTcyMjYwNTY3IiwKCVsiZm9sZGVyLW1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzg1NjQ4NzE4OTk5MDEwIiwKCVsiZm9sZGVyLW9wZW4tZG90Il0gPSAicmJ4YXNzZXRpZDovLzc0NzQxNDk0NzY3MzU0IiwKCVsiZm9sZGVy",
"LW9wZW4iXSA9ICJyYnhhc3NldGlkOi8vNzYwMTg5OTYyNTQ4ODgiLAoJWyJmb2xkZXItb3V0cHV0Il0gPSAicmJ4YXNzZXRpZDovLzEwMTUzMjQ0NzkzNzYxMiIsCglbImZvbGRlci1wZW4iXSA9ICJyYnhhc3NldGlkOi8vMTEyNzcwNDkxMTczOTExIiwKCVsiZm9s",
"ZGVyLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vOTE4NjU2NjM0MDYxMTkiLAoJWyJmb2xkZXItcm9vdCJdID0gInJieGFzc2V0aWQ6Ly8xMDMzMzM3NTExNTQ2OTMiLAoJWyJmb2xkZXItc2VhcmNoLTIiXSA9ICJyYnhhc3NldGlkOi8vNzEyNzY0NTM0NDI2NTUiLAoJ",
"WyJmb2xkZXItc2VhcmNoIl0gPSAicmJ4YXNzZXRpZDovLzExMDU2ODA3NTEyMzg2MSIsCglbImZvbGRlci1zeW1saW5rIl0gPSAicmJ4YXNzZXRpZDovLzEyNzQ4NTc0NzIyNzE4OSIsCglbImZvbGRlci1zeW5jIl0gPSAicmJ4YXNzZXRpZDovLzkxNTQ0NjAyNjU5",
"Nzk2IiwKCVsiZm9sZGVyLXRyZWUiXSA9ICJyYnhhc3NldGlkOi8vODU1Nzc1NTQzMzc4NjEiLAoJWyJmb2xkZXItdXAiXSA9ICJyYnhhc3NldGlkOi8vNzIwMDgyNjk3NjU4NTciLAoJWyJmb2xkZXIteCJdID0gInJieGFzc2V0aWQ6Ly85MTY5OTYxODI0NzYzNSIs",
"CglbImZvbGRlciJdID0gInJieGFzc2V0aWQ6Ly84MDg0NjYxNjU5NjYwNyIsCglbImZvbGRlcnMiXSA9ICJyYnhhc3NldGlkOi8vMTEwMzUxMjE2MjE5MDYxIiwKCVsiZm9vdHByaW50cyJdID0gInJieGFzc2V0aWQ6Ly8xMzkxOTI1ODkwNDEzMTUiLAoJWyJmb3Jr",
"bGlmdCJdID0gInJieGFzc2V0aWQ6Ly83MjAzMDkzMDk4MzEwMSIsCglbImZvcndhcmQiXSA9ICJyYnhhc3NldGlkOi8vOTc1NDU5NDQ3Mzk1MjMiLAoJWyJmcmFtZSJdID0gInJieGFzc2V0aWQ6Ly8xMDkwODA2MTI4MzI3NTEiLAoJWyJmcmFtZXIiXSA9ICJyYnhh",
"c3NldGlkOi8vMTA4Mzg0ODA3MjYyMzkxIiwKCVsiZnJvd24iXSA9ICJyYnhhc3NldGlkOi8vMTI0NDA3MzAxMDY3OTgyIiwKCVsiZnVlbCJdID0gInJieGFzc2V0aWQ6Ly8xMDY0NDc2NDcyNzQ1MTEiLAoJWyJmdWxsc2NyZWVuIl0gPSAicmJ4YXNzZXRpZDovLzc3",
"NzkzNjY1NTI2MTc4IiwKCVsiZnVubmVsLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTAwNzgwMjMzODIxOTI4IiwKCVsiZnVubmVsLXgiXSA9ICJyYnhhc3NldGlkOi8vNzA5ODQzODU4MTI1NTUiLAoJWyJmdW5uZWwiXSA9ICJyYnhhc3NldGlkOi8vMTA4ODI5NTQw",
"ODI3NTI5IiwKCVsiZ2FsbGVyeS1ob3Jpem9udGFsLWVuZCJdID0gInJieGFzc2V0aWQ6Ly83NDY3MjQzMDE2MTE2MSIsCglbImdhbGxlcnktaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly84MDAwNDAwMTQ0MjEyMiIsCglbImdhbGxlcnktdGh1bWJuYWlscyJd",
"ID0gInJieGFzc2V0aWQ6Ly8xMzYyMTkyODk4NjI3MDYiLAoJWyJnYWxsZXJ5LXZlcnRpY2FsLWVuZCJdID0gInJieGFzc2V0aWQ6Ly8xMDY0NjE0MDIwODgzMTciLAoJWyJnYWxsZXJ5LXZlcnRpY2FsIl0gPSAicmJ4YXNzZXRpZDovLzExOTI5OTQzMTQ2NjcyNSIs",
"CglbImdhbWVwYWQtMiJdID0gInJieGFzc2V0aWQ6Ly85MjQ4Mzk0Nzk4NzQxMCIsCglbImdhbWVwYWQtZGlyZWN0aW9uYWwiXSA9ICJyYnhhc3NldGlkOi8vODQzNDIzMDUyMTIyMjYiLAoJWyJnYW1lcGFkIl0gPSAicmJ4YXNzZXRpZDovLzEyMTYwNzI4Mzk1OTAx",
"MCIsCglbImdhdWdlIl0gPSAicmJ4YXNzZXRpZDovLzExMDI3MzUyNDEwMTQ0NyIsCglbImdhdmVsIl0gPSAicmJ4YXNzZXRpZDovLzc4OTUyMjk4MTk4NDU2IiwKCVsiZ2VtIl0gPSAicmJ4YXNzZXRpZDovLzExMjkwNDk1MjE1MTE1NiIsCglbImdlb3JnaWFuLWxh",
"cmkiXSA9ICJyYnhhc3NldGlkOi8vOTgwODQ0MzI1OTE2ODciLAoJWyJnaG9zdCJdID0gInJieGFzc2V0aWQ6Ly8xMTM4MjIwNDgxMzAwMTciLAoJWyJnaWZ0Il0gPSAicmJ4YXNzZXRpZDovLzEwOTg1NTIxMjA3NjM3MyIsCglbImdpdC1icmFuY2gtbWludXMiXSA9",
"ICJyYnhhc3NldGlkOi8vOTczODUwMTA2NDk0MTEiLAoJWyJnaXQtYnJhbmNoLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTI1OTQ0MjIxMTM0MzE2IiwKCVsiZ2l0LWJyYW5jaCJdID0gInJieGFzc2V0aWQ6Ly85MDQ5MDE5NTUxNjY0OSIsCglbImdpdC1jb21taXQt",
"aG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly8xMzM2NDYwNDE4MDAxNDciLAoJWyJnaXQtY29tbWl0LXZlcnRpY2FsIl0gPSAicmJ4YXNzZXRpZDovLzEyMjA5ODAzMjk5MDM1MCIsCglbImdpdC1jb21wYXJlLWFycm93cyJdID0gInJieGFzc2V0aWQ6Ly84NDg3",
"NDQyNjUyMDIxNiIsCglbImdpdC1jb21wYXJlIl0gPSAicmJ4YXNzZXRpZDovLzkxOTQ1MTI0NDM4NzkyIiwKCVsiZ2l0LWZvcmsiXSA9ICJyYnhhc3NldGlkOi8vODk5NTQ5OTI0MDQ3NjUiLAoJWyJnaXQtZ3JhcGgiXSA9ICJyYnhhc3NldGlkOi8vODYxNjY4MzIw",
"MTkzMDQiLAoJWyJnaXQtbWVyZ2UiXSA9ICJyYnhhc3NldGlkOi8vMTMxODMzMzU1MTU4MDU5IiwKCVsiZ2l0LXB1bGwtcmVxdWVzdC1hcnJvdyJdID0gInJieGFzc2V0aWQ6Ly85NDUwNzk3NDU3NzQzOSIsCglbImdpdC1wdWxsLXJlcXVlc3QtY2xvc2VkIl0gPSAi",
"cmJ4YXNzZXRpZDovLzc4MDcwNjAwMzg5MDkxIiwKCVsiZ2l0LXB1bGwtcmVxdWVzdC1jcmVhdGUtYXJyb3ciXSA9ICJyYnhhc3NldGlkOi8vMTI3NDIyNjc3MDYxMDkxIiwKCVsiZ2l0LXB1bGwtcmVxdWVzdC1jcmVhdGUiXSA9ICJyYnhhc3NldGlkOi8vMTA1OTI5",
"NTc3MzgzOTI2IiwKCVsiZ2l0LXB1bGwtcmVxdWVzdC1kcmFmdCJdID0gInJieGFzc2V0aWQ6Ly83NjE3MzQ1OTg2OTk0MyIsCglbImdpdC1wdWxsLXJlcXVlc3QiXSA9ICJyYnhhc3NldGlkOi8vMTM4NDYzMDEwOTkxNDcxIiwKCVsiZ2l0aHViIl0gPSAicmJ4YXNz",
"ZXRpZDovLzEyMDM0OTU1NDM1NDM4MCIsCglbImdpdGxhYiJdID0gInJieGFzc2V0aWQ6Ly8xMTQwNTQ2MjcxOTI5MzMiLAoJWyJnbGFzcy13YXRlciJdID0gInJieGFzc2V0aWQ6Ly8xMTU1MjYxMDI0MDA5ODgiLAoJWyJnbGFzc2VzIl0gPSAicmJ4YXNzZXRpZDov",
"Lzg3OTM2NDA3NDU1MzczIiwKCVsiZ2xvYmUtbG9jayJdID0gInJieGFzc2V0aWQ6Ly8xMzQwNjU1MjY3MDQ0MDIiLAoJWyJnbG9iZSJdID0gInJieGFzc2V0aWQ6Ly8xMTQyMzgyMDk2MjI5MTMiLAoJWyJnb2FsIl0gPSAicmJ4YXNzZXRpZDovLzEyMDUxNzk1NDg3",
"ODE2MCIsCglbImdwdSJdID0gInJieGFzc2V0aWQ6Ly85NTU3NzgyMzYxNDIxOSIsCglbImdyYWR1YXRpb24tY2FwIl0gPSAicmJ4YXNzZXRpZDovLzkzNzcxODk2MzQwMjIwIiwKCVsiZ3JhcGUiXSA9ICJyYnhhc3NldGlkOi8vMTM0NzYwNjQwNDE1NTYxIiwKCVsi",
"Z3JpZC0yeDItY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vMTM4NDY4ODQwMjIwODIxIiwKCVsiZ3JpZC0yeDItcGx1cyJdID0gInJieGFzc2V0aWQ6Ly85MTgxMTYxMDU4MDI0NyIsCglbImdyaWQtMngyLXgiXSA9ICJyYnhhc3NldGlkOi8vNzI0MDczMDM5ODEzODgi",
"LAoJWyJncmlkLTJ4MiJdID0gInJieGFzc2V0aWQ6Ly85OTA1MDQ5MTg5NzY0MCIsCglbImdyaWQtM3gyIl0gPSAicmJ4YXNzZXRpZDovLzk1NTI4Njg0MjEwMDEwIiwKCVsiZ3JpZC0zeDMiXSA9ICJyYnhhc3NldGlkOi8vNzA0MTkwMjQ3ODEyMDYiLAoJWyJncmlw",
"LWhvcml6b250YWwiXSA9ICJyYnhhc3NldGlkOi8vMTM2MjU1ODk5NzE1OTMwIiwKCVsiZ3JpcC12ZXJ0aWNhbCJdID0gInJieGFzc2V0aWQ6Ly8xMzcxODM2Nzg1NjUyOTYiLAoJWyJncmlwIl0gPSAicmJ4YXNzZXRpZDovLzEwOTA1ODc4MzU1Njc2OCIsCglbImdy",
"b3VwIl0gPSAicmJ4YXNzZXRpZDovLzEwNzY0MzQxODkyNjY3MSIsCglbImd1aXRhciJdID0gInJieGFzc2V0aWQ6Ly83NTkxNTUzMTg2NzkyNiIsCglbImhhbSJdID0gInJieGFzc2V0aWQ6Ly83NDQ2NTYwNzkzNDYzNSIsCglbImhhbWJ1cmdlciJdID0gInJieGFz",
"c2V0aWQ6Ly85MzA4NjkxNjgxNTQ5NSIsCglbImhhbW1lciJdID0gInJieGFzc2V0aWQ6Ly84MzU0NTEyMDE0MDg5NSIsCglbImhhbmQtY29pbnMiXSA9ICJyYnhhc3NldGlkOi8vMTI2OTkwNTQzMTc1NDYyIiwKCVsiaGFuZC1maXN0Il0gPSAicmJ4YXNzZXRpZDov",
"LzgzMzQxNjA4OTE3NTkxIiwKCVsiaGFuZC1ncmFiIl0gPSAicmJ4YXNzZXRpZDovLzg4ODY3MTYyMTYzOTg1IiwKCVsiaGFuZC1oZWFydCJdID0gInJieGFzc2V0aWQ6Ly8xMTc1MDczNjc2Njg0MTIiLAoJWyJoYW5kLWhlbHBpbmciXSA9ICJyYnhhc3NldGlkOi8v",
"ODk4OTc3Mzg0MTk0NDYiLAoJWyJoYW5kLW1ldGFsIl0gPSAicmJ4YXNzZXRpZDovLzExMzYxOTQ5ODU0ODcxMyIsCglbImhhbmQtcGxhdHRlciJdID0gInJieGFzc2V0aWQ6Ly84ODU5NDcyNzc0MzE2OCIsCglbImhhbmQiXSA9ICJyYnhhc3NldGlkOi8vMTMwNzAz",
"ODY0OTY4NjM3IiwKCVsiaGFuZGJhZyJdID0gInJieGFzc2V0aWQ6Ly8xMzU2NzU4NDYyNjQwNjEiLAoJWyJoYW5kc2hha2UiXSA9ICJyYnhhc3NldGlkOi8vNzg0NDIxMTUyNTU4MTQiLAoJWyJoYXJkLWRyaXZlLWRvd25sb2FkIl0gPSAicmJ4YXNzZXRpZDovLzcz",
"OTEzODAxMjMwNjE0IiwKCVsiaGFyZC1kcml2ZS11cGxvYWQiXSA9ICJyYnhhc3NldGlkOi8vODU3NjIxMzM2MTUxMTgiLAoJWyJoYXJkLWRyaXZlIl0gPSAicmJ4YXNzZXRpZDovLzg4MTgzMzA1ODU4NDYzIiwKCVsiaGFyZC1oYXQiXSA9ICJyYnhhc3NldGlkOi8v",
"MTI4MDUwODQ2NzY3MzgyIiwKCVsiaGFzaCJdID0gInJieGFzc2V0aWQ6Ly84Mjg5MDMzMTY3ODUyMCIsCglbImhhdC1nbGFzc2VzIl0gPSAicmJ4YXNzZXRpZDovLzEwMTE2NTUzODIyNDgxNSIsCglbImhhemUiXSA9ICJyYnhhc3NldGlkOi8vMTA4ODU3NTYxNzY4",
"OTAxIiwKCVsiaGRtaS1wb3J0Il0gPSAicmJ4YXNzZXRpZDovLzEwMzY5MzY2MTAzNzAyMCIsCglbImhlYWRpbmctMSJdID0gInJieGFzc2V0aWQ6Ly8xMTgxMjkzMTU2NjIxMTAiLAoJWyJoZWFkaW5nLTIiXSA9ICJyYnhhc3NldGlkOi8vMTEwMjA5MDY5NjcwMDk0",
"IiwKCVsiaGVhZGluZy0zIl0gPSAicmJ4YXNzZXRpZDovLzkwMjY3ODg1MjM3MDYyIiwKCVsiaGVhZGluZy00Il0gPSAicmJ4YXNzZXRpZDovLzEyOTYyNTYyMDMwNzYwMiIsCglbImhlYWRpbmctNSJdID0gInJieGFzc2V0aWQ6Ly8xMjAzODY2NjMxODEyNjciLAoJ",
"WyJoZWFkaW5nLTYiXSA9ICJyYnhhc3NldGlkOi8vOTA5NTkwNzk3NzUwOTMiLAoJWyJoZWFkaW5nIl0gPSAicmJ4YXNzZXRpZDovLzEyOTI1NDMxMjA2NzczNSIsCglbImhlYWRwaG9uZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vODUwMzgyNTE2MTU2NDEiLAoJWyJo",
"ZWFkcGhvbmVzIl0gPSAicmJ4YXNzZXRpZDovLzExODgzMzcyOTU4OTE4MyIsCglbImhlYWRzZXQiXSA9ICJyYnhhc3NldGlkOi8vMTI5MjY5MjM2Nzg3Njk0IiwKCVsiaGVhcnQtY3JhY2siXSA9ICJyYnhhc3NldGlkOi8vMTEwOTg3NjM4NTY0MTE5IiwKCVsiaGVh",
"cnQtaGFuZHNoYWtlIl0gPSAicmJ4YXNzZXRpZDovLzExMTQ4MzA3ODY5MjAwMiIsCglbImhlYXJ0LW1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzk2ODI3MzgwMTYzMzI2IiwKCVsiaGVhcnQtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzg5NzQ4NDE0NDE1NjE3IiwKCVsi",
"aGVhcnQtcGx1cyJdID0gInJieGFzc2V0aWQ6Ly85NDg3Nzc5NjI4MzI0OSIsCglbImhlYXJ0LXB1bHNlIl0gPSAicmJ4YXNzZXRpZDovLzEyOTM1MjkyNTU3OTU0NiIsCglbImhlYXJ0Il0gPSAicmJ4YXNzZXRpZDovLzExNjU1OTM2ODMwMzI4OCIsCglbImhlYXRl",
"ciJdID0gInJieGFzc2V0aWQ6Ly8xNDA0Nzg0NjY4ODA5MTYiLAoJWyJoZWxpY29wdGVyIl0gPSAicmJ4YXNzZXRpZDovLzExMTU1NzE3MTczNTkzMCIsCglbImhleGFnb24iXSA9ICJyYnhhc3NldGlkOi8vMTI3NTkyMDg5MzM5MTk5IiwKCVsiaGlnaGxpZ2h0ZXIi",
"XSA9ICJyYnhhc3NldGlkOi8vNzc0MTE1NTU2NDExMTMiLAoJWyJoaXN0b3J5Il0gPSAicmJ4YXNzZXRpZDovLzEyMzk4MDAyMjAxOTkyMiIsCglbImhvcC1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTAzMzg2MDM2OTM0MDM0IiwKCVsiaG9wIl0gPSAicmJ4YXNzZXRp",
"ZDovLzgyNzc4OTIzOTk3NjcyIiwKCVsiaG9zcGl0YWwiXSA9ICJyYnhhc3NldGlkOi8vMTA1ODY4NzYzODUwNzA3IiwKCVsiaG90ZWwiXSA9ICJyYnhhc3NldGlkOi8vMTMyMjgzMzkwODU5NzE4IiwKCVsiaG91cmdsYXNzIl0gPSAicmJ4YXNzZXRpZDovLzg2MTYw",
"NDM0OTM5MjAzIiwKCVsiaG91c2UtaGVhcnQiXSA9ICJyYnhhc3NldGlkOi8vMTM2MDU0NzcxODY4NTk3IiwKCVsiaG91c2UtcGx1ZyJdID0gInJieGFzc2V0aWQ6Ly83MTQzODI2MzcxMjA3NSIsCglbImhvdXNlLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTE4NDk1",
"MTY1MjA4MzA5IiwKCVsiaG91c2Utd2lmaSJdID0gInJieGFzc2V0aWQ6Ly8xMjY0OTU1MTk3MjU2OTgiLAoJWyJob3VzZSJdID0gInJieGFzc2V0aWQ6Ly85ODc1NTYyNDYyOTU3MSIsCglbImljZS1jcmVhbS1ib3dsIl0gPSAicmJ4YXNzZXRpZDovLzEyNDg2NzIx",
"ODQ1NDM4NiIsCglbImljZS1jcmVhbS1jb25lIl0gPSAicmJ4YXNzZXRpZDovLzkwNzUxMzk3Mjg4NjM5IiwKCVsiaWQtY2FyZC1sYW55YXJkIl0gPSAicmJ4YXNzZXRpZDovLzkwNzYxNDgwNDY5MjI0IiwKCVsiaWQtY2FyZCJdID0gInJieGFzc2V0aWQ6Ly83NTM1",
"NDI5NDYyMjY0MCIsCglbImltYWdlLWRvd24iXSA9ICJyYnhhc3NldGlkOi8vNzg5NzIyOTU3NDEyMzUiLAoJWyJpbWFnZS1taW51cyJdID0gInJieGFzc2V0aWQ6Ly8xMDEwNjYwMTY5MTg1NjUiLAoJWyJpbWFnZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vODE5MzQ4",
"MTE3MDA5MzgiLAoJWyJpbWFnZS1wbGF5Il0gPSAicmJ4YXNzZXRpZDovLzEyOTUwMTgwNjc4NDIxMCIsCglbImltYWdlLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vNzAzOTE5NzA2MjM5MTciLAoJWyJpbWFnZS11cCJdID0gInJieGFzc2V0aWQ6Ly8xMjY2MTAwMDk2",
"MDUyNDEiLAoJWyJpbWFnZS11cHNjYWxlIl0gPSAicmJ4YXNzZXRpZDovLzEwNjk2MzU0NTAyNDY3OSIsCglbImltYWdlcyJdID0gInJieGFzc2V0aWQ6Ly83OTM1MDY0OTM5NTU1NyIsCglbImltcG9ydCJdID0gInJieGFzc2V0aWQ6Ly8xMTY1NDUwMDg5MDYwMjki",
"LAoJWyJpbmJveCJdID0gInJieGFzc2V0aWQ6Ly8xMTI1OTEzNjAzMDI4NjgiLAoJWyJpbmRpYW4tcnVwZWUiXSA9ICJyYnhhc3NldGlkOi8vMTEzMDM4Nzc4MzgxODA1IiwKCVsiaW5maW5pdHkiXSA9ICJyYnhhc3NldGlkOi8vOTgwODMwODY5MzY5NjUiLAoJWyJp",
"bmZvIl0gPSAicmJ4YXNzZXRpZDovLzEyNDU2MDQ2NjQ3NDkxNCIsCglbImluc3BlY3Rpb24tcGFuZWwiXSA9ICJyYnhhc3NldGlkOi8vNzA5MDUzMTMxNDYwODgiLAoJWyJpbnN0YWdyYW0iXSA9ICJyYnhhc3NldGlkOi8vMTE5ODY0Nzk4NjE0ODU1IiwKCVsiaXRh",
"bGljIl0gPSAicmJ4YXNzZXRpZDovLzk2MjIwMzc4ODY0MjgyIiwKCVsiaXRlcmF0aW9uLWNjdyJdID0gInJieGFzc2V0aWQ6Ly8xNDAyMjE4MzI3OTQwODMiLAoJWyJpdGVyYXRpb24tY3ciXSA9ICJyYnhhc3NldGlkOi8vOTU1MzQ0ODk1NTQ2NjIiLAoJWyJqYXBh",
"bmVzZS15ZW4iXSA9ICJyYnhhc3NldGlkOi8vMTA2MzYyODYzNDY1ODEzIiwKCVsiam95c3RpY2siXSA9ICJyYnhhc3NldGlkOi8vOTk0MTY3OTAyMjQ3MzkiLAoJWyJrYW5iYW4iXSA9ICJyYnhhc3NldGlkOi8vMTI1OTM0MTAwMDU1NDMxIiwKCVsia2F5YWsiXSA9",
"ICJyYnhhc3NldGlkOi8vMTM2MTA3NTQ0NjA5Mzg5IiwKCVsia2V5LXJvdW5kIl0gPSAicmJ4YXNzZXRpZDovLzgzNjE5MDMxOTU1MzkwIiwKCVsia2V5LXNxdWFyZSJdID0gInJieGFzc2V0aWQ6Ly85NDYyMTQyMDAzMzY0OSIsCglbImtleSJdID0gInJieGFzc2V0",
"aWQ6Ly85NjUxMDE5NDQ2NTQyMCIsCglbImtleWJvYXJkLW11c2ljIl0gPSAicmJ4YXNzZXRpZDovLzEyMTA1ODU0MTc1ODYzNiIsCglbImtleWJvYXJkLW9mZiJdID0gInJieGFzc2V0aWQ6Ly85MjQ2NjM3NTM2OTc3MiIsCglbImtleWJvYXJkIl0gPSAicmJ4YXNz",
"ZXRpZDovLzEyMTQ3NDQ1NjA2ODIzNyIsCglbImxhbXAtY2VpbGluZyJdID0gInJieGFzc2V0aWQ6Ly84MDAzMjc1ODQ2OTE0MSIsCglbImxhbXAtZGVzayJdID0gInJieGFzc2V0aWQ6Ly84NTI5MDY4Njk4MzIzOCIsCglbImxhbXAtZmxvb3IiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTA0NTg1ODgxMzc1ODkyIiwKCVsibGFtcC13YWxsLWRvd24iXSA9ICJyYnhhc3NldGlkOi8vOTEyNzEzOTQxMzIwNzMiLAoJWyJsYW1wLXdhbGwtdXAiXSA9ICJyYnhhc3NldGlkOi8vMTMyMTQxNDY0MzM3NDQ1IiwKCVsibGFtcCJdID0gInJieGFzc2V0",
"aWQ6Ly8xMTA3MzA4MzA2NTMzODIiLAoJWyJsYW5kLXBsb3QiXSA9ICJyYnhhc3NldGlkOi8vOTY0NDkwMzk2MjAyOTQiLAoJWyJsYW5kbWFyayJdID0gInJieGFzc2V0aWQ6Ly83Njg4NTA3OTc1NjM5MyIsCglbImxhbmd1YWdlcyJdID0gInJieGFzc2V0aWQ6Ly85",
"MDgxNjkwMzc3NjQ5OCIsCglbImxhcHRvcC1taW5pbWFsLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzExNDM1MjAxOTgzMzg2NSIsCglbImxhcHRvcC1taW5pbWFsIl0gPSAicmJ4YXNzZXRpZDovLzEzNjcwNTc2NTU2NjA2OCIsCglbImxhcHRvcCJdID0gInJieGFz",
"c2V0aWQ6Ly8xMTEzODcwNjMyNDQ5NzUiLAoJWyJsYXNzby1zZWxlY3QiXSA9ICJyYnhhc3NldGlkOi8vMTA1NjA5NzE5OTEyNzUzIiwKCVsibGFzc28iXSA9ICJyYnhhc3NldGlkOi8vMTIxMDcyOTM2ODg0MDA3IiwKCVsibGF1Z2giXSA9ICJyYnhhc3NldGlkOi8v",
"MTA0NDkxMzExMzYxMTY2IiwKCVsibGF5ZXJzLTIiXSA9ICJyYnhhc3NldGlkOi8vNzA1MzY3MTA1MTYzNTciLAoJWyJsYXllcnMiXSA9ICJyYnhhc3NldGlkOi8vODE5NzM1ODYwNTMyNTciLAoJWyJsYXlvdXQtZGFzaGJvYXJkIl0gPSAicmJ4YXNzZXRpZDovLzEz",
"OTkyOTk4MTg2MzkwMSIsCglbImxheW91dC1ncmlkIl0gPSAicmJ4YXNzZXRpZDovLzgxMzQ0OTEwMTYxODcxIiwKCVsibGF5b3V0LWxpc3QiXSA9ICJyYnhhc3NldGlkOi8vODc0NjIxMzYyOTY1NzgiLAoJWyJsYXlvdXQtcGFuZWwtbGVmdCJdID0gInJieGFzc2V0",
"aWQ6Ly8xMjUwOTI0Njk3NTE0OTEiLAoJWyJsYXlvdXQtcGFuZWwtdG9wIl0gPSAicmJ4YXNzZXRpZDovLzkxOTQzOTQxNTE1OTQ0IiwKCVsibGF5b3V0LXRlbXBsYXRlIl0gPSAicmJ4YXNzZXRpZDovLzExNTU2NDQ0NjQxNzk4NSIsCglbImxlYWYiXSA9ICJyYnhh",
"c3NldGlkOi8vMTE5OTUxMDc1NjM3MTc0IiwKCVsibGVhZnktZ3JlZW4iXSA9ICJyYnhhc3NldGlkOi8vMTA1MTQ2MjkwNDkzMTU0IiwKCVsibGVjdGVybiJdID0gInJieGFzc2V0aWQ6Ly8xMDYxNjY0MjUxODM4NjIiLAoJWyJsaWJyYXJ5LWJpZyJdID0gInJieGFz",
"c2V0aWQ6Ly8xMDY3OTQ1MzAxOTE0MTIiLAoJWyJsaWJyYXJ5Il0gPSAicmJ4YXNzZXRpZDovLzExNDMzNDY3MTk4MjA0NyIsCglbImxpZmUtYnVveSJdID0gInJieGFzc2V0aWQ6Ly84MTE2ODQ1MDY3MTk1NiIsCglbImxpZ2F0dXJlIl0gPSAicmJ4YXNzZXRpZDov",
"LzExMTM5Nzg3MzI2OTQxMSIsCglbImxpZ2h0YnVsYi1vZmYiXSA9ICJyYnhhc3NldGlkOi8vODM3OTU3MjIyOTYxNzgiLAoJWyJsaWdodGJ1bGIiXSA9ICJyYnhhc3NldGlkOi8vMTAzODcxMjQ1NjI2NDg4IiwKCVsibGluZS1zcXVpZ2dsZSJdID0gInJieGFzc2V0",
"aWQ6Ly8xMDk1NTUxNjQ0MjQ0NDciLAoJWyJsaW5rLTItb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzc2ODg1OTU2Mjk2ODY3IiwKCVsibGluay0yIl0gPSAicmJ4YXNzZXRpZDovLzg2MDcyMzUxNTU3NDY2IiwKCVsibGluayJdID0gInJieGFzc2V0aWQ6Ly8xMzE2MDcw",
"MjMzODI0MzAiLAoJWyJsaW5rZWRpbiJdID0gInJieGFzc2V0aWQ6Ly8xMzI4NDI3ODkyNTU3ODgiLAoJWyJsaXN0LWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzcyMzc0MzU4NDcxMTU2IiwKCVsibGlzdC1jaGVja3MiXSA9ICJyYnhhc3NldGlkOi8vOTk4MDkzNTM2",
"MzU1OTMiLAoJWyJsaXN0LWNoZXZyb25zLWRvd24tdXAiXSA9ICJyYnhhc3NldGlkOi8vMTM3NDA5NjQxNTAwNzExIiwKCVsibGlzdC1jaGV2cm9ucy11cC1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzgxODI1MzUxMzg5MDg0IiwKCVsibGlzdC1jb2xsYXBzZSJdID0g",
"InJieGFzc2V0aWQ6Ly8xMjQ1MDUyNDc3MDI0MDEiLAoJWyJsaXN0LWVuZCJdID0gInJieGFzc2V0aWQ6Ly83NzY1MDYxMDA0ODExOSIsCglbImxpc3QtZmlsdGVyLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vOTYzODUxMjA3NTIzMzYiLAoJWyJsaXN0LWZpbHRlciJd",
"ID0gInJieGFzc2V0aWQ6Ly8xMDMzMjEzNzYxMjk1MjciLAoJWyJsaXN0LWluZGVudC1kZWNyZWFzZSJdID0gInJieGFzc2V0aWQ6Ly8xMzc4Nzk5NzkyMjgxOTMiLAoJWyJsaXN0LWluZGVudC1pbmNyZWFzZSJdID0gInJieGFzc2V0aWQ6Ly83OTA1MTA1MzE2MTIw",
"MSIsCglbImxpc3QtbWludXMiXSA9ICJyYnhhc3NldGlkOi8vMTM4NTA3OTY1MTQyNjcxIiwKCVsibGlzdC1tdXNpYyJdID0gInJieGFzc2V0aWQ6Ly8xMjYzODA2MzU3ODE4NDAiLAoJWyJsaXN0LW9yZGVyZWQiXSA9ICJyYnhhc3NldGlkOi8vODMyMTI1MjgxMTM5",
"MTMiLAoJWyJsaXN0LXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTEyMzg0NzM4MTM3ODE0IiwKCVsibGlzdC1yZXN0YXJ0Il0gPSAicmJ4YXNzZXRpZDovLzkxNzAzMTUzNTc3NDIxIiwKCVsibGlzdC1zdGFydCJdID0gInJieGFzc2V0aWQ6Ly84NDgyODM0ODI5OTcy",
"NyIsCglbImxpc3QtdG9kbyJdID0gInJieGFzc2V0aWQ6Ly8xMzI5ODA2MDM3NTIxMDgiLAoJWyJsaXN0LXRyZWUiXSA9ICJyYnhhc3NldGlkOi8vOTc2ODUzOTYyMzkwMTAiLAoJWyJsaXN0LXZpZGVvIl0gPSAicmJ4YXNzZXRpZDovLzkzNjQ4NTI1NDUyNDg5IiwK",
"CVsibGlzdC14Il0gPSAicmJ4YXNzZXRpZDovLzExMzAyNTMwMzk4ODg2MSIsCglbImxpc3QiXSA9ICJyYnhhc3NldGlkOi8vMTEzMTc5OTc2OTE4NzgzIiwKCVsibG9hZGVyLWNpcmNsZSJdID0gInJieGFzc2V0aWQ6Ly8xMTY1MzU3MTI3ODk5NDUiLAoJWyJsb2Fk",
"ZXItcGlud2hlZWwiXSA9ICJyYnhhc3NldGlkOi8vMTA4NTEzMzU3OTQwOTAwIiwKCVsibG9hZGVyIl0gPSAicmJ4YXNzZXRpZDovLzc4NDA4NzM0NTgwODQ1IiwKCVsibG9jYXRlLWZpeGVkIl0gPSAicmJ4YXNzZXRpZDovLzEzNzM2NzM2MTU0ODQzMyIsCglbImxv",
"Y2F0ZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vNzM3MjkyMTYzMzgxMzciLAoJWyJsb2NhdGUiXSA9ICJyYnhhc3NldGlkOi8vODQ0Njc2NzY1OTAzOTEiLAoJWyJsb2NrLWtleWhvbGUtb3BlbiJdID0gInJieGFzc2V0aWQ6Ly8xMTA4NjM1MDkzMTMwNzMiLAoJWyJs",
"b2NrLWtleWhvbGUiXSA9ICJyYnhhc3NldGlkOi8vNzg2NzI5MTI3Nzc3NTYiLAoJWyJsb2NrLW9wZW4iXSA9ICJyYnhhc3NldGlkOi8vOTM1OTc5MTUzMjUxMjIiLAoJWyJsb2NrIl0gPSAicmJ4YXNzZXRpZDovLzEzNDcyNDI4OTUyNjg3OSIsCglbImxvZy1pbiJd",
"ID0gInJieGFzc2V0aWQ6Ly8xMDM3Njg1MzMxMzUyMDEiLAoJWyJsb2ctb3V0Il0gPSAicmJ4YXNzZXRpZDovLzg0ODk1Mzk5MzA0OTc1IiwKCVsibG9ncyJdID0gInJieGFzc2V0aWQ6Ly84OTc3MjA5MTI1MTc4NyIsCglbImxvbGxpcG9wIl0gPSAicmJ4YXNzZXRp",
"ZDovLzg0NjgxNjExNTgzMDQ0IiwKCVsibHVnZ2FnZSJdID0gInJieGFzc2V0aWQ6Ly83NjYxOTIzNjQ4NjQwMCIsCglbIm1hZ25ldCJdID0gInJieGFzc2V0aWQ6Ly8xMzUxNjIzNjEyMjY5NzIiLAoJWyJtYWlsLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzg2OTIx",
"NTM2MjU5OTE3IiwKCVsibWFpbC1taW51cyJdID0gInJieGFzc2V0aWQ6Ly84MTk4OTgxMzIzNjU1MyIsCglbIm1haWwtb3BlbiJdID0gInJieGFzc2V0aWQ6Ly8xMjI3ODU0MTY4NTg2MzgiLAoJWyJtYWlsLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTA0ODg2NDAx",
"NTg4MzQxIiwKCVsibWFpbC1xdWVzdGlvbi1tYXJrIl0gPSAicmJ4YXNzZXRpZDovLzEyNjU0MDE3MDk0OTgxOSIsCglbIm1haWwtc2VhcmNoIl0gPSAicmJ4YXNzZXRpZDovLzEzNTYxNjE3Mzc3NTI4NyIsCglbIm1haWwtd2FybmluZyJdID0gInJieGFzc2V0aWQ6",
"Ly84MTQ5NTMwMzY3NjA4OSIsCglbIm1haWwteCJdID0gInJieGFzc2V0aWQ6Ly83NDYwNzg0MTcwNTY0NCIsCglbIm1haWwiXSA9ICJyYnhhc3NldGlkOi8vMTAzOTQ1MTYxMjQ1NTk5IiwKCVsibWFpbGJveCJdID0gInJieGFzc2V0aWQ6Ly84Mjc2NTUwMzMyMDMz",
"NSIsCglbIm1haWxzIl0gPSAicmJ4YXNzZXRpZDovLzkwNjczNDUzNDUwMDgwIiwKCVsibWFwLW1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzEyOTUyNTc2MDU3Nzc0NyIsCglbIm1hcC1waW4tY2hlY2staW5zaWRlIl0gPSAicmJ4YXNzZXRpZDovLzEwNzEzMDUyOTg0",
"MzgwOSIsCglbIm1hcC1waW4tY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vMTE4MTEwOTE0NjkwMTU0IiwKCVsibWFwLXBpbi1ob3VzZSJdID0gInJieGFzc2V0aWQ6Ly84MDU0Njg4NTAyOTgxNiIsCglbIm1hcC1waW4tbWludXMtaW5zaWRlIl0gPSAicmJ4YXNzZXRp",
"ZDovLzc5MDA1NTI5NjkyOTY0IiwKCVsibWFwLXBpbi1taW51cyJdID0gInJieGFzc2V0aWQ6Ly83NDUxODc2MjY0MzYyMyIsCglbIm1hcC1waW4tb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzgyNDc0Njg5MzkxMDIwIiwKCVsibWFwLXBpbi1wZW4iXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTEzNTE1Mzk1Mjc3NTA0IiwKCVsibWFwLXBpbi1wbHVzLWluc2lkZSJdID0gInJieGFzc2V0aWQ6Ly8xMzQ2Mzk2NTY1MTQ0MzAiLAoJWyJtYXAtcGluLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vOTE4NzUyMjg5NjcwMjkiLAoJWyJtYXAtcGluLXgtaW5z",
"aWRlIl0gPSAicmJ4YXNzZXRpZDovLzEyNjIzNTkzNDI1MjM3OSIsCglbIm1hcC1waW4teCJdID0gInJieGFzc2V0aWQ6Ly8xMDEwODUyNzM1NDczMTYiLAoJWyJtYXAtcGluIl0gPSAicmJ4YXNzZXRpZDovLzg0Mjc5MjAyMjE5OTAxIiwKCVsibWFwLXBpbm5lZCJd",
"ID0gInJieGFzc2V0aWQ6Ly8xMDM5NjM3ODg0NzUwMzQiLAoJWyJtYXAtcGx1cyJdID0gInJieGFzc2V0aWQ6Ly8xMjkzODg4MjY3NDM0OTUiLAoJWyJtYXAiXSA9ICJyYnhhc3NldGlkOi8vOTUxMDcxNjcyNjA5NDciLAoJWyJtYXJzLXN0cm9rZSJdID0gInJieGFz",
"c2V0aWQ6Ly8xMzE5NzMxOTMxODY4MjgiLAoJWyJtYXJzIl0gPSAicmJ4YXNzZXRpZDovLzExMTI4NzExMjM3MjUxMSIsCglbIm1hcnRpbmkiXSA9ICJyYnhhc3NldGlkOi8vODI5Nzc2OTU0MDEwNTgiLAoJWyJtYXhpbWl6ZS0yIl0gPSAicmJ4YXNzZXRpZDovLzcz",
"MDg1OTIyOTA2Mzk3IiwKCVsibWF4aW1pemUiXSA9ICJyYnhhc3NldGlkOi8vNzYwNDU5NDE3NjMxODgiLAoJWyJtZWRhbCJdID0gInJieGFzc2V0aWQ6Ly83OTAxNjAwMjI2NDQ1MCIsCglbIm1lZ2FwaG9uZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTI0MjgwNzc0",
"MTkzOTM1IiwKCVsibWVnYXBob25lIl0gPSAicmJ4YXNzZXRpZDovLzExODc1OTU0MTg1NDg3OSIsCglbIm1laCJdID0gInJieGFzc2V0aWQ6Ly8xMzIxOTc4NjcwMjg1NTciLAoJWyJtZW1vcnktc3RpY2siXSA9ICJyYnhhc3NldGlkOi8vOTMyMTI1OTEzNDMxMTki",
"LAoJWyJtZW51Il0gPSAicmJ4YXNzZXRpZDovLzc3MDIxNTM5ODE1NjExIiwKCVsibWVyZ2UiXSA9ICJyYnhhc3NldGlkOi8vMTI2MjAxODY2NDc2Nzc1IiwKCVsibWVzc2FnZS1jaXJjbGUtY29kZSJdID0gInJieGFzc2V0aWQ6Ly8xMTI4NjUyNDQ5OTE2NTEiLAoJ",
"WyJtZXNzYWdlLWNpcmNsZS1kYXNoZWQiXSA9ICJyYnhhc3NldGlkOi8vODE1MjUxNTc4ODE4OTciLAoJWyJtZXNzYWdlLWNpcmNsZS1oZWFydCJdID0gInJieGFzc2V0aWQ6Ly8xMDE5OTA3NTYwNzM2NzciLAoJWyJtZXNzYWdlLWNpcmNsZS1tb3JlIl0gPSAicmJ4",
"YXNzZXRpZDovLzkyODU2ODIzODg0NjYzIiwKCVsibWVzc2FnZS1jaXJjbGUtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzEzNDk1NTY0Mzg5MDMyOCIsCglbIm1lc3NhZ2UtY2lyY2xlLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTA2NTYyOTc5NjQ5MjczIiwKCVsibWVz",
"c2FnZS1jaXJjbGUtcXVlc3Rpb24tbWFyayJdID0gInJieGFzc2V0aWQ6Ly8xMDc3MDAzMDI3NTk5MzQiLAoJWyJtZXNzYWdlLWNpcmNsZS1yZXBseSJdID0gInJieGFzc2V0aWQ6Ly8xMzcwNzE3NDk1MDgzMzQiLAoJWyJtZXNzYWdlLWNpcmNsZS13YXJuaW5nIl0g",
"PSAicmJ4YXNzZXRpZDovLzExOTAyMDA5NjA2Nzg5NCIsCglbIm1lc3NhZ2UtY2lyY2xlLXgiXSA9ICJyYnhhc3NldGlkOi8vMTI2ODQzMzg3NzI1NTM2IiwKCVsibWVzc2FnZS1jaXJjbGUiXSA9ICJyYnhhc3NldGlkOi8vMTI3MjU1MDc3NTg3MDU4IiwKCVsibWVz",
"c2FnZS1zcXVhcmUtY29kZSJdID0gInJieGFzc2V0aWQ6Ly8xMTA5Njg4NjMxNTIxMjMiLAoJWyJtZXNzYWdlLXNxdWFyZS1kYXNoZWQiXSA9ICJyYnhhc3NldGlkOi8vMTA3NjUzNDU1NTE2MjM4IiwKCVsibWVzc2FnZS1zcXVhcmUtZGlmZiJdID0gInJieGFzc2V0",
"aWQ6Ly83NTQ3MjE5MDQ3MjYyNSIsCglbIm1lc3NhZ2Utc3F1YXJlLWRvdCJdID0gInJieGFzc2V0aWQ6Ly8xMjc4MDYzODI0NjM5MTYiLAoJWyJtZXNzYWdlLXNxdWFyZS1oZWFydCJdID0gInJieGFzc2V0aWQ6Ly83NTYxMjgxMTc0MjA3NCIsCglbIm1lc3NhZ2Ut",
"c3F1YXJlLWxvY2siXSA9ICJyYnhhc3NldGlkOi8vODEyNjgyMTU2MTk1NjMiLAoJWyJtZXNzYWdlLXNxdWFyZS1tb3JlIl0gPSAicmJ4YXNzZXRpZDovLzEyMDEzOTc4MjQwNTk3MCIsCglbIm1lc3NhZ2Utc3F1YXJlLW9mZiJdID0gInJieGFzc2V0aWQ6Ly85OTk2",
"MTAxOTAwNTc4OSIsCglbIm1lc3NhZ2Utc3F1YXJlLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vNzY5MzQ0NTAyNTYxOTkiLAoJWyJtZXNzYWdlLXNxdWFyZS1xdW90ZSJdID0gInJieGFzc2V0aWQ6Ly8xMTY2NzA3Njg2MjkzNDAiLAoJWyJtZXNzYWdlLXNxdWFyZS1y",
"ZXBseSJdID0gInJieGFzc2V0aWQ6Ly8xMzA5ODU2MjI3NTQ2MzciLAoJWyJtZXNzYWdlLXNxdWFyZS1zaGFyZSJdID0gInJieGFzc2V0aWQ6Ly8xMzEwMTcwMDUzMjQwMjYiLAoJWyJtZXNzYWdlLXNxdWFyZS10ZXh0Il0gPSAicmJ4YXNzZXRpZDovLzk0ODk5NTAz",
"MTk0MjA1IiwKCVsibWVzc2FnZS1zcXVhcmUtd2FybmluZyJdID0gInJieGFzc2V0aWQ6Ly8xMzg0MzI5MDM5NjIyNjEiLAoJWyJtZXNzYWdlLXNxdWFyZS14Il0gPSAicmJ4YXNzZXRpZDovLzEzNzI4NTQ2MzI3OTQ2MiIsCglbIm1lc3NhZ2Utc3F1YXJlIl0gPSAi",
"cmJ4YXNzZXRpZDovLzgzODgxNjcwMzgzMjgwIiwKCVsibWVzc2FnZXMtc3F1YXJlIl0gPSAicmJ4YXNzZXRpZDovLzk3NTMyMTY2NzMzMzU4IiwKCVsibWljLW9mZiJdID0gInJieGFzc2V0aWQ6Ly84MjEyMzAzNDQ0NDgyMiIsCglbIm1pYy12b2NhbCJdID0gInJi",
"eGFzc2V0aWQ6Ly85OTA4MjI4NjE2NDM2MiIsCglbIm1pYyJdID0gInJieGFzc2V0aWQ6Ly84OTY0MDc5OTEyNjUyMyIsCglbIm1pY3JvY2hpcCJdID0gInJieGFzc2V0aWQ6Ly83MzkzNzkwNzY2OTkwMyIsCglbIm1pY3Jvc2NvcGUiXSA9ICJyYnhhc3NldGlkOi8v",
"MTE2ODc1NTMwMTAyNzgyIiwKCVsibWljcm93YXZlIl0gPSAicmJ4YXNzZXRpZDovLzEwODQxMTczNTM1MzAwOCIsCglbIm1pbGVzdG9uZSJdID0gInJieGFzc2V0aWQ6Ly8xMDE2MTgyOTIzMjU5MjAiLAoJWyJtaWxrLW9mZiJdID0gInJieGFzc2V0aWQ6Ly83MjM4",
"ODQ4MDk2Mjc0MiIsCglbIm1pbGsiXSA9ICJyYnhhc3NldGlkOi8vOTYyMjE5MDM4OTY5MTgiLAoJWyJtaW5pbWl6ZS0yIl0gPSAicmJ4YXNzZXRpZDovLzExNjI2OTU5NjA0MjUzOSIsCglbIm1pbmltaXplIl0gPSAicmJ4YXNzZXRpZDovLzEyMTMwNDI5NjIxMzY0",
"NSIsCglbIm1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzExODAyNjM2NTAxMTUzNiIsCglbIm1vbml0b3ItY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vODY2NTE5NDg0MzkyMjkiLAoJWyJtb25pdG9yLWNsb3VkIl0gPSAicmJ4YXNzZXRpZDovLzg1OTMxMDk2MDM4MzE4",
"IiwKCVsibW9uaXRvci1jb2ciXSA9ICJyYnhhc3NldGlkOi8vOTQzNDUxMjg3MTU3OTkiLAoJWyJtb25pdG9yLWRvdCJdID0gInJieGFzc2V0aWQ6Ly8xMzAzOTQwMTAwNjM2ODAiLAoJWyJtb25pdG9yLWRvd24iXSA9ICJyYnhhc3NldGlkOi8vOTc0NjY5MzM3NDM0",
"MjMiLAoJWyJtb25pdG9yLW9mZiJdID0gInJieGFzc2V0aWQ6Ly83NDM5NTUyNjY1Nzk1MyIsCglbIm1vbml0b3ItcGF1c2UiXSA9ICJyYnhhc3NldGlkOi8vNzYwMDIxODQwNjc1NjIiLAoJWyJtb25pdG9yLXBsYXkiXSA9ICJyYnhhc3NldGlkOi8vMTMzMDE4ODI0",
"MzA2MjE3IiwKCVsibW9uaXRvci1zbWFydHBob25lIl0gPSAicmJ4YXNzZXRpZDovLzg0MzM1NjgwNDMzMzc4IiwKCVsibW9uaXRvci1zcGVha2VyIl0gPSAicmJ4YXNzZXRpZDovLzgxNzQ0ODEwMDYwMzgwIiwKCVsibW9uaXRvci1zdG9wIl0gPSAicmJ4YXNzZXRp",
"ZDovLzk4NzA4OTU4OTg0NzU3IiwKCVsibW9uaXRvci11cCJdID0gInJieGFzc2V0aWQ6Ly85NjAzNTM2MDg1ODM3NyIsCglbIm1vbml0b3IteCJdID0gInJieGFzc2V0aWQ6Ly8xMjYyNjUyMTA0NDE0MjMiLAoJWyJtb25pdG9yIl0gPSAicmJ4YXNzZXRpZDovLzcy",
"NjY0NjQ5MjAzMDUwIiwKCVsibW9vbi1zdGFyIl0gPSAicmJ4YXNzZXRpZDovLzgyNzgyMjAwNTA2MzQ4IiwKCVsibW9vbiJdID0gInJieGFzc2V0aWQ6Ly84MzM4MDUxNzkwMTczNSIsCglbIm1vdG9yYmlrZSJdID0gInJieGFzc2V0aWQ6Ly85NDU4MDc4NzM2ODIz",
"MyIsCglbIm1vdW50YWluLXNub3ciXSA9ICJyYnhhc3NldGlkOi8vMTA1MzE1NDk1NzQwNTg4IiwKCVsibW91bnRhaW4iXSA9ICJyYnhhc3NldGlkOi8vNzMyNjk5NTc1NjY0MTUiLAoJWyJtb3VzZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vNzUyNjc4NzE2OTc1OTUi",
"LAoJWyJtb3VzZS1wb2ludGVyLTItb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzEwNDcwMTA3Njg2NTYzMiIsCglbIm1vdXNlLXBvaW50ZXItMiJdID0gInJieGFzc2V0aWQ6Ly8xMTcwOTM4OTI4NjIyMjgiLAoJWyJtb3VzZS1wb2ludGVyLWJhbiJdID0gInJieGFzc2V0",
"aWQ6Ly8xMDY4NDk0MTMwNTcxMzMiLAoJWyJtb3VzZS1wb2ludGVyLWNsaWNrIl0gPSAicmJ4YXNzZXRpZDovLzEwNzE1MDIyNzM2ODQ4NSIsCglbIm1vdXNlLXBvaW50ZXIiXSA9ICJyYnhhc3NldGlkOi8vNzIzMjI0NTQ5NjI5MzUiLAoJWyJtb3VzZSJdID0gInJi",
"eGFzc2V0aWQ6Ly83MzA5NjA2ODg2NDcxMCIsCglbIm1vdmUtM2QiXSA9ICJyYnhhc3NldGlkOi8vMTAzMzY1OTgyMDU0MDAzIiwKCVsibW92ZS1kaWFnb25hbC0yIl0gPSAicmJ4YXNzZXRpZDovLzExNzI5ODU3Nzk0ODA5NiIsCglbIm1vdmUtZGlhZ29uYWwiXSA9",
"ICJyYnhhc3NldGlkOi8vMTAxNDMzNDgxOTU0MTg0IiwKCVsibW92ZS1kb3duLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vMTAyODE5NDMzNTM0NTY3IiwKCVsibW92ZS1kb3duLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzEwMTQ3OTc2MDA0MTg3NyIsCglbIm1vdmUt",
"ZG93biJdID0gInJieGFzc2V0aWQ6Ly83MDUxMDExNTEzNTU4MyIsCglbIm1vdmUtaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly84ODUxMzUyMzQzOTE0OSIsCglbIm1vdmUtbGVmdCJdID0gInJieGFzc2V0aWQ6Ly8xMzc2MTQ3NDAyNDc5ODAiLAoJWyJtb3Zl",
"LXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzEzMjQ1NTc3OTQ3Mjk4OSIsCglbIm1vdmUtdXAtbGVmdCJdID0gInJieGFzc2V0aWQ6Ly8xMzkwNzk4MTU1NDAxNDgiLAoJWyJtb3ZlLXVwLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzEwNTg4NTE0MDU5MjY0NiIsCglb",
"Im1vdmUtdXAiXSA9ICJyYnhhc3NldGlkOi8vODQ1MDU0NDQyNjI2NTgiLAoJWyJtb3ZlLXZlcnRpY2FsIl0gPSAicmJ4YXNzZXRpZDovLzg2MjM0NzMwNzMwODk5IiwKCVsibW92ZSJdID0gInJieGFzc2V0aWQ6Ly8xMTYxMzg3MDkwMTE3MzUiLAoJWyJtdXNpYy0y",
"Il0gPSAicmJ4YXNzZXRpZDovLzEzNDM5NzQyNjYwMDg4OCIsCglbIm11c2ljLTMiXSA9ICJyYnhhc3NldGlkOi8vOTQ0NjYxMjAwNjY0OTgiLAoJWyJtdXNpYy00Il0gPSAicmJ4YXNzZXRpZDovLzEzMjQ1OTMyMzY2NTgzOCIsCglbIm11c2ljIl0gPSAicmJ4YXNz",
"ZXRpZDovLzExMzM0MzIwMzg0ODUzNSIsCglbIm5hdmlnYXRpb24tMi1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTE2NTY5NjExNzgwNzYzIiwKCVsibmF2aWdhdGlvbi0yIl0gPSAicmJ4YXNzZXRpZDovLzgxODg5MDY2NzQ3OTA3IiwKCVsibmF2aWdhdGlvbi1vZmYi",
"XSA9ICJyYnhhc3NldGlkOi8vODcwMDMyNzAyOTA3NzciLAoJWyJuYXZpZ2F0aW9uIl0gPSAicmJ4YXNzZXRpZDovLzc5MzA4MjEzNTQyOTIyIiwKCVsibmV0d29yayJdID0gInJieGFzc2V0aWQ6Ly8xMjc0MTA3Mjk5MjI2NDQiLAoJWyJuZXdzcGFwZXIiXSA9ICJy",
"Ynhhc3NldGlkOi8vMTIzNDc5NTMwNDYwNTQ0IiwKCVsibmZjIl0gPSAicmJ4YXNzZXRpZDovLzc2ODIyMzk2NTQyMjQyIiwKCVsibm9uLWJpbmFyeSJdID0gInJieGFzc2V0aWQ6Ly83ODQ0MjM2MDM4NjIzNSIsCglbIm5vdGVib29rLXBlbiJdID0gInJieGFzc2V0",
"aWQ6Ly8xNDAzODA2MTQ3NjEwMjMiLAoJWyJub3RlYm9vay10YWJzIl0gPSAicmJ4YXNzZXRpZDovLzEyNzM3MTA4NTU3MDA4MyIsCglbIm5vdGVib29rLXRleHQiXSA9ICJyYnhhc3NldGlkOi8vOTMwNjE1ODUyMTcyNzAiLAoJWyJub3RlYm9vayJdID0gInJieGFz",
"c2V0aWQ6Ly8xMzYxMzIxMDg2NjQ5ODciLAoJWyJub3RlcGFkLXRleHQtZGFzaGVkIl0gPSAicmJ4YXNzZXRpZDovLzEzNTc5MzQ0NjM3NjIxOSIsCglbIm5vdGVwYWQtdGV4dCJdID0gInJieGFzc2V0aWQ6Ly85MzQwNDY4Mjk1ODk2NiIsCglbIm51dC1vZmYiXSA9",
"ICJyYnhhc3NldGlkOi8vNzg3OTUzOTczMTE1NzMiLAoJWyJudXQiXSA9ICJyYnhhc3NldGlkOi8vMTI3MTQ2NDEwNzA1NjU2IiwKCVsib2N0YWdvbi1hbGVydCJdID0gInJieGFzc2V0aWQ6Ly8xNDA0MzgzNjc5NTYwNTEiLAoJWyJvY3RhZ29uLW1pbnVzIl0gPSAi",
"cmJ4YXNzZXRpZDovLzc0NzIwNDM2Nzk1NDIxIiwKCVsib2N0YWdvbi1wYXVzZSJdID0gInJieGFzc2V0aWQ6Ly8xMDMxNjE0NjM5MDkwMzkiLAoJWyJvY3RhZ29uLXgiXSA9ICJyYnhhc3NldGlkOi8vOTA0OTgxNjEwMDYzMTEiLAoJWyJvY3RhZ29uIl0gPSAicmJ4",
"YXNzZXRpZDovLzEyMDgwMzUxNTUxNDg1MiIsCglbIm9tZWdhIl0gPSAicmJ4YXNzZXRpZDovLzcwNDE0MDgwMDE4Nzg2IiwKCVsib3B0aW9uIl0gPSAicmJ4YXNzZXRpZDovLzEwMDc3Njg4Mzg5NDA1NCIsCglbIm9yYml0Il0gPSAicmJ4YXNzZXRpZDovLzEwODky",
"NjEzNjg2MDU2MiIsCglbIm9yaWdhbWkiXSA9ICJyYnhhc3NldGlkOi8vMTM2MDIwNjI2NjY3MTAxIiwKCVsicGFja2FnZS0yIl0gPSAicmJ4YXNzZXRpZDovLzcwMzk0OTc0NzYyNTc1IiwKCVsicGFja2FnZS1jaGVjayJdID0gInJieGFzc2V0aWQ6Ly8xMDIzNzQy",
"MTYwNTUxMzAiLAoJWyJwYWNrYWdlLW1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzExNDQ5Mjg1ODc4OTY5MiIsCglbInBhY2thZ2Utb3BlbiJdID0gInJieGFzc2V0aWQ6Ly8xMzI4OTAyMzMyMzc4MTgiLAoJWyJwYWNrYWdlLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8v",
"MTI5MjYxOTg4MTM4MzY2IiwKCVsicGFja2FnZS1zZWFyY2giXSA9ICJyYnhhc3NldGlkOi8vOTU0NjUxMjA4OTQxNDUiLAoJWyJwYWNrYWdlLXgiXSA9ICJyYnhhc3NldGlkOi8vNzA4MTg1MDE2MDc0NDIiLAoJWyJwYWNrYWdlIl0gPSAicmJ4YXNzZXRpZDovLzk3",
"MjYxMTQxNzMyNzA2IiwKCVsicGFpbnQtYnVja2V0Il0gPSAicmJ4YXNzZXRpZDovLzEyNDI3NTU4NjY2MzI4NCIsCglbInBhaW50LXJvbGxlciJdID0gInJieGFzc2V0aWQ6Ly8xMTUyNDgwNzQzNTgzNDgiLAoJWyJwYWludGJydXNoLXZlcnRpY2FsIl0gPSAicmJ4",
"YXNzZXRpZDovLzEwNTE1MTI5NjU5MTI5MiIsCglbInBhaW50YnJ1c2giXSA9ICJyYnhhc3NldGlkOi8vMTI1NTcyNjYzNzAwMjg5IiwKCVsicGFsZXR0ZSJdID0gInJieGFzc2V0aWQ6Ly84NjM1MDM1MDk1MDA2NCIsCglbInBhbmRhIl0gPSAicmJ4YXNzZXRpZDov",
"LzEzMjUwOTAyMjgwMjUxMiIsCglbInBhbmVsLWJvdHRvbS1jbG9zZSJdID0gInJieGFzc2V0aWQ6Ly83NDI4NzAwNDA3MTE1OSIsCglbInBhbmVsLWJvdHRvbS1kYXNoZWQiXSA9ICJyYnhhc3NldGlkOi8vMTMxMDg0NjUxNjIxNjAzIiwKCVsicGFuZWwtYm90dG9t",
"LW9wZW4iXSA9ICJyYnhhc3NldGlkOi8vMTA3NzY4NjU5NTg2NTQwIiwKCVsicGFuZWwtYm90dG9tIl0gPSAicmJ4YXNzZXRpZDovLzEzMjEyNzE0NTA0ODUxMSIsCglbInBhbmVsLWxlZnQtY2xvc2UiXSA9ICJyYnhhc3NldGlkOi8vMTI2NTc5ODE4ODIzNTUyIiwK",
"CVsicGFuZWwtbGVmdC1kYXNoZWQiXSA9ICJyYnhhc3NldGlkOi8vNzU1MzY2MDYzNzQ1ODUiLAoJWyJwYW5lbC1sZWZ0LW9wZW4iXSA9ICJyYnhhc3NldGlkOi8vMTExMDc1ODE2MTk1NzY3IiwKCVsicGFuZWwtbGVmdC1yaWdodC1kYXNoZWQiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTEwMTAwNzA3OTczOTU5IiwKCVsicGFuZWwtbGVmdCJdID0gInJieGFzc2V0aWQ6Ly85NzQxOTc1Mjg3MDMxMyIsCglbInBhbmVsLXJpZ2h0LWNsb3NlIl0gPSAicmJ4YXNzZXRpZDovLzEzOTUyODY1NTUyNDEzMiIsCglbInBhbmVsLXJpZ2h0LWRhc2hl",
"ZCJdID0gInJieGFzc2V0aWQ6Ly85NDk1OTc5Mzg3NzMxMSIsCglbInBhbmVsLXJpZ2h0LW9wZW4iXSA9ICJyYnhhc3NldGlkOi8vMTE4MTE0NDE5MTQyNzk0IiwKCVsicGFuZWwtcmlnaHQiXSA9ICJyYnhhc3NldGlkOi8vMTE2MzY1MDM1NDQzMTU2IiwKCVsicGFu",
"ZWwtdG9wLWJvdHRvbS1kYXNoZWQiXSA9ICJyYnhhc3NldGlkOi8vMTM0NzM3MjM1NjUzMzQ0IiwKCVsicGFuZWwtdG9wLWNsb3NlIl0gPSAicmJ4YXNzZXRpZDovLzgzNTc4MzI1Nzc3ODA4IiwKCVsicGFuZWwtdG9wLWRhc2hlZCJdID0gInJieGFzc2V0aWQ6Ly83",
"MDUyMjkxMzE2OTIzNyIsCglbInBhbmVsLXRvcC1vcGVuIl0gPSAicmJ4YXNzZXRpZDovLzEzNzk1OTg3NTUwNzQ1NCIsCglbInBhbmVsLXRvcCJdID0gInJieGFzc2V0aWQ6Ly83NTgzODQ3OTQ2Mjg3NSIsCglbInBhbmVscy1sZWZ0LWJvdHRvbSJdID0gInJieGFz",
"c2V0aWQ6Ly83Mjk5Njg1NjE0OTE0OSIsCglbInBhbmVscy1yaWdodC1ib3R0b20iXSA9ICJyYnhhc3NldGlkOi8vOTA2NTkwNjg5NjA3MjYiLAoJWyJwYW5lbHMtdG9wLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vNzk4NTg4NTM4NTA2MDAiLAoJWyJwYXBlcmNsaXAi",
"XSA9ICJyYnhhc3NldGlkOi8vOTIwODgyOTExNjM0NTMiLAoJWyJwYXJlbnRoZXNlcyJdID0gInJieGFzc2V0aWQ6Ly83ODk1MDk1NTE3MzA5NiIsCglbInBhcmtpbmctbWV0ZXIiXSA9ICJyYnhhc3NldGlkOi8vODQ2NTI3MzM5NjA1NjgiLAoJWyJwYXJ0eS1wb3Bw",
"ZXIiXSA9ICJyYnhhc3NldGlkOi8vMTExNjI2Nzk1NzEyMTkzIiwKCVsicGF1c2UiXSA9ICJyYnhhc3NldGlkOi8vNzQ4NzM3MDUzOTQ0MzYiLAoJWyJwYXctcHJpbnQiXSA9ICJyYnhhc3NldGlkOi8vMTEyMjE4ODI1NDI3NjAxIiwKCVsicGMtY2FzZSJdID0gInJi",
"eGFzc2V0aWQ6Ly8xMjI5Nzg2NDgwMTkxMDEiLAoJWyJwZW4tbGluZSJdID0gInJieGFzc2V0aWQ6Ly8xMDkxMDgxMzU3NTUzMDMiLAoJWyJwZW4tb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzg0ODA3MTIzMTE5NDM4IiwKCVsicGVuLXRvb2wiXSA9ICJyYnhhc3NldGlk",
"Oi8vMTA2MTQ1NDA0OTUzNDQ1IiwKCVsicGVuIl0gPSAicmJ4YXNzZXRpZDovLzcyMDM3ODc4MDk2MzIxIiwKCVsicGVuY2lsLWxpbmUiXSA9ICJyYnhhc3NldGlkOi8vODgzOTI5MTcwNTM1MzMiLAoJWyJwZW5jaWwtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzEwMzMz",
"MDkyNzY1MjgzMiIsCglbInBlbmNpbC1ydWxlciJdID0gInJieGFzc2V0aWQ6Ly8xMTAxMjAyODgyODQ1OTciLAoJWyJwZW5jaWwiXSA9ICJyYnhhc3NldGlkOi8vMTM3OTg2MTIxMTIwNzMyIiwKCVsicGVudGFnb24iXSA9ICJyYnhhc3NldGlkOi8vNzkxODQ4MDIx",
"Nzk4OTAiLAoJWyJwZXJjZW50Il0gPSAicmJ4YXNzZXRpZDovLzEzMDE1NTA0MTAzMjAxMyIsCglbInBlcnNvbi1zdGFuZGluZyJdID0gInJieGFzc2V0aWQ6Ly8xMjUwMjA4NzIwNDQxNDciLAoJWyJwaGlsaXBwaW5lLXBlc28iXSA9ICJyYnhhc3NldGlkOi8vOTEx",
"NzM3OTgyNTQ2NzUiLAoJWyJwaG9uZS1jYWxsIl0gPSAicmJ4YXNzZXRpZDovLzcwNTU1NTg3NTkyODYwIiwKCVsicGhvbmUtZm9yd2FyZGVkIl0gPSAicmJ4YXNzZXRpZDovLzExMzI2OTYxNDMxOTczNyIsCglbInBob25lLWluY29taW5nIl0gPSAicmJ4YXNzZXRp",
"ZDovLzgyODYzNTc2MzU5Mjg4IiwKCVsicGhvbmUtbWlzc2VkIl0gPSAicmJ4YXNzZXRpZDovLzEzMDE1NjE2NTE5ODM3NiIsCglbInBob25lLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMzMzMTg2MjM1NTMzODMiLAoJWyJwaG9uZS1vdXRnb2luZyJdID0gInJieGFz",
"c2V0aWQ6Ly8xMDQ1NzY0Nzg3MzU4MjUiLAoJWyJwaG9uZSJdID0gInJieGFzc2V0aWQ6Ly8xMjg4MDQ5NDY2NDAwNDkiLAoJWyJwaSJdID0gInJieGFzc2V0aWQ6Ly83NDkzNjAzNjI0MzE0NiIsCglbInBpYW5vIl0gPSAicmJ4YXNzZXRpZDovLzg1MDA4ODgwNzg5",
"NTIwIiwKCVsicGlja2F4ZSJdID0gInJieGFzc2V0aWQ6Ly8xMDU4ODgwMjMzMTc2ODgiLAoJWyJwaWN0dXJlLWluLXBpY3R1cmUtMiJdID0gInJieGFzc2V0aWQ6Ly8xMTI4MDMzMTk1NDQ0NjgiLAoJWyJwaWN0dXJlLWluLXBpY3R1cmUiXSA9ICJyYnhhc3NldGlk",
"Oi8vODA1Nzk1OTc4MzUxMjMiLAoJWyJwaWdneS1iYW5rIl0gPSAicmJ4YXNzZXRpZDovLzc5NDk4NTc1NzkwNzIxIiwKCVsicGlsY3Jvdy1sZWZ0Il0gPSAicmJ4YXNzZXRpZDovLzEwMzgwMzAwMDg0OTU4MyIsCglbInBpbGNyb3ctcmlnaHQiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTA0ODgxNzMzOTExODcwIiwKCVsicGlsY3JvdyJdID0gInJieGFzc2V0aWQ6Ly8xMzk1MTI3ODAzOTI4NzEiLAoJWyJwaWxsLWJvdHRsZSJdID0gInJieGFzc2V0aWQ6Ly8xMTgzOTQ2OTI0MDQ1OTciLAoJWyJwaWxsIl0gPSAicmJ4YXNzZXRpZDovLzcz",
"MjgwNTM0ODEzNDQ4IiwKCVsicGluLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMjc2OTYzNzI0NTE3NTAiLAoJWyJwaW4iXSA9ICJyYnhhc3NldGlkOi8vMTIwOTc4MTExMDA3NTE0IiwKCVsicGlwZXR0ZSJdID0gInJieGFzc2V0aWQ6Ly8xMzMxNjc5MzI5MzQ0MDQi",
"LAoJWyJwaXp6YSJdID0gInJieGFzc2V0aWQ6Ly8xMjY5NjQ0NTMxOTM1MDEiLAoJWyJwbGFuZS1sYW5kaW5nIl0gPSAicmJ4YXNzZXRpZDovLzEyMjU1NTY5MjIxMTg4OSIsCglbInBsYW5lLXRha2VvZmYiXSA9ICJyYnhhc3NldGlkOi8vMTE3MTc5NDc4ODI5NTc1",
"IiwKCVsicGxhbmUiXSA9ICJyYnhhc3NldGlkOi8vMTI2OTg1NTYxNTgwOTg5IiwKCVsicGxheSJdID0gInJieGFzc2V0aWQ6Ly8xMzU2MDk2MDQyOTk4OTMiLAoJWyJwbHVnLTIiXSA9ICJyYnhhc3NldGlkOi8vOTc5MTIzODY0NzYzNjYiLAoJWyJwbHVnLXphcCJd",
"ID0gInJieGFzc2V0aWQ6Ly83NDUwNjI2OTg4NDA1NSIsCglbInBsdWciXSA9ICJyYnhhc3NldGlkOi8vOTk3ODIzNzMwNjQ0OTUiLAoJWyJwbHVzIl0gPSAicmJ4YXNzZXRpZDovLzExMTc3NDMyMzAxNzA0NyIsCglbInBvY2tldC1rbmlmZSJdID0gInJieGFzc2V0",
"aWQ6Ly8xMzQwNzU0MjgwNjM5NjUiLAoJWyJwb2NrZXQiXSA9ICJyYnhhc3NldGlkOi8vMTM2Njg2NzYyNTQyOTY0IiwKCVsicG9kY2FzdCJdID0gInJieGFzc2V0aWQ6Ly8xMDk1NzcwNzU1NDkyMTUiLAoJWyJwb2ludGVyLW9mZiJdID0gInJieGFzc2V0aWQ6Ly85",
"NTQ4ODM4OTMxMjc5NCIsCglbInBvaW50ZXIiXSA9ICJyYnhhc3NldGlkOi8vOTI2MTUxMTczMTEwOTkiLAoJWyJwb3Bjb3JuIl0gPSAicmJ4YXNzZXRpZDovLzEzOTQ0NjUxMTIzMjc1MCIsCglbInBvcHNpY2xlIl0gPSAicmJ4YXNzZXRpZDovLzExMjY5NjMxODA3",
"NzA3MyIsCglbInBvdW5kLXN0ZXJsaW5nIl0gPSAicmJ4YXNzZXRpZDovLzEyNzQ4MjY0OTQ2OTEzMCIsCglbInBvd2VyLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMTg3NjgzMTEwMTIyMTQiLAoJWyJwb3dlciJdID0gInJieGFzc2V0aWQ6Ly85NjQ3OTEzMTc1ODc3",
"NSIsCglbInByZXNlbnRhdGlvbiJdID0gInJieGFzc2V0aWQ6Ly8xMDYxMzQ1ODM3NTc4OTAiLAoJWyJwcmludGVyLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzEzMDI3MzU0OTQ0MzY4OSIsCglbInByaW50ZXIiXSA9ICJyYnhhc3NldGlkOi8vNzYwODA2NDk3MzQy",
"NDciLAoJWyJwcm9qZWN0b3IiXSA9ICJyYnhhc3NldGlkOi8vMTAzMjgxODU2Mzg1MjgzIiwKCVsicHJvcG9ydGlvbnMiXSA9ICJyYnhhc3NldGlkOi8vMTMwMDQ2ODU1OTk3MjM3IiwKCVsicHV6emxlIl0gPSAicmJ4YXNzZXRpZDovLzEzNjgzNzc5ODg5MjQ2MyIs",
"CglbInB5cmFtaWQiXSA9ICJyYnhhc3NldGlkOi8vMTA3ODExNDQyMzc0MTI3IiwKCVsicXItY29kZSJdID0gInJieGFzc2V0aWQ6Ly8xMDUzMjk5NDU3MjMzNTAiLAoJWyJxdW90ZSJdID0gInJieGFzc2V0aWQ6Ly8xMDMyNzE3MTE1OTAwMDEiLAoJWyJyYWJiaXQi",
"XSA9ICJyYnhhc3NldGlkOi8vOTg1ODA1MTg4MDQyMDYiLAoJWyJyYWRhciJdID0gInJieGFzc2V0aWQ6Ly8xMzg1MjgyMjI5MDY2MzUiLAoJWyJyYWRpYXRpb24iXSA9ICJyYnhhc3NldGlkOi8vMTA0NDk5NTg2ODQ4NDMzIiwKCVsicmFkaWNhbCJdID0gInJieGFz",
"c2V0aWQ6Ly8xMzI3NTgyODY5MjYwNDciLAoJWyJyYWRpby1yZWNlaXZlciJdID0gInJieGFzc2V0aWQ6Ly8xMjk1OTgzMDMzNzg4MzUiLAoJWyJyYWRpby10b3dlciJdID0gInJieGFzc2V0aWQ6Ly85Mzk1ODY2MzEzMDA1NCIsCglbInJhZGlvIl0gPSAicmJ4YXNz",
"ZXRpZDovLzg1NjExNTg5NTM2OTU2IiwKCVsicmFkaXVzIl0gPSAicmJ4YXNzZXRpZDovLzg5ODE0NTA1MzA3MTI5IiwKCVsicmFpbC1zeW1ib2wiXSA9ICJyYnhhc3NldGlkOi8vMTM0Mjk1Mzg2MzA2OTYyIiwKCVsicmFpbmJvdyJdID0gInJieGFzc2V0aWQ6Ly8x",
"MzI0ODg4NjI4NDE4OTUiLAoJWyJyYXQiXSA9ICJyYnhhc3NldGlkOi8vMTI3NDAwOTc1OTUzMTU5IiwKCVsicmF0aW8iXSA9ICJyYnhhc3NldGlkOi8vMTI2MzY5NDIzODk3Mjk1IiwKCVsicmVjZWlwdC1jZW50Il0gPSAicmJ4YXNzZXRpZDovLzkxNTU3NTczOTI1",
"MjAxIiwKCVsicmVjZWlwdC1ldXJvIl0gPSAicmJ4YXNzZXRpZDovLzk0MDE1NzIyMjEwMjk1IiwKCVsicmVjZWlwdC1pbmRpYW4tcnVwZWUiXSA9ICJyYnhhc3NldGlkOi8vODk3MTgxNzA0Mzk5OTAiLAoJWyJyZWNlaXB0LWphcGFuZXNlLXllbiJdID0gInJieGFz",
"c2V0aWQ6Ly8xMzI0NzI1NjA3NTg4NTEiLAoJWyJyZWNlaXB0LXBvdW5kLXN0ZXJsaW5nIl0gPSAicmJ4YXNzZXRpZDovLzczOTM0OTY3NTY5NjI1IiwKCVsicmVjZWlwdC1ydXNzaWFuLXJ1YmxlIl0gPSAicmJ4YXNzZXRpZDovLzEwNTE2NDU3NjkzNjg1MyIsCglb",
"InJlY2VpcHQtc3dpc3MtZnJhbmMiXSA9ICJyYnhhc3NldGlkOi8vNzI1MDM2Njg2MjAxMTYiLAoJWyJyZWNlaXB0LXRleHQiXSA9ICJyYnhhc3NldGlkOi8vMTM4NDgzNTM2MDEzNzM3IiwKCVsicmVjZWlwdC10dXJraXNoLWxpcmEiXSA9ICJyYnhhc3NldGlkOi8v",
"OTE5NTA3NjU4MzYzNDIiLAoJWyJyZWNlaXB0Il0gPSAicmJ4YXNzZXRpZDovLzc3ODc3ODk1OTAxNzkyIiwKCVsicmVjdGFuZ2xlLWNpcmNsZSJdID0gInJieGFzc2V0aWQ6Ly8xMDA2NDI0MjMxNTM5MDMiLAoJWyJyZWN0YW5nbGUtZWxsaXBzaXMiXSA9ICJyYnhh",
"c3NldGlkOi8vMTEyOTE5OTUzOTgwOTY1IiwKCVsicmVjdGFuZ2xlLWdvZ2dsZXMiXSA9ICJyYnhhc3NldGlkOi8vOTg2MDU0MzY2NjY3MjciLAoJWyJyZWN0YW5nbGUtaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly85MDIyNDE5OTgxNDk2NiIsCglbInJlY3Rh",
"bmdsZS12ZXJ0aWNhbCJdID0gInJieGFzc2V0aWQ6Ly8xMTcyNzcwNTA1OTA5NjciLAoJWyJyZWN5Y2xlIl0gPSAicmJ4YXNzZXRpZDovLzE0MDQxNzAyMzM4MTk2MSIsCglbInJlZG8tMiJdID0gInJieGFzc2V0aWQ6Ly83MDQ1MTAzOTAxNzkxNCIsCglbInJlZG8t",
"ZG90Il0gPSAicmJ4YXNzZXRpZDovLzk0MjUyOTgxNzE5NzMyIiwKCVsicmVkbyJdID0gInJieGFzc2V0aWQ6Ly8xMTYxNTAzNDIxMTkwNTQiLAoJWyJyZWZyZXNoLWNjdy1kb3QiXSA9ICJyYnhhc3NldGlkOi8vMTA2NzAyMjQ2NzUzMjcwIiwKCVsicmVmcmVzaC1j",
"Y3ciXSA9ICJyYnhhc3NldGlkOi8vMTE3OTEzMzMwMzg5NDc3IiwKCVsicmVmcmVzaC1jdy1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTQwMTc5NDk4ODQzMDU0IiwKCVsicmVmcmVzaC1jdyJdID0gInJieGFzc2V0aWQ6Ly8xMzgxMzMxOTAwMTUyNzciLAoJWyJyZWZy",
"aWdlcmF0b3IiXSA9ICJyYnhhc3NldGlkOi8vMTAyNjE0MDQyNjUyNzUzIiwKCVsicmVnZXgiXSA9ICJyYnhhc3NldGlkOi8vMTAwNzI3MjAwNzkxODQxIiwKCVsicmVtb3ZlLWZvcm1hdHRpbmciXSA9ICJyYnhhc3NldGlkOi8vMTEyODMzMTYyMDIyNjI4IiwKCVsi",
"cmVwZWF0LTEiXSA9ICJyYnhhc3NldGlkOi8vMTMwMTQ0NTM0ODU3MDk1IiwKCVsicmVwZWF0LTIiXSA9ICJyYnhhc3NldGlkOi8vODU5Mjc1MzcxODI3MDQiLAoJWyJyZXBlYXQiXSA9ICJyYnhhc3NldGlkOi8vMTIxODg2MjQyOTU1MTczIiwKCVsicmVwbGFjZS1h",
"bGwiXSA9ICJyYnhhc3NldGlkOi8vMTI3ODYyNzI4MTk4NjM1IiwKCVsicmVwbGFjZSJdID0gInJieGFzc2V0aWQ6Ly8xMjg0MDQwODIyNzk0MzAiLAoJWyJyZXBseS1hbGwiXSA9ICJyYnhhc3NldGlkOi8vNzE3MjMxMzczNDM1NjIiLAoJWyJyZXBseSJdID0gInJi",
"eGFzc2V0aWQ6Ly8xMDk3ODg2MzM0OTcwMjgiLAoJWyJyZXdpbmQiXSA9ICJyYnhhc3NldGlkOi8vOTUyMDUyOTc1MjE5ODgiLAoJWyJyaWJib24iXSA9ICJyYnhhc3NldGlkOi8vOTQyNjUzMzE1MjY4NTEiLAoJWyJyb2NrZXQiXSA9ICJyYnhhc3NldGlkOi8vODc0",
"MTIzMTc2ODU4NTQiLAoJWyJyb2NraW5nLWNoYWlyIl0gPSAicmJ4YXNzZXRpZDovLzExMDQyMDI2OTQ5NTM2MCIsCglbInJvbGxlci1jb2FzdGVyIl0gPSAicmJ4YXNzZXRpZDovLzExMjQyNjE3ODk3MjA5OSIsCglbInJvc2UiXSA9ICJyYnhhc3NldGlkOi8vMTI2",
"MzM2ODQwMjM4NzY5IiwKCVsicm90YXRlLTNkIl0gPSAicmJ4YXNzZXRpZDovLzc2MzAwNTUxNTc2MzkyIiwKCVsicm90YXRlLWNjdy1rZXkiXSA9ICJyYnhhc3NldGlkOi8vNzQ5NzYwMzUyNDA5NzYiLAoJWyJyb3RhdGUtY2N3LXNxdWFyZSJdID0gInJieGFzc2V0",
"aWQ6Ly85MDUxNTg1MzE3MDQyNCIsCglbInJvdGF0ZS1jY3ciXSA9ICJyYnhhc3NldGlkOi8vMTEwMTE2Njg1OTQ4NjY1IiwKCVsicm90YXRlLWN3LXNxdWFyZSJdID0gInJieGFzc2V0aWQ6Ly83NzA5NTQ0ODE1OTMwMyIsCglbInJvdGF0ZS1jdyJdID0gInJieGFz",
"c2V0aWQ6Ly84NDE4MzMzNjE3ODY1NCIsCglbInJvdXRlLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMDYzNTA0MDIwMjQwNzkiLAoJWyJyb3V0ZSJdID0gInJieGFzc2V0aWQ6Ly84OTk2ODMwMzIyODk1MyIsCglbInJvdXRlciJdID0gInJieGFzc2V0aWQ6Ly8xMDIx",
"MzAzMzE5OTQ0NzEiLAoJWyJyb3dzLTIiXSA9ICJyYnhhc3NldGlkOi8vMTEyNTU2MTg1OTYwMTAxIiwKCVsicm93cy0zIl0gPSAicmJ4YXNzZXRpZDovLzExNzIxNTU4Njk2MTM3NSIsCglbInJvd3MtNCJdID0gInJieGFzc2V0aWQ6Ly8xMjU2NDYwMjE5NTkwNTUi",
"LAoJWyJyc3MiXSA9ICJyYnhhc3NldGlkOi8vMTMxNzg5MDU4OTg0NzkzIiwKCVsicnVsZXItZGltZW5zaW9uLWxpbmUiXSA9ICJyYnhhc3NldGlkOi8vNzA2NzM4NjEzNzE0MTIiLAoJWyJydWxlciJdID0gInJieGFzc2V0aWQ6Ly84MTQzMjQ0NTU0NzQyMyIsCglb",
"InJ1c3NpYW4tcnVibGUiXSA9ICJyYnhhc3NldGlkOi8vMTI2MzU3OTM2NTQyMTU2IiwKCVsic2FpbGJvYXQiXSA9ICJyYnhhc3NldGlkOi8vODcxMTA1NjcxODc1NDAiLAoJWyJzYWxhZCJdID0gInJieGFzc2V0aWQ6Ly8xMjg4NjQ1MDc4MjE2MDMiLAoJWyJzYW5k",
"d2ljaCJdID0gInJieGFzc2V0aWQ6Ly8xMDQ1NzMxODc0NTg5MTciLAoJWyJzYXRlbGxpdGUtZGlzaCJdID0gInJieGFzc2V0aWQ6Ly8xMzY3NDI0NDM4ODgzMDUiLAoJWyJzYXRlbGxpdGUiXSA9ICJyYnhhc3NldGlkOi8vMTM0OTY3MDUzMTY0NjQ1IiwKCVsic2F1",
"ZGktcml5YWwiXSA9ICJyYnhhc3NldGlkOi8vMTAyMjgyNzY5MTA0NjM1IiwKCVsic2F2ZS1hbGwiXSA9ICJyYnhhc3NldGlkOi8vMTE2OTQ2OTc1Nzk5NDQwIiwKCVsic2F2ZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vODcwODU0MzU3Nzg1NjAiLAoJWyJzYXZlIl0g",
"PSAicmJ4YXNzZXRpZDovLzEyNjExNjk2Mzc3NTYxNiIsCglbInNjYWxlLTNkIl0gPSAicmJ4YXNzZXRpZDovLzcyNDE0MTk5NjIwMzUyIiwKCVsic2NhbGUiXSA9ICJyYnhhc3NldGlkOi8vMTA4MjAzNjgyMzE3NDc3IiwKCVsic2NhbGluZyJdID0gInJieGFzc2V0",
"aWQ6Ly8xMjIzNjAzNjUzMTg0NjYiLAoJWyJzY2FuLWJhcmNvZGUiXSA9ICJyYnhhc3NldGlkOi8vOTY4ODk0NTcxNTQ3NjEiLAoJWyJzY2FuLWV5ZSJdID0gInJieGFzc2V0aWQ6Ly85OTI0NDc5MDYwMTk2OCIsCglbInNjYW4tZmFjZSJdID0gInJieGFzc2V0aWQ6",
"Ly8xMDk5NTkzNDUwNjk2NjgiLAoJWyJzY2FuLWhlYXJ0Il0gPSAicmJ4YXNzZXRpZDovLzEwNjI4MDgxOTc3NjE0MiIsCglbInNjYW4tbGluZSJdID0gInJieGFzc2V0aWQ6Ly8xMjY1NDQ5MDgxNDY1NDAiLAoJWyJzY2FuLXFyLWNvZGUiXSA9ICJyYnhhc3NldGlk",
"Oi8vMTA1NDA5MTQ5NTQ5OTI3IiwKCVsic2Nhbi1zZWFyY2giXSA9ICJyYnhhc3NldGlkOi8vODAwMDkwMTA1NTEzNDciLAoJWyJzY2FuLXRleHQiXSA9ICJyYnhhc3NldGlkOi8vNzM3MDIzOTY3ODc3NjYiLAoJWyJzY2FuIl0gPSAicmJ4YXNzZXRpZDovLzEyMzEw",
"NDc4OTY1ODE4MCIsCglbInNjaG9vbCJdID0gInJieGFzc2V0aWQ6Ly83NjM1MTUzMDI5MDA2OCIsCglbInNjaXNzb3JzLWxpbmUtZGFzaGVkIl0gPSAicmJ4YXNzZXRpZDovLzEyMjIzNzQ0Nzk3NDE3MyIsCglbInNjaXNzb3JzIl0gPSAicmJ4YXNzZXRpZDovLzEx",
"ODY2NTUxMDkxMTI3NCIsCglbInNjcmVlbi1zaGFyZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTA3Njc3NTcyNjY5ODA1IiwKCVsic2NyZWVuLXNoYXJlIl0gPSAicmJ4YXNzZXRpZDovLzg1MTM3ODk1NzA1NjUzIiwKCVsic2Nyb2xsLXRleHQiXSA9ICJyYnhhc3Nl",
"dGlkOi8vOTczMjEwMjI2NjY4NjgiLAoJWyJzY3JvbGwiXSA9ICJyYnhhc3NldGlkOi8vNzQwNzIxMDE0NzQ5NTEiLAoJWyJzZWFyY2gtY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vNzU0NDIwNzYxOTEzNTYiLAoJWyJzZWFyY2gtY29kZSJdID0gInJieGFzc2V0aWQ6",
"Ly8xMTcxMTQ3OTQ1OTI4MDIiLAoJWyJzZWFyY2gtc2xhc2giXSA9ICJyYnhhc3NldGlkOi8vOTY0ODM5MzIyNjEwNDEiLAoJWyJzZWFyY2gteCJdID0gInJieGFzc2V0aWQ6Ly8xMzczMTk5NTc1MjI5NTEiLAoJWyJzZWFyY2giXSA9ICJyYnhhc3NldGlkOi8vMTIx",
"MDE4NzI0MDYwNDMxIiwKCVsic2VjdGlvbiJdID0gInJieGFzc2V0aWQ6Ly85MTczMjE4ODI5ODk0OCIsCglbInNlbmQtaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly8xMTE3MzQzOTI0MTE2NjQiLAoJWyJzZW5kLXRvLWJhY2siXSA9ICJyYnhhc3NldGlkOi8v",
"NzUzNDAzMTI4NjIyNTMiLAoJWyJzZW5kIl0gPSAicmJ4YXNzZXRpZDovLzEyNzc1MTk1Njg3Mzc5NiIsCglbInNlcGFyYXRvci1ob3Jpem9udGFsIl0gPSAicmJ4YXNzZXRpZDovLzg0ODY0NDUzNjk5OTI3IiwKCVsic2VwYXJhdG9yLXZlcnRpY2FsIl0gPSAicmJ4",
"YXNzZXRpZDovLzg0MDMxODAxNDc4NTgxIiwKCVsic2VydmVyLWNvZyJdID0gInJieGFzc2V0aWQ6Ly8xMzg0NzAyODcyNTA5NjYiLAoJWyJzZXJ2ZXItY3Jhc2giXSA9ICJyYnhhc3NldGlkOi8vMTMyODEwNjE4MDAwMjEyIiwKCVsic2VydmVyLW9mZiJdID0gInJi",
"eGFzc2V0aWQ6Ly8xMTQwNDg3NTE1MDc3MjMiLAoJWyJzZXJ2ZXIiXSA9ICJyYnhhc3NldGlkOi8vOTIxODg3NjY1MTc4NzgiLAoJWyJzZXR0aW5ncy0yIl0gPSAicmJ4YXNzZXRpZDovLzEzNTY4NDcwMzU1MzM3MiIsCglbInNldHRpbmdzIl0gPSAicmJ4YXNzZXRp",
"ZDovLzgwNzU4OTE2MTgzNjY1IiwKCVsic2hhcGVzIl0gPSAicmJ4YXNzZXRpZDovLzEyOTk4OTQzMzMxMTQwOSIsCglbInNoYXJlLTIiXSA9ICJyYnhhc3NldGlkOi8vNzEyMTA3Njc5NjIwNjUiLAoJWyJzaGFyZSJdID0gInJieGFzc2V0aWQ6Ly84NzM0MDk4NTA1",
"MzI5OSIsCglbInNoZWV0Il0gPSAicmJ4YXNzZXRpZDovLzEzNDkwMjEyMjQ4MDE3MSIsCglbInNoZWxsIl0gPSAicmJ4YXNzZXRpZDovLzE0MDIxMjk0MzU2MzU5OSIsCglbInNoaWVsZC1hbGVydCJdID0gInJieGFzc2V0aWQ6Ly8xMTQ5OTU4Nzc3MTk5MjUiLAoJ",
"WyJzaGllbGQtYmFuIl0gPSAicmJ4YXNzZXRpZDovLzEwODc2NTA0MTA0NDY0OSIsCglbInNoaWVsZC1jaGVjayJdID0gInJieGFzc2V0aWQ6Ly84NzM1NDczNjE2NDYwOCIsCglbInNoaWVsZC1lbGxpcHNpcyJdID0gInJieGFzc2V0aWQ6Ly8xMTQ3OTQ3Mzk4OTIx",
"MjMiLAoJWyJzaGllbGQtaGFsZiJdID0gInJieGFzc2V0aWQ6Ly8xMTc4NDI2MzQxNzI2NDciLAoJWyJzaGllbGQtbWludXMiXSA9ICJyYnhhc3NldGlkOi8vODk5NjUwNTk1Mjg5MjEiLAoJWyJzaGllbGQtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzEzMzQyNjk1OTEz",
"MjY5MCIsCglbInNoaWVsZC1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzEwMDY2NDg1Nzk5NTQ5OCIsCglbInNoaWVsZC1xdWVzdGlvbi1tYXJrIl0gPSAicmJ4YXNzZXRpZDovLzEzNTcyMjA3NTI2NTE1MCIsCglbInNoaWVsZC11c2VyIl0gPSAicmJ4YXNzZXRpZDov",
"LzEyNDgzMjc3NTY0NTM0NyIsCglbInNoaWVsZC14Il0gPSAicmJ4YXNzZXRpZDovLzczMzcwMTE3MzQzODExIiwKCVsic2hpZWxkIl0gPSAicmJ4YXNzZXRpZDovLzExMDk4NzE2OTc2MDE2MiIsCglbInNoaXAtd2hlZWwiXSA9ICJyYnhhc3NldGlkOi8vMTMwNzk3",
"Nzk1ODI5NDQ4IiwKCVsic2hpcCJdID0gInJieGFzc2V0aWQ6Ly84Mzk5NTEwMDU1MzkzMCIsCglbInNoaXJ0Il0gPSAicmJ4YXNzZXRpZDovLzEwNjU3OTU1NTQwNTk2NiIsCglbInNob3BwaW5nLWJhZyJdID0gInJieGFzc2V0aWQ6Ly83MTg4NTQ3NzI5MzIyNiIs",
"CglbInNob3BwaW5nLWJhc2tldCJdID0gInJieGFzc2V0aWQ6Ly8xMzg2NDY0MTE5NTY0MzMiLAoJWyJzaG9wcGluZy1jYXJ0Il0gPSAicmJ4YXNzZXRpZDovLzEyODQyMDUyMTM3NTQ0MSIsCglbInNob3ZlbCJdID0gInJieGFzc2V0aWQ6Ly8xMDI0NjUwMDA1MTIw",
"NTYiLAoJWyJzaG93ZXItaGVhZCJdID0gInJieGFzc2V0aWQ6Ly83NTg4NDk0NDAyNDExNyIsCglbInNocmVkZGVyIl0gPSAicmJ4YXNzZXRpZDovLzEyMjEyNTE2NDQxNDQ2MyIsCglbInNocmltcCJdID0gInJieGFzc2V0aWQ6Ly8xMDI2MjU5MDA4MTUzMDciLAoJ",
"WyJzaHJpbmsiXSA9ICJyYnhhc3NldGlkOi8vOTA5NTM2ODc5MTg4ODAiLAoJWyJzaHJ1YiJdID0gInJieGFzc2V0aWQ6Ly8xMjczMjYyODA3MTQzNDMiLAoJWyJzaHVmZmxlIl0gPSAicmJ4YXNzZXRpZDovLzEzMjM4Mjc4Njk3NTEwMSIsCglbInNpZ21hIl0gPSAi",
"cmJ4YXNzZXRpZDovLzEyNjg4NDI0NDg3MDg5OSIsCglbInNpZ25hbC1oaWdoIl0gPSAicmJ4YXNzZXRpZDovLzEzMDQzNjY3MDAxMjI3MCIsCglbInNpZ25hbC1sb3ciXSA9ICJyYnhhc3NldGlkOi8vNzM2NzQ2ODM1MDA0NTgiLAoJWyJzaWduYWwtbWVkaXVtIl0g",
"PSAicmJ4YXNzZXRpZDovLzEyNTAwMzAyMTM2NzAxOSIsCglbInNpZ25hbC16ZXJvIl0gPSAicmJ4YXNzZXRpZDovLzEzMDA0NTMzMjQxNDc1NCIsCglbInNpZ25hbCJdID0gInJieGFzc2V0aWQ6Ly83ODQyNDg4OTM1NTI2MSIsCglbInNpZ25hdHVyZSJdID0gInJi",
"eGFzc2V0aWQ6Ly8xMTQ0MDI3NDgwMTMwMDAiLAoJWyJzaWducG9zdC1iaWciXSA9ICJyYnhhc3NldGlkOi8vMTE1NzgwMTg1Njc1MDAxIiwKCVsic2lnbnBvc3QiXSA9ICJyYnhhc3NldGlkOi8vMTA2NTg0NzQzNzkxNDMzIiwKCVsic2lyZW4iXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTM0MjEwMjY3ODE4MDM5IiwKCVsic2tpcC1iYWNrIl0gPSAicmJ4YXNzZXRpZDovLzcwNDY2MTMyNzExMzM0IiwKCVsic2tpcC1mb3J3YXJkIl0gPSAicmJ4YXNzZXRpZDovLzEyNDg0NDgyMzc1Mzk5MCIsCglbInNrdWxsIl0gPSAicmJ4YXNzZXRpZDov",
"LzEzNzcyNjI1NjQ0MjMzMyIsCglbInNsYWNrIl0gPSAicmJ4YXNzZXRpZDovLzk2MDg5NzE5NTE2NzM2IiwKCVsic2xhc2giXSA9ICJyYnhhc3NldGlkOi8vMTE3NzkyMTg1NjY0MjYzIiwKCVsic2xpY2UiXSA9ICJyYnhhc3NldGlkOi8vOTU4MTA1MDQyNzgxNzki",
"LAoJWyJzbGlkZXJzLWhvcml6b250YWwiXSA9ICJyYnhhc3NldGlkOi8vODU1MzgzODI2NDMzNDciLAoJWyJzbGlkZXJzLXZlcnRpY2FsIl0gPSAicmJ4YXNzZXRpZDovLzEwMTE5MDU2OTA4Njg1MyIsCglbInNtYXJ0cGhvbmUtY2hhcmdpbmciXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTAyODM3NTMyNjEzOTk1IiwKCVsic21hcnRwaG9uZS1uZmMiXSA9ICJyYnhhc3NldGlkOi8vODIzMjY0MjU3NTQ0NDYiLAoJWyJzbWFydHBob25lIl0gPSAicmJ4YXNzZXRpZDovLzk2NjIzMDA4ODM0NTExIiwKCVsic21pbGUtcGx1cyJdID0gInJieGFz",
"c2V0aWQ6Ly8xMzE5ODE4ODE0NzIxNDQiLAoJWyJzbWlsZSJdID0gInJieGFzc2V0aWQ6Ly8xMDU4ODAzOTc1NjUyODMiLAoJWyJzbmFpbCJdID0gInJieGFzc2V0aWQ6Ly83MDkwNDUzNjU0ODM2MyIsCglbInNub3dmbGFrZSJdID0gInJieGFzc2V0aWQ6Ly8xMDEy",
"MzUyMDY1MzQ1NjYiLAoJWyJzb2FwLWRpc3BlbnNlci1kcm9wbGV0Il0gPSAicmJ4YXNzZXRpZDovLzc3MjU4NDgwNDc5NDY1IiwKCVsic29mYSJdID0gInJieGFzc2V0aWQ6Ly8xMTQ0Mjc2ODcyMTgzMjQiLAoJWyJzb2xhci1wYW5lbCJdID0gInJieGFzc2V0aWQ6",
"Ly8xMzI0NDgxODgwNDc5MjEiLAoJWyJzb3VwIl0gPSAicmJ4YXNzZXRpZDovLzExNTA5MjU1MTg3MTYxOCIsCglbInNwYWNlIl0gPSAicmJ4YXNzZXRpZDovLzg3MDcyMDg4OTE0MTc4IiwKCVsic3BhZGUiXSA9ICJyYnhhc3NldGlkOi8vMTMxNDQ0NDQ5NDY2NDYy",
"IiwKCVsic3BhcmtsZSJdID0gInJieGFzc2V0aWQ6Ly8xMTEwNDQ4MDAyMzk2MjMiLAoJWyJzcGFya2xlcyJdID0gInJieGFzc2V0aWQ6Ly8xMzg2MzU4ODQxMjkxNDciLAoJWyJzcGVha2VyIl0gPSAicmJ4YXNzZXRpZDovLzk2MjI3MTgzMDAzNjE4IiwKCVsic3Bl",
"ZWNoIl0gPSAicmJ4YXNzZXRpZDovLzg3MDEzMTM5NDQ2MzQ5IiwKCVsic3BlbGwtY2hlY2stMiJdID0gInJieGFzc2V0aWQ6Ly84MTU1NjczMTc4NTUzNCIsCglbInNwZWxsLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzkxOTEzNDgzMDMxMzM0IiwKCVsic3BsaW5l",
"LXBvaW50ZXIiXSA9ICJyYnhhc3NldGlkOi8vODQ4NDI4NDA5NTY4MDQiLAoJWyJzcGxpbmUiXSA9ICJyYnhhc3NldGlkOi8vMTI5NDA2Njg1ODA3NDEyIiwKCVsic3BsaXQiXSA9ICJyYnhhc3NldGlkOi8vMTA1MTEyNDM4ODA1OTg4IiwKCVsic3Bvb2wiXSA9ICJy",
"Ynhhc3NldGlkOi8vMTI0NTQxOTgxMzQ3NzQzIiwKCVsic3BvdGxpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzc3NTcxNzQyNTM5MzQ0IiwKCVsic3ByYXktY2FuIl0gPSAicmJ4YXNzZXRpZDovLzEyODM3MjAzOTM2NjMyNiIsCglbInNwcm91dCJdID0gInJieGFzc2V0",
"aWQ6Ly8xMDAwOTE2ODc4MzI1MDgiLAoJWyJzcXVhcmUtYWN0aXZpdHkiXSA9ICJyYnhhc3NldGlkOi8vODk0OTY2MzAxODUyOTMiLAoJWyJzcXVhcmUtYXJyb3ctZG93bi1sZWZ0Il0gPSAicmJ4YXNzZXRpZDovLzEwODE5NDY4MDI5NjkwMSIsCglbInNxdWFyZS1h",
"cnJvdy1kb3duLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzk5NDAzODQ2ODAxMDUwIiwKCVsic3F1YXJlLWFycm93LWRvd24iXSA9ICJyYnhhc3NldGlkOi8vMTM1OTYyNTE5NjI2NTg4IiwKCVsic3F1YXJlLWFycm93LWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vMTEx",
"NjcxNDc0NTQ5MjM4IiwKCVsic3F1YXJlLWFycm93LW91dC1kb3duLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vMTI1NzE0ODgxNzU2MzUzIiwKCVsic3F1YXJlLWFycm93LW91dC1kb3duLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzg5OTcxMDAzMDAxMzkwIiwKCVsi",
"c3F1YXJlLWFycm93LW91dC11cC1sZWZ0Il0gPSAicmJ4YXNzZXRpZDovLzEwMzc1OTk4NjU3OTA4NyIsCglbInNxdWFyZS1hcnJvdy1vdXQtdXAtcmlnaHQiXSA9ICJyYnhhc3NldGlkOi8vOTEyMjE4OTYwNjY4MDciLAoJWyJzcXVhcmUtYXJyb3ctcmlnaHQiXSA9",
"ICJyYnhhc3NldGlkOi8vMTEzOTIwNDcxNzAxMzYxIiwKCVsic3F1YXJlLWFycm93LXVwLWxlZnQiXSA9ICJyYnhhc3NldGlkOi8vMTEyNDI0NjcwMjkwNjkzIiwKCVsic3F1YXJlLWFycm93LXVwLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzc2NjAyMjkxNDA2OTQw",
"IiwKCVsic3F1YXJlLWFycm93LXVwIl0gPSAicmJ4YXNzZXRpZDovLzEwNjk5ODYwNDY0NjcxOCIsCglbInNxdWFyZS1hc3RlcmlzayJdID0gInJieGFzc2V0aWQ6Ly84OTE4NjgzMjM1MzYyNSIsCglbInNxdWFyZS1ib3R0b20tZGFzaGVkLXNjaXNzb3JzIl0gPSAi",
"cmJ4YXNzZXRpZDovLzc5MDc2OTgwMTA0ODAzIiwKCVsic3F1YXJlLWNoYXJ0LWdhbnR0Il0gPSAicmJ4YXNzZXRpZDovLzEwNDAzNDAxNzMxNjQxMSIsCglbInNxdWFyZS1jaGVjay1iaWciXSA9ICJyYnhhc3NldGlkOi8vMTE1MzIwMzkwOTA3MTg0IiwKCVsic3F1",
"YXJlLWNoZWNrIl0gPSAicmJ4YXNzZXRpZDovLzEzNDY4MjA1MzUzOTUwOSIsCglbInNxdWFyZS1jaGV2cm9uLWRvd24iXSA9ICJyYnhhc3NldGlkOi8vOTEwMzIzMDc5MjQ1OTIiLAoJWyJzcXVhcmUtY2hldnJvbi1sZWZ0Il0gPSAicmJ4YXNzZXRpZDovLzczMTQz",
"NDA0ODI5NTEwIiwKCVsic3F1YXJlLWNoZXZyb24tcmlnaHQiXSA9ICJyYnhhc3NldGlkOi8vOTA2MTIwNzc3Mjk5MzAiLAoJWyJzcXVhcmUtY2hldnJvbi11cCJdID0gInJieGFzc2V0aWQ6Ly84NTU2NTkxMDE5NzMzNyIsCglbInNxdWFyZS1jb2RlIl0gPSAicmJ4",
"YXNzZXRpZDovLzgxNjA0NTc2NjE2ODgxIiwKCVsic3F1YXJlLWRhc2hlZC1ib3R0b20tY29kZSJdID0gInJieGFzc2V0aWQ6Ly8xMDAzNTQ4MDE1NjMyMzAiLAoJWyJzcXVhcmUtZGFzaGVkLWJvdHRvbSJdID0gInJieGFzc2V0aWQ6Ly8xMDExMDIzMTk2MjU2MjQi",
"LAoJWyJzcXVhcmUtZGFzaGVkLWthbmJhbiJdID0gInJieGFzc2V0aWQ6Ly85MDM4ODA2NzY0OTg0NyIsCglbInNxdWFyZS1kYXNoZWQtbW91c2UtcG9pbnRlciJdID0gInJieGFzc2V0aWQ6Ly8xMjEwMTYxNDIxNzg0NjciLAoJWyJzcXVhcmUtZGFzaGVkLXRvcC1z",
"b2xpZCJdID0gInJieGFzc2V0aWQ6Ly8xMTcxNTc1Nzc1NDg1NDAiLAoJWyJzcXVhcmUtZGFzaGVkIl0gPSAicmJ4YXNzZXRpZDovLzEzNjkwNTUzNzg0NzYwNiIsCglbInNxdWFyZS1kaXZpZGUiXSA9ICJyYnhhc3NldGlkOi8vOTk4OTQ2NTcxMDE5NzAiLAoJWyJz",
"cXVhcmUtZG90Il0gPSAicmJ4YXNzZXRpZDovLzExNjYxMzQyMTM1NDg2NiIsCglbInNxdWFyZS1lcXVhbCJdID0gInJieGFzc2V0aWQ6Ly8xMTAyODMzNjM3MDY3MDciLAoJWyJzcXVhcmUtZnVuY3Rpb24iXSA9ICJyYnhhc3NldGlkOi8vODYwNzUyMTk1NTEwODgi",
"LAoJWyJzcXVhcmUta2FuYmFuIl0gPSAicmJ4YXNzZXRpZDovLzExNDUzNzEwMTI2MDEzMSIsCglbInNxdWFyZS1saWJyYXJ5Il0gPSAicmJ4YXNzZXRpZDovLzczODEwOTMxMjIyMDgxIiwKCVsic3F1YXJlLW0iXSA9ICJyYnhhc3NldGlkOi8vMTE3NjYyNzAwNDEw",
"NTc3IiwKCVsic3F1YXJlLW1lbnUiXSA9ICJyYnhhc3NldGlkOi8vMTA0MDY3MDg5NDQ0NDE1IiwKCVsic3F1YXJlLW1pbnVzIl0gPSAicmJ4YXNzZXRpZDovLzExNjc2NDQzMjAxNTc3MCIsCglbInNxdWFyZS1tb3VzZS1wb2ludGVyIl0gPSAicmJ4YXNzZXRpZDov",
"Lzc2MTQxODUwNjAzOTIwIiwKCVsic3F1YXJlLXBhcmtpbmctb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzEwMDg1NzI5MzUzNTE0MSIsCglbInNxdWFyZS1wYXJraW5nIl0gPSAicmJ4YXNzZXRpZDovLzEzMzExNjY1NjEyMjM4NyIsCglbInNxdWFyZS1wYXVzZSJdID0g",
"InJieGFzc2V0aWQ6Ly84NjYwODU1Mjc4NzYxNSIsCglbInNxdWFyZS1wZW4iXSA9ICJyYnhhc3NldGlkOi8vMTIwMjM5NDc2MTEwNDc1IiwKCVsic3F1YXJlLXBlcmNlbnQiXSA9ICJyYnhhc3NldGlkOi8vODcxMTE5MzAzMTQ1NjciLAoJWyJzcXVhcmUtcGkiXSA9",
"ICJyYnhhc3NldGlkOi8vNzUzODMzMjg3ODE2MTgiLAoJWyJzcXVhcmUtcGlsY3JvdyJdID0gInJieGFzc2V0aWQ6Ly8xMzE4NTQyODQ2OTkzNjciLAoJWyJzcXVhcmUtcGxheSJdID0gInJieGFzc2V0aWQ6Ly8xMDgxODYzMjUyMzg0ODEiLAoJWyJzcXVhcmUtcGx1",
"cyJdID0gInJieGFzc2V0aWQ6Ly8xMTQ3MTMyNjQ0NjE4NzMiLAoJWyJzcXVhcmUtcG93ZXIiXSA9ICJyYnhhc3NldGlkOi8vMTI5MjQwNDM3ODA1MTg3IiwKCVsic3F1YXJlLXJhZGljYWwiXSA9ICJyYnhhc3NldGlkOi8vMTMyNjQ1OTMxODY4MjkyIiwKCVsic3F1",
"YXJlLXJvdW5kLWNvcm5lciJdID0gInJieGFzc2V0aWQ6Ly8xMDQ1OTI3NDUxMTM1NjciLAoJWyJzcXVhcmUtc2Npc3NvcnMiXSA9ICJyYnhhc3NldGlkOi8vMTEwNjAxMjU1NjEyNDExIiwKCVsic3F1YXJlLXNpZ21hIl0gPSAicmJ4YXNzZXRpZDovLzExMzIzMTI0",
"NDI0NjgxNiIsCglbInNxdWFyZS1zbGFzaCJdID0gInJieGFzc2V0aWQ6Ly8xMDU0NzcwMTM5MDg3NTciLAoJWyJzcXVhcmUtc3BsaXQtaG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly83NjA5NTM3MDE0ODY2MCIsCglbInNxdWFyZS1zcGxpdC12ZXJ0aWNhbCJd",
"ID0gInJieGFzc2V0aWQ6Ly84ODU4OTE5MjAzMjA1OCIsCglbInNxdWFyZS1zcXVhcmUiXSA9ICJyYnhhc3NldGlkOi8vMTM2NTU1MDg3MzU3ODc1IiwKCVsic3F1YXJlLXN0YWNrIl0gPSAicmJ4YXNzZXRpZDovLzEwMDQ2MzM5NjYxOTM5NCIsCglbInNxdWFyZS1z",
"dGFyIl0gPSAicmJ4YXNzZXRpZDovLzk0NTA2OTU4NzAzNzIwIiwKCVsic3F1YXJlLXN0b3AiXSA9ICJyYnhhc3NldGlkOi8vODAwMTg3MDg0NzI5NDMiLAoJWyJzcXVhcmUtdGVybWluYWwiXSA9ICJyYnhhc3NldGlkOi8vODM5NjkyNjQ0NzY3OTgiLAoJWyJzcXVh",
"cmUtdXNlci1yb3VuZCJdID0gInJieGFzc2V0aWQ6Ly84NjQ4NDk5NzIyOTMwMiIsCglbInNxdWFyZS11c2VyIl0gPSAicmJ4YXNzZXRpZDovLzcwNzcxMjE0MTgzNDQ1IiwKCVsic3F1YXJlLXgiXSA9ICJyYnhhc3NldGlkOi8vMTI1MTM2MTgzODUwMTkwIiwKCVsi",
"c3F1YXJlIl0gPSAicmJ4YXNzZXRpZDovLzg2MzA0OTIxMzU2ODA2IiwKCVsic3F1YXJlcy1leGNsdWRlIl0gPSAicmJ4YXNzZXRpZDovLzEwMjM0NTM4NTgyMjMyNCIsCglbInNxdWFyZXMtaW50ZXJzZWN0Il0gPSAicmJ4YXNzZXRpZDovLzEyMDg2OTYwMjU3MDEx",
"OSIsCglbInNxdWFyZXMtc3VidHJhY3QiXSA9ICJyYnhhc3NldGlkOi8vMTMxNDg0NjUwOTQ4Nzk1IiwKCVsic3F1YXJlcy11bml0ZSJdID0gInJieGFzc2V0aWQ6Ly85NjY3MzA4MDEwNzg0MyIsCglbInNxdWlyY2xlLWRhc2hlZCJdID0gInJieGFzc2V0aWQ6Ly8x",
"Mjk5MzY3MDI1MzI1MjIiLAoJWyJzcXVpcmNsZSJdID0gInJieGFzc2V0aWQ6Ly84MjQyNjYzMjU3MzgwNyIsCglbInNxdWlycmVsIl0gPSAicmJ4YXNzZXRpZDovLzExMjg2NDI1MjA4NTM0MyIsCglbInN0YW1wIl0gPSAicmJ4YXNzZXRpZDovLzkyMzcwNzc5ODEz",
"MzY4IiwKCVsic3Rhci1oYWxmIl0gPSAicmJ4YXNzZXRpZDovLzExNzQ0OTI3NTU2Mjk3OSIsCglbInN0YXItb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzc1NzQyODMyNzMyNTAzIiwKCVsic3RhciJdID0gInJieGFzc2V0aWQ6Ly8xMzYxNDE0NjkzOTg0MDkiLAoJWyJz",
"dGVwLWJhY2siXSA9ICJyYnhhc3NldGlkOi8vMTA4NjcyNzUwMDA1MTIxIiwKCVsic3RlcC1mb3J3YXJkIl0gPSAicmJ4YXNzZXRpZDovLzEyNjEzMTg3MjEzNjE0NSIsCglbInN0ZXRob3Njb3BlIl0gPSAicmJ4YXNzZXRpZDovLzEyMjMzMTAzMTcwMjE0OCIsCglb",
"InN0aWNrZXIiXSA9ICJyYnhhc3NldGlkOi8vNzk5MzgyMDM3OTE2MDgiLAoJWyJzdGlja3ktbm90ZSJdID0gInJieGFzc2V0aWQ6Ly8xMTE4OTQwNzQ2NDM5MTkiLAoJWyJzdG9yZSJdID0gInJieGFzc2V0aWQ6Ly85MDMzODEyOTY3MzcwNSIsCglbInN0cmV0Y2gt",
"aG9yaXpvbnRhbCJdID0gInJieGFzc2V0aWQ6Ly84NzY2NTA0MjE5MjM0MyIsCglbInN0cmV0Y2gtdmVydGljYWwiXSA9ICJyYnhhc3NldGlkOi8vOTUyNjU0NjM0MTcxMjIiLAoJWyJzdHJpa2V0aHJvdWdoIl0gPSAicmJ4YXNzZXRpZDovLzEwMzQxNzMyNDU0OTYx",
"MyIsCglbInN1YnNjcmlwdCJdID0gInJieGFzc2V0aWQ6Ly83NDU1MzUxNDc4NTE4MyIsCglbInN1bi1kaW0iXSA9ICJyYnhhc3NldGlkOi8vMTI5MTQxNjQ1NTkyNzE1IiwKCVsic3VuLW1lZGl1bSJdID0gInJieGFzc2V0aWQ6Ly8xMzAyNzg4MDc5NjQ3MTAiLAoJ",
"WyJzdW4tbW9vbiJdID0gInJieGFzc2V0aWQ6Ly83NTc1Mjg5ODg1NDU1OSIsCglbInN1bi1zbm93Il0gPSAicmJ4YXNzZXRpZDovLzExMjc5MTg5ODAxNDU3OSIsCglbInN1biJdID0gInJieGFzc2V0aWQ6Ly8xMTAxNTA1ODk4ODQxMjciLAoJWyJzdW5yaXNlIl0g",
"PSAicmJ4YXNzZXRpZDovLzEzNDcwNTY2NTQ5NDA5OCIsCglbInN1bnNldCJdID0gInJieGFzc2V0aWQ6Ly83NTkwNDg3MjIwMzU4OCIsCglbInN1cGVyc2NyaXB0Il0gPSAicmJ4YXNzZXRpZDovLzk2ODg3Njk2NTkwMTE4IiwKCVsic3dhdGNoLWJvb2siXSA9ICJy",
"Ynhhc3NldGlkOi8vMTI2Nzg2MjQ0ODcyNDUzIiwKCVsic3dpc3MtZnJhbmMiXSA9ICJyYnhhc3NldGlkOi8vMTEzNDk3OTIwMDQxNjI1IiwKCVsic3dpdGNoLWNhbWVyYSJdID0gInJieGFzc2V0aWQ6Ly83Njg0MTE1NDM0OTczNyIsCglbInN3b3JkIl0gPSAicmJ4",
"YXNzZXRpZDovLzEyNDQ0ODQxODIxMTY2NSIsCglbInN3b3JkcyJdID0gInJieGFzc2V0aWQ6Ly84MTg3MjY5ODkxMzQzNSIsCglbInN5cmluZ2UiXSA9ICJyYnhhc3NldGlkOi8vMTIzODkxMjcwNDc5MjU0IiwKCVsidGFibGUtMiJdID0gInJieGFzc2V0aWQ6Ly85",
"NTc1MTU1MjI4MTU0NSIsCglbInRhYmxlLWNlbGxzLW1lcmdlIl0gPSAicmJ4YXNzZXRpZDovLzk1MzYzNzE1MTc1MjU4IiwKCVsidGFibGUtY2VsbHMtc3BsaXQiXSA9ICJyYnhhc3NldGlkOi8vMTE0Nzk5MDg2MDg4NjQ5IiwKCVsidGFibGUtY29sdW1ucy1zcGxp",
"dCJdID0gInJieGFzc2V0aWQ6Ly8xMTEwMTE2MjU0NDc5NDkiLAoJWyJ0YWJsZS1vZi1jb250ZW50cyJdID0gInJieGFzc2V0aWQ6Ly8xMzUwNDQ3NjMyNzU0MTQiLAoJWyJ0YWJsZS1wcm9wZXJ0aWVzIl0gPSAicmJ4YXNzZXRpZDovLzEyNTA2Mjg4NjAxNTM3MiIs",
"CglbInRhYmxlLXJvd3Mtc3BsaXQiXSA9ICJyYnhhc3NldGlkOi8vOTY0NDM3MzM2NzM5OTciLAoJWyJ0YWJsZSJdID0gInJieGFzc2V0aWQ6Ly8xMDkxMDkxNDgyNTA3MzciLAoJWyJ0YWJsZXQtc21hcnRwaG9uZSJdID0gInJieGFzc2V0aWQ6Ly8xMzM2ODA4NTk4",
"MTM0MDQiLAoJWyJ0YWJsZXQiXSA9ICJyYnhhc3NldGlkOi8vMTI4NDAzOTkxMjY0Mzg2IiwKCVsidGFibGV0cyJdID0gInJieGFzc2V0aWQ6Ly84MDgzNTc4Nzk3MDczNSIsCglbInRhZyJdID0gInJieGFzc2V0aWQ6Ly8xMjkxMDQ5NzAxMDM5NDAiLAoJWyJ0YWdz",
"Il0gPSAicmJ4YXNzZXRpZDovLzEwNzE3OTI2MzA4MDc5OCIsCglbInRhbGx5LTEiXSA9ICJyYnhhc3NldGlkOi8vMTE1MzAxMjk4MjQxNjQzIiwKCVsidGFsbHktMiJdID0gInJieGFzc2V0aWQ6Ly8xMTAzNjMxODY4NjQwMjciLAoJWyJ0YWxseS0zIl0gPSAicmJ4",
"YXNzZXRpZDovLzk3NjU1MzQ0NTcyNTQwIiwKCVsidGFsbHktNCJdID0gInJieGFzc2V0aWQ6Ly8xMDI2MzM0OTQzNzE4OTAiLAoJWyJ0YWxseS01Il0gPSAicmJ4YXNzZXRpZDovLzg4MDMxODE3NDc1ODg2IiwKCVsidGFuZ2VudCJdID0gInJieGFzc2V0aWQ6Ly8x",
"MjMyNjMxMzI5ODE3MjQiLAoJWyJ0YXJnZXQiXSA9ICJyYnhhc3NldGlkOi8vODc1NjM4MDI1MjAyOTciLAoJWyJ0ZWxlc2NvcGUiXSA9ICJyYnhhc3NldGlkOi8vOTE3NTUwNDkxNDM2NDciLAoJWyJ0ZW50LXRyZWUiXSA9ICJyYnhhc3NldGlkOi8vNzY2OTgzMjI0",
"NjM5NzciLAoJWyJ0ZW50Il0gPSAicmJ4YXNzZXRpZDovLzEwOTc3OTU4NzgyNjMzMCIsCglbInRlcm1pbmFsIl0gPSAicmJ4YXNzZXRpZDovLzEwNjc4MzE0ODU0NTM1NiIsCglbInRlc3QtdHViZS1kaWFnb25hbCJdID0gInJieGFzc2V0aWQ6Ly83NTY2MjcwNDM3",
"ODg0MCIsCglbInRlc3QtdHViZSJdID0gInJieGFzc2V0aWQ6Ly85ODgwMTAxNTY1MDE2NCIsCglbInRlc3QtdHViZXMiXSA9ICJyYnhhc3NldGlkOi8vOTI1NTUzNjE0NDc0MzMiLAoJWyJ0ZXh0LWFsaWduLWNlbnRlciJdID0gInJieGFzc2V0aWQ6Ly84NDA1MTAy",
"ODI0NjM5MCIsCglbInRleHQtYWxpZ24tZW5kIl0gPSAicmJ4YXNzZXRpZDovLzEzMDA0MTczODM0MzU1NSIsCglbInRleHQtYWxpZ24tanVzdGlmeSJdID0gInJieGFzc2V0aWQ6Ly84MDI3OTg4MDE0MzAzMCIsCglbInRleHQtYWxpZ24tc3RhcnQiXSA9ICJyYnhh",
"c3NldGlkOi8vMTM0NDg5NTg1NDg3NjQ5IiwKCVsidGV4dC1jdXJzb3ItaW5wdXQiXSA9ICJyYnhhc3NldGlkOi8vMTA3NTUxOTQ0MDQ3MTcxIiwKCVsidGV4dC1jdXJzb3IiXSA9ICJyYnhhc3NldGlkOi8vMTE1OTg0NjU0NDQ3MzAwIiwKCVsidGV4dC1pbml0aWFs",
"Il0gPSAicmJ4YXNzZXRpZDovLzEyOTQ1ODA5NzQ3MjA4NyIsCglbInRleHQtcXVvdGUiXSA9ICJyYnhhc3NldGlkOi8vMTM5Mjc4MzY2NDQ4NzM2IiwKCVsidGV4dC1zZWFyY2giXSA9ICJyYnhhc3NldGlkOi8vOTIzNDUzODQ2NzE2MDYiLAoJWyJ0ZXh0LXNlbGVj",
"dCJdID0gInJieGFzc2V0aWQ6Ly8xMTcwODczMjA4ODQ5NTYiLAoJWyJ0ZXh0LXdyYXAiXSA9ICJyYnhhc3NldGlkOi8vMTE0ODA0MzE4MzE0MDE4IiwKCVsidGhlYXRlciJdID0gInJieGFzc2V0aWQ6Ly8xMDg1NTgxNDU1NDkxNjMiLAoJWyJ0aGVybW9tZXRlci1z",
"bm93Zmxha2UiXSA9ICJyYnhhc3NldGlkOi8vMTIxODc2MTg4MDI4NDI1IiwKCVsidGhlcm1vbWV0ZXItc3VuIl0gPSAicmJ4YXNzZXRpZDovLzEwNjY5MzI0MDA3NDMxMCIsCglbInRoZXJtb21ldGVyIl0gPSAicmJ4YXNzZXRpZDovLzEwNjU0NjAxMTQ5MjMxMSIs",
"CglbInRodW1icy1kb3duIl0gPSAicmJ4YXNzZXRpZDovLzg3Nzk0MDA5OTE0MDE1IiwKCVsidGh1bWJzLXVwIl0gPSAicmJ4YXNzZXRpZDovLzExMTEzNzA3MDc2NzAyMCIsCglbInRpY2tldC1jaGVjayJdID0gInJieGFzc2V0aWQ6Ly8xMDU0Mjg3NzcyMTI1MDci",
"LAoJWyJ0aWNrZXQtbWludXMiXSA9ICJyYnhhc3NldGlkOi8vNzg5NjYyOTk3NjkzMjgiLAoJWyJ0aWNrZXQtcGVyY2VudCJdID0gInJieGFzc2V0aWQ6Ly84MDgzNDc3NDQwNjQwNSIsCglbInRpY2tldC1wbHVzIl0gPSAicmJ4YXNzZXRpZDovLzExMDA4NjczNDM5",
"MjE4OSIsCglbInRpY2tldC1zbGFzaCJdID0gInJieGFzc2V0aWQ6Ly84OTA0NTY4MTE3MjI2NSIsCglbInRpY2tldC14Il0gPSAicmJ4YXNzZXRpZDovLzg4Njc0MTE0MTA5OTI2IiwKCVsidGlja2V0Il0gPSAicmJ4YXNzZXRpZDovLzEyNjUyNzA3MTQ5MjE0NSIs",
"CglbInRpY2tldHMtcGxhbmUiXSA9ICJyYnhhc3NldGlkOi8vMTAwMzY3MDE4MjQ4Njk1IiwKCVsidGlja2V0cyJdID0gInJieGFzc2V0aWQ6Ly8xMzUyNjg2MTI2ODc4MzMiLAoJWyJ0aW1lci1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTEwOTE2MzcwNzY3MjcxIiwK",
"CVsidGltZXItcmVzZXQiXSA9ICJyYnhhc3NldGlkOi8vMTEwMDUyMTI1MzY5OTMyIiwKCVsidGltZXIiXSA9ICJyYnhhc3NldGlkOi8vODU0NzM4ODg4OTA1MDYiLAoJWyJ0b2dnbGUtbGVmdCJdID0gInJieGFzc2V0aWQ6Ly84NTg4Nzg3MjU3MzA1MCIsCglbInRv",
"Z2dsZS1yaWdodCJdID0gInJieGFzc2V0aWQ6Ly85MDQxMTk1MjE0MjU1MCIsCglbInRvaWxldCJdID0gInJieGFzc2V0aWQ6Ly84MDkzMDc4MjQzMjkzMSIsCglbInRvb2wtY2FzZSJdID0gInJieGFzc2V0aWQ6Ly84NzUzMzUzNzgzMjUyMiIsCglbInRvcm5hZG8i",
"XSA9ICJyYnhhc3NldGlkOi8vODgzNTgyOTE1MTU3NjgiLAoJWyJ0b3J1cyJdID0gInJieGFzc2V0aWQ6Ly83MDg1NTcwNzI4MzA1MSIsCglbInRvdWNocGFkLW9mZiJdID0gInJieGFzc2V0aWQ6Ly83ODc4NDAwODA3NTQ1NiIsCglbInRvdWNocGFkIl0gPSAicmJ4",
"YXNzZXRpZDovLzc0ODgyMzU0OTA4MDE0IiwKCVsidG93ZXItY29udHJvbCJdID0gInJieGFzc2V0aWQ6Ly85NTkzNzYxOTA2MDUzMiIsCglbInRveS1icmljayJdID0gInJieGFzc2V0aWQ6Ly84NjI5MzQ4MzkyNDYzMyIsCglbInRyYWN0b3IiXSA9ICJyYnhhc3Nl",
"dGlkOi8vMTAzMzc2NzA0NzIyMDUxIiwKCVsidHJhZmZpYy1jb25lIl0gPSAicmJ4YXNzZXRpZDovLzc0MTEwMjIwNDcwMzY5IiwKCVsidHJhaW4tZnJvbnQtdHVubmVsIl0gPSAicmJ4YXNzZXRpZDovLzEwNTE5NDgyNzAwNTExNCIsCglbInRyYWluLWZyb250Il0g",
"PSAicmJ4YXNzZXRpZDovLzEyNTIzNzkzNDIxNTM3MCIsCglbInRyYWluLXRyYWNrIl0gPSAicmJ4YXNzZXRpZDovLzc3NDUxMDMyNDUzNzIzIiwKCVsidHJhbS1mcm9udCJdID0gInJieGFzc2V0aWQ6Ly85MzMxNTE4MjM2NDk5OCIsCglbInRyYW5zZ2VuZGVyIl0g",
"PSAicmJ4YXNzZXRpZDovLzEzNTUzMDgxNzY3MzYzOSIsCglbInRyYXNoLTIiXSA9ICJyYnhhc3NldGlkOi8vMTA5ODQzNDMxMzkxMzIzIiwKCVsidHJhc2giXSA9ICJyYnhhc3NldGlkOi8vMTA2NzIzNzQwNTg0MzEwIiwKCVsidHJlZS1kZWNpZHVvdXMiXSA9ICJy",
"Ynhhc3NldGlkOi8vMTIzMTI0Mzg5MjE5MDA0IiwKCVsidHJlZS1wYWxtIl0gPSAicmJ4YXNzZXRpZDovLzEwMzg0NjcwNTg5Mzk2MyIsCglbInRyZWUtcGluZSJdID0gInJieGFzc2V0aWQ6Ly8xMjQ2NjI1NDcyMDI1OTQiLAoJWyJ0cmVlcyJdID0gInJieGFzc2V0",
"aWQ6Ly8xMjEyMDM4NDEzNzU5MTkiLAoJWyJ0cmVsbG8iXSA9ICJyYnhhc3NldGlkOi8vMTMwOTg3MjQxMTQ5NTI3IiwKCVsidHJlbmRpbmctZG93biJdID0gInJieGFzc2V0aWQ6Ly8xMzkzMDkyMzIyMjY0MzgiLAoJWyJ0cmVuZGluZy11cC1kb3duIl0gPSAicmJ4",
"YXNzZXRpZDovLzg1MDgzMjkzOTgxNjkxIiwKCVsidHJlbmRpbmctdXAiXSA9ICJyYnhhc3NldGlkOi8vODE4MTk4NTg1Mzg4MzkiLAoJWyJ0cmlhbmdsZS1hbGVydCJdID0gInJieGFzc2V0aWQ6Ly8xMjU5MjAzNjE4ODA2NDMiLAoJWyJ0cmlhbmdsZS1kYXNoZWQi",
"XSA9ICJyYnhhc3NldGlkOi8vMTI0MzI0MDc5MTAzOTM1IiwKCVsidHJpYW5nbGUtcmlnaHQiXSA9ICJyYnhhc3NldGlkOi8vMTE2OTMwNzkxNDEyNzkxIiwKCVsidHJpYW5nbGUiXSA9ICJyYnhhc3NldGlkOi8vMTI2MzMwNDg2NzQ1NTQwIiwKCVsidHJvcGh5Il0g",
"PSAicmJ4YXNzZXRpZDovLzEzMTU0NTAwMzI2ODc3MyIsCglbInRydWNrLWVsZWN0cmljIl0gPSAicmJ4YXNzZXRpZDovLzExMTg3MzQ0NjM4NzM1OSIsCglbInRydWNrIl0gPSAicmJ4YXNzZXRpZDovLzg2NjYyNzA3NzY0NzcxIiwKCVsidHVya2lzaC1saXJhIl0g",
"PSAicmJ4YXNzZXRpZDovLzExNDU4OTg3NjE3NDA3MCIsCglbInR1cm50YWJsZSJdID0gInJieGFzc2V0aWQ6Ly8xMjk4NzAzNDY0ODc4NTYiLAoJWyJ0dXJ0bGUiXSA9ICJyYnhhc3NldGlkOi8vMTE4Mjk1MDgxNTYwMzM0IiwKCVsidHYtbWluaW1hbC1wbGF5Il0g",
"PSAicmJ4YXNzZXRpZDovLzk5MjAxODMzNDI2OTcyIiwKCVsidHYtbWluaW1hbCJdID0gInJieGFzc2V0aWQ6Ly8xMDAzODIyMDE3Mjk0MjciLAoJWyJ0diJdID0gInJieGFzc2V0aWQ6Ly8xMzU2ODc3MjQ3OTE3NzYiLAoJWyJ0d2l0Y2giXSA9ICJyYnhhc3NldGlk",
"Oi8vNzEzODMzMDgxMzQ4ODgiLAoJWyJ0d2l0dGVyIl0gPSAicmJ4YXNzZXRpZDovLzg4NzkxNzAzMjc2ODQyIiwKCVsidHlwZS1vdXRsaW5lIl0gPSAicmJ4YXNzZXRpZDovLzgwMTA4NjI3NzkxNjkwIiwKCVsidHlwZSJdID0gInJieGFzc2V0aWQ6Ly8xMzM1NDM1",
"NTM3OTM1NjQiLAoJWyJ1bWJyZWxsYS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vNzIzOTUxNDM3Mzk5NTUiLAoJWyJ1bWJyZWxsYSJdID0gInJieGFzc2V0aWQ6Ly8xMjc1MDIyMTAyNzQ1ODkiLAoJWyJ1bmRlcmxpbmUiXSA9ICJyYnhhc3NldGlkOi8vMTIzNzA5MjI5",
"MjE2NTQ0IiwKCVsidW5kby0yIl0gPSAicmJ4YXNzZXRpZDovLzExMzg4NTI5MjA1OTkzMiIsCglbInVuZG8tZG90Il0gPSAicmJ4YXNzZXRpZDovLzEzMjA1NTI3Nzc0NDg0NCIsCglbInVuZG8iXSA9ICJyYnhhc3NldGlkOi8vMTExMjU4NDU5MDc3MjcxIiwKCVsi",
"dW5mb2xkLWhvcml6b250YWwiXSA9ICJyYnhhc3NldGlkOi8vMTE3MTI4MzU4NTI2Mzk4IiwKCVsidW5mb2xkLXZlcnRpY2FsIl0gPSAicmJ4YXNzZXRpZDovLzExNjU5MzAyNTI2NTQ5OSIsCglbInVuZ3JvdXAiXSA9ICJyYnhhc3NldGlkOi8vMTA2Njc0ODAwNDUx",
"MDAzIiwKCVsidW5pdmVyc2l0eSJdID0gInJieGFzc2V0aWQ6Ly84NDY1MjUyODI2MzY0MiIsCglbInVubGluay0yIl0gPSAicmJ4YXNzZXRpZDovLzEyODEzMTg5ODg5MjU3MiIsCglbInVubGluayJdID0gInJieGFzc2V0aWQ6Ly8xMzk4MzU3OTUyMjc3NTIiLAoJ",
"WyJ1bnBsdWciXSA9ICJyYnhhc3NldGlkOi8vOTAxNzEzODE2MTk4NzQiLAoJWyJ1cGxvYWQiXSA9ICJyYnhhc3NldGlkOi8vMTM4MjEyMDQyNDI1NTAxIiwKCVsidXNiIl0gPSAicmJ4YXNzZXRpZDovLzExNzIzMDA1ODk0OTYxMyIsCglbInVzZXItY2hlY2siXSA9",
"ICJyYnhhc3NldGlkOi8vODE3NzUyMDUwMzI3MjUiLAoJWyJ1c2VyLWNvZyJdID0gInJieGFzc2V0aWQ6Ly85Mjc5NTQ5MTUzMDg2NSIsCglbInVzZXItbG9jayJdID0gInJieGFzc2V0aWQ6Ly83ODg5MjYzOTY5MzgyMSIsCglbInVzZXItbWludXMiXSA9ICJyYnhh",
"c3NldGlkOi8vMTI2OTc2OTQxOTU3NTExIiwKCVsidXNlci1wZW4iXSA9ICJyYnhhc3NldGlkOi8vODc0NDU0NzI1NzQ4MzYiLAoJWyJ1c2VyLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTE4NTE0NDY5OTE1ODg0IiwKCVsidXNlci1yb3VuZC1jaGVjayJdID0gInJi",
"eGFzc2V0aWQ6Ly8xMTg3OTQ3Mzc2MjE5NDEiLAoJWyJ1c2VyLXJvdW5kLWNvZyJdID0gInJieGFzc2V0aWQ6Ly83ODIzOTUwMzI5MDA1MyIsCglbInVzZXItcm91bmQtbWludXMiXSA9ICJyYnhhc3NldGlkOi8vOTg5NDQxNzY2MzY0NDciLAoJWyJ1c2VyLXJvdW5k",
"LXBlbiJdID0gInJieGFzc2V0aWQ6Ly8xMDgxNTUyNDQzMjQ4NzgiLAoJWyJ1c2VyLXJvdW5kLXBsdXMiXSA9ICJyYnhhc3NldGlkOi8vMTEzMzAxODk5NTY3NDcwIiwKCVsidXNlci1yb3VuZC1zZWFyY2giXSA9ICJyYnhhc3NldGlkOi8vNzE1NjU3NzQzODE4NzAi",
"LAoJWyJ1c2VyLXJvdW5kLXgiXSA9ICJyYnhhc3NldGlkOi8vMTIyMzY3OTgwNTYwOTMwIiwKCVsidXNlci1yb3VuZCJdID0gInJieGFzc2V0aWQ6Ly8xMzY0ODUwNTIxODc5NjMiLAoJWyJ1c2VyLXNlYXJjaCJdID0gInJieGFzc2V0aWQ6Ly8xMDEzMzU2NDk4Mjgx",
"MTUiLAoJWyJ1c2VyLXN0YXIiXSA9ICJyYnhhc3NldGlkOi8vOTg3Nzc4NDYzMTYwMDAiLAoJWyJ1c2VyLXgiXSA9ICJyYnhhc3NldGlkOi8vMTM5NzQ4MTU1ODk0NzU0IiwKCVsidXNlciJdID0gInJieGFzc2V0aWQ6Ly84MTU4OTg5NTY0NzE2OSIsCglbInVzZXJz",
"LXJvdW5kIl0gPSAicmJ4YXNzZXRpZDovLzEwMzAwNTQ0NDAwODMzOSIsCglbInVzZXJzIl0gPSAicmJ4YXNzZXRpZDovLzExNTM5ODExMzk4MjM4NSIsCglbInV0ZW5zaWxzLWNyb3NzZWQiXSA9ICJyYnhhc3NldGlkOi8vMTA5NTIwNzYyMjcwMzgzIiwKCVsidXRl",
"bnNpbHMiXSA9ICJyYnhhc3NldGlkOi8vMTM5OTUyNTY5ODA0MjM1IiwKCVsidXRpbGl0eS1wb2xlIl0gPSAicmJ4YXNzZXRpZDovLzEwMTk2NTU0MTIzODI0MiIsCglbInZhcmlhYmxlIl0gPSAicmJ4YXNzZXRpZDovLzEwNDc0MzA4ODQzODE1MSIsCglbInZhdWx0",
"Il0gPSAicmJ4YXNzZXRpZDovLzEwODA0OTE2NDU5OTg0NSIsCglbInZlY3Rvci1zcXVhcmUiXSA9ICJyYnhhc3NldGlkOi8vODY3MTM3Mjg1NjUzNDQiLAoJWyJ2ZWdhbiJdID0gInJieGFzc2V0aWQ6Ly8xMTk0ODkxOTA2ODgwODIiLAoJWyJ2ZW5ldGlhbi1tYXNr",
"Il0gPSAicmJ4YXNzZXRpZDovLzEwMjYzNjQ0MzAzMzkyMCIsCglbInZlbnVzLWFuZC1tYXJzIl0gPSAicmJ4YXNzZXRpZDovLzEyMDIyNzc1MjEwMzc3MSIsCglbInZlbnVzIl0gPSAicmJ4YXNzZXRpZDovLzgyODkxMzQyMjIwODU5IiwKCVsidmlicmF0ZS1vZmYi",
"XSA9ICJyYnhhc3NldGlkOi8vMTEzNDQ2NDQ3MzI2MjQ2IiwKCVsidmlicmF0ZSJdID0gInJieGFzc2V0aWQ6Ly8xMDgzMzA5MTA3Mzg3MzMiLAoJWyJ2aWRlby1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTMyMjM5MTg5ODU5MzA1IiwKCVsidmlkZW8iXSA9ICJyYnhh",
"c3NldGlkOi8vMTA3NTg3NDQ0NjM2OTQ1IiwKCVsidmlkZW90YXBlIl0gPSAicmJ4YXNzZXRpZDovLzExNDgxNjg5NDMyMzM5OCIsCglbInZpZXciXSA9ICJyYnhhc3NldGlkOi8vMTE4NzE3MjUzOTc2ODA1IiwKCVsidm9pY2VtYWlsIl0gPSAicmJ4YXNzZXRpZDov",
"LzEzNDMxMzQ1NDAxMDIyNyIsCglbInZvbGxleWJhbGwiXSA9ICJyYnhhc3NldGlkOi8vODM4ODkzNTExMjQxNTMiLAoJWyJ2b2x1bWUtMSJdID0gInJieGFzc2V0aWQ6Ly85ODUxNDU4ODczMTYzOSIsCglbInZvbHVtZS0yIl0gPSAicmJ4YXNzZXRpZDovLzg5MzQ0",
"MzgwOTAyNjIwIiwKCVsidm9sdW1lLW9mZiJdID0gInJieGFzc2V0aWQ6Ly8xMDMwNDc0NzgwNTg3NjciLAoJWyJ2b2x1bWUteCJdID0gInJieGFzc2V0aWQ6Ly8xMzkyNTIzNTkxODk1NDAiLAoJWyJ2b2x1bWUiXSA9ICJyYnhhc3NldGlkOi8vMTAzMjM2Mjg5ODE3",
"Mzk2IiwKCVsidm90ZSJdID0gInJieGFzc2V0aWQ6Ly84OTQwOTc2Mjg1MTI0NiIsCglbIndhbGxldC1jYXJkcyJdID0gInJieGFzc2V0aWQ6Ly8xMjk3Mjg3MTUzMDgzMzciLAoJWyJ3YWxsZXQtbWluaW1hbCJdID0gInJieGFzc2V0aWQ6Ly8xMzc4MDA0NDg4MTYx",
"MTYiLAoJWyJ3YWxsZXQiXSA9ICJyYnhhc3NldGlkOi8vMTMyMzMxNTU1NzYyNjI4IiwKCVsid2FsbHBhcGVyIl0gPSAicmJ4YXNzZXRpZDovLzc0NjgyMTIxMjM1NDk0IiwKCVsid2FuZC1zcGFya2xlcyJdID0gInJieGFzc2V0aWQ6Ly84MjU0NjQyOTk0MjM5MiIs",
"CglbIndhbmQiXSA9ICJyYnhhc3NldGlkOi8vMTE0NTgwNjE3Nzc3ODM1IiwKCVsid2FyZWhvdXNlIl0gPSAicmJ4YXNzZXRpZDovLzc4Mzg4ODg3NDUxMDgwIiwKCVsid2FzaGluZy1tYWNoaW5lIl0gPSAicmJ4YXNzZXRpZDovLzEwNDE5NDEyNzU3Mzg1OCIsCglb",
"IndhdGNoIl0gPSAicmJ4YXNzZXRpZDovLzEzMDU0NDYyMTYxODQwNSIsCglbIndhdmVzLWxhZGRlciJdID0gInJieGFzc2V0aWQ6Ly8xMDE4MDg2MTkzNTU1MTQiLAoJWyJ3YXZlcyJdID0gInJieGFzc2V0aWQ6Ly85NjM0MDEzNTE4MzY0NyIsCglbIndheXBvaW50",
"cyJdID0gInJieGFzc2V0aWQ6Ly8xMDI0NTAxMzM2NjYwMTciLAoJWyJ3ZWJjYW0iXSA9ICJyYnhhc3NldGlkOi8vMTA0MTQ4NDg3OTExMTI5IiwKCVsid2ViaG9vay1vZmYiXSA9ICJyYnhhc3NldGlkOi8vOTYzNzA1NDgwOTM0NzEiLAoJWyJ3ZWJob29rIl0gPSAi",
"cmJ4YXNzZXRpZDovLzExMjgxMjQ1Nzc0NzMyMiIsCglbIndlaWdodCJdID0gInJieGFzc2V0aWQ6Ly8xMDM4NjA1NTk4NDQ4NTQiLAoJWyJ3aGVhdC1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTMzMjk0ODQ0NjEyMzA3IiwKCVsid2hlYXQiXSA9ICJyYnhhc3NldGlk",
"Oi8vODUyNjE5NTIwODAzNTkiLAoJWyJ3aG9sZS13b3JkIl0gPSAicmJ4YXNzZXRpZDovLzkwMTExMDgzOTU0NDg1IiwKCVsid2lmaS1jb2ciXSA9ICJyYnhhc3NldGlkOi8vMTEwNTAwMjYzMzI2MjA5IiwKCVsid2lmaS1oaWdoIl0gPSAicmJ4YXNzZXRpZDovLzgx",
"OTU0NjAxMzQyMTM5IiwKCVsid2lmaS1sb3ciXSA9ICJyYnhhc3NldGlkOi8vMTM4MjE3MzM1NjM1OTEzIiwKCVsid2lmaS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vNzQxMTM2MzQzMzAxMDYiLAoJWyJ3aWZpLXBlbiJdID0gInJieGFzc2V0aWQ6Ly85MTI5MDIwNTA2",
"NDcxMiIsCglbIndpZmktc3luYyJdID0gInJieGFzc2V0aWQ6Ly84NDA0Mzk3MTA1NTE3NyIsCglbIndpZmktemVybyJdID0gInJieGFzc2V0aWQ6Ly8xMjQyODY0NjUyNDYxMjMiLAoJWyJ3aWZpIl0gPSAicmJ4YXNzZXRpZDovLzEwNDY2OTM3NTE4Mzk2MCIsCglb",
"IndpbmQtYXJyb3ctZG93biJdID0gInJieGFzc2V0aWQ6Ly8xMjc3NTM5ODc0MTQ4NzAiLAoJWyJ3aW5kIl0gPSAicmJ4YXNzZXRpZDovLzExNDU1MTY5MDM5OTkxNSIsCglbIndpbmUtb2ZmIl0gPSAicmJ4YXNzZXRpZDovLzEwODI5NDE2NDMwMjMxNyIsCglbIndp",
"bmUiXSA9ICJyYnhhc3NldGlkOi8vMTE1NzQzNzIxMzMyODI5IiwKCVsid29ya2Zsb3ciXSA9ICJyYnhhc3NldGlkOi8vOTkxODY1NDQwMjkxODkiLAoJWyJ3b3JtIl0gPSAicmJ4YXNzZXRpZDovLzExNTc1MjMxMTU0ODA5MSIsCglbIndyZW5jaCJdID0gInJieGFz",
"c2V0aWQ6Ly8xMTIxNDgyNzkyMTI4NjAiLAoJWyJ4Il0gPSAicmJ4YXNzZXRpZDovLzExMDc4Njk5MzM1NjQ0OCIsCglbInlvdXR1YmUiXSA9ICJyYnhhc3NldGlkOi8vMTIzNjYzNjY4NDU2MzQxIiwKCVsiemFwLW9mZiJdID0gInJieGFzc2V0aWQ6Ly84MTM4NTQ4",
"MzE4MzY1MiIsCglbInphcCJdID0gInJieGFzc2V0aWQ6Ly8xMzA1NTE1NjU2MTY1MTYiLAoJWyJ6b29tLWluIl0gPSAicmJ4YXNzZXRpZDovLzEyNzk1NjkyNDk4NDgwMyIsCglbInpvb20tb3V0Il0gPSAicmJ4YXNzZXRpZDovLzEwODMzNDE2MjYwNzMxOSIsCglb",
"ImJhbGxvb24iXSA9ICJyYnhhc3NldGlkOi8vOTc0ODkxMTE2MjE1MjYiLAoJWyJiZWVmLW9mZiJdID0gInJieGFzc2V0aWQ6Ly85OTg2OTk1OTcyNTIwMCIsCglbImJvb2stc2VhcmNoIl0gPSAicmJ4YXNzZXRpZDovLzEzMjU4NTQwOTUwNDk1MCIsCglbImNhbGVu",
"ZGFycyJdID0gInJieGFzc2V0aWQ6Ly8xMzA5NDQ3NjMwNDIyODkiLAoJWyJjYW5uYWJpcy1vZmYiXSA9ICJyYnhhc3NldGlkOi8vMTAxOTM4NTAwMzYzODEyIiwKCVsiY2N0di1vZmYiXSA9ICJyYnhhc3NldGlkOi8vNzU5MjUzNzAxODcyOTUiLAoJWyJjaWdhcmV0",
"dGUiXSA9ICJyYnhhc3NldGlkOi8vMTM3MTQ5NTQ5ODg2ODUyIiwKCVsiY2lyY2xlLXBpbGUiXSA9ICJyYnhhc3NldGlkOi8vMTE2MzUzMTU1MjUxNTQxIiwKCVsiY2xvdWQtYmFja3VwIl0gPSAicmJ4YXNzZXRpZDovLzExMTY0OTU3OTY5NjEzMiIsCglbImNsb3Vk",
"LXN5bmMiXSA9ICJyYnhhc3NldGlkOi8vNzkzOTM5MTExODg1OTMiLAoJWyJkYXRhYmFzZS1zZWFyY2giXSA9ICJyYnhhc3NldGlkOi8vOTIwMTcxMzcwODAxMzgiLAoJWyJlbGxpcHNlIl0gPSAicmJ4YXNzZXRpZDovLzcxNTU5NjU4MjY3NDgyIiwKCVsiZmluZ2Vy",
"cHJpbnQtcGF0dGVybiJdID0gInJieGFzc2V0aWQ6Ly84MDkzNDcxMDgzMTI4OCIsCglbImZpc2hpbmctaG9vayJdID0gInJieGFzc2V0aWQ6Ly8xMjEwMzg3ODA4NTU4OTkiLAoJWyJmaXNoaW5nLXJvZCJdID0gInJieGFzc2V0aWQ6Ly83MTc1NDg0ODA0ODA0OSIs",
"CglbImZvcm0iXSA9ICJyYnhhc3NldGlkOi8vNzI5OTk2NDM5NzEwMDAiLAoJWyJnaXQtbWVyZ2UtY29uZmxpY3QiXSA9ICJyYnhhc3NldGlkOi8vODU2Nzc4MDE2NzU3MDMiLAoJWyJnbG9iZS1vZmYiXSA9ICJyYnhhc3NldGlkOi8vNzc3NzUyNDM1ODU4MjQiLAoJ",
"WyJnbG9iZS14Il0gPSAicmJ4YXNzZXRpZDovLzEwOTI2ODA5NzAyOTI5NiIsCglbImhkIl0gPSAicmJ4YXNzZXRpZDovLzcxNjgyNzkwNjk4Mjc4IiwKCVsiaW1hZ2UiXSA9ICJyYnhhc3NldGlkOi8vMTEyNzUxMjU5MjM2ODMxIiwKCVsibGF5ZXJzLXBsdXMiXSA9",
"ICJyYnhhc3NldGlkOi8vNzc1ODc3NjU2MjMwNTciLAoJWyJsZW5zLWNvbmNhdmUiXSA9ICJyYnhhc3NldGlkOi8vOTQ4MTk2MzE5MzcwMjciLAoJWyJsZW5zLWNvbnZleCJdID0gInJieGFzc2V0aWQ6Ly83NDczNjUwNDE5NTQ3NCIsCglbImxpbmUtZG90LXJpZ2h0",
"LWhvcml6b250YWwiXSA9ICJyYnhhc3NldGlkOi8vMTA0NzE4NTkzMTU1MjIxIiwKCVsibGluZS1zdHlsZSJdID0gInJieGFzc2V0aWQ6Ly85MDE3NjcxNzc4NTc3MiIsCglbIm1hcC1waW4tc2VhcmNoIl0gPSAicmJ4YXNzZXRpZDovLzg5MDY1MDEyOTE1MDc4IiwK",
"CVsibWVzc2FnZS1jaXJjbGUtY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vMTMyNzcyMjk3Njg5NDE4IiwKCVsibWVzc2FnZS1zcXVhcmUtY2hlY2siXSA9ICJyYnhhc3NldGlkOi8vMTI1Nzg5OTg3MDU1NjY4IiwKCVsibWV0cm9ub21lIl0gPSAicmJ4YXNzZXRpZDov",
"LzEwMTk5MTgyOTM0NTk2NSIsCglbIm1pcnJvci1yZWN0YW5ndWxhciJdID0gInJieGFzc2V0aWQ6Ly8xMDkwNDY3Njk3NjAzMzYiLAoJWyJtaXJyb3Itcm91bmQiXSA9ICJyYnhhc3NldGlkOi8vMTIxNTM0MDQ5NDI5MDk3IiwKCVsibW91c2UtbGVmdCJdID0gInJi",
"eGFzc2V0aWQ6Ly85OTE0NDI5MzcwODc0MyIsCglbIm1vdXNlLXJpZ2h0Il0gPSAicmJ4YXNzZXRpZDovLzg4MzMxNzEwMjEyNTk0IiwKCVsicHJpbnRlci14Il0gPSAicmJ4YXNzZXRpZDovLzEwMzAwMjcyMTgwMTU0OCIsCglbInJhZGlvLW9mZiJdID0gInJieGFz",
"c2V0aWQ6Ly84MDM1OTI1ODA0NjU4NiIsCglbInJvYWQiXSA9ICJyYnhhc3NldGlkOi8vMTIwMjUxMzI5MTczNTMwIiwKCVsic2Nvb3RlciJdID0gInJieGFzc2V0aWQ6Ly8xMDAwMzU0NTI3ODc5MzQiLAoJWyJzZWFyY2gtYWxlcnQiXSA9ICJyYnhhc3NldGlkOi8v",
"MTI3NTk3OTg0NjE3NTA1IiwKCVsic2hlbHZpbmctdW5pdCJdID0gInJieGFzc2V0aWQ6Ly84MDExNjU2ODUxNDc5MyIsCglbInNoaWVsZC1jb2ctY29ybmVyIl0gPSAicmJ4YXNzZXRpZDovLzExMTY5NDA2NjEzMjY5OCIsCglbInNoaWVsZC1jb2ciXSA9ICJyYnhh",
"c3NldGlkOi8vMTI5MjM1Njk1MDU3ODU3IiwKCVsic3BvcnQtc2hvZSJdID0gInJieGFzc2V0aWQ6Ly8xMjA0OTU5OTI2OTI2MzAiLAoJWyJzcXVhcmUtYXJyb3ctcmlnaHQtZW50ZXIiXSA9ICJyYnhhc3NldGlkOi8vMTM4ODY3ODMxNDk1MzM0IiwKCVsic3F1YXJl",
"LWFycm93LXJpZ2h0LWV4aXQiXSA9ICJyYnhhc3NldGlkOi8vMTMzNjg4NTc1ODQ1NDMwIiwKCVsic3F1YXJlLWNlbnRlcmxpbmUtZGFzaGVkLWhvcml6b250YWwiXSA9ICJyYnhhc3NldGlkOi8vNzc3ODAxMDQzNzQzNDEiLAoJWyJzcXVhcmUtY2VudGVybGluZS1k",
"YXNoZWQtdmVydGljYWwiXSA9ICJyYnhhc3NldGlkOi8vMTA3ODc4NDM1ODAzNTI1IiwKCVsic3RvbmUiXSA9ICJyYnhhc3NldGlkOi8vMTM1MTYxMDU3NDk3ODMwIiwKCVsidG9vbGJveCJdID0gInJieGFzc2V0aWQ6Ly84NTM0MTAzMzkwMzc5MiIsCglbInRvd2Vs",
"LXJhY2siXSA9ICJyYnhhc3NldGlkOi8vMTI1MjIzOTE1NjIwOTkxIiwKCVsidXNlci1rZXkiXSA9ICJyYnhhc3NldGlkOi8vMTA1NDAzMDQxNzgyMTkwIiwKCVsidXNlci1yb3VuZC1rZXkiXSA9ICJyYnhhc3NldGlkOi8vMTI0NTQ3NTQ5MDA4OTM5IiwKCVsidmFu",
"Il0gPSAicmJ4YXNzZXRpZDovLzEyMjA2NjM3NzAyMjk0MiIsCglbIndhdmVzLWFycm93LWRvd24iXSA9ICJyYnhhc3NldGlkOi8vMTI5MjE1MjIwOTExNzkyIiwKCVsid2F2ZXMtYXJyb3ctdXAiXSA9ICJyYnhhc3NldGlkOi8vMTAyMzE0NzA1NzE2MjE3IiwKCVsi",
"d2VpZ2h0LXRpbGRlIl0gPSAicmJ4YXNzZXRpZDovLzExMjA4MTIxMjE3Njk1MSIsCglbIngtbGluZS10b3AiXSA9ICJyYnhhc3NldGlkOi8vMTQwNTkyNjU2Mjg5NTA5IiwKCVsiem9kaWFjLWFxdWFyaXVzIl0gPSAicmJ4YXNzZXRpZDovLzc0NTYwMDQ3NzcwMzYy",
"IiwKCVsiem9kaWFjLWFyaWVzIl0gPSAicmJ4YXNzZXRpZDovLzczMjU1ODU5NjcwMjM0IiwKCVsiem9kaWFjLWNhbmNlciJdID0gInJieGFzc2V0aWQ6Ly8xMzE5ODUxNjI1MzI5NDciLAoJWyJ6b2RpYWMtY2Fwcmljb3JuIl0gPSAicmJ4YXNzZXRpZDovLzk3ODU5",
"NTY4MTQwNjUyIiwKCVsiem9kaWFjLWdlbWluaSJdID0gInJieGFzc2V0aWQ6Ly84MDk5NzU4ODEyMjk5MiIsCglbInpvZGlhYy1sZW8iXSA9ICJyYnhhc3NldGlkOi8vNzU1MDk0MDY3MTgxMDYiLAoJWyJ6b2RpYWMtbGlicmEiXSA9ICJyYnhhc3NldGlkOi8vMTEz",
"MjIyNzM1MDYwMjE4IiwKCVsiem9kaWFjLW9waGl1Y2h1cyJdID0gInJieGFzc2V0aWQ6Ly8xMjkxODAxMDg4OTI0ODAiLAoJWyJ6b2RpYWMtcGlzY2VzIl0gPSAicmJ4YXNzZXRpZDovLzk1ODQ1ODE5NDQwMzI3IiwKCVsiem9kaWFjLXNhZ2l0dGFyaXVzIl0gPSAi",
"cmJ4YXNzZXRpZDovLzgyNjUxMDI2NzQyMTgxIiwKCVsiem9kaWFjLXNjb3JwaW8iXSA9ICJyYnhhc3NldGlkOi8vMTEzNjQwOTI0MDU0NjMxIiwKCVsiem9kaWFjLXRhdXJ1cyJdID0gInJieGFzc2V0aWQ6Ly8xMjMwNTMyMTk3MDQ0MDAiLAoJWyJ6b2RpYWMtdmly",
"Z28iXSA9ICJyYnhhc3NldGlkOi8vOTk0NjI5OTQ2MTM2NjEiLAp9CgpdPT09XQoKLS0gVGhpcyBpcyBhIG5ldyB2ZXJzaW9uCgpsb2NhbCBjbG9uZXJlZiA9IChjbG9uZXJlZiBvciBjbG9uZXJlZmVyZW5jZSBvciBmdW5jdGlvbihpbnN0YW5jZSkKCXJldHVybiBp",
"bnN0YW5jZQplbmQpCgpsb2NhbCBSdW5TZXJ2aWNlID0gY2xvbmVyZWYoZ2FtZTpHZXRTZXJ2aWNlKCJSdW5TZXJ2aWNlIikpCmxvY2FsIEh0dHBTZXJ2aWNlID0gY2xvbmVyZWYoZ2FtZTpHZXRTZXJ2aWNlKCJIdHRwU2VydmljZSIpKQpsb2NhbCBSZXBsaWNhdGVk",
"U3RvcmFnZSA9IGNsb25lcmVmKGdhbWU6R2V0U2VydmljZSgiUmVwbGljYXRlZFN0b3JhZ2UiKSkKCmxvY2FsIGZ1bmN0aW9uIElzRXhwbG9pdCgpCglyZXR1cm4gdHJ1ZQplbmQKCmxvY2FsIGZ1bmN0aW9uIEdldCh1cmwpCglpZiBJc0V4cGxvaXQoKSB0aGVuCgkJ",
"cmV0dXJuIGdhbWU6SHR0cEdldCh1cmwpCgllbHNlCgkJbG9jYWwgU3VjY2VzcywgUmVzdWx0ID0gcGNhbGwoZnVuY3Rpb24oKQoJCQlyZXR1cm4gSHR0cFNlcnZpY2U6R2V0QXN5bmModXJsKQoJCWVuZCkKCQlpZiBTdWNjZXNzIHRoZW4KCQkJcmV0dXJuIFJlc3Vs",
"dAoJCWVsc2UKCQkJcmV0dXJuIFJlcGxpY2F0ZWRTdG9yYWdlOldhaXRGb3JDaGlsZCgiUmVxdWVzdCIsIDk5OTkpOkludm9rZVNlcnZlcih7IFVybCA9IHVybCB9KQoJCWVuZAoJZW5kCmVuZAoKbG9jYWwgZnVuY3Rpb24gTG9hZHN0cmluZyhzcmMpCglyZXR1cm4g",
"bG9hZHN0cmluZyhzcmMpCmVuZAoKbG9jYWwgSWNvbk1vZHVsZSA9IHsKCUljb25zVHlwZSA9ICJsdWNpZGUiLAoKCU5ldyA9IG5pbCwKCUljb25UaGVtZVRhZyA9IG5pbCwKCglJY29ucyA9IHNldG1ldGF0YWJsZSh7IGx1Y2lkZSA9IExvYWRzdHJpbmcoX19FTUJF",
"RF9MVUNJREUpKCkgfSwgewoJCV9faW5kZXggPSBmdW5jdGlvbih0LCBrKQoJCQlyZXR1cm4gcmF3Z2V0KHQsICJsdWNpZGUiKQoJCWVuZCwKCX0pLAp9Cgpsb2NhbCBmdW5jdGlvbiBwYXJzZUljb25TdHJpbmcoaWNvblN0cmluZykKCWlmIHR5cGUoaWNvblN0cmlu",
"ZykgPT0gInN0cmluZyIgdGhlbgoJCWxvY2FsIHNwbGl0SW5kZXggPSBpY29uU3RyaW5nOmZpbmQoIjoiKQoJCWlmIHNwbGl0SW5kZXggdGhlbgoJCQlsb2NhbCBpY29uVHlwZSA9IGljb25TdHJpbmc6c3ViKDEsIHNwbGl0SW5kZXggLSAxKQoJCQlsb2NhbCBpY29u",
"TmFtZSA9IGljb25TdHJpbmc6c3ViKHNwbGl0SW5kZXggKyAxKQoJCQlyZXR1cm4gaWNvblR5cGUsIGljb25OYW1lCgkJZW5kCgllbmQKCXJldHVybiBuaWwsIGljb25TdHJpbmcKZW5kCgpmdW5jdGlvbiBJY29uTW9kdWxlLkFkZEljb25zKHBhY2tOYW1lLCBpY29u",
"c0RhdGEpCglpZiB0eXBlKHBhY2tOYW1lKSB+PSAic3RyaW5nIiBvciB0eXBlKGljb25zRGF0YSkgfj0gInRhYmxlIiB0aGVuCgkJZXJyb3IoIkFkZEljb25zOiBwYWNrTmFtZSBtdXN0IGJlIHN0cmluZywgaWNvbnNEYXRhIG11c3QgYmUgdGFibGUiKQoJCXJldHVy",
"bgoJZW5kCgoJaWYgbm90IEljb25Nb2R1bGUuSWNvbnNbcGFja05hbWVdIHRoZW4KCQlJY29uTW9kdWxlLkljb25zW3BhY2tOYW1lXSA9IHsKCQkJSWNvbnMgPSB7fSwKCQkJU3ByaXRlc2hlZXRzID0ge30sCgkJfQoJZW5kCgoJZm9yIGljb25OYW1lLCBpY29uVmFs",
"dWUgaW4gcGFpcnMoaWNvbnNEYXRhKSBkbwoJCWlmIHR5cGUoaWNvblZhbHVlKSA9PSAibnVtYmVyIiBvciAodHlwZShpY29uVmFsdWUpID09ICJzdHJpbmciIGFuZCBpY29uVmFsdWU6bWF0Y2goIl5yYnhhc3NldGlkOi8vIikpIHRoZW4KCQkJbG9jYWwgaW1hZ2VJ",
"ZCA9IGljb25WYWx1ZQoJCQlpZiB0eXBlKGljb25WYWx1ZSkgPT0gIm51bWJlciIgdGhlbgoJCQkJaW1hZ2VJZCA9ICJyYnhhc3NldGlkOi8vIiAuLiB0b3N0cmluZyhpY29uVmFsdWUpCgkJCWVuZAoKCQkJSWNvbk1vZHVsZS5JY29uc1twYWNrTmFtZV0uSWNvbnNb",
"aWNvbk5hbWVdID0gewoJCQkJSW1hZ2UgPSBpbWFnZUlkLAoJCQkJSW1hZ2VSZWN0U2l6ZSA9IFZlY3RvcjIubmV3KDAsIDApLAoJCQkJSW1hZ2VSZWN0UG9zaXRpb24gPSBWZWN0b3IyLm5ldygwLCAwKSwKCQkJCVBhcnRzID0gbmlsLAoJCQl9CgkJCUljb25Nb2R1",
"bGUuSWNvbnNbcGFja05hbWVdLlNwcml0ZXNoZWV0c1tpbWFnZUlkXSA9IGltYWdlSWQKCQllbHNlaWYgdHlwZShpY29uVmFsdWUpID09ICJ0YWJsZSIgdGhlbgoJCQlpZiBpY29uVmFsdWUuSW1hZ2UgYW5kIGljb25WYWx1ZS5JbWFnZVJlY3RTaXplIGFuZCBpY29u",
"VmFsdWUuSW1hZ2VSZWN0UG9zaXRpb24gdGhlbgoJCQkJbG9jYWwgaW1hZ2VJZCA9IGljb25WYWx1ZS5JbWFnZQoJCQkJaWYgdHlwZShpbWFnZUlkKSA9PSAibnVtYmVyIiB0aGVuCgkJCQkJaW1hZ2VJZCA9ICJyYnhhc3NldGlkOi8vIiAuLiB0b3N0cmluZyhpbWFn",
"ZUlkKQoJCQkJZW5kCgoJCQkJSWNvbk1vZHVsZS5JY29uc1twYWNrTmFtZV0uSWNvbnNbaWNvbk5hbWVdID0gewoJCQkJCUltYWdlID0gaW1hZ2VJZCwKCQkJCQlJbWFnZVJlY3RTaXplID0gaWNvblZhbHVlLkltYWdlUmVjdFNpemUsCgkJCQkJSW1hZ2VSZWN0UG9z",
"aXRpb24gPSBpY29uVmFsdWUuSW1hZ2VSZWN0UG9zaXRpb24sCgkJCQkJUGFydHMgPSBpY29uVmFsdWUuUGFydHMsCgkJCQl9CgoJCQkJaWYgbm90IEljb25Nb2R1bGUuSWNvbnNbcGFja05hbWVdLlNwcml0ZXNoZWV0c1tpbWFnZUlkXSB0aGVuCgkJCQkJSWNvbk1v",
"ZHVsZS5JY29uc1twYWNrTmFtZV0uU3ByaXRlc2hlZXRzW2ltYWdlSWRdID0gaW1hZ2VJZAoJCQkJZW5kCgkJCWVsc2UKCQkJCXdhcm4oIkFkZEljb25zOiBJbnZhbGlkIHNwcml0ZXNoZWV0IGRhdGEgZm9ybWF0IGZvciBpY29uICciIC4uIGljb25OYW1lIC4uICIn",
"IikKCQkJZW5kCgkJZWxzZQoJCQl3YXJuKCJBZGRJY29uczogVW5zdXBwb3J0ZWQgZGF0YSB0eXBlIGZvciBpY29uICciIC4uIGljb25OYW1lIC4uICInOiAiIC4uIHR5cGUoaWNvblZhbHVlKSkKCQllbmQKCWVuZAplbmQKCmZ1bmN0aW9uIEljb25Nb2R1bGUuU2V0",
"SWNvbnNUeXBlKGljb25UeXBlKQoJSWNvbk1vZHVsZS5JY29uc1R5cGUgPSBpY29uVHlwZQplbmQKCmZ1bmN0aW9uIEljb25Nb2R1bGUuSW5pdChOZXcsIEljb25UaGVtZVRhZykKCUljb25Nb2R1bGUuTmV3ID0gTmV3CglJY29uTW9kdWxlLkljb25UaGVtZVRhZyA9",
"IEljb25UaGVtZVRhZwoKCXJldHVybiBJY29uTW9kdWxlCmVuZAoKZnVuY3Rpb24gSWNvbk1vZHVsZS5JY29uKEljb24sIFR5cGUsIERlZmF1bHRGb3JtYXQpCglEZWZhdWx0Rm9ybWF0ID0gRGVmYXVsdEZvcm1hdCB+PSBmYWxzZQoJbG9jYWwgaWNvblR5cGUsIGlj",
"b25OYW1lID0gcGFyc2VJY29uU3RyaW5nKEljb24pCgoJbG9jYWwgdGFyZ2V0VHlwZSA9IGljb25UeXBlIG9yIFR5cGUgb3IgSWNvbk1vZHVsZS5JY29uc1R5cGUKCWxvY2FsIHRhcmdldE5hbWUgPSBpY29uTmFtZQoKCWxvY2FsIGljb25TZXQgPSBJY29uTW9kdWxl",
"Lkljb25zW3RhcmdldFR5cGVdCgoJaWYgaWNvblNldCBhbmQgaWNvblNldC5JY29ucyBhbmQgaWNvblNldC5JY29uc1t0YXJnZXROYW1lXSB0aGVuCgkJcmV0dXJuIHsKCQkJaWNvblNldC5TcHJpdGVzaGVldHNbdG9zdHJpbmcoaWNvblNldC5JY29uc1t0YXJnZXRO",
"YW1lXS5JbWFnZSldLAoJCQlpY29uU2V0Lkljb25zW3RhcmdldE5hbWVdLAoJCX0KCWVsc2VpZiBpY29uU2V0IGFuZCBpY29uU2V0W3RhcmdldE5hbWVdIGFuZCBzdHJpbmcuZmluZChpY29uU2V0W3RhcmdldE5hbWVdLCAicmJ4YXNzZXRpZDovLyIpIHRoZW4KCQly",
"ZXR1cm4gRGVmYXVsdEZvcm1hdAoJCQkJYW5kIHsKCQkJCQlpY29uU2V0W3RhcmdldE5hbWVdLAoJCQkJCXsgSW1hZ2VSZWN0U2l6ZSA9IFZlY3RvcjIubmV3KDAsIDApLCBJbWFnZVJlY3RQb3NpdGlvbiA9IFZlY3RvcjIubmV3KDAsIDApIH0sCgkJCQl9CgkJCW9y",
"IGljb25TZXRbdGFyZ2V0TmFtZV0KCWVuZAoJcmV0dXJuIG5pbAplbmQKCmZ1bmN0aW9uIEljb25Nb2R1bGUuR2V0SWNvbihJY29uLCBUeXBlKQoJcmV0dXJuIEljb25Nb2R1bGUuSWNvbihJY29uLCBUeXBlLCBmYWxzZSkKZW5kCgpmdW5jdGlvbiBJY29uTW9kdWxl",
"Lkljb24yKEljb24sIFR5cGUsIERlZmF1bHRGb3JtYXQpCglyZXR1cm4gSWNvbk1vZHVsZS5JY29uKEljb24sIFR5cGUsIHRydWUpCmVuZAoKZnVuY3Rpb24gSWNvbk1vZHVsZS5JbWFnZShJY29uQ29uZmlnKQoJbG9jYWwgSWNvbiA9IHsKCQlJY29uID0gSWNvbkNv",
"bmZpZy5JY29uIG9yIG5pbCwKCQlUeXBlID0gSWNvbkNvbmZpZy5UeXBlLAoJCUNvbG9ycyA9IEljb25Db25maWcuQ29sb3JzIG9yIHsgKEljb25Nb2R1bGUuSWNvblRoZW1lVGFnIG9yIENvbG9yMy5uZXcoMSwgMSwgMSkpLCBDb2xvcjMubmV3KDEsIDEsIDEpIH0s",
"CgkJU2l6ZSA9IEljb25Db25maWcuU2l6ZSBvciBVRGltMi5uZXcoMCwgMjQsIDAsIDI0KSwKCgkJSWNvbkZyYW1lID0gbmlsLAoJfQoKCWxvY2FsIENvbG9ycyA9IHt9CgoJZm9yIF8sIGNvbG9yIGluIG5leHQsIEljb24uQ29sb3JzIGRvCgkJQ29sb3JzW19dID0g",
"ewoJCQlUaGVtZVRhZyA9IHR5cGVvZihjb2xvcikgPT0gInN0cmluZyIgYW5kIGNvbG9yLAoJCQlDb2xvciA9IHR5cGVvZihjb2xvcikgPT0gIkNvbG9yMyIgYW5kIGNvbG9yLAoJCX0KCWVuZAoKCWxvY2FsIEljb25MYWJlbCA9IEljb25Nb2R1bGUuSWNvbjIoSWNv",
"bi5JY29uLCBJY29uLlR5cGUpCglsb2NhbCBpc3JieGFzc2V0aWQgPSB0eXBlb2YoSWNvbkxhYmVsKSA9PSAic3RyaW5nIiBhbmQgc3RyaW5nLmZpbmQoSWNvbkxhYmVsLCAicmJ4YXNzZXRpZDovLyIpCgoJaWYgSWNvbk1vZHVsZS5OZXcgdGhlbgoJCWxvY2FsIE5l",
"dyA9IEljb25Nb2R1bGUuTmV3CgoJCWxvY2FsIEljb25GcmFtZSA9IE5ldygiSW1hZ2VMYWJlbCIsIHsKCQkJU2l6ZSA9IEljb24uU2l6ZSwKCQkJQmFja2dyb3VuZFRyYW5zcGFyZW5jeSA9IDEsCgkJCUltYWdlQ29sb3IzID0gQ29sb3JzWzFdLkNvbG9yIG9yIG5p",
"bCwKCQkJVGhlbWVUYWcgPSBDb2xvcnNbMV0uVGhlbWVUYWcgYW5kIHsKCQkJCUltYWdlQ29sb3IzID0gQ29sb3JzWzFdLlRoZW1lVGFnLAoJCQl9LAoJCQlJbWFnZSA9IGlzcmJ4YXNzZXRpZCBhbmQgSWNvbkxhYmVsIG9yIEljb25MYWJlbFsxXSwKCQkJSW1hZ2VS",
"ZWN0U2l6ZSA9IGlzcmJ4YXNzZXRpZCBhbmQgbmlsIG9yIEljb25MYWJlbFsyXS5JbWFnZVJlY3RTaXplLAoJCQlJbWFnZVJlY3RPZmZzZXQgPSBpc3JieGFzc2V0aWQgYW5kIG5pbCBvciBJY29uTGFiZWxbMl0uSW1hZ2VSZWN0UG9zaXRpb24sCgkJfSkKCgkJaWYg",
"bm90IGlzcmJ4YXNzZXRpZCBhbmQgSWNvbkxhYmVsWzJdLlBhcnRzIHRoZW4KCQkJZm9yIF8sIHBhcnQgaW4gbmV4dCwgSWNvbkxhYmVsWzJdLlBhcnRzIGRvCgkJCQlsb2NhbCBJY29uUGFydExhYmVsID0gSWNvbk1vZHVsZS5JY29uKHBhcnQsIEljb24uVHlwZSkK",
"CgkJCQlsb2NhbCBJY29uUGFydCA9IE5ldygiSW1hZ2VMYWJlbCIsIHsKCQkJCQlTaXplID0gVURpbTIubmV3KDEsIDAsIDEsIDApLAoJCQkJCUJhY2tncm91bmRUcmFuc3BhcmVuY3kgPSAxLAoJCQkJCUltYWdlQ29sb3IzID0gQ29sb3JzWzEgKyBfXS5Db2xvciBv",
"ciBuaWwsCgkJCQkJVGhlbWVUYWcgPSBDb2xvcnNbMSArIF9dLlRoZW1lVGFnIGFuZCB7CgkJCQkJCUltYWdlQ29sb3IzID0gQ29sb3JzWzEgKyBfXS5UaGVtZVRhZywKCQkJCQl9LAoJCQkJCUltYWdlID0gSWNvblBhcnRMYWJlbFsxXSwKCQkJCQlJbWFnZVJlY3RT",
"aXplID0gSWNvblBhcnRMYWJlbFsyXS5JbWFnZVJlY3RTaXplLAoJCQkJCUltYWdlUmVjdE9mZnNldCA9IEljb25QYXJ0TGFiZWxbMl0uSW1hZ2VSZWN0UG9zaXRpb24sCgkJCQkJUGFyZW50ID0gSWNvbkZyYW1lLAoJCQkJfSkKCQkJZW5kCgkJZW5kCgoJCUljb24u",
"SWNvbkZyYW1lID0gSWNvbkZyYW1lCgllbHNlCgkJbG9jYWwgSWNvbkZyYW1lID0gSW5zdGFuY2UubmV3KCJJbWFnZUxhYmVsIikKCQlJY29uRnJhbWUuU2l6ZSA9IEljb24uU2l6ZQoJCUljb25GcmFtZS5CYWNrZ3JvdW5kVHJhbnNwYXJlbmN5ID0gMQoJCUljb25G",
"cmFtZS5JbWFnZUNvbG9yMyA9IENvbG9yc1sxXS5Db2xvcgoJCUljb25GcmFtZS5JbWFnZSA9IGlzcmJ4YXNzZXRpZCBhbmQgSWNvbkxhYmVsIG9yIEljb25MYWJlbFsxXQoJCUljb25GcmFtZS5JbWFnZVJlY3RTaXplID0gaXNyYnhhc3NldGlkIGFuZCBuaWwgb3Ig",
"SWNvbkxhYmVsWzJdLkltYWdlUmVjdFNpemUKCQlJY29uRnJhbWUuSW1hZ2VSZWN0T2Zmc2V0ID0gaXNyYnhhc3NldGlkIGFuZCBuaWwgb3IgSWNvbkxhYmVsWzJdLkltYWdlUmVjdFBvc2l0aW9uCgoJCWlmIG5vdCBpc3JieGFzc2V0aWQgYW5kIEljb25MYWJlbFsy",
"XS5QYXJ0cyB0aGVuCgkJCWZvciBfLCBwYXJ0IGluIG5leHQsIEljb25MYWJlbFsyXS5QYXJ0cyBkbwoJCQkJbG9jYWwgSWNvblBhcnRMYWJlbCA9IEljb25Nb2R1bGUuSWNvbihwYXJ0LCBJY29uLlR5cGUpCgoJCQkJbG9jYWwgSWNvblBhcnQgPSBJbnN0YW5jZS5O",
"ZXcoIkltYWdlTGFiZWwiKQoJCQkJSWNvblBhcnQuU2l6ZSA9IFVEaW0yLm5ldygxLCAwLCAxLCAwKQoJCQkJSWNvblBhcnQuQmFja2dyb3VuZFRyYW5zcGFyZW5jeSA9IDEKCQkJCUljb25QYXJ0LkltYWdlQ29sb3IzID0gQ29sb3JzWzEgKyBfXS5Db2xvcgoJCQkJ",
"SWNvblBhcnQuSW1hZ2UgPSBJY29uUGFydExhYmVsWzFdCgkJCQlJY29uUGFydC5JbWFnZVJlY3RTaXplID0gSWNvblBhcnRMYWJlbFsyXS5JbWFnZVJlY3RTaXplCgkJCQlJY29uUGFydC5JbWFnZVJlY3RPZmZzZXQgPSBJY29uUGFydExhYmVsWzJdLkltYWdlUmVj",
"dFBvc2l0aW9uCgkJCQlJY29uUGFydC5QYXJlbnQgPSBJY29uRnJhbWUKCQkJZW5kCgkJZW5kCgoJCUljb24uSWNvbkZyYW1lID0gSWNvbkZyYW1lCgllbmQKCglyZXR1cm4gSWNvbgplbmQKCnJldHVybiBJY29uTW9kdWxlCgpdPT09PT1dCgotLVtbCiAgICAgXyAg",
"ICAgIF9fXyAgICAgICAgIF9fX18gIF9fX19fXwogICAgfCB8IC98IC8gKF8pX18gIF9fXy8gLyAvIC8gLyAgXy8KICAgIHwgfC8gfC8gLyAvIF8gXC8gXyAgLyAvXy8gLy8gLyAgCiAgICB8X18vfF9fL18vXy8vXy9cXyxfL1xfX19fL19fXy8KICAgIAp2MS42LjYy",
"fDIwMjUtMTItMDl855So5LqO6ISa5pys55qEUm9ibG94IFVJ5bqT6KaB5p+l55yL5rqQ5Luj56CB77yM6K+35Y+C6ZiF5a6Y5pa5R2l0SHVi5a2Y5YKo5bqT5LiK55qE4oCcIFNSQy/igJ3mlofku7blpLnjgILkvZzogIU6Rm9vdGFnZVN1c++8iOW9seeJh++8jC5m",
"dGdz77yMb2Z0Z3PvvIlHaXRodWLvvJpodHRwc++8mi8vZ2l0aHViLmNvbS9Gb290YWdlc3VzL1dpbmRVSS7kuI3lkozosJDvvJpodHRwc++8mi8vZGlzY29yZC5nZy9mdGdzLWRldmVsb3BtZW50LWh1Yi0xMzAwNjkyNTUyMDA1MTg5NjMyLuiuuOWPr+ivge+8mum6",
"u+ecgeeQhuW3peWtpumZogoKXV0KCmxvY2FsIGEgYT17Y2FjaGU9e30sIGxvYWQ9ZnVuY3Rpb24oYilpZiBub3QgYS5jYWNoZVtiXXRoZW4gYS5jYWNoZVtiXT17Yz1hW2JdKCl9ZW5kIHJldHVybiBhLmNhY2hlW2JdLmMgZW5kfWRvIGZ1bmN0aW9uIGEuYSgpcmV0",
"dXJuewoKClByaW1hcnk9Q29sb3IzLmZyb21IZXgiIzAwOTFGRiIsCgpXaGl0ZT1Db2xvcjMubmV3KDEsMSwxKSwKQmxhY2s9Q29sb3IzLm5ldygwLDAsMCksCgpEaWFsb2c9IkFjY2VudCIsCgpCYWNrZ3JvdW5kPSJBY2NlbnQiLApCYWNrZ3JvdW5kVHJhbnNwYXJl",
"bmN5PTAsCkhvdmVyPSJUZXh0IiwKCldpbmRvd0JhY2tncm91bmQ9IkJhY2tncm91bmQiLAoKV2luZG93U2hhZG93PSJCbGFjayIsCgoKV2luZG93VG9wYmFyVGl0bGU9IlRleHQiLApXaW5kb3dUb3BiYXJBdXRob3I9IlRleHQiLApXaW5kb3dUb3BiYXJJY29uPSJJ",
"Y29uIiwKV2luZG93VG9wYmFyQnV0dG9uSWNvbj0iSWNvbiIsCgpUYWJCYWNrZ3JvdW5kPSJIb3ZlciIsClRhYlRpdGxlPSJUZXh0IiwKVGFiSWNvbj0iSWNvbiIsCgpFbGVtZW50QmFja2dyb3VuZD0iVGV4dCIsCkVsZW1lbnRUaXRsZT0iVGV4dCIsCkVsZW1lbnRE",
"ZXNjPSJUZXh0IiwKRWxlbWVudEljb249Ikljb24iLAoKUG9wdXBCYWNrZ3JvdW5kPSJCYWNrZ3JvdW5kIiwKUG9wdXBCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PSJCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5IiwKUG9wdXBUaXRsZT0iVGV4dCIsClBvcHVwQ29udGVudD0i",
"VGV4dCIsClBvcHVwSWNvbj0iSWNvbiIsCgpEaWFsb2dCYWNrZ3JvdW5kPSJCYWNrZ3JvdW5kIiwKRGlhbG9nQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0iQmFja2dyb3VuZFRyYW5zcGFyZW5jeSIsCkRpYWxvZ1RpdGxlPSJUZXh0IiwKRGlhbG9nQ29udGVudD0iVGV4",
"dCIsCkRpYWxvZ0ljb249Ikljb24iLAoKVG9nZ2xlPSJCdXR0b24iLApUb2dnbGVCYXI9IldoaXRlIiwKCkNoZWNrYm94PSJQcmltYXJ5IiwKQ2hlY2tib3hJY29uPSJXaGl0ZSIsCgpTbGlkZXI9IlByaW1hcnkiLApTbGlkZXJUaHVtYj0iV2hpdGUiLApTbGlkZXJJ",
"Y29uRnJvbT1Db2xvcjMuZnJvbUhleCIjOTA4Rjk1IiwKU2xpZGVySWNvblRvPUNvbG9yMy5mcm9tSGV4IiM5MDhGOTUiLAoKVG9vbHRpcD1Db2xvcjMuZnJvbUhleCI0QzRDNEMiLApUb29sdGlwVGV4dD0iV2hpdGUiLApUb29sdGlwU2Vjb25kYXJ5PSJQcmltYXJ5",
"IiwKVG9vbHRpcFNlY29uZGFyeVRleHQ9IldoaXRlIiwKfWVuZCBmdW5jdGlvbiBhLmIoKQoKbG9jYWwgYj0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYilyZXR1cm4gYiBlbmQpCgpsb2NhbCBkPWIoZ2FtZTpHZXRTZXJ2aWNlIlJ1blNl",
"cnZpY2UiKQpsb2NhbCBlPWIoZ2FtZTpHZXRTZXJ2aWNlIlVzZXJJbnB1dFNlcnZpY2UiKQpsb2NhbCBmPWIoZ2FtZTpHZXRTZXJ2aWNlIlR3ZWVuU2VydmljZSIpCmxvY2FsIGc9YihnYW1lOkdldFNlcnZpY2UiTG9jYWxpemF0aW9uU2VydmljZSIpCmxvY2FsIGg9",
"YihnYW1lOkdldFNlcnZpY2UiSHR0cFNlcnZpY2UiKWxvY2FsIGk9CgpkLkhlYXJ0YmVhdAoKbG9jYWwgaj0iaHR0cHM6Ly9yYXcuZ2l0aHVidXNlcmNvbnRlbnQuY29tL0Zvb3RhZ2VzdXMvSWNvbnMvbWFpbi9NYWluLXYyLmx1YSIKCi0tIOemu+e6v+S8mOWFiO+8",
"muWGhee9ruWbvuagh+W6k++8jEdpdEh1YiDmiZPkuI3lvIDkuZ/og73mraPluLjmmL7npLrlm77moIcKbG9jYWwgX19pY29uU3JjID0gX19FTUJFRF9JQ09OUwpsb2NhbCBfX2ljb25GbiA9IHR5cGUoX19pY29uU3JjKSA9PSAic3RyaW5nIiBhbmQgbG9hZHN0cmlu",
"ZyhfX2ljb25TcmMpIG9yIG5pbAppZiB0eXBlKF9faWNvbkZuKSB+PSAiZnVuY3Rpb24iIHRoZW4KCWVycm9yKCLlhoXnva7lm77moIflupPkuI3lj6/nlKgiKQplbmQKbG9jYWwgbD1fX2ljb25GbigpCmwuU2V0SWNvbnNUeXBlImx1Y2lkZSIKCmxvY2FsIG0KCmxv",
"Y2FsIHA9ewpGb250PSJyYnhhc3NldGlkOi8vMTIxODczNjUzNjQiLApMb2NhbGl6YXRpb249bmlsLApDYW5EcmFnZ2FibGU9dHJ1ZSwKVGhlbWU9bmlsLApUaGVtZXM9bmlsLApJY29ucz1sLApTaWduYWxzPXt9LApPYmplY3RzPXt9LApMb2NhbGl6YXRpb25PYmpl",
"Y3RzPXt9LApGb250T2JqZWN0cz17fSwKTGFuZ3VhZ2U9c3RyaW5nLm1hdGNoKGcuU3lzdGVtTG9jYWxlSWQsIl5bYS16XSsiKSwKUmVxdWVzdD1odHRwX3JlcXVlc3Qgb3Ioc3luIGFuZCBzeW4ucmVxdWVzdClvciByZXF1ZXN0LApEZWZhdWx0UHJvcGVydGllcz17",
"ClNjcmVlbkd1aT17ClJlc2V0T25TcGF3bj1mYWxzZSwKWkluZGV4QmVoYXZpb3I9IlNpYmxpbmciLAp9LApDYW52YXNHcm91cD17CkJvcmRlclNpemVQaXhlbD0wLApCYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5uZXcoMSwxLDEpLAp9LApGcmFtZT17CkJvcmRlclNp",
"emVQaXhlbD0wLApCYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5uZXcoMSwxLDEpLAp9LApUZXh0TGFiZWw9ewpCYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5uZXcoMSwxLDEpLApCb3JkZXJTaXplUGl4ZWw9MCwKVGV4dD0iIiwKUmljaFRleHQ9dHJ1ZSwKVGV4dENvbG9y",
"Mz1Db2xvcjMubmV3KDEsMSwxKSwKVGV4dFNpemU9MTQsCn0sVGV4dEJ1dHRvbj17CkJhY2tncm91bmRDb2xvcjM9Q29sb3IzLm5ldygxLDEsMSksCkJvcmRlclNpemVQaXhlbD0wLApUZXh0PSIiLApBdXRvQnV0dG9uQ29sb3I9ZmFsc2UsClRleHRDb2xvcjM9Q29s",
"b3IzLm5ldygxLDEsMSksClRleHRTaXplPTE0LAp9LApUZXh0Qm94PXsKQmFja2dyb3VuZENvbG9yMz1Db2xvcjMubmV3KDEsMSwxKSwKQm9yZGVyQ29sb3IzPUNvbG9yMy5uZXcoMCwwLDApLApDbGVhclRleHRPbkZvY3VzPWZhbHNlLApUZXh0PSIiLApUZXh0Q29s",
"b3IzPUNvbG9yMy5uZXcoMCwwLDApLApUZXh0U2l6ZT0xNCwKfSwKSW1hZ2VMYWJlbD17CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQmFja2dyb3VuZENvbG9yMz1Db2xvcjMubmV3KDEsMSwxKSwKQm9yZGVyU2l6ZVBpeGVsPTAsCn0sCkltYWdlQnV0dG9uPXsK",
"QmFja2dyb3VuZENvbG9yMz1Db2xvcjMubmV3KDEsMSwxKSwKQm9yZGVyU2l6ZVBpeGVsPTAsCkF1dG9CdXR0b25Db2xvcj1mYWxzZSwKfSwKVUlMaXN0TGF5b3V0PXsKU29ydE9yZGVyPSJMYXlvdXRPcmRlciIsCn0sClNjcm9sbGluZ0ZyYW1lPXsKU2Nyb2xsQmFy",
"SW1hZ2VUcmFuc3BhcmVuY3k9MSwKQm9yZGVyU2l6ZVBpeGVsPTAsCn0sClZpZGVvRnJhbWU9ewpCb3JkZXJTaXplUGl4ZWw9MCwKfQp9LApDb2xvcnM9ewpSZWQ9IiNlNTM5MzUiLApPcmFuZ2U9IiNmNTdjMDAiLApHcmVlbj0iIzQzYTA0NyIsCkJsdWU9IiMwMzli",
"ZTUiLApXaGl0ZT0iI2ZmZmZmZiIsCkdyZXk9IiM0ODQ4NDgiLAp9LApUaGVtZUZhbGxiYWNrcz1hLmxvYWQnYScsClNoYXBlcz17ClNxdWFyZT0icmJ4YXNzZXRpZDovLzgyOTA5NjQ2MDUxNjUyIiwKWyJTcXVhcmUtT3V0bGluZSJdPSJyYnhhc3NldGlkOi8vNzI5",
"NDYyMTE4NTE5NDgiLAoKU3F1aXJjbGU9InJieGFzc2V0aWQ6Ly84MDk5OTY2MjkwMDU5NSIsClNxdWlyY2xlT3V0bGluZT0icmJ4YXNzZXRpZDovLzExNzc4ODM0OTA0OTk0NyIsClsiU3F1aXJjbGUtT3V0bGluZSJdPSJyYnhhc3NldGlkOi8vMTE3ODE3NDA4NTM0",
"MTk4IiwKClNxdWlyY2xlT3V0bGluZTI9InJieGFzc2V0aWQ6Ly8xMTc4MTc0MDg1MzQxOTgiLAoKWyJTaGFkb3ctc20iXT0icmJ4YXNzZXRpZDovLzg0ODI1OTgyOTQ2ODQ0IiwKClsiU3F1aXJjbGUtVEwtVFIiXT0icmJ4YXNzZXRpZDovLzczNTY5MTU2Mjc2MjM2",
"IiwKWyJTcXVpcmNsZS1CTC1CUiJdPSJyYnhhc3NldGlkOi8vOTM4NTM4NDI5MTIyNjQiLApbIlNxdWlyY2xlLVRMLVRSLU91dGxpbmUiXT0icmJ4YXNzZXRpZDovLzEzNjcwMjg3MDA3NTU2MyIsClsiU3F1aXJjbGUtQkwtQlItT3V0bGluZSJdPSJyYnhhc3NldGlk",
"Oi8vNzUwMzU4NDc3MDY1NjQiLAp9Cn0KCmZ1bmN0aW9uIHAuSW5pdChyKQptPXIKZW5kCgpmdW5jdGlvbiBwLkFkZFNpZ25hbChyLHUpCmxvY2FsIHY9cjpDb25uZWN0KHUpCnRhYmxlLmluc2VydChwLlNpZ25hbHMsdikKcmV0dXJuIHYKZW5kCgpmdW5jdGlvbiBw",
"LkRpc2Nvbm5lY3RBbGwoKQpmb3Igcix1IGluIG5leHQscC5TaWduYWxzIGRvCmxvY2FsIHY9dGFibGUucmVtb3ZlKHAuU2lnbmFscyxyKQp2OkRpc2Nvbm5lY3QoKQplbmQKZW5kCgpmdW5jdGlvbiBwLlNhZmVDYWxsYmFjayhyLC4uLikKaWYgbm90IHIgdGhlbgpy",
"ZXR1cm4KZW5kCgpsb2NhbCB1LHY9cGNhbGwociwuLi4pCmlmIG5vdCB1IHRoZW4KaWYgbSBhbmQgbS5XaW5kb3cgYW5kIG0uV2luZG93LkRlYnVnIHRoZW4gbG9jYWwKeCwgej12OmZpbmQiOiVkKzogIgoKd2FybigiWyBXaW5kVUk6IERFQlVHIE1vZGUgXSAiLi52",
"KQoKcmV0dXJuIG06Tm90aWZ5ewpUaXRsZT0iREVCVUcgTW9kZTogRXJyb3IiLApDb250ZW50PW5vdCB6IGFuZCB2IG9yIHY6c3ViKHorMSksCkR1cmF0aW9uPTgsCn0KZW5kCmVuZAplbmQKCmZ1bmN0aW9uIHAuR3JhZGllbnQocix1KQppZiBtIGFuZCBtLkdyYWRp",
"ZW50IHRoZW4KcmV0dXJuIG06R3JhZGllbnQocix1KQplbmQKCmxvY2FsIHY9e30KbG9jYWwgeD17fQoKZm9yIHosQSBpbiBuZXh0LHIgZG8KbG9jYWwgQj10b251bWJlcih6KQppZiBCIHRoZW4KQj1tYXRoLmNsYW1wKEIvMTAwLDAsMSkKdGFibGUuaW5zZXJ0KHYs",
"Q29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldyhCLEEuQ29sb3IpKQp0YWJsZS5pbnNlcnQoeCxOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldyhCLEEuVHJhbnNwYXJlbmN5IG9yIDApKQplbmQKZW5kCgp0YWJsZS5zb3J0KHYsZnVuY3Rpb24oQixDKXJldHVybiBCLlRp",
"bWU8Qy5UaW1lIGVuZCkKdGFibGUuc29ydCh4LGZ1bmN0aW9uKEIsQylyZXR1cm4gQi5UaW1lPEMuVGltZSBlbmQpCgppZiN2PDIgdGhlbgplcnJvciJDb2xvclNlcXVlbmNlIHJlcXVpcmVzIGF0IGxlYXN0IDIga2V5cG9pbnRzIgplbmQKCmxvY2FsIEI9ewpDb2xv",
"cj1Db2xvclNlcXVlbmNlLm5ldyh2KSwKVHJhbnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ldyh4KSwKfQoKaWYgdSB0aGVuCmZvciBDLEYgaW4gcGFpcnModSlkbwpCW0NdPUYKZW5kCmVuZAoKcmV0dXJuIEIKZW5kCgpmdW5jdGlvbiBwLlNldFRoZW1lKHIpCnAu",
"VGhlbWU9cgpwLlVwZGF0ZVRoZW1lKG5pbCxmYWxzZSkKZW5kCgpmdW5jdGlvbiBwLkFkZEZvbnRPYmplY3QocikKdGFibGUuaW5zZXJ0KHAuRm9udE9iamVjdHMscikKcC5VcGRhdGVGb250KHAuRm9udCkKZW5kCgpmdW5jdGlvbiBwLlVwZGF0ZUZvbnQocikKcC5G",
"b250PXIKZm9yIHUsdiBpbiBuZXh0LHAuRm9udE9iamVjdHMgZG8Kdi5Gb250RmFjZT1Gb250Lm5ldyhyLHYuRm9udEZhY2UuV2VpZ2h0LHYuRm9udEZhY2UuU3R5bGUpCmVuZAplbmQKCmZ1bmN0aW9uIHAuR2V0VGhlbWVQcm9wZXJ0eShyLHUpCmxvY2FsIGZ1bmN0",
"aW9uIGdldFZhbHVlKHYseCkKbG9jYWwgej14W3ZdCgppZiB6PT1uaWwgdGhlbiByZXR1cm4gbmlsIGVuZAoKaWYgdHlwZW9mKHopPT0ic3RyaW5nImFuZCBzdHJpbmcuc3ViKHosMSwxKT09IiMidGhlbgpyZXR1cm4gQ29sb3IzLmZyb21IZXgoeikKZW5kCgppZiB0",
"eXBlb2Yoeik9PSJDb2xvcjMidGhlbgpyZXR1cm4gegplbmQKCmlmIHR5cGVvZih6KT09Im51bWJlciJ0aGVuCnJldHVybiB6CmVuZAoKaWYgdHlwZW9mKHopPT0idGFibGUiYW5kIHouQ29sb3IgYW5kIHouVHJhbnNwYXJlbmN5IHRoZW4KcmV0dXJuIHoKZW5kCgpp",
"ZiB0eXBlb2Yoeik9PSJmdW5jdGlvbiJ0aGVuCnJldHVybiB6KCkKZW5kCgpyZXR1cm4gegplbmQKCmxvY2FsIHY9Z2V0VmFsdWUocix1KQppZiB2fj1uaWwgdGhlbgppZiB0eXBlb2Yodik9PSJzdHJpbmciYW5kIHN0cmluZy5zdWIodiwxLDEpfj0iIyJ0aGVuCmxv",
"Y2FsIHg9cC5HZXRUaGVtZVByb3BlcnR5KHYsdSkKaWYgeH49bmlsIHRoZW4KcmV0dXJuIHgKZW5kCmVsc2UKcmV0dXJuIHYKZW5kCmVuZAoKbG9jYWwgeD1wLlRoZW1lRmFsbGJhY2tzW3JdCmlmIHh+PW5pbCB0aGVuCmlmIHR5cGVvZih4KT09InN0cmluZyJhbmQg",
"c3RyaW5nLnN1Yih4LDEsMSl+PSIjInRoZW4KcmV0dXJuIHAuR2V0VGhlbWVQcm9wZXJ0eSh4LHUpCmVsc2UKcmV0dXJuIGdldFZhbHVlKHIse1tyXT14fSkKZW5kCmVuZAoKdj1nZXRWYWx1ZShyLHAuVGhlbWVzLkRhcmspCmlmIHZ+PW5pbCB0aGVuCmlmIHR5cGVv",
"Zih2KT09InN0cmluZyJhbmQgc3RyaW5nLnN1Yih2LDEsMSl+PSIjInRoZW4KbG9jYWwgej1wLkdldFRoZW1lUHJvcGVydHkodixwLlRoZW1lcy5EYXJrKQppZiB6fj1uaWwgdGhlbgpyZXR1cm4gegplbmQKZWxzZQpyZXR1cm4gdgplbmQKZW5kCgppZiB4fj1uaWwg",
"dGhlbgppZiB0eXBlb2YoeCk9PSJzdHJpbmciYW5kIHN0cmluZy5zdWIoeCwxLDEpfj0iIyJ0aGVuCnJldHVybiBwLkdldFRoZW1lUHJvcGVydHkoeCxwLlRoZW1lcy5EYXJrKQplbHNlCnJldHVybiBnZXRWYWx1ZShyLHtbcl09eH0pCmVuZAplbmQKCnJldHVybiBu",
"aWwKZW5kCgpmdW5jdGlvbiBwLkFkZFRoZW1lT2JqZWN0KHIsdSkKcC5PYmplY3RzW3JdPXtPYmplY3Q9cixQcm9wZXJ0aWVzPXV9CnAuVXBkYXRlVGhlbWUocixmYWxzZSkKcmV0dXJuIHIKZW5kCgpmdW5jdGlvbiBwLkFkZExhbmdPYmplY3QocikKbG9jYWwgdT1w",
"LkxvY2FsaXphdGlvbk9iamVjdHNbcl0KbG9jYWwgdj11Lk9iamVjdApsb2NhbCB4PWN1cnJlbnRPYmpUcmFuc2xhdGlvbklkCnAuVXBkYXRlTGFuZyh2LHgpCnJldHVybiB2CmVuZAoKZnVuY3Rpb24gcC5VcGRhdGVUaGVtZShyLHUpCmxvY2FsIGZ1bmN0aW9uIEFw",
"cGx5VGhlbWUodikKZm9yIHgseiBpbiBwYWlycyh2LlByb3BlcnRpZXMgb3J7fSlkbwpsb2NhbCBBPXAuR2V0VGhlbWVQcm9wZXJ0eSh6LHAuVGhlbWUpCmlmIEF+PW5pbCB0aGVuCmlmIHR5cGVvZihBKT09IkNvbG9yMyJ0aGVuCmxvY2FsIEI9di5PYmplY3Q6Rmlu",
"ZEZpcnN0Q2hpbGQiV2luZFVJR3JhZGllbnQiCmlmIEIgdGhlbgpCOkRlc3Ryb3koKQplbmQKCmlmIG5vdCB1IHRoZW4Kdi5PYmplY3RbeF09QQplbHNlCnAuVHdlZW4odi5PYmplY3QsMC4wOCx7W3hdPUF9KTpQbGF5KCkKZW5kCmVsc2VpZiB0eXBlb2YoQSk9PSJ0",
"YWJsZSJhbmQgQS5Db2xvciBhbmQgQS5UcmFuc3BhcmVuY3kgdGhlbgp2Lk9iamVjdFt4XT1Db2xvcjMubmV3KDEsMSwxKQoKbG9jYWwgQj12Lk9iamVjdDpGaW5kRmlyc3RDaGlsZCJXaW5kVUlHcmFkaWVudCIKaWYgbm90IEIgdGhlbgpCPUluc3RhbmNlLm5ldyJV",
"SUdyYWRpZW50IgpCLk5hbWU9IldpbmRVSUdyYWRpZW50IgpCLlBhcmVudD12Lk9iamVjdAplbmQKCkIuQ29sb3I9QS5Db2xvcgpCLlRyYW5zcGFyZW5jeT1BLlRyYW5zcGFyZW5jeQoKZm9yIEMsRiBpbiBwYWlycyhBKWRvCmlmIEN+PSJDb2xvciJhbmQgQ349IlRy",
"YW5zcGFyZW5jeSJhbmQgQltDXX49bmlsIHRoZW4KQltDXT1GCmVuZAplbmQKZWxzZWlmIHR5cGVvZihBKT09Im51bWJlciJ0aGVuCmlmIG5vdCB1IHRoZW4Kdi5PYmplY3RbeF09QQplbHNlCnAuVHdlZW4odi5PYmplY3QsMC4wOCx7W3hdPUF9KTpQbGF5KCkKZW5k",
"CmVuZAplbHNlCgpsb2NhbCBCPXYuT2JqZWN0OkZpbmRGaXJzdENoaWxkIldpbmRVSUdyYWRpZW50IgppZiBCIHRoZW4KQjpEZXN0cm95KCkKZW5kCmVuZAplbmQKZW5kCgppZiByIHRoZW4KbG9jYWwgdj1wLk9iamVjdHNbcl0KaWYgdiB0aGVuCkFwcGx5VGhlbWUo",
"dikKZW5kCmVsc2UKZm9yIHYseCBpbiBwYWlycyhwLk9iamVjdHMpZG8KQXBwbHlUaGVtZSh4KQplbmQKZW5kCmVuZAoKZnVuY3Rpb24gcC5TZXRMYW5nRm9yT2JqZWN0KHIpCmlmIHAuTG9jYWxpemF0aW9uIGFuZCBwLkxvY2FsaXphdGlvbi5FbmFibGVkIHRoZW4K",
"bG9jYWwgdT1wLkxvY2FsaXphdGlvbk9iamVjdHNbcl0KaWYgbm90IHUgdGhlbiByZXR1cm4gZW5kCgpsb2NhbCB2PXUuT2JqZWN0CmxvY2FsIHg9dS5UcmFuc2xhdGlvbklkCgpsb2NhbCB6PXAuTG9jYWxpemF0aW9uLlRyYW5zbGF0aW9uc1twLkxhbmd1YWdlXQpp",
"ZiB6IGFuZCB6W3hddGhlbgp2LlRleHQ9elt4XQplbHNlCmxvY2FsIEE9cC5Mb2NhbGl6YXRpb24gYW5kIHAuTG9jYWxpemF0aW9uLlRyYW5zbGF0aW9ucyBhbmQgcC5Mb2NhbGl6YXRpb24uVHJhbnNsYXRpb25zLmVuIG9yIG5pbAppZiBBIGFuZCBBW3hddGhlbgp2",
"LlRleHQ9QVt4XQplbHNlCnYuVGV4dD0iWyIuLnguLiJdIgplbmQKZW5kCmVuZAplbmQKCmZ1bmN0aW9uIHAuQ2hhbmdlVHJhbnNsYXRpb25LZXkocix1LHYpCmlmIHAuTG9jYWxpemF0aW9uIGFuZCBwLkxvY2FsaXphdGlvbi5FbmFibGVkIHRoZW4KbG9jYWwgeD1z",
"dHJpbmcubWF0Y2godiwiXiIuLnAuTG9jYWxpemF0aW9uLlByZWZpeC4uIiguKykiKQppZiB4IHRoZW4KZm9yIHosQSBpbiBpcGFpcnMocC5Mb2NhbGl6YXRpb25PYmplY3RzKWRvCmlmIEEuT2JqZWN0PT11IHRoZW4KQS5UcmFuc2xhdGlvbklkPXgKcC5TZXRMYW5n",
"Rm9yT2JqZWN0KHopCnJldHVybgplbmQKZW5kCgp0YWJsZS5pbnNlcnQocC5Mb2NhbGl6YXRpb25PYmplY3RzLHsKVHJhbnNsYXRpb25JZD14LApPYmplY3Q9dQp9KQpwLlNldExhbmdGb3JPYmplY3QoI3AuTG9jYWxpemF0aW9uT2JqZWN0cykKZW5kCmVuZAplbmQK",
"CmZ1bmN0aW9uIHAuVXBkYXRlTGFuZyhyKQppZiByIHRoZW4KcC5MYW5ndWFnZT1yCmVuZAoKZm9yIHU9MSwjcC5Mb2NhbGl6YXRpb25PYmplY3RzIGRvCmxvY2FsIHY9cC5Mb2NhbGl6YXRpb25PYmplY3RzW3VdCmlmIHYuT2JqZWN0IGFuZCB2Lk9iamVjdC5QYXJl",
"bnR+PW5pbCB0aGVuCnAuU2V0TGFuZ0Zvck9iamVjdCh1KQplbHNlCnAuTG9jYWxpemF0aW9uT2JqZWN0c1t1XT1uaWwKZW5kCmVuZAplbmQKCmZ1bmN0aW9uIHAuU2V0TGFuZ3VhZ2UocikKcC5MYW5ndWFnZT1yCnAuVXBkYXRlTGFuZygpCmVuZAoKZnVuY3Rpb24g",
"cC5JY29uKHIsdSkKcmV0dXJuIGwuSWNvbjIocixuaWwsdX49ZmFsc2UpCmVuZAoKZnVuY3Rpb24gcC5BZGRJY29ucyhyLHUpCnJldHVybiBsLkFkZEljb25zKHIsdSkKZW5kCgpmdW5jdGlvbiBwLk5ldyhyLHUsdikKbG9jYWwgeD1JbnN0YW5jZS5uZXcocikKCmZv",
"ciB6LEEgaW4gbmV4dCxwLkRlZmF1bHRQcm9wZXJ0aWVzW3Jdb3J7fWRvCnhbel09QQplbmQKCmZvciBCLEMgaW4gbmV4dCx1IG9ye31kbwppZiBCfj0iVGhlbWVUYWcidGhlbgp4W0JdPUMKZW5kCmlmIHAuTG9jYWxpemF0aW9uIGFuZCBwLkxvY2FsaXphdGlvbi5F",
"bmFibGVkIGFuZCBCPT0iVGV4dCJ0aGVuCmxvY2FsIEY9c3RyaW5nLm1hdGNoKEMsIl4iLi5wLkxvY2FsaXphdGlvbi5QcmVmaXguLiIoLispIikKaWYgRiB0aGVuCmxvY2FsIEc9I3AuTG9jYWxpemF0aW9uT2JqZWN0cysxCnAuTG9jYWxpemF0aW9uT2JqZWN0c1tH",
"XT17VHJhbnNsYXRpb25JZD1GLE9iamVjdD14fQoKcC5TZXRMYW5nRm9yT2JqZWN0KEcpCmVuZAplbmQKZW5kCgpmb3IgRixHIGluIG5leHQsdiBvcnt9ZG8KRy5QYXJlbnQ9eAplbmQKCmlmIHUgYW5kIHUuVGhlbWVUYWcgdGhlbgpwLkFkZFRoZW1lT2JqZWN0KHgs",
"dS5UaGVtZVRhZykKZW5kCmlmIHUgYW5kIHUuRm9udEZhY2UgdGhlbgpwLkFkZEZvbnRPYmplY3QoeCkKZW5kCnJldHVybiB4CmVuZAoKZnVuY3Rpb24gcC5Ud2VlbihyLHUsdiwuLi4pCnJldHVybiBmOkNyZWF0ZShyLFR3ZWVuSW5mby5uZXcodSwuLi4pLHYpCmVu",
"ZAoKZnVuY3Rpb24gcC5OZXdSb3VuZEZyYW1lKHIsdSx2LHgsQixDKQpsb2NhbCBmdW5jdGlvbiBnZXRJbWFnZUZvclR5cGUoRikKcmV0dXJuIHAuU2hhcGVzW0ZdCmVuZAoKbG9jYWwgZnVuY3Rpb24gZ2V0U2xpY2VDZW50ZXJGb3JUeXBlKEYpCnJldHVybiBGfj0i",
"U2hhZG93LXNtImFuZCBSZWN0Lm5ldygyNTYKLDI1NgosMjU2CiwyNTYKCilvciBSZWN0Lm5ldyg1MTIsNTEyLDUxMiw1MTIpCmVuZAoKbG9jYWwgRj1wLk5ldyhCIGFuZCJJbWFnZUJ1dHRvbiJvciJJbWFnZUxhYmVsIix7CkltYWdlPWdldEltYWdlRm9yVHlwZSh1",
"KSwKU2NhbGVUeXBlPSJTbGljZSIsClNsaWNlQ2VudGVyPWdldFNsaWNlQ2VudGVyRm9yVHlwZSh1KSwKU2xpY2VTY2FsZT0xLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRoZW1lVGFnPXYuVGhlbWVUYWcgYW5kIHYuVGhlbWVUYWcKfSx4KQoKZm9yIEcsSCBp",
"biBwYWlycyh2IG9ye30pZG8KaWYgR349IlRoZW1lVGFnInRoZW4KRltHXT1ICmVuZAplbmQKCmxvY2FsIGZ1bmN0aW9uIFVwZGF0ZVNsaWNlU2NhbGUoSikKbG9jYWwgTD11fj0iU2hhZG93LXNtImFuZChKLygyNTYpKW9yKEovNTEyKQpGLlNsaWNlU2NhbGU9bWF0",
"aC5tYXgoTCwwLjAwMDEpCmVuZAoKbG9jYWwgSj17fQoKZnVuY3Rpb24gSi5TZXRSYWRpdXMoTCxNKQpVcGRhdGVTbGljZVNjYWxlKE0pCmVuZAoKZnVuY3Rpb24gSi5TZXRUeXBlKEwsTSkKdT1NCkYuSW1hZ2U9Z2V0SW1hZ2VGb3JUeXBlKE0pCkYuU2xpY2VDZW50",
"ZXI9Z2V0U2xpY2VDZW50ZXJGb3JUeXBlKE0pClVwZGF0ZVNsaWNlU2NhbGUocikKZW5kCgpmdW5jdGlvbiBKLlVwZGF0ZVNoYXBlKEwsTSxOKQppZiBOIHRoZW4KdT1OCkYuSW1hZ2U9Z2V0SW1hZ2VGb3JUeXBlKE4pCkYuU2xpY2VDZW50ZXI9Z2V0U2xpY2VDZW50",
"ZXJGb3JUeXBlKE4pCmVuZAppZiBNIHRoZW4Kcj1NCmVuZApVcGRhdGVTbGljZVNjYWxlKHIpCmVuZAoKZnVuY3Rpb24gSi5HZXRSYWRpdXMoTCkKcmV0dXJuIHIKZW5kCgpmdW5jdGlvbiBKLkdldFR5cGUoTCkKcmV0dXJuIHUKZW5kCgpVcGRhdGVTbGljZVNjYWxl",
"KHIpCgpyZXR1cm4gRixDIGFuZCBKIG9yIG5pbAplbmQKCmxvY2FsIHI9cC5OZXcgbG9jYWwgdT0KcC5Ud2VlbgoKZnVuY3Rpb24gcC5TZXREcmFnZ2FibGUodikKcC5DYW5EcmFnZ2FibGU9dgplbmQKCgoKZnVuY3Rpb24gcC5EcmFnKHYseCxCKQpsb2NhbCBDCmxv",
"Y2FsIEYsRyxICmxvY2FsIEo9ewpDYW5EcmFnZ2FibGU9dHJ1ZQp9CgppZiBub3QgeCBvciB0eXBlb2YoeCl+PSJ0YWJsZSJ0aGVuCng9e3Z9CmVuZAoKbG9jYWwgZnVuY3Rpb24gdXBkYXRlKEwpCmlmIG5vdCBGIG9yIG5vdCBKLkNhbkRyYWdnYWJsZSB0aGVuIHJl",
"dHVybiBlbmQKCmxvY2FsIE09TC5Qb3NpdGlvbi1HCnAuVHdlZW4odiwwLjAyLHtQb3NpdGlvbj1VRGltMi5uZXcoCkguWC5TY2FsZSxILlguT2Zmc2V0K00uWCwKSC5ZLlNjYWxlLEguWS5PZmZzZXQrTS5ZCil9KTpQbGF5KCkKZW5kCgpmb3IgTCxNIGluIHBhaXJz",
"KHgpZG8KTS5JbnB1dEJlZ2FuOkNvbm5lY3QoZnVuY3Rpb24oTikKaWYoTi5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuTW91c2VCdXR0b24xIG9yIE4uVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoKWFuZCBKLkNhbkRyYWdn",
"YWJsZSB0aGVuCmlmIEM9PW5pbCB0aGVuCkM9TQpGPXRydWUKRz1OLlBvc2l0aW9uCkg9di5Qb3NpdGlvbgoKaWYgQiBhbmQgdHlwZW9mKEIpPT0iZnVuY3Rpb24idGhlbgpCKHRydWUsQykKZW5kCgpOLkNoYW5nZWQ6Q29ubmVjdChmdW5jdGlvbigpCmlmIE4uVXNl",
"cklucHV0U3RhdGU9PUVudW0uVXNlcklucHV0U3RhdGUuRW5kIHRoZW4KRj1mYWxzZQpDPW5pbAoKaWYgQiBhbmQgdHlwZW9mKEIpPT0iZnVuY3Rpb24idGhlbgpCKGZhbHNlLG5pbCkKZW5kCmVuZAplbmQpCmVuZAplbmQKZW5kKQoKTS5JbnB1dENoYW5nZWQ6Q29u",
"bmVjdChmdW5jdGlvbihOKQppZiBGIGFuZCBDPT1NIHRoZW4KaWYgTi5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuTW91c2VNb3ZlbWVudCBvciBOLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Ub3VjaCB0aGVuCnVwZGF0ZShOKQpl",
"bmQKZW5kCmVuZCkKZW5kCgplLklucHV0Q2hhbmdlZDpDb25uZWN0KGZ1bmN0aW9uKE4pCmlmIEYgYW5kIEN+PW5pbCB0aGVuCmlmIE4uVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlTW92ZW1lbnQgb3IgTi5Vc2VySW5wdXRUeXBlPT1FbnVt",
"LlVzZXJJbnB1dFR5cGUuVG91Y2ggdGhlbgp1cGRhdGUoTikKZW5kCmVuZAplbmQpCgpmdW5jdGlvbiBKLlNldChOLE8pCkouQ2FuRHJhZ2dhYmxlPU8KZW5kCgpyZXR1cm4gSgplbmQKCgpsLkluaXQociwiSWNvbiIpCgoKZnVuY3Rpb24gcC5TYW5pdGl6ZUZpbGVu",
"YW1lKHYpCmxvY2FsIHg9djptYXRjaCIoW14vXSspJCJvciB2Cgp4PXg6Z3N1YigiJS5bXiUuXSskIiwiIikKCng9eDpnc3ViKCJbXiV3JS1fXSIsIl8iKQoKaWYjeD41MCB0aGVuCng9eDpzdWIoMSw1MCkKZW5kCgpyZXR1cm4geAplbmQKCmZ1bmN0aW9uIHAuSW1h",
"Z2Uodix4LEIsQyxGLEcsSCxKKQpDPUMgb3IiVGVtcCIKeD1wLlNhbml0aXplRmlsZW5hbWUoeCkKCmxvY2FsIEw9cigiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMCwwLDAsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKfSx7CnIoIkltYWdlTGFiZWwiLHsK",
"U2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2NhbGVUeXBlPSJDcm9wIiwKVGhlbWVUYWc9KHAuSWNvbih2KW9yIEgpYW5kewpJbWFnZUNvbG9yMz1HIGFuZChKIG9yIkljb24iKW9yIG5pbAp9b3IgbmlsLAp9LHsKcigi",
"VUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsQikKfSkKfSkKfSkKaWYgcC5JY29uKHYpdGhlbgpMLkltYWdlTGFiZWw6RGVzdHJveSgpCgpsb2NhbCBNPWwuSW1hZ2V7Ckljb249diwKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkNvbG9ycz17CihH",
"IGFuZChKIG9yIkljb24iKW9yIGZhbHNlKSwKIkJ1dHRvbiIKfQp9Lkljb25GcmFtZQpNLlBhcmVudD1MCmVsc2VpZiBzdHJpbmcuZmluZCh2LCJodHRwIil0aGVuCmxvY2FsIE09IldpbmRVSS8iLi5DLi4iL2Fzc2V0cy8uIi4uRi4uIi0iLi54Li4iLnBuZyIKbG9j",
"YWwgTixPPXBjYWxsKGZ1bmN0aW9uKCkKdGFzay5zcGF3bihmdW5jdGlvbigpCmxvY2FsIE49cC5SZXF1ZXN0ewpVcmw9diwKTWV0aG9kPSJHRVQiLAp9LkJvZHkKCndyaXRlZmlsZShNLE4pCgoKbG9jYWwgTyxQPXBjYWxsKGdldGN1c3RvbWFzc2V0LE0pCmlmIE8g",
"dGhlbgpMLkltYWdlTGFiZWwuSW1hZ2U9UAplbHNlCndhcm4oc3RyaW5nLmZvcm1hdCgiWyBXaW5kVUkuQ3JlYXRvciBdIEZhaWxlZCB0byBsb2FkIGN1c3RvbSBhc3NldCAnJXMnOiAlcyIsTSx0b3N0cmluZyhQKSkpCkw6RGVzdHJveSgpCgpyZXR1cm4KZW5kCmVu",
"ZCkKZW5kKQppZiBub3QgTiB0aGVuCndhcm4oIlsgV2luZFVJLkNyZWF0b3IgXSAgJyIuLmlkZW50aWZ5ZXhlY3V0b3IoKS4uIicgZG9lc250IHN1cHBvcnQgdGhlIFVSTCBJbWFnZXMuIEVycm9yOiAiLi5PKQoKTDpEZXN0cm95KCkKZW5kCmVsc2VpZiB2PT0iInRo",
"ZW4KTC5WaXNpYmxlPWZhbHNlCmVsc2UKTC5JbWFnZUxhYmVsLkltYWdlPXYKZW5kCgpyZXR1cm4gTAplbmQKCgoKZnVuY3Rpb24gcC5Db2xvcjNUb0hTQih2KQpsb2NhbCB4LEIsQz12LlIsdi5HLHYuQgpsb2NhbCBGPW1hdGgubWF4KHgsQixDKQpsb2NhbCBHPW1h",
"dGgubWluKHgsQixDKQpsb2NhbCBIPUYtRwoKbG9jYWwgSj0wCmlmIEh+PTAgdGhlbgppZiBGPT14IHRoZW4KSj0oQi1DKS9IJTYKZWxzZWlmIEY9PUIgdGhlbgpKPShDLXgpL0grMgplbHNlCko9KHgtQikvSCs0CmVuZApKPUoqNjAKZWxzZQpKPTAKZW5kCgpsb2Nh",
"bCBMPShGPT0wKWFuZCAwIG9yKEgvRikKbG9jYWwgTT1GCgpyZXR1cm57Cmg9bWF0aC5mbG9vcihKKzAuNSksCnM9TCwKYj1NCn0KZW5kCgpmdW5jdGlvbiBwLkdldFBlcmNlaXZlZEJyaWdodG5lc3ModikKbG9jYWwgeD12LlIKbG9jYWwgQj12LkcKbG9jYWwgQz12",
"LkIKcmV0dXJuIDAuMjk5KngrMC41ODcqQiswLjExNCpDCmVuZAoKZnVuY3Rpb24gcC5HZXRUZXh0Q29sb3JGb3JIU0IodikKbG9jYWwgeD1wLkNvbG9yM1RvSFNCKHYpbG9jYWwKQiwgQywgRj14LmgsIHgucywgeC5iCmlmIHAuR2V0UGVyY2VpdmVkQnJpZ2h0bmVz",
"cyh2KT4wLjY4IHRoZW4KcmV0dXJuIENvbG9yMy5mcm9tSFNWKEIvMzYwLDAsMC4wNSkKZWxzZQpyZXR1cm4gQ29sb3IzLmZyb21IU1YoQi8zNjAsMCwwLjk4KQplbmQKZW5kCgpmdW5jdGlvbiBwLkdldEF2ZXJhZ2VDb2xvcih2KQpsb2NhbCB4LEIsQz0wLDAsMAps",
"b2NhbCBGPXYuQ29sb3IuS2V5cG9pbnRzCmZvciBHLEggaW4gaXBhaXJzKEYpZG8KCng9eCtILlZhbHVlLlIKQj1CK0guVmFsdWUuRwpDPUMrSC5WYWx1ZS5CCmVuZApsb2NhbCBKPSNGCnJldHVybiBDb2xvcjMubmV3KHgvSixCL0osQy9KKQplbmQKCgpyZXR1cm4g",
"cCBlbmQgZnVuY3Rpb24gYS5jKCkKCmxvY2FsIGI9e30KCgoKCgoKCmZ1bmN0aW9uIGIuTmV3KGQsZSxmKQpsb2NhbCBnPXsKRW5hYmxlZD1lLkVuYWJsZWQgb3IgZmFsc2UsClRyYW5zbGF0aW9ucz1lLlRyYW5zbGF0aW9ucyBvcnt9LApQcmVmaXg9ZS5QcmVmaXgg",
"b3IibG9jOiIsCkRlZmF1bHRMYW5ndWFnZT1lLkRlZmF1bHRMYW5ndWFnZSBvciJlbiIKfQoKZi5Mb2NhbGl6YXRpb249ZwoKcmV0dXJuIGcKZW5kCgoKCnJldHVybiBiIGVuZCBmdW5jdGlvbiBhLmQoKQpsb2NhbCBiPWEubG9hZCdiJwpsb2NhbCBkPWIuTmV3Cmxv",
"Y2FsIGU9Yi5Ud2VlbgoKbG9jYWwgZj17ClNpemU9VURpbTIubmV3KDAsMzAwLDEsLTE1NiksClNpemVMb3dlcj1VRGltMi5uZXcoMCwzMDAsMSwtNTYpLApVSUNvcm5lcj0xMywKVUlQYWRkaW5nPTE0LAoKSG9sZGVyPW5pbCwKTm90aWZpY2F0aW9uSW5kZXg9MCwK",
"Tm90aWZpY2F0aW9ucz17fQp9CgpmdW5jdGlvbiBmLkluaXQoZykKbG9jYWwgaD17Ckxvd2VyPWZhbHNlCn0KCmZ1bmN0aW9uIGguU2V0TG93ZXIoaikKaC5Mb3dlcj1qCmguRnJhbWUuU2l6ZT1qIGFuZCBmLlNpemVMb3dlciBvciBmLlNpemUKZW5kCgpoLkZyYW1l",
"PWQoIkZyYW1lIix7ClBvc2l0aW9uPVVEaW0yLm5ldygxLC0yOSwwLDU2KSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMSwwKSwKU2l6ZT1mLlNpemUsClBhcmVudD1nLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCgoKCgp9LHsKZCgiVUlMaXN0TGF5b3V0Iix7",
"Ckhvcml6b250YWxBbGlnbm1lbnQ9IkNlbnRlciIsClNvcnRPcmRlcj0iTGF5b3V0T3JkZXIiLApWZXJ0aWNhbEFsaWdubWVudD0iQm90dG9tIiwKUGFkZGluZz1VRGltLm5ldygwLDgpLAp9KSwKZCgiVUlQYWRkaW5nIix7ClBhZGRpbmdCb3R0b209VURpbS5uZXco",
"MCwyOSkKfSkKfSkKcmV0dXJuIGgKZW5kCgpmdW5jdGlvbiBmLk5ldyhnKQpsb2NhbCBoPXsKVGl0bGU9Zy5UaXRsZSBvciJOb3RpZmljYXRpb24iLApDb250ZW50PWcuQ29udGVudCBvciBuaWwsCkljb249Zy5JY29uIG9yIG5pbCwKSWNvblRoZW1lZD1nLkljb25U",
"aGVtZWQsCkJhY2tncm91bmQ9Zy5CYWNrZ3JvdW5kLApCYWNrZ3JvdW5kSW1hZ2VUcmFuc3BhcmVuY3k9Zy5CYWNrZ3JvdW5kSW1hZ2VUcmFuc3BhcmVuY3ksCkR1cmF0aW9uPWcuRHVyYXRpb24gb3IgNSwKQnV0dG9ucz1nLkJ1dHRvbnMgb3J7fSwKQ2FuQ2xvc2U9",
"dHJ1ZSwKVUlFbGVtZW50cz17fSwKQ2xvc2VkPWZhbHNlLAp9CmlmIGguQ2FuQ2xvc2U9PW5pbCB0aGVuCmguQ2FuQ2xvc2U9dHJ1ZQplbmQKZi5Ob3RpZmljYXRpb25JbmRleD1mLk5vdGlmaWNhdGlvbkluZGV4KzEKZi5Ob3RpZmljYXRpb25zW2YuTm90aWZpY2F0",
"aW9uSW5kZXhdPWgKCgoKCgoKCgoKbG9jYWwgagoKaWYgaC5JY29uIHRoZW4KCgoKCgoKCgoKCgoKCgoKCgoKCgoKaj1iLkltYWdlKApoLkljb24sCmguVGl0bGUuLiI6Ii4uaC5JY29uLAowLApnLldpbmRvdywKIk5vdGlmaWNhdGlvbiIsCmguSWNvblRoZW1lZAop",
"CmouU2l6ZT1VRGltMi5uZXcoMCwyNiwwLDI2KQpqLlBvc2l0aW9uPVVEaW0yLm5ldygwLGYuVUlQYWRkaW5nLDAsZi5VSVBhZGRpbmcpCgplbmQKCmxvY2FsIGwKaWYgaC5DYW5DbG9zZSB0aGVuCmw9ZCgiSW1hZ2VCdXR0b24iLHsKSW1hZ2U9Yi5JY29uIngiWzFd",
"LApJbWFnZVJlY3RTaXplPWIuSWNvbiJ4IlsyXS5JbWFnZVJlY3RTaXplLApJbWFnZVJlY3RPZmZzZXQ9Yi5JY29uIngiWzJdLkltYWdlUmVjdFBvc2l0aW9uLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIubmV3KDAsMTYsMCwxNiksClBvc2l0",
"aW9uPVVEaW0yLm5ldygxLC1mLlVJUGFkZGluZywwLGYuVUlQYWRkaW5nKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMSwwKSwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iVGV4dCIKfSwKSW1hZ2VUcmFuc3BhcmVuY3k9LjQsCn0sewpkKCJUZXh0QnV0dG9uIix7",
"ClNpemU9VURpbTIubmV3KDEsOCwxLDgpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApUZXh0PSIiLAp9KQp9KQplbmQKCmxvY2FsIG09ZCgi",
"RnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMCwwLDEsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9Ljk1LApUaGVtZVRhZz17CkJhY2tncm91bmRDb2xvcjM9IlRleHQiLAp9LAoKfSkKCmxvY2FsIHA9ZCgiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwKaC5JY29u",
"IGFuZC0yOC1mLlVJUGFkZGluZyBvciAwLAoxLDApLApQb3NpdGlvbj1VRGltMi5uZXcoMSwwLDAsMCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDEsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQXV0b21hdGljU2l6ZT0iWSIsCn0sewpkKCJVSVBhZGRp",
"bmciLHsKUGFkZGluZ1RvcD1VRGltLm5ldygwLGYuVUlQYWRkaW5nKSwKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCxmLlVJUGFkZGluZyksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLGYuVUlQYWRkaW5nKSwKUGFkZGluZ0JvdHRvbT1VRGltLm5ldygwLGYuVUlQYWRk",
"aW5nKSwKfSksCmQoIlRleHRMYWJlbCIsewpBdXRvbWF0aWNTaXplPSJZIiwKU2l6ZT1VRGltMi5uZXcoMSwtMzAtZi5VSVBhZGRpbmcsMCwwKSwKVGV4dFdyYXBwZWQ9dHJ1ZSwKVGV4dFhBbGlnbm1lbnQ9IkxlZnQiLApSaWNoVGV4dD10cnVlLApCYWNrZ3JvdW5k",
"VHJhbnNwYXJlbmN5PTEsClRleHRTaXplPTE2LApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiCn0sClRleHQ9aC5UaXRsZSwKRm9udEZhY2U9Rm9udC5uZXcoYi5Gb250LEVudW0uRm9udFdlaWdodC5NZWRpdW0pCn0pLApkKCJVSUxpc3RMYXlvdXQiLHsKUGFk",
"ZGluZz1VRGltLm5ldygwLGYuVUlQYWRkaW5nLzMpCn0pCn0pCgppZiBoLkNvbnRlbnQgdGhlbgpkKCJUZXh0TGFiZWwiLHsKQXV0b21hdGljU2l6ZT0iWSIsClNpemU9VURpbTIubmV3KDEsMCwwLDApLApUZXh0V3JhcHBlZD10cnVlLApUZXh0WEFsaWdubWVudD0i",
"TGVmdCIsClJpY2hUZXh0PXRydWUsCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKVGV4dFRyYW5zcGFyZW5jeT0uNCwKVGV4dFNpemU9MTUsClRoZW1lVGFnPXsKVGV4dENvbG9yMz0iVGV4dCIKfSwKVGV4dD1oLkNvbnRlbnQsCkZvbnRGYWNlPUZvbnQubmV3KGIu",
"Rm9udCxFbnVtLkZvbnRXZWlnaHQuTWVkaXVtKSwKUGFyZW50PXAKfSkKZW5kCgoKbG9jYWwgcj1iLk5ld1JvdW5kRnJhbWUoZi5VSUNvcm5lciwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksClBvc2l0aW9uPVVEaW0yLm5ldygyLDAsMSwwKSwK",
"QW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMCwxKSwKQXV0b21hdGljU2l6ZT0iWSIsCkltYWdlVHJhbnNwYXJlbmN5PS4wNSwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iQmFja2dyb3VuZCIKfSwKCn0sewpkKCJDYW52YXNHcm91cCIsewpTaXplPVVEaW0yLm5ldygx",
"LDAsMSwwKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKbSwKZCgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsZi5VSUNvcm5lciksCn0pCgp9KSwKZCgiSW1hZ2VMYWJlbCIsewpOYW1lPSJCYWNrZ3JvdW5kIiwKSW1hZ2U9aC5CYWNr",
"Z3JvdW5kLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIubmV3KDEsMCwxLDApLApTY2FsZVR5cGU9IkNyb3AiLApJbWFnZVRyYW5zcGFyZW5jeT1oLkJhY2tncm91bmRJbWFnZVRyYW5zcGFyZW5jeQoKfSx7CmQoIlVJQ29ybmVyIix7CkNvcm5l",
"clJhZGl1cz1VRGltLm5ldygwLGYuVUlDb3JuZXIpLAp9KQp9KSwKCnAsCmosbCwKfSkKCmxvY2FsIHU9ZCgiRnJhbWUiLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygxLDAsMCwwKSwKUGFyZW50PWcuSG9sZGVyCn0sewpyCn0pCgpm",
"dW5jdGlvbiBoLkNsb3NlKHYpCmlmIG5vdCBoLkNsb3NlZCB0aGVuCmguQ2xvc2VkPXRydWUKZSh1LDAuNDUse1NpemU9VURpbTIubmV3KDEsMCwwLC04KX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplKHIs",
"MC41NSx7UG9zaXRpb249VURpbTIubmV3KDIsMCwxLDApfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCnRhc2sud2FpdCguNDUpCnU6RGVzdHJveSgpCmVuZAplbmQKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQp0",
"YXNrLndhaXQoKQplKHUsMC40NSx7U2l6ZT1VRGltMi5uZXcoCjEsCjAsCjAsCnIuQWJzb2x1dGVTaXplLlkKKX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplKHIsMC40NSx7UG9zaXRpb249VURpbTIubmV3",
"KDAsMCwxLDApfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmlmIGguRHVyYXRpb24gdGhlbgplKG0saC5EdXJhdGlvbix7U2l6ZT1VRGltMi5uZXcoMSwwLDEsMCl9LEVudW0uRWFzaW5nU3R5bGUuTGluZWFy",
"LEVudW0uRWFzaW5nRGlyZWN0aW9uLkluT3V0KTpQbGF5KCkKdGFzay53YWl0KGguRHVyYXRpb24pCmg6Q2xvc2UoKQplbmQKZW5kKQoKaWYgbCB0aGVuCmIuQWRkU2lnbmFsKGwuVGV4dEJ1dHRvbi5Nb3VzZUJ1dHRvbjFDbGljayxmdW5jdGlvbigpCmg6Q2xvc2Uo",
"KQplbmQpCmVuZAoKCnJldHVybiBoCmVuZAoKcmV0dXJuIGYgZW5kIGZ1bmN0aW9uIGEuZSgpCgoKCgoKCgoKCgoKbG9jYWwgYj00Mjk0OTY3Mjk2O2xvY2FsIGQ9Yi0xO2xvY2FsIGZ1bmN0aW9uIGMoZSxmKWxvY2FsIGcsaD0wLDE7d2hpbGUgZX49MCBvciBmfj0w",
"IGRvIGxvY2FsIGosbD1lJTIsZiUyO2xvY2FsIG09KGorbCklMjtnPWcrbSpoO2U9bWF0aC5mbG9vcihlLzIpZj1tYXRoLmZsb29yKGYvMiloPWgqMiBlbmQ7cmV0dXJuIGclYiBlbmQ7bG9jYWwgZnVuY3Rpb24gayhlLGYsZywuLi4pbG9jYWwgaDtpZiBmIHRoZW4g",
"ZT1lJWI7Zj1mJWI7aD1jKGUsZilpZiBnIHRoZW4gaD1rKGgsZywuLi4pZW5kO3JldHVybiBoIGVsc2VpZiBlIHRoZW4gcmV0dXJuIGUlYiBlbHNlIHJldHVybiAwIGVuZCBlbmQ7bG9jYWwgZnVuY3Rpb24gbihlLGYsZywuLi4pbG9jYWwgaDtpZiBmIHRoZW4gZT1l",
"JWI7Zj1mJWI7aD0oZStmLWMoZSxmKSkvMjtpZiBnIHRoZW4gaD1uKGgsZywuLi4pZW5kO3JldHVybiBoIGVsc2VpZiBlIHRoZW4gcmV0dXJuIGUlYiBlbHNlIHJldHVybiBkIGVuZCBlbmQ7bG9jYWwgZnVuY3Rpb24gbyhlKXJldHVybiBkLWUgZW5kO2xvY2FsIGZ1",
"bmN0aW9uIHEoZSxmKWlmIGY8MCB0aGVuIHJldHVybiBsc2hpZnQoZSwtZillbmQ7cmV0dXJuIG1hdGguZmxvb3IoZSU0Mjk0OTY3Mjk2LzJeZillbmQ7bG9jYWwgZnVuY3Rpb24gcyhlLGYpaWYgZj4zMSBvciBmPC0zMSB0aGVuIHJldHVybiAwIGVuZDtyZXR1cm4g",
"cShlJWIsZillbmQ7bG9jYWwgZnVuY3Rpb24gbHNoaWZ0KGUsZilpZiBmPDAgdGhlbiByZXR1cm4gcyhlLC1mKWVuZDtyZXR1cm4gZSoyXmYlNDI5NDk2NzI5NiBlbmQ7bG9jYWwgZnVuY3Rpb24gdChlLGYpZT1lJWI7Zj1mJTMyO2xvY2FsIGc9bihlLDJeZi0xKXJl",
"dHVybiBzKGUsZikrbHNoaWZ0KGcsMzItZillbmQ7bG9jYWwgZT17MHg0MjhhMmY5OCwweDcxMzc0NDkxLDB4YjVjMGZiY2YsMHhlOWI1ZGJhNSwweDM5NTZjMjViLDB4NTlmMTExZjEsMHg5MjNmODJhNCwweGFiMWM1ZWQ1LDB4ZDgwN2FhOTgsMHgxMjgzNWIwMSww",
"eDI0MzE4NWJlLDB4NTUwYzdkYzMsMHg3MmJlNWQ3NCwweDgwZGViMWZlLDB4OWJkYzA2YTcsMHhjMTliZjE3NCwweGU0OWI2OWMxLDB4ZWZiZTQ3ODYsMHgwZmMxOWRjNiwweDI0MGNhMWNjLDB4MmRlOTJjNmYsMHg0YTc0ODRhYSwweDVjYjBhOWRjLDB4NzZmOTg4",
"ZGEsMHg5ODNlNTE1MiwweGE4MzFjNjZkLDB4YjAwMzI3YzgsMHhiZjU5N2ZjNywweGM2ZTAwYmYzLDB4ZDVhNzkxNDcsMHgwNmNhNjM1MSwweDE0MjkyOTY3LDB4MjdiNzBhODUsMHgyZTFiMjEzOCwweDRkMmM2ZGZjLDB4NTMzODBkMTMsMHg2NTBhNzM1NCwweDc2",
"NmEwYWJiLDB4ODFjMmM5MmUsMHg5MjcyMmM4NSwweGEyYmZlOGExLDB4YTgxYTY2NGIsMHhjMjRiOGI3MCwweGM3NmM1MWEzLDB4ZDE5MmU4MTksMHhkNjk5MDYyNCwweGY0MGUzNTg1LDB4MTA2YWEwNzAsMHgxOWE0YzExNiwweDFlMzc2YzA4LDB4Mjc0ODc3NGMs",
"MHgzNGIwYmNiNSwweDM5MWMwY2IzLDB4NGVkOGFhNGEsMHg1YjljY2E0ZiwweDY4MmU2ZmYzLDB4NzQ4ZjgyZWUsMHg3OGE1NjM2ZiwweDg0Yzg3ODE0LDB4OGNjNzAyMDgsMHg5MGJlZmZmYSwweGE0NTA2Y2ViLDB4YmVmOWEzZjcsMHhjNjcxNzhmMn1sb2NhbCBm",
"dW5jdGlvbiB3KGYpcmV0dXJuIHN0cmluZy5nc3ViKGYsIi4iLGZ1bmN0aW9uKGcpcmV0dXJuIHN0cmluZy5mb3JtYXQoIiUwMngiLHN0cmluZy5ieXRlKGcpKWVuZCllbmQ7bG9jYWwgZnVuY3Rpb24geShmLGcpbG9jYWwgaD0iImZvciBqPTEsZyBkbyBsb2NhbCBs",
"PWYlMjU2O2g9c3RyaW5nLmNoYXIobCkuLmg7Zj0oZi1sKS8yNTYgZW5kO3JldHVybiBoIGVuZDtsb2NhbCBmdW5jdGlvbiBEKGYsZylsb2NhbCBoPTA7Zm9yIGo9ZyxnKzMgZG8gaD1oKjI1NitzdHJpbmcuYnl0ZShmLGopZW5kO3JldHVybiBoIGVuZDtsb2NhbCBm",
"dW5jdGlvbiBFKGYsZylsb2NhbCBoPTY0LShnKzkpJTY0O2c9eSg4KmcsOClmPWYuLiJcMTI4Ii4uc3RyaW5nLnJlcCgiXDAiLGgpLi5nO2Fzc2VydCgjZiU2ND09MClyZXR1cm4gZiBlbmQ7bG9jYWwgZnVuY3Rpb24gSShmKWZbMV09MHg2YTA5ZTY2NztmWzJdPTB4",
"YmI2N2FlODU7ZlszXT0weDNjNmVmMzcyO2ZbNF09MHhhNTRmZjUzYTtmWzVdPTB4NTEwZTUyN2Y7Zls2XT0weDliMDU2ODhjO2ZbN109MHgxZjgzZDlhYjtmWzhdPTB4NWJlMGNkMTk7cmV0dXJuIGYgZW5kO2xvY2FsIGZ1bmN0aW9uIEsoZixnLGgpbG9jYWwgaj17",
"fWZvciBsPTEsMTYgZG8galtsXT1EKGYsZysobC0xKSo0KWVuZDtmb3IgbD0xNyw2NCBkbyBsb2NhbCBtPWpbbC0xNV1sb2NhbCBwPWsodChtLDcpLHQobSwxOCkscyhtLDMpKW09altsLTJdaltsXT0oaltsLTE2XStwK2pbbC03XStrKHQobSwxNyksdChtLDE5KSxz",
"KG0sMTApKSklYiBlbmQ7bG9jYWwgbCxtLHAscix1LHYseCxCPWhbMV0saFsyXSxoWzNdLGhbNF0saFs1XSxoWzZdLGhbN10saFs4XWZvciBDPTEsNjQgZG8gbG9jYWwgRj1rKHQobCwyKSx0KGwsMTMpLHQobCwyMikpbG9jYWwgRz1rKG4obCxtKSxuKGwscCksbiht",
"LHApKWxvY2FsIEg9KEYrRyklYjtsb2NhbCBKPWsodCh1LDYpLHQodSwxMSksdCh1LDI1KSlsb2NhbCBMPWsobih1LHYpLG4obyh1KSx4KSlsb2NhbCBNPShCK0orTCtlW0NdK2pbQ10pJWI7Qj14O3g9djt2PXU7dT0ocitNKSViO3I9cDtwPW07bT1sO2w9KE0rSCkl",
"YiBlbmQ7aFsxXT0oaFsxXStsKSViO2hbMl09KGhbMl0rbSklYjtoWzNdPShoWzNdK3ApJWI7aFs0XT0oaFs0XStyKSViO2hbNV09KGhbNV0rdSklYjtoWzZdPShoWzZdK3YpJWI7aFs3XT0oaFs3XSt4KSViO2hbOF09KGhbOF0rQiklYiBlbmQ7bG9jYWwgZnVuY3Rp",
"b24gWihmKWY9RShmLCNmKWxvY2FsIGc9SXt9Zm9yIGg9MSwjZiw2NCBkbyBLKGYsaCxnKWVuZDtyZXR1cm4gdyh5KGdbMV0sNCkuLnkoZ1syXSw0KS4ueShnWzNdLDQpLi55KGdbNF0sNCkuLnkoZ1s1XSw0KS4ueShnWzZdLDQpLi55KGdbN10sNCkuLnkoZ1s4XSw0",
"KSllbmQ7bG9jYWwgZjtsb2NhbCBnPXtbIlxcIl09IlxcIixbIlwiIl09IlwiIixbIlxiIl09ImIiLFsiXGYiXT0iZiIsWyJcbiJdPSJuIixbIlxyIl09InIiLFsiXHQiXT0idCJ9bG9jYWwgaD17WyIvIl09Ii8ifWZvciBqLGwgaW4gcGFpcnMoZylkbyBoW2xdPWog",
"ZW5kO2xvY2FsIG09ZnVuY3Rpb24obSlyZXR1cm4iXFwiLi4oZ1ttXW9yIHN0cmluZy5mb3JtYXQoInUlMDR4IixtOmJ5dGUoKSkpZW5kO2xvY2FsIHA9ZnVuY3Rpb24ocClyZXR1cm4ibnVsbCJlbmQ7bG9jYWwgcj1mdW5jdGlvbihyLHUpbG9jYWwgdj17fXU9dSBv",
"cnt9aWYgdVtyXXRoZW4gZXJyb3IiY2lyY3VsYXIgcmVmZXJlbmNlImVuZDt1W3JdPXRydWU7aWYgcmF3Z2V0KHIsMSl+PW5pbCBvciBuZXh0KHIpPT1uaWwgdGhlbiBsb2NhbCB4PTA7Zm9yIEIgaW4gcGFpcnMocilkbyBpZiB0eXBlKEIpfj0ibnVtYmVyInRoZW4g",
"ZXJyb3IiaW52YWxpZCB0YWJsZTogbWl4ZWQgb3IgaW52YWxpZCBrZXkgdHlwZXMiZW5kO3g9eCsxIGVuZDtpZiB4fj0jciB0aGVuIGVycm9yImludmFsaWQgdGFibGU6IHNwYXJzZSBhcnJheSJlbmQ7Zm9yIEMsRiBpbiBpcGFpcnMocilkbyB0YWJsZS5pbnNlcnQo",
"dixmKEYsdSkpZW5kO3Vbcl09bmlsO3JldHVybiJbIi4udGFibGUuY29uY2F0KHYsIiwiKS4uIl0iZWxzZSBmb3IgeCxCIGluIHBhaXJzKHIpZG8gaWYgdHlwZSh4KX49InN0cmluZyJ0aGVuIGVycm9yImludmFsaWQgdGFibGU6IG1peGVkIG9yIGludmFsaWQga2V5",
"IHR5cGVzImVuZDt0YWJsZS5pbnNlcnQodixmKHgsdSkuLiI6Ii4uZihCLHUpKWVuZDt1W3JdPW5pbDtyZXR1cm4ieyIuLnRhYmxlLmNvbmNhdCh2LCIsIikuLiJ9ImVuZCBlbmQ7bG9jYWwgdT1mdW5jdGlvbih1KXJldHVybiciJy4udTpnc3ViKCdbJXpcMS1cMzFc",
"XCJdJyxtKS4uJyInZW5kO2xvY2FsIHY9ZnVuY3Rpb24odilpZiB2fj12IG9yIHY8PS1tYXRoLmh1Z2Ugb3Igdj49bWF0aC5odWdlIHRoZW4gZXJyb3IoInVuZXhwZWN0ZWQgbnVtYmVyIHZhbHVlICciLi50b3N0cmluZyh2KS4uIiciKWVuZDtyZXR1cm4gc3RyaW5n",
"LmZvcm1hdCgiJS4xNGciLHYpZW5kO2xvY2FsIHg9e1sibmlsIl09cCx0YWJsZT1yLHN0cmluZz11LG51bWJlcj12LGJvb2xlYW49dG9zdHJpbmd9Zj1mdW5jdGlvbihCLEMpbG9jYWwgRj10eXBlKEIpbG9jYWwgRz14W0ZdaWYgRyB0aGVuIHJldHVybiBHKEIsQyll",
"bmQ7ZXJyb3IoInVuZXhwZWN0ZWQgdHlwZSAnIi4uRi4uIiciKWVuZDtsb2NhbCBCPWZ1bmN0aW9uKEIpcmV0dXJuIGYoQillbmQ7bG9jYWwgQztsb2NhbCBGPWZ1bmN0aW9uKC4uLilsb2NhbCBGPXt9Zm9yIEc9MSxzZWxlY3QoIiMiLC4uLilkbyBGW3NlbGVjdChH",
"LC4uLildPXRydWUgZW5kO3JldHVybiBGIGVuZDtsb2NhbCBHPUYoIiAiLCJcdCIsIlxyIiwiXG4iKWxvY2FsIEg9RigiICIsIlx0IiwiXHIiLCJcbiIsIl0iLCJ9IiwiLCIpbG9jYWwgSj1GKCJcXCIsIi8iLCciJywiYiIsImYiLCJuIiwiciIsInQiLCJ1Iilsb2Nh",
"bCBMPUYoInRydWUiLCJmYWxzZSIsIm51bGwiKWxvY2FsIE09e1sidHJ1ZSJdPXRydWUsWyJmYWxzZSJdPWZhbHNlLG51bGw9bmlsfWxvY2FsIE49ZnVuY3Rpb24oTixPLFAsUSlmb3IgUj1PLCNOIGRvIGlmIFBbTjpzdWIoUixSKV1+PVEgdGhlbiByZXR1cm4gUiBl",
"bmQgZW5kO3JldHVybiNOKzEgZW5kO2xvY2FsIE89ZnVuY3Rpb24oTyxQLFEpbG9jYWwgUj0xO2xvY2FsIFM9MTtmb3IgVD0xLFAtMSBkbyBTPVMrMTtpZiBPOnN1YihULFQpPT0iXG4idGhlbiBSPVIrMTtTPTEgZW5kIGVuZDtlcnJvcihzdHJpbmcuZm9ybWF0KCIl",
"cyBhdCBsaW5lICVkIGNvbCAlZCIsUSxSLFMpKWVuZDtsb2NhbCBQPWZ1bmN0aW9uKFApbG9jYWwgUT1tYXRoLmZsb29yO2lmIFA8PTB4N2YgdGhlbiByZXR1cm4gc3RyaW5nLmNoYXIoUCllbHNlaWYgUDw9MHg3ZmYgdGhlbiByZXR1cm4gc3RyaW5nLmNoYXIoUShQ",
"LzY0KSsxOTIsUCU2NCsxMjgpZWxzZWlmIFA8PTB4ZmZmZiB0aGVuIHJldHVybiBzdHJpbmcuY2hhcihRKFAvNDA5NikrMjI0LFEoUCU0MDk2LzY0KSsxMjgsUCU2NCsxMjgpZWxzZWlmIFA8PTB4MTBmZmZmIHRoZW4gcmV0dXJuIHN0cmluZy5jaGFyKFEoUC8yNjIx",
"NDQpKzI0MCxRKFAlMjYyMTQ0LzQwOTYpKzEyOCxRKFAlNDA5Ni82NCkrMTI4LFAlNjQrMTI4KWVuZDtlcnJvcihzdHJpbmcuZm9ybWF0KCJpbnZhbGlkIHVuaWNvZGUgY29kZXBvaW50ICcleCciLFApKWVuZDtsb2NhbCBRPWZ1bmN0aW9uKFEpbG9jYWwgUj10b251",
"bWJlcihROnN1YigxLDQpLDE2KWxvY2FsIFM9dG9udW1iZXIoUTpzdWIoNywxMCksMTYpaWYgUyB0aGVuIHJldHVybiBQKChSLTB4ZDgwMCkqMHg0MDArUy0weGRjMDArMHgxMDAwMCllbHNlIHJldHVybiBQKFIpZW5kIGVuZDtsb2NhbCBSPWZ1bmN0aW9uKFIsUyls",
"b2NhbCBUPSIibG9jYWwgVT1TKzE7bG9jYWwgVj1VO3doaWxlIFU8PSNSIGRvIGxvY2FsIFc9UjpieXRlKFUpaWYgVzwzMiB0aGVuIE8oUixVLCJjb250cm9sIGNoYXJhY3RlciBpbiBzdHJpbmciKWVsc2VpZiBXPT05MiB0aGVuIFQ9VC4uUjpzdWIoVixVLTEpVT1V",
"KzE7bG9jYWwgWD1SOnN1YihVLFUpaWYgWD09InUidGhlbiBsb2NhbCBZPVI6bWF0Y2goIl5bZERdWzg5YUFiQl0leCV4XFx1JXgleCV4JXgiLFUrMSlvciBSOm1hdGNoKCJeJXgleCV4JXgiLFUrMSlvciBPKFIsVS0xLCJpbnZhbGlkIHVuaWNvZGUgZXNjYXBlIGlu",
"IHN0cmluZyIpVD1ULi5RKFkpVT1VKyNZIGVsc2UgaWYgbm90IEpbWF10aGVuIE8oUixVLTEsImludmFsaWQgZXNjYXBlIGNoYXIgJyIuLlguLiInIGluIHN0cmluZyIpZW5kO1Q9VC4uaFtYXWVuZDtWPVUrMSBlbHNlaWYgVz09MzQgdGhlbiBUPVQuLlI6c3ViKFYs",
"VS0xKXJldHVybiBULFUrMSBlbmQ7VT1VKzEgZW5kO08oUixTLCJleHBlY3RlZCBjbG9zaW5nIHF1b3RlIGZvciBzdHJpbmciKWVuZDtsb2NhbCBTPWZ1bmN0aW9uKFMsVClsb2NhbCBVPU4oUyxULEgpbG9jYWwgVj1TOnN1YihULFUtMSlsb2NhbCBXPXRvbnVtYmVy",
"KFYpaWYgbm90IFcgdGhlbiBPKFMsVCwiaW52YWxpZCBudW1iZXIgJyIuLlYuLiInIillbmQ7cmV0dXJuIFcsVSBlbmQ7bG9jYWwgVD1mdW5jdGlvbihULFUpbG9jYWwgVj1OKFQsVSxIKWxvY2FsIFc9VDpzdWIoVSxWLTEpaWYgbm90IExbV110aGVuIE8oVCxVLCJp",
"bnZhbGlkIGxpdGVyYWwgJyIuLlcuLiInIillbmQ7cmV0dXJuIE1bV10sViBlbmQ7bG9jYWwgVT1mdW5jdGlvbihVLFYpbG9jYWwgVz17fWxvY2FsIFg9MTtWPVYrMTt3aGlsZSAxIGRvIGxvY2FsIFk7Vj1OKFUsVixHLHRydWUpaWYgVTpzdWIoVixWKT09Il0idGhl",
"biBWPVYrMTticmVhayBlbmQ7WSxWPUMoVSxWKVdbWF09WTtYPVgrMTtWPU4oVSxWLEcsdHJ1ZSlsb2NhbCBfPVU6c3ViKFYsVilWPVYrMTtpZiBfPT0iXSJ0aGVuIGJyZWFrIGVuZDtpZiBffj0iLCJ0aGVuIE8oVSxWLCJleHBlY3RlZCAnXScgb3IgJywnIillbmQg",
"ZW5kO3JldHVybiBXLFYgZW5kO2xvY2FsIGFhPWZ1bmN0aW9uKFYsVylsb2NhbCBYPXt9Vz1XKzE7d2hpbGUgMSBkbyBsb2NhbCBZLF87Vz1OKFYsVyxHLHRydWUpaWYgVjpzdWIoVyxXKT09In0idGhlbiBXPVcrMTticmVhayBlbmQ7aWYgVjpzdWIoVyxXKX49JyIn",
"dGhlbiBPKFYsVywiZXhwZWN0ZWQgc3RyaW5nIGZvciBrZXkiKWVuZDtZLFc9QyhWLFcpVz1OKFYsVyxHLHRydWUpaWYgVjpzdWIoVyxXKX49IjoidGhlbiBPKFYsVywiZXhwZWN0ZWQgJzonIGFmdGVyIGtleSIpZW5kO1c9TihWLFcrMSxHLHRydWUpXyxXPUMoVixX",
"KVhbWV09XztXPU4oVixXLEcsdHJ1ZSlsb2NhbCBhYT1WOnN1YihXLFcpVz1XKzE7aWYgYWE9PSJ9InRoZW4gYnJlYWsgZW5kO2lmIGFhfj0iLCJ0aGVuIE8oVixXLCJleHBlY3RlZCAnfScgb3IgJywnIillbmQgZW5kO3JldHVybiBYLFcgZW5kO2xvY2FsIFY9e1sn",
"IiddPVIsWyIwIl09UyxbIjEiXT1TLFsiMiJdPVMsWyIzIl09UyxbIjQiXT1TLFsiNSJdPVMsWyI2Il09UyxbIjciXT1TLFsiOCJdPVMsWyI5Il09UyxbIi0iXT1TLHQ9VCxmPVQsbj1ULFsiWyJdPVUsWyJ7Il09YWF9Qz1mdW5jdGlvbihXLFgpbG9jYWwgWT1XOnN1",
"YihYLFgpbG9jYWwgXz1WW1ldaWYgXyB0aGVuIHJldHVybiBfKFcsWCllbmQ7TyhXLFgsInVuZXhwZWN0ZWQgY2hhcmFjdGVyICciLi5ZLi4iJyIpZW5kO2xvY2FsIFc9ZnVuY3Rpb24oVylpZiB0eXBlKFcpfj0ic3RyaW5nInRoZW4gZXJyb3IoImV4cGVjdGVkIGFy",
"Z3VtZW50IG9mIHR5cGUgc3RyaW5nLCBnb3QgIi4udHlwZShXKSllbmQ7bG9jYWwgWCxZPUMoVyxOKFcsMSxHLHRydWUpKVk9TihXLFksRyx0cnVlKWlmIFk8PSNXIHRoZW4gTyhXLFksInRyYWlsaW5nIGdhcmJhZ2UiKWVuZDtyZXR1cm4gWCBlbmQ7CmxvY2FsIFgs",
"WSxfPUIsVyxaOwoKCgoKCmxvY2FsIGFiPXt9Cgpsb2NhbCBhYz0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWMpcmV0dXJuIGFjIGVuZCkKCgpmdW5jdGlvbiBhYi5OZXcoYWQsYWUpCgpsb2NhbCBhZj1hZDsKbG9jYWwgYWc9YWU7Cmxv",
"Y2FsIGFoPXRydWU7CgoKbG9jYWwgYWk9ZnVuY3Rpb24oYWkpZW5kOwoKCnJlcGVhdCB0YXNrLndhaXQoMSl1bnRpbCBnYW1lOklzTG9hZGVkKCk7CgoKbG9jYWwgYWo9ZmFsc2U7CmxvY2FsIGFrLGFsLGFtLGFuLGFvLGFwLGFxLGFyLGFzPXNldGNsaXBib2FyZCBv",
"ciB0b2NsaXBib2FyZCxyZXF1ZXN0IG9yIGh0dHBfcmVxdWVzdCBvciBzeW5fcmVxdWVzdCxzdHJpbmcuY2hhcix0b3N0cmluZyxzdHJpbmcuc3ViLG9zLnRpbWUsbWF0aC5yYW5kb20sbWF0aC5mbG9vcixnZXRod2lkIG9yIGZ1bmN0aW9uKClyZXR1cm4gYWMoZ2Ft",
"ZTpHZXRTZXJ2aWNlIlBsYXllcnMiKS5Mb2NhbFBsYXllci5Vc2VySWQgZW5kCmxvY2FsIGF0LGF1PSIiLDA7CgoKbG9jYWwgYXY9Imh0dHBzOi8vYXBpLnBsYXRvYm9vc3QuYXBwIjsKbG9jYWwgYXc9YWx7ClVybD1hdi4uIi9wdWJsaWMvY29ubmVjdGl2aXR5IiwK",
"TWV0aG9kPSJHRVQiCn07CmlmIGF3LlN0YXR1c0NvZGV+PTIwMCBhbmQgYXcuU3RhdHVzQ29kZX49NDI5IHRoZW4KYXY9Imh0dHBzOi8vYXBpLnBsYXRvYm9vc3QubmV0IjsKZW5kCgoKZnVuY3Rpb24gY2FjaGVMaW5rKCkKaWYgYXUrKDYwMCk8YXAoKXRoZW4KbG9j",
"YWwgYXg9YWx7ClVybD1hdi4uIi9wdWJsaWMvc3RhcnQiLApNZXRob2Q9IlBPU1QiLApCb2R5PVh7CnNlcnZpY2U9YWYsCmlkZW50aWZpZXI9XyhhcygpKQp9LApIZWFkZXJzPXsKWyJDb250ZW50LVR5cGUiXT0iYXBwbGljYXRpb24vanNvbiIsClsiVXNlci1BZ2Vu",
"dCJdPSJSb2Jsb3gvRXhwbG9pdCIKfQp9OwoKaWYgYXguU3RhdHVzQ29kZT09MjAwIHRoZW4KbG9jYWwgYXk9WShheC5Cb2R5KTsKCmlmIGF5LnN1Y2Nlc3M9PXRydWUgdGhlbgphdD1heS5kYXRhLnVybDsKYXU9YXAoKTsKcmV0dXJuIHRydWUsYXQKZWxzZQphaShh",
"eS5tZXNzYWdlKTsKcmV0dXJuIGZhbHNlLGF5Lm1lc3NhZ2UKZW5kCmVsc2VpZiBheC5TdGF0dXNDb2RlPT00MjkgdGhlbgpsb2NhbCBheT0ieW91IGFyZSBiZWluZyByYXRlIGxpbWl0ZWQsIHBsZWFzZSB3YWl0IDIwIHNlY29uZHMgYW5kIHRyeSBhZ2Fpbi4iOwph",
"aShheSk7CnJldHVybiBmYWxzZSxheQplbmQKCmxvY2FsIGF5PSJGYWlsZWQgdG8gY2FjaGUgbGluay4iOwphaShheSk7CnJldHVybiBmYWxzZSxheQplbHNlCnJldHVybiB0cnVlLGF0CmVuZAplbmQKCmNhY2hlTGluaygpOwoKCmxvY2FsIGF4PWZ1bmN0aW9uKCkK",
"bG9jYWwgYXg9IiIKZm9yIGF5PTEsMTYgZG8KYXg9YXguLmFtKGFyKGFxKCkqKDI2KSkrOTcpCmVuZApyZXR1cm4gYXgKZW5kCgoKZm9yIGF5PTEsNSBkbwpsb2NhbCBhej1heCgpOwp0YXNrLndhaXQoMC4yKQppZiBheCgpPT1heiB0aGVuCmxvY2FsIGFBPSJwbGF0",
"b2Jvb3N0IG5vbmNlIGVycm9yLiI7CmFpKGFBKTsKZXJyb3IoYUEpOwplbmQKZW5kCgoKbG9jYWwgYXk9ZnVuY3Rpb24oKQpsb2NhbCBheSxhej1jYWNoZUxpbmsoKTsKCmlmIGF5IHRoZW4KYWsoYXopOwplbmQKZW5kCgoKbG9jYWwgYXo9ZnVuY3Rpb24oYXopCmxv",
"Y2FsIGFBPWF4KCk7CmxvY2FsIGFCPWF2Li4iL3B1YmxpYy9yZWRlZW0vIi4uYW4oYWYpOwoKbG9jYWwgYUM9ewppZGVudGlmaWVyPV8oYXMoKSksCmtleT1hegp9CgppZiBhaCB0aGVuCmFDLm5vbmNlPWFBOwplbmQKCmxvY2FsIGFEPWFsewpVcmw9YUIsCk1ldGhv",
"ZD0iUE9TVCIsCkJvZHk9WChhQyksCkhlYWRlcnM9ewpbIkNvbnRlbnQtVHlwZSJdPSJhcHBsaWNhdGlvbi9qc29uIgp9Cn07CgppZiBhRC5TdGF0dXNDb2RlPT0yMDAgdGhlbgpsb2NhbCBhRT1ZKGFELkJvZHkpOwoKaWYgYUUuc3VjY2Vzcz09dHJ1ZSB0aGVuCmlm",
"IGFFLmRhdGEudmFsaWQ9PXRydWUgdGhlbgppZiBhaCB0aGVuCmlmIGFFLmRhdGEuaGFzaD09XygidHJ1ZSIuLiItIi4uYUEuLiItIi4uYWcpdGhlbgpyZXR1cm4gdHJ1ZQplbHNlCmFpImZhaWxlZCB0byB2ZXJpZnkgaW50ZWdyaXR5LiI7CnJldHVybiBmYWxzZQpl",
"bmQKZWxzZQpyZXR1cm4gdHJ1ZQplbmQKZWxzZQphaSJrZXkgaXMgaW52YWxpZC4iOwpyZXR1cm4gZmFsc2UKZW5kCmVsc2UKaWYgYW8oYUUubWVzc2FnZSwxLDI3KT09InVuaXF1ZSBjb25zdHJhaW50IHZpb2xhdGlvbiJ0aGVuCmFpInlvdSBhbHJlYWR5IGhhdmUg",
"YW4gYWN0aXZlIGtleSwgcGxlYXNlIHdhaXQgZm9yIGl0IHRvIGV4cGlyZSBiZWZvcmUgcmVkZWVtaW5nIGl0LiI7CnJldHVybiBmYWxzZQplbHNlCmFpKGFFLm1lc3NhZ2UpOwpyZXR1cm4gZmFsc2UKZW5kCmVuZAplbHNlaWYgYUQuU3RhdHVzQ29kZT09NDI5IHRo",
"ZW4KYWkieW91IGFyZSBiZWluZyByYXRlIGxpbWl0ZWQsIHBsZWFzZSB3YWl0IDIwIHNlY29uZHMgYW5kIHRyeSBhZ2Fpbi4iOwpyZXR1cm4gZmFsc2UKZWxzZQphaSJzZXJ2ZXIgcmV0dXJuZWQgYW4gaW52YWxpZCBzdGF0dXMgY29kZSwgcGxlYXNlIHRyeSBhZ2Fp",
"biBsYXRlci4iOwpyZXR1cm4gZmFsc2UKZW5kCmVuZAoKCmxvY2FsIGFBPWZ1bmN0aW9uKGFBKQppZiBhaj09dHJ1ZSB0aGVuCnJldHVybiBmYWxzZSwoIkEgcmVxdWVzdCBpcyBhbHJlYWR5IGJlaW5nIHNlbnQsIHBsZWFzZSBzbG93IGRvd24uIikKZWxzZQphaj10",
"cnVlOwplbmQKCmxvY2FsIGFCPWF4KCk7CmxvY2FsIGFDPWF2Li4iL3B1YmxpYy93aGl0ZWxpc3QvIi4uYW4oYWYpLi4iP2lkZW50aWZpZXI9Ii4uXyhhcygpKS4uIiZrZXk9Ii4uYUE7CgppZiBhaCB0aGVuCmFDPWFDLi4iJm5vbmNlPSIuLmFCOwplbmQKCmxvY2Fs",
"IGFEPWFsewpVcmw9YUMsCk1ldGhvZD0iR0VUIiwKfTsKCmFqPWZhbHNlOwoKaWYgYUQuU3RhdHVzQ29kZT09MjAwIHRoZW4KbG9jYWwgYUU9WShhRC5Cb2R5KTsKCmlmIGFFLnN1Y2Nlc3M9PXRydWUgdGhlbgppZiBhRS5kYXRhLnZhbGlkPT10cnVlIHRoZW4KaWYg",
"YWggdGhlbgppZiBhRS5kYXRhLmhhc2g9PV8oInRydWUiLi4iLSIuLmFCLi4iLSIuLmFnKXRoZW4KcmV0dXJuIHRydWUsIiIKZWxzZQpyZXR1cm4gZmFsc2UsKCJmYWlsZWQgdG8gdmVyaWZ5IGludGVncml0eS4iKQplbmQKZWxzZQpyZXR1cm4gdHJ1ZQplbmQKZWxz",
"ZQppZiBhbyhhQSwxLDQpPT0iS0VZXyJ0aGVuCnJldHVybiB0cnVlLGF6KGFBKQplbHNlCnJldHVybiBmYWxzZSwoIktleSBpcyBpbnZhbGlkLiIpCmVuZAplbmQKZWxzZQpyZXR1cm4gZmFsc2UsKGFFLm1lc3NhZ2UpCmVuZAplbHNlaWYgYUQuU3RhdHVzQ29kZT09",
"NDI5IHRoZW4KcmV0dXJuIGZhbHNlLCgiWW91IGFyZSBiZWluZyByYXRlIGxpbWl0ZWQsIHBsZWFzZSB3YWl0IDIwIHNlY29uZHMgYW5kIHRyeSBhZ2Fpbi4iKQplbHNlCnJldHVybiBmYWxzZSwoIlNlcnZlciByZXR1cm5lZCBhbiBpbnZhbGlkIHN0YXR1cyBjb2Rl",
"LCBwbGVhc2UgdHJ5IGFnYWluIGxhdGVyLiIpCmVuZAplbmQKCgpsb2NhbCBhQj1mdW5jdGlvbihhQikKbG9jYWwgYUM9YXgoKTsKbG9jYWwgYUQ9YXYuLiIvcHVibGljL2ZsYWcvIi4uYW4oYWYpLi4iP25hbWU9Ii4uYUI7CgppZiBhaCB0aGVuCmFEPWFELi4iJm5v",
"bmNlPSIuLmFDOwplbmQKCmxvY2FsIGFFPWFsewpVcmw9YUQsCk1ldGhvZD0iR0VUIiwKfTsKCmlmIGFFLlN0YXR1c0NvZGU9PTIwMCB0aGVuCmxvY2FsIGFGPVkoYUUuQm9keSk7CgppZiBhRi5zdWNjZXNzPT10cnVlIHRoZW4KaWYgYWggdGhlbgppZiBhRi5kYXRh",
"Lmhhc2g9PV8oYW4oYUYuZGF0YS52YWx1ZSkuLiItIi4uYUMuLiItIi4uYWcpdGhlbgpyZXR1cm4gYUYuZGF0YS52YWx1ZQplbHNlCmFpImZhaWxlZCB0byB2ZXJpZnkgaW50ZWdyaXR5LiI7CnJldHVybiBuaWwKZW5kCmVsc2UKcmV0dXJuIGFGLmRhdGEudmFsdWUK",
"ZW5kCmVsc2UKYWkoYUYubWVzc2FnZSk7CnJldHVybiBuaWwKZW5kCmVsc2UKcmV0dXJuIG5pbAplbmQKZW5kCgoKcmV0dXJuewpWZXJpZnk9YUEsCkdldEZsYWc9YUIsCkNvcHk9YXksCn0KZW5kCgoKcmV0dXJuIGFiIGVuZCBmdW5jdGlvbiBhLmYoKQoKCgoKCgoK",
"Cgpsb2NhbCBhYT0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWEpcmV0dXJuIGFhIGVuZCkKCmxvY2FsIGFiPWFhKGdhbWU6R2V0U2VydmljZSJIdHRwU2VydmljZSIpCmxvY2FsIGFjPXt9CgoKCmZ1bmN0aW9uIGFjLk5ldyhhZCkKbG9j",
"YWwgYWU9Z2V0aHdpZCBvciBmdW5jdGlvbigpcmV0dXJuIGFhKGdhbWU6R2V0U2VydmljZSJQbGF5ZXJzIikuTG9jYWxQbGF5ZXIuVXNlcklkIGVuZApsb2NhbCBhZixhZz1yZXF1ZXN0IG9yIGh0dHBfcmVxdWVzdCBvciBzeW5fcmVxdWVzdCxzZXRjbGlwYm9hcmQg",
"b3IgdG9jbGlwYm9hcmQKCmZ1bmN0aW9uIFZhbGlkYXRlS2V5KGFoKQpsb2NhbCBhaT0iaHR0cHM6Ly9wYW5kYWRldmVsb3BtZW50Lm5ldC92Ml92YWxpZGF0aW9uP2tleT0iLi50b3N0cmluZyhhaCkuLiImc2VydmljZT0iLi50b3N0cmluZyhhZCkuLiImaHdpZD0i",
"Li50b3N0cmluZyhhZSgpKQoKCmxvY2FsIGFqLGFrPXBjYWxsKGZ1bmN0aW9uKCkKcmV0dXJuIGFmewpVcmw9YWksCk1ldGhvZD0iR0VUIiwKSGVhZGVycz17WyJVc2VyLUFnZW50Il09IlJvYmxveC9FeHBsb2l0In0KfQplbmQpCgppZiBhaiBhbmQgYWsgdGhlbgpp",
"ZiBhay5TdWNjZXNzIHRoZW4KbG9jYWwgYWwsYW09cGNhbGwoZnVuY3Rpb24oKQpyZXR1cm4gYWI6SlNPTkRlY29kZShhay5Cb2R5KQplbmQpCgppZiBhbCBhbmQgYW0gdGhlbgppZiBhbS5WMl9BdXRoZW50aWNhdGlvbiBhbmQgYW0uVjJfQXV0aGVudGljYXRpb249",
"PSJzdWNjZXNzInRoZW4KCnJldHVybiB0cnVlLCJBdXRoZW50aWNhdGVkIgplbHNlCmxvY2FsIGFuPWFtLktleV9JbmZvcm1hdGlvbi5Ob3RlcyBvciJVbmtub3duIHJlYXNvbiIKCnJldHVybiBmYWxzZSwiQXV0aGVudGljYXRpb24gZmFpbGVkOiAiLi5hbgplbmQK",
"ZWxzZQoKcmV0dXJuIGZhbHNlLCJKU09OIGRlY29kZSBlcnJvciIKZW5kCmVsc2UKd2FybigiW1BlbGluZGEgT3YyLjVdIEhUVFAgcmVxdWVzdCB3YXMgbm90IHN1Y2Nlc3NmdWwuIENvZGU6ICIuLnRvc3RyaW5nKGFrLlN0YXR1c0NvZGUpLi4iIE1lc3NhZ2U6ICIu",
"LmFrLlN0YXR1c01lc3NhZ2UpCnJldHVybiBmYWxzZSwiSFRUUCByZXF1ZXN0IGZhaWxlZDogIi4uYWsuU3RhdHVzTWVzc2FnZQplbmQKZWxzZQoKcmV0dXJuIGZhbHNlLCJSZXF1ZXN0IHBjYWxsIGVycm9yIgplbmQKZW5kCgpmdW5jdGlvbiBHZXRLZXlMaW5rKCkK",
"cmV0dXJuImh0dHBzOi8vcGFuZGFkZXZlbG9wbWVudC5uZXQvZ2V0a2V5P3NlcnZpY2U9Ii4udG9zdHJpbmcoYWQpLi4iJmh3aWQ9Ii4udG9zdHJpbmcoYWUoKSkKZW5kCgpmdW5jdGlvbiBDb3B5TGluaygpCnJldHVybiBhZyhHZXRLZXlMaW5rKCkpCmVuZAoKcmV0",
"dXJuewpWZXJpZnk9VmFsaWRhdGVLZXksCkNvcHk9Q29weUxpbmsKfQplbmQKCnJldHVybiBhYyBlbmQgZnVuY3Rpb24gYS5nKCkKCgoKCgoKCgpsb2NhbCBhYT17fQoKCmZ1bmN0aW9uIGFhLk5ldyhhYixhYykKbG9jYWwgYWQ9Imh0dHBzOi8vc2RrYXBpLXB1Ymxp",
"Yy5sdWFybW9yLm5ldC9saWJyYXJ5Lmx1YSIKCmxvY2FsIGFlPWxvYWRzdHJpbmcoCmdhbWUuSHR0cEdldEFzeW5jIGFuZCBnYW1lOkh0dHBHZXRBc3luYyhhZCkKb3IgSHR0cFNlcnZpY2U6R2V0QXN5bmMoYWQpCikoKQpsb2NhbCBhZj1zZXRjbGlwYm9hcmQgb3Ig",
"dG9jbGlwYm9hcmQKCmFlLnNjcmlwdF9pZD1hYgoKZnVuY3Rpb24gVmFsaWRhdGVLZXkoYWcpCmxvY2FsIGFoPWFlLmNoZWNrX2tleShhZyk7CgoKaWYoYWguY29kZT09IktFWV9WQUxJRCIpdGhlbgpyZXR1cm4gdHJ1ZSwiV2hpdGVsaXN0ZWQhIgoKZWxzZWlmKGFo",
"LmNvZGU9PSJLRVlfSFdJRF9MT0NLRUQiKXRoZW4KcmV0dXJuIGZhbHNlLCJLZXkgbGlua2VkIHRvIGEgZGlmZmVyZW50IEhXSUQuIFBsZWFzZSByZXNldCBpdCB1c2luZyBvdXIgYm90IgoKZWxzZWlmKGFoLmNvZGU9PSJLRVlfSU5DT1JSRUNUIil0aGVuCnJldHVy",
"biBmYWxzZSwiS2V5IGlzIHdyb25nIG9yIGRlbGV0ZWQhIgplbHNlCnJldHVybiBmYWxzZSwiS2V5IGNoZWNrIGZhaWxlZDoiLi5haC5tZXNzYWdlLi4iIENvZGU6ICIuLmFoLmNvZGUKZW5kCmVuZAoKZnVuY3Rpb24gQ29weUxpbmsoKQphZih0b3N0cmluZyhhYykp",
"CmVuZAoKcmV0dXJuewpWZXJpZnk9VmFsaWRhdGVLZXksCkNvcHk9Q29weUxpbmsKfQplbmQKCgpyZXR1cm4gYWEgZW5kIGZ1bmN0aW9uIGEuaCgpCnJldHVybnsKcGxhdG9ib29zdD17Ck5hbWU9IlBsYXRvYm9vc3QiLApJY29uPSJyYnhhc3NldGlkOi8vNzU5MjAx",
"NjI4MjQ1MzEiLApBcmdzPXsiU2VydmljZUlkIiwiU2VjcmV0In0sCgoKTmV3PWEubG9hZCdlJy5OZXcKfSwKcGFuZGFkZXZlbG9wbWVudD17Ck5hbWU9IlBhbmRhIERldmVsb3BtZW50IiwKSWNvbj0icGFuZGEiLApBcmdzPXsiU2VydmljZUlkIn0sCgoKTmV3PWEu",
"bG9hZCdmJy5OZXcKfSwKbHVhcm1vcj17Ck5hbWU9Ikx1YXJtb3IiLApJY29uPSJyYnhhc3NldGlkOi8vMTMwOTE4MjgzMTMwMTY1IiwKQXJncz17IlNjcmlwdElkIiwiRGlzY29yZCJ9LAoKCk5ldz1hLmxvYWQnZycuTmV3Cn0sCgp9ZW5kIGZ1bmN0aW9uIGEuaSgp",
"CgoKcmV0dXJuW1sKewogICAgIm5hbWUiOiAid2luZHVpIiwKICAgICJ2ZXJzaW9uIjogIjEuNi42MiIsCiAgICAibWFpbiI6ICIuL2Rpc3QvbWFpbi5sdWEiLAogICAgInJlcG9zaXRvcnkiOiAiaHR0cHM6Ly9naXRodWIuY29tL0Zvb3RhZ2VzdXMvV2luZFVJIiwK",
"ICAgICJkaXNjb3JkIjogImh0dHBzOi8vZGlzY29yZC5nZy9mdGdzLWRldmVsb3BtZW50LWh1Yi0xMzAwNjkyNTUyMDA1MTg5NjMyIiwKICAgICJhdXRob3IiOiAiRm9vdGFnZXN1cyIsCiAgICAiZGVzY3JpcHRpb24iOiAiUm9ibG94IFVJIExpYnJhcnkgZm9yIHNj",
"cmlwdHMiLAogICAgImxpY2Vuc2UiOiAiTUlUIiwKICAgICJzY3JpcHRzIjogewogICAgICAgICJkZXYiOiAiYmFzaCBidWlsZC9idWlsZC5zaCBkZXYgJElOUFVUX0ZJTEUiLAogICAgICAgICJidWlsZCI6ICJiYXNoIGJ1aWxkL2J1aWxkLnNoIGJ1aWxkICRJTlBV",
"VF9GSUxFIiwKICAgICAgICAibGl2ZSI6ICJweXRob24gLW0gaHR0cC5zZXJ2ZXIgODY0MiIsCiAgICAgICAgIndhdGNoIjogImNob2tpZGFyIC4gLWkgJ25vZGVfbW9kdWxlcycgLWkgJ2Rpc3QnIC1pICdidWlsZCcgLWMgJ25wbSBydW4gZGV2IC0tJyIsCiAgICAg",
"ICAgImxpdmUtYnVpbGQiOiAiY29uY3VycmVudGx5IFwibnBtIHJ1biBsaXZlXCIgXCJucG0gcnVuIHdhdGNoIC0tXCIiLAogICAgICAgICJleGFtcGxlLWxpdmUtYnVpbGQiOiAiSU5QVVRfRklMRT1tYWluX2V4YW1wbGUubHVhIG5wbSBydW4gbGl2ZS1idWlsZCIs",
"CiAgICAgICAgInVwZGF0ZXIiOiAicHl0aG9uIHVwZGF0ZXIvbWFpbi5weSIKICAgIH0sCiAgICAia2V5d29yZHMiOiBbCiAgICAgICAgInVpLWxpYnJhcnkiLAogICAgICAgICJ1aS1kZXNpZ24iLAogICAgICAgICJzY3JpcHQiLAogICAgICAgICJzY3JpcHQtaHVi",
"IiwKICAgICAgICAiZXhwbG9pdGluZyIKICAgIF0sCiAgICAiZGV2RGVwZW5kZW5jaWVzIjogewogICAgICAgICJjaG9raWRhci1jbGkiOiAiXjMuMC4wIiwKICAgICAgICAiY29uY3VycmVudGx5IjogIl45LjIuMCIKICAgIH0KfV1dZW5kIGZ1bmN0aW9uIGEuaigp",
"Cgpsb2NhbCBhYT17fQoKbG9jYWwgYWI9YS5sb2FkJ2InCmxvY2FsIGFjPWFiLk5ldwpsb2NhbCBhZD1hYi5Ud2VlbgoKCmZ1bmN0aW9uIGFhLk5ldyhhZSxhZixhZyxhaCxhaSxhaixhayxhbCkKYWg9YWggb3IiUHJpbWFyeSIKbG9jYWwgYW09YWwgb3Iobm90IGFr",
"IGFuZCAxMCBvciA5OSkKbG9jYWwgYW4KaWYgYWYgYW5kIGFmfj0iInRoZW4KYW49YWMoIkltYWdlTGFiZWwiLHsKSW1hZ2U9YWIuSWNvbihhZilbMV0sCkltYWdlUmVjdFNpemU9YWIuSWNvbihhZilbMl0uSW1hZ2VSZWN0U2l6ZSwKSW1hZ2VSZWN0T2Zmc2V0PWFi",
"Lkljb24oYWYpWzJdLkltYWdlUmVjdFBvc2l0aW9uLApTaXplPVVEaW0yLm5ldygwLDIxLDAsMjEpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkltYWdlQ29sb3IzPWFoPT0iV2hpdGUiYW5kIENvbG9yMy5uZXcoMCwwLDApb3IgbmlsLApJbWFnZVRyYW5zcGFy",
"ZW5jeT1haD09IldoaXRlImFuZC40IG9yIDAsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9YWh+PSJXaGl0ZSJhbmQiSWNvbiJvciBuaWwsCn0KfSkKZW5kCgpsb2NhbCBhbz1hYygiVGV4dEJ1dHRvbiIsewpTaXplPVVEaW0yLm5ldygwLDAsMSwwKSwKQXV0b21hdGlj",
"U2l6ZT0iWCIsClBhcmVudD1haSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xCn0sewphYi5OZXdSb3VuZEZyYW1lKGFtLCJTcXVpcmNsZSIsewpUaGVtZVRhZz17CkltYWdlQ29sb3IzPWFofj0iV2hpdGUiYW5kIkJ1dHRvbiJvciBuaWwsCn0sCkltYWdlQ29sb3Iz",
"PWFoPT0iV2hpdGUiYW5kIENvbG9yMy5uZXcoMSwxLDEpb3IgbmlsLApTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKTmFtZT0iU3F1aXJjbGUiLApJbWFnZVRyYW5zcGFyZW5jeT1haD09IlByaW1hcnkiYW5kIDAgb3IgYWg9PSJXaGl0ZSJhbmQgMCBvciAxCn0pLAoK",
"YWIuTmV3Um91bmRGcmFtZShhbSwiU3F1aXJjbGUiLHsKCgoKSW1hZ2VDb2xvcjM9Q29sb3IzLm5ldygxLDEsMSksClNpemU9VURpbTIubmV3KDEsMCwxLDApLApOYW1lPSJTcGVjaWFsIiwKSW1hZ2VUcmFuc3BhcmVuY3k9YWg9PSJTZWNvbmRhcnkiYW5kIDAuOTUg",
"b3IgMQp9KSwKCmFiLk5ld1JvdW5kRnJhbWUoYW0sIlNoYWRvdy1zbSIsewoKCgpJbWFnZUNvbG9yMz1Db2xvcjMubmV3KDAsMCwwKSwKU2l6ZT1VRGltMi5uZXcoMSwzLDEsMyksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGlt",
"Mi5uZXcoMC41LDAsMC41LDApLApOYW1lPSJTaGFkb3ciLAoKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKVmlzaWJsZT1ub3QgYWsKfSksCgphYi5OZXdSb3VuZEZyYW1lKGFtLG5vdCBhayBhbmQiU3F1aXJjbGVPdXRsaW5lIm9yIlNxdWlyY2xlT3V0bGluZTIiLHsKVGhl",
"bWVUYWc9ewpJbWFnZUNvbG9yMz1haH49IldoaXRlImFuZCJPdXRsaW5lIm9yIG5pbCwKfSwKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlQ29sb3IzPWFoPT0iV2hpdGUiYW5kIENvbG9yMy5uZXcoMCwwLDApb3IgbmlsLApJbWFnZVRyYW5zcGFyZW5jeT1h",
"aD09IlByaW1hcnkiYW5kLjk1IG9yLjg1LApOYW1lPSJTcXVpcmNsZU91dGxpbmUiLAp9LHsKYWMoIlVJR3JhZGllbnQiLHsKUm90YXRpb249NzAsCkNvbG9yPUNvbG9yU2VxdWVuY2UubmV3ewpDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMCxDb2xvcjMuZnJv",
"bVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDEuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLAp9LApUcmFuc3Bh",
"cmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsMC4xKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LDEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsMC4xKSwKfQp9KQp9KSwKCmFiLk5l",
"d1JvdW5kRnJhbWUoYW0sIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApOYW1lPSJGcmFtZSIsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9YWh+PSJXaGl0ZSJhbmQiVGV4dCJvciBuaWwKfSwKSW1hZ2VDb2xvcjM9YWg9PSJXaGl0ZSJhbmQgQ29s",
"b3IzLm5ldygwLDAsMClvciBuaWwsCkltYWdlVHJhbnNwYXJlbmN5PTEKfSx7CmFjKCJVSVBhZGRpbmciLHsKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCwxNiksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLDE2KSwKfSksCmFjKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERp",
"cmVjdGlvbj0iSG9yaXpvbnRhbCIsClBhZGRpbmc9VURpbS5uZXcoMCw4KSwKVmVydGljYWxBbGlnbm1lbnQ9IkNlbnRlciIsCkhvcml6b250YWxBbGlnbm1lbnQ9IkNlbnRlciIsCn0pLAphbiwKYWMoIlRleHRMYWJlbCIsewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5",
"PTEsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0LlNlbWlCb2xkKSwKVGV4dD1hZSBvciJCdXR0b24iLApUaGVtZVRhZz17ClRleHRDb2xvcjM9KGFofj0iUHJpbWFyeSJhbmQgYWh+PSJXaGl0ZSIpYW5kIlRleHQiLAp9LApUZXh0Q29s",
"b3IzPWFoPT0iUHJpbWFyeSJhbmQgQ29sb3IzLm5ldygxLDEsMSlvciBhaD09IldoaXRlImFuZCBDb2xvcjMubmV3KDAsMCwwKW9yIG5pbCwKQXV0b21hdGljU2l6ZT0iWFkiLApUZXh0U2l6ZT0xOCwKfSkKfSkKfSkKCmFiLkFkZFNpZ25hbChhby5Nb3VzZUVudGVy",
"LGZ1bmN0aW9uKCkKYWQoYW8uRnJhbWUsLjA0Nyx7SW1hZ2VUcmFuc3BhcmVuY3k9Ljk1fSk6UGxheSgpCmVuZCkKYWIuQWRkU2lnbmFsKGFvLk1vdXNlTGVhdmUsZnVuY3Rpb24oKQphZChhby5GcmFtZSwuMDQ3LHtJbWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgp",
"CmVuZCkKYWIuQWRkU2lnbmFsKGFvLk1vdXNlQnV0dG9uMVVwLGZ1bmN0aW9uKCkKaWYgYWogdGhlbgphajpDbG9zZSgpKCkKZW5kCmlmIGFnIHRoZW4KYWIuU2FmZUNhbGxiYWNrKGFnKQplbmQKZW5kKQoKcmV0dXJuIGFvCmVuZAoKCnJldHVybiBhYSBlbmQgZnVu",
"Y3Rpb24gYS5rKCkKbG9jYWwgYWE9e30KCmxvY2FsIGFiPWEubG9hZCdiJwpsb2NhbCBhYz1hYi5OZXcgbG9jYWwgYWQ9CmFiLlR3ZWVuCgoKZnVuY3Rpb24gYWEuTmV3KGFlLGFmLGFnLGFoLGFpLGFqLGFrLGFsKQphaD1haCBvciJJbnB1dCIKbG9jYWwgYW09YWsg",
"b3IgMTAKbG9jYWwgYW4KaWYgYWYgYW5kIGFmfj0iInRoZW4KYW49YWMoIkltYWdlTGFiZWwiLHsKSW1hZ2U9YWIuSWNvbihhZilbMV0sCkltYWdlUmVjdFNpemU9YWIuSWNvbihhZilbMl0uSW1hZ2VSZWN0U2l6ZSwKSW1hZ2VSZWN0T2Zmc2V0PWFiLkljb24oYWYp",
"WzJdLkltYWdlUmVjdFBvc2l0aW9uLApTaXplPVVEaW0yLm5ldygwLDIxLDAsMjEpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9Ikljb24iLAp9Cn0pCmVuZAoKbG9jYWwgYW89YWh+PSJJbnB1dCIKCmxvY2FsIGFwPWFj",
"KCJUZXh0Qm94Iix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKVGV4dFNpemU9MTcsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0LlJlZ3VsYXIpLApTaXplPVVEaW0yLm5ldygxLGFuIGFuZC0yOSBvciAwLDEsMCksClBsYWNlaG9s",
"ZGVyVGV4dD1hZSwKQ2xlYXJUZXh0T25Gb2N1cz1hbCBvciBmYWxzZSwKQ2xpcHNEZXNjZW5kYW50cz10cnVlLApUZXh0V3JhcHBlZD1hbywKTXVsdGlMaW5lPWFvLApUZXh0WEFsaWdubWVudD0iTGVmdCIsClRleHRZQWxpZ25tZW50PWFoPT0iSW5wdXQiYW5kIkNl",
"bnRlciJvciJUb3AiLAoKVGhlbWVUYWc9ewpQbGFjZWhvbGRlckNvbG9yMz0iUGxhY2Vob2xkZXJUZXh0IiwKVGV4dENvbG9yMz0iVGV4dCIsCn0sCn0pCgpsb2NhbCBhcT1hYygiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsNDIpLApQYXJlbnQ9YWcsCkJh",
"Y2tncm91bmRUcmFuc3BhcmVuY3k9MQp9LHsKYWMoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewphYi5OZXdSb3VuZEZyYW1lKGFtLCJTcXVpcmNsZSIsewpUaGVtZVRhZz17CkltYWdlQ29sb3Iz",
"PSJBY2NlbnQiLAp9LApTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VUcmFuc3BhcmVuY3k9Ljk3LAp9KSwKYWIuTmV3Um91bmRGcmFtZShhbSwiU3F1aXJjbGVPdXRsaW5lIix7ClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9Ik91dGxpbmUiLAp9LApTaXplPVVE",
"aW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VUcmFuc3BhcmVuY3k9Ljk1LAp9LHsKCgoKCgoKCgoKCgoKCn0pLAphYi5OZXdSb3VuZEZyYW1lKGFtLCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKTmFtZT0iRnJhbWUiLApJbWFnZUNvbG9yMz1Db2xv",
"cjMubmV3KDEsMSwxKSwKSW1hZ2VUcmFuc3BhcmVuY3k9Ljk1Cn0sewphYygiVUlQYWRkaW5nIix7ClBhZGRpbmdUb3A9VURpbS5uZXcoMCxhaD09IklucHV0ImFuZCAwIG9yIDEyKSwKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCwxMiksClBhZGRpbmdSaWdodD1VRGlt",
"Lm5ldygwLDEyKSwKUGFkZGluZ0JvdHRvbT1VRGltLm5ldygwLGFoPT0iSW5wdXQiYW5kIDAgb3IgMTIpLAp9KSwKYWMoIlVJTGlzdExheW91dCIsewpGaWxsRGlyZWN0aW9uPSJIb3Jpem9udGFsIiwKUGFkZGluZz1VRGltLm5ldygwLDgpLApWZXJ0aWNhbEFsaWdu",
"bWVudD1haD09IklucHV0ImFuZCJDZW50ZXIib3IiVG9wIiwKSG9yaXpvbnRhbEFsaWdubWVudD0iTGVmdCIsCn0pLAphbiwKYXAsCn0pCn0pCn0pCgoKCgoKCgoKCgppZiBhaiB0aGVuCmFiLkFkZFNpZ25hbChhcDpHZXRQcm9wZXJ0eUNoYW5nZWRTaWduYWwiVGV4",
"dCIsZnVuY3Rpb24oKQppZiBhaSB0aGVuCmFiLlNhZmVDYWxsYmFjayhhaSxhcC5UZXh0KQplbmQKZW5kKQplbHNlCmFiLkFkZFNpZ25hbChhcC5Gb2N1c0xvc3QsZnVuY3Rpb24oKQppZiBhaSB0aGVuCmFiLlNhZmVDYWxsYmFjayhhaSxhcC5UZXh0KQplbmQKZW5k",
"KQplbmQKCnJldHVybiBhcQplbmQKCgpyZXR1cm4gYWEgZW5kIGZ1bmN0aW9uIGEubCgpCmxvY2FsIGFhPWEubG9hZCdiJwpsb2NhbCBhYj1hYS5OZXcKbG9jYWwgYWM9YWEuVHdlZW4KCgoKbG9jYWwgYWQ9ewpIb2xkZXI9bmlsLAoKUGFyZW50PW5pbCwKfQoKZnVu",
"Y3Rpb24gYWQuSW5pdChhZSxhZikKV2luZG93PWFlCmFkLlBhcmVudD1hZgpyZXR1cm4gYWQKZW5kCgpmdW5jdGlvbiBhZC5DcmVhdGUoYWUsYWYpCmxvY2FsIGFnPXsKVUlDb3JuZXI9MjQsClVJUGFkZGluZz0xNSwKVUlFbGVtZW50cz17fQp9CgppZiBhZSB0aGVu",
"IGFnLlVJUGFkZGluZz0wIGVuZAppZiBhZSB0aGVuIGFnLlVJQ29ybmVyPTI2IGVuZAoKYWY9YWYgb3IiRGlhbG9nIgoKaWYgbm90IGFlIHRoZW4KYWcuVUlFbGVtZW50cy5GdWxsU2NyZWVuPWFiKCJGcmFtZSIsewpaSW5kZXg9OTk5LApCYWNrZ3JvdW5kVHJhbnNw",
"YXJlbmN5PTEsCkJhY2tncm91bmRDb2xvcjM9Q29sb3IzLmZyb21IZXgiIzAwMDAwMCIsClNpemU9VURpbTIubmV3KDEsMCwxLDApLApBY3RpdmU9ZmFsc2UsClZpc2libGU9ZmFsc2UsClBhcmVudD1hZC5QYXJlbnQgb3IoV2luZG93IGFuZCBXaW5kb3cuVUlFbGVt",
"ZW50cyBhbmQgV2luZG93LlVJRWxlbWVudHMuTWFpbiBhbmQgV2luZG93LlVJRWxlbWVudHMuTWFpbi5NYWluKQp9LHsKYWIoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygwLFdpbmRvdy5VSUNvcm5lcikKfSkKfSkKZW5kCgphZy5VSUVsZW1lbnRz",
"Lk1haW49YWIoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDAsMjgwLDAsMCksClRoZW1lVGFnPXsKQmFja2dyb3VuZENvbG9yMz1hZi4uIkJhY2tncm91bmQiLAp9LApBdXRvbWF0aWNTaXplPSJZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApWaXNpYmxlPWZh",
"bHNlLApaSW5kZXg9OTk5OTksCn0sewphYigiVUlQYWRkaW5nIix7ClBhZGRpbmdUb3A9VURpbS5uZXcoMCxhZy5VSVBhZGRpbmcpLApQYWRkaW5nTGVmdD1VRGltLm5ldygwLGFnLlVJUGFkZGluZyksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLGFnLlVJUGFkZGlu",
"ZyksClBhZGRpbmdCb3R0b209VURpbS5uZXcoMCxhZy5VSVBhZGRpbmcpLAp9KQp9KQoKYWcuVUlFbGVtZW50cy5NYWluQ29udGFpbmVyPWFhLk5ld1JvdW5kRnJhbWUoYWcuVUlDb3JuZXIsIlNxdWlyY2xlIix7ClZpc2libGU9ZmFsc2UsCgpJbWFnZVRyYW5zcGFy",
"ZW5jeT1hZSBhbmQgMC4xNSBvciAwLApQYXJlbnQ9YWUgYW5kIGFkLlBhcmVudCBvciBhZy5VSUVsZW1lbnRzLkZ1bGxTY3JlZW4sClBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLjUsMCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApBdXRvbWF0",
"aWNTaXplPSJYWSIsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9YWYuLiJCYWNrZ3JvdW5kIiwKSW1hZ2VUcmFuc3BhcmVuY3k9YWYuLiJCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5IiwKfSwKWkluZGV4PTk5OTksCn0sewoKCgoKCmFnLlVJRWxlbWVudHMuTWFpbiwKCgoK",
"CgoKCgoKCgoKCgoKCgoKCn0pCgpmdW5jdGlvbiBhZy5PcGVuKGFoKQppZiBub3QgYWUgdGhlbgphZy5VSUVsZW1lbnRzLkZ1bGxTY3JlZW4uVmlzaWJsZT10cnVlCmFnLlVJRWxlbWVudHMuRnVsbFNjcmVlbi5BY3RpdmU9dHJ1ZQplbmQKCnRhc2suc3Bhd24oZnVu",
"Y3Rpb24oKQphZy5VSUVsZW1lbnRzLk1haW5Db250YWluZXIuVmlzaWJsZT10cnVlCgppZiBub3QgYWUgdGhlbgphYyhhZy5VSUVsZW1lbnRzLkZ1bGxTY3JlZW4sMC4xLHtCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PS4zfSk6UGxheSgpCmVuZAphYyhhZy5VSUVsZW1l",
"bnRzLk1haW5Db250YWluZXIsMC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0wfSk6UGxheSgpCgoKdGFzay5zcGF3bihmdW5jdGlvbigpCnRhc2sud2FpdCgwLjA1KQphZy5VSUVsZW1lbnRzLk1haW4uVmlzaWJsZT10cnVlCmVuZCkKZW5kKQplbmQKZnVuY3Rpb24gYWcu",
"Q2xvc2UoYWgpCmlmIG5vdCBhZSB0aGVuCmFjKGFnLlVJRWxlbWVudHMuRnVsbFNjcmVlbiwwLjEse0JhY2tncm91bmRUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQphZy5VSUVsZW1lbnRzLkZ1bGxTY3JlZW4uQWN0aXZlPWZhbHNlCnRhc2suc3Bhd24oZnVuY3Rpb24o",
"KQp0YXNrLndhaXQoLjEpCmFnLlVJRWxlbWVudHMuRnVsbFNjcmVlbi5WaXNpYmxlPWZhbHNlCmVuZCkKZW5kCmFnLlVJRWxlbWVudHMuTWFpbi5WaXNpYmxlPWZhbHNlCgphYyhhZy5VSUVsZW1lbnRzLk1haW5Db250YWluZXIsMC4xLHtJbWFnZVRyYW5zcGFyZW5j",
"eT0xfSk6UGxheSgpCgoKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQp0YXNrLndhaXQoLjEpCmlmIG5vdCBhZSB0aGVuCmFnLlVJRWxlbWVudHMuRnVsbFNjcmVlbjpEZXN0cm95KCkKZWxzZQphZy5VSUVsZW1lbnRzLk1haW5Db250YWluZXI6RGVzdHJveSgpCmVuZApl",
"bmQpCgpyZXR1cm4gZnVuY3Rpb24oKWVuZAplbmQKCgpyZXR1cm4gYWcKZW5kCgpyZXR1cm4gYWQgZW5kIGZ1bmN0aW9uIGEubSgpCmxvY2FsIGFhPXt9CgoKbG9jYWwgYWI9YS5sb2FkJ2InCmxvY2FsIGFjPWFiLk5ldwpsb2NhbCBhZD1hYi5Ud2VlbgoKbG9jYWwg",
"YWU9YS5sb2FkJ2onLk5ldwpsb2NhbCBhZj1hLmxvYWQnaycuTmV3CgpmdW5jdGlvbiBhYS5uZXcoYWcsYWgsYWksYWopCmxvY2FsIGFrPWEubG9hZCdsJy5Jbml0KG5pbCxhZy5XaW5kVUkuU2NyZWVuR3VpLktleVN5c3RlbSkKbG9jYWwgYWw9YWsuQ3JlYXRlKHRy",
"dWUpCgpsb2NhbCBhbT17fQoKbG9jYWwgYW4KCmxvY2FsIGFvPShhZy5LZXlTeXN0ZW0uVGh1bWJuYWlsIGFuZCBhZy5LZXlTeXN0ZW0uVGh1bWJuYWlsLldpZHRoKW9yIDIwMAoKbG9jYWwgYXA9NDMwCmlmIGFnLktleVN5c3RlbS5UaHVtYm5haWwgYW5kIGFnLktl",
"eVN5c3RlbS5UaHVtYm5haWwuSW1hZ2UgdGhlbgphcD00MzArKGFvLzIpCmVuZAoKYWwuVUlFbGVtZW50cy5NYWluLkF1dG9tYXRpY1NpemU9IlkiCmFsLlVJRWxlbWVudHMuTWFpbi5TaXplPVVEaW0yLm5ldygwLGFwLDAsMCkKCmxvY2FsIGFxCgppZiBhZy5JY29u",
"IHRoZW4KCmFxPWFiLkltYWdlKAphZy5JY29uLAphZy5UaXRsZS4uIjoiLi5hZy5JY29uLAowLAoiVGVtcCIsCiJLZXlTeXN0ZW0iLAphZy5JY29uVGhlbWVkCikKYXEuU2l6ZT1VRGltMi5uZXcoMCwyNCwwLDI0KQphcS5MYXlvdXRPcmRlcj0tMQplbmQKCmxvY2Fs",
"IGFyPWFjKCJUZXh0TGFiZWwiLHsKQXV0b21hdGljU2l6ZT0iWFkiLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRleHQ9YWcuS2V5U3lzdGVtLlRpdGxlIG9yIGFnLlRpdGxlLApGb250RmFjZT1Gb250Lm5ldyhhYi5Gb250LEVudW0uRm9udFdlaWdodC5TZW1p",
"Qm9sZCksClRoZW1lVGFnPXsKVGV4dENvbG9yMz0iVGV4dCIsCn0sClRleHRTaXplPTIwCn0pCgpsb2NhbCBhcz1hYygiVGV4dExhYmVsIix7CkF1dG9tYXRpY1NpemU9IlhZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApUZXh0PSJLZXkgU3lzdGVtIiwKQW5j",
"aG9yUG9pbnQ9VmVjdG9yMi5uZXcoMSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMSwwLDAuNSwwKSwKVGV4dFRyYW5zcGFyZW5jeT0xLApGb250RmFjZT1Gb250Lm5ldyhhYi5Gb250LEVudW0uRm9udFdlaWdodC5NZWRpdW0pLApUaGVtZVRhZz17ClRleHRDb2xv",
"cjM9IlRleHQiLAp9LApUZXh0U2l6ZT0xNgp9KQoKbG9jYWwgYXQ9YWMoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQXV0b21hdGljU2l6ZT0iWFkiLAp9LHsKYWMoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsMTQpLApGaWxs",
"RGlyZWN0aW9uPSJIb3Jpem9udGFsIiwKVmVydGljYWxBbGlnbm1lbnQ9IkNlbnRlciIKfSksCmFxLGFyCn0pCgpsb2NhbCBhdT1hYygiRnJhbWUiLHsKQXV0b21hdGljU2l6ZT0iWSIsClNpemU9VURpbTIubmV3KDEsMCwwLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJl",
"bmN5PTEsCn0sewoKCgoKCmF0LGFzLAp9KQoKbG9jYWwgYXY9YWYoIkVudGVyIEtleSIsImtleSIsbmlsLCJJbnB1dCIsZnVuY3Rpb24oYXYpCmFuPWF2CmVuZCkKCmxvY2FsIGF3CmlmIGFnLktleVN5c3RlbS5Ob3RlIGFuZCBhZy5LZXlTeXN0ZW0uTm90ZX49IiJ0",
"aGVuCmF3PWFjKCJUZXh0TGFiZWwiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApGb250RmFjZT1Gb250Lm5ldyhhYi5Gb250LEVudW0uRm9udFdlaWdodC5NZWRpdW0pLApUZXh0WEFsaWdubWVudD0iTGVmdCIsClRleHQ9YWcu",
"S2V5U3lzdGVtLk5vdGUsClRleHRTaXplPTE4LApUZXh0VHJhbnNwYXJlbmN5PS40LApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiLAp9LApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClJpY2hUZXh0PXRydWUsClRleHRXcmFwcGVkPXRydWUsCn0pCmVuZAoK",
"bG9jYWwgYXg9YWMoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDQyKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKYWMoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQXV0b21hdGljU2l6ZT0iWCIsClNpemU9VURpbTIubmV3",
"KDAsMCwxLDApLAp9LHsKYWMoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsOSksCkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLAp9KQp9KQp9KQoKCmxvY2FsIGF5CmlmIGFnLktleVN5c3RlbS5UaHVtYm5haWwgYW5kIGFnLktleVN5c3RlbS5U",
"aHVtYm5haWwuSW1hZ2UgdGhlbgpsb2NhbCBhegppZiBhZy5LZXlTeXN0ZW0uVGh1bWJuYWlsLlRpdGxlIHRoZW4KYXo9YWMoIlRleHRMYWJlbCIsewpUZXh0PWFnLktleVN5c3RlbS5UaHVtYm5haWwuVGl0bGUsClRoZW1lVGFnPXsKVGV4dENvbG9yMz0iVGV4dCIs",
"Cn0sClRleHRTaXplPTE4LApGb250RmFjZT1Gb250Lm5ldyhhYi5Gb250LEVudW0uRm9udFdlaWdodC5NZWRpdW0pLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkF1dG9tYXRpY1NpemU9IlhZIiwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksClBv",
"c2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLjUsMCksCn0pCmVuZApheT1hYygiSW1hZ2VMYWJlbCIsewpJbWFnZT1hZy5LZXlTeXN0ZW0uVGh1bWJuYWlsLkltYWdlLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIubmV3KDAsYW8sMSwtMTIpLApQ",
"b3NpdGlvbj1VRGltMi5uZXcoMCw2LDAsNiksClBhcmVudD1hbC5VSUVsZW1lbnRzLk1haW4sClNjYWxlVHlwZT0iQ3JvcCIKfSx7CmF6LAphYygiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsMjApLAp9KQp9KQplbmQKCmFjKCJGcmFtZSIsewoK",
"U2l6ZT1VRGltMi5uZXcoMSxheSBhbmQtYW8gb3IgMCwxLDApLApQb3NpdGlvbj1VRGltMi5uZXcoMCxheSBhbmQgYW8gb3IgMCwwLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBhcmVudD1hbC5VSUVsZW1lbnRzLk1haW4KfSx7CmFjKCJGcmFtZSIsewoK",
"U2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKfSx7CmFjKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDE4KSwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLAp9KSwKYXUsCmF3LAphdiwKYXgsCmFjKCJV",
"SVBhZGRpbmciLHsKUGFkZGluZ1RvcD1VRGltLm5ldygwLDE2KSwKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCwxNiksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLDE2KSwKUGFkZGluZ0JvdHRvbT1VRGltLm5ldygwLDE2KSwKfSkKfSksCn0pCgoKCgoKbG9jYWwgYXo9",
"YWUoIkV4aXQiLCJsb2ctb3V0IixmdW5jdGlvbigpCmFsOkNsb3NlKCkoKQplbmQsIlRlcnRpYXJ5IixheC5GcmFtZSkKCmlmIGF5IHRoZW4KYXouUGFyZW50PWF5CmF6LlNpemU9VURpbTIubmV3KDAsMCwwLDQyKQphei5Qb3NpdGlvbj1VRGltMi5uZXcoMCwxMCwx",
"LC0xMCkKYXouQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMCwxKQplbmQKCmlmIGFnLktleVN5c3RlbS5VUkwgdGhlbgphZSgiR2V0IGtleSIsImtleSIsZnVuY3Rpb24oKQpzZXRjbGlwYm9hcmQoYWcuS2V5U3lzdGVtLlVSTCkKZW5kLCJTZWNvbmRhcnkiLGF4LkZy",
"YW1lKQplbmQKCmlmIGFnLktleVN5c3RlbS5BUEkgdGhlbgoKCgoKCgoKCmxvY2FsIGFBPTI0MApsb2NhbCBhQj1mYWxzZQpsb2NhbCBhQz1hZSgiR2V0IGtleSIsImtleSIsbmlsLCJTZWNvbmRhcnkiLGF4LkZyYW1lKQoKbG9jYWwgYUQ9YWIuTmV3Um91bmRGcmFt",
"ZSg5OSwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMCwxLDEsMCksClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlRleHQiLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0uOSwKfSkKCmFjKCJGcmFtZSIsewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURp",
"bTIubmV3KDAsMCwxLDApLApBdXRvbWF0aWNTaXplPSJYIiwKUGFyZW50PWFDLkZyYW1lLAp9LHsKYUQsCmFjKCJVSVBhZGRpbmciLHsKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCw1KSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsNSksCn0pCn0pCgpsb2NhbCBhRT1h",
"Yi5JbWFnZSgKImNoZXZyb24tZG93biIsCiJjaGV2cm9uLWRvd24iLAowLAoiVGVtcCIsCiJLZXlTeXN0ZW0iLAp0cnVlCikKCmFFLlNpemU9VURpbTIubmV3KDEsMCwxLDApCgphYygiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMCwyMSwwLDIxKSwKUGFyZW50PWFD",
"LkZyYW1lLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewphRQp9KQoKbG9jYWwgYUY9YWIuTmV3Um91bmRGcmFtZSgxNSwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApUaGVtZVRhZz17CkltYWdlQ29s",
"b3IzPSJCYWNrZ3JvdW5kIiwKfSwKfSx7CmFjKCJVSVBhZGRpbmciLHsKUGFkZGluZ1RvcD1VRGltLm5ldygwLDUpLApQYWRkaW5nTGVmdD1VRGltLm5ldygwLDUpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCw1KSwKUGFkZGluZ0JvdHRvbT1VRGltLm5ldygwLDUp",
"LAp9KSwKYWMoIlVJTGlzdExheW91dCIsewpGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsClBhZGRpbmc9VURpbS5uZXcoMCw1KSwKfSkKfSkKCmxvY2FsIGI9YWMoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMCxhQSww",
"LDApLApDbGlwc0Rlc2NlbmRhbnRzPXRydWUsCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDEsMCksClBhcmVudD1hQywKUG9zaXRpb249VURpbTIubmV3KDEsMCwxLDE1KQp9LHsKYUYKfSkKCmFjKCJUZXh0TGFiZWwiLHsKVGV4dD0iU2VsZWN0IFNlcnZpY2UiLApC",
"YWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksClRoZW1lVGFnPXtUZXh0Q29sb3IzPSJUZXh0In0sClRleHRUcmFuc3BhcmVuY3k9MC4yLApUZXh0U2l6ZT0xNiwKU2l6ZT1VRGlt",
"Mi5uZXcoMSwwLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApUZXh0V3JhcHBlZD10cnVlLApUZXh0WEFsaWdubWVudD0iTGVmdCIsClBhcmVudD1hRiwKfSx7CmFjKCJVSVBhZGRpbmciLHsKUGFkZGluZ1RvcD1VRGltLm5ldygwLDEwKSwKUGFkZGluZ0xlZnQ9VURp",
"bS5uZXcoMCwxMCksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLDEwKSwKUGFkZGluZ0JvdHRvbT1VRGltLm5ldygwLDEwKSwKfSkKfSkKCmZvciBkLGYgaW4gbmV4dCxhZy5LZXlTeXN0ZW0uQVBJIGRvCmxvY2FsIGc9YWcuV2luZFVJLlNlcnZpY2VzW2YuVHlwZV0K",
"aWYgZyB0aGVuCmxvY2FsIGg9e30KZm9yIGosbCBpbiBuZXh0LGcuQXJncyBkbwp0YWJsZS5pbnNlcnQoaCxmW2xdKQplbmQKCmxvY2FsIG09Zy5OZXcodGFibGUudW5wYWNrKGgpKQptLlR5cGU9Zi5UeXBlCnRhYmxlLmluc2VydChhbSxtKQoKbG9jYWwgcD1hYi5J",
"bWFnZSgKZi5JY29uIG9yIGcuSWNvbiBvciBJY29uc1tmLlR5cGVdb3IidXNlciIsCmYuSWNvbiBvciBnLkljb24gb3IgSWNvbnNbZi5UeXBlXW9yInVzZXIiLAowLAoiVGVtcCIsCiJLZXlTeXN0ZW0iLAp0cnVlCikKcC5TaXplPVVEaW0yLm5ldygwLDI0LDAsMjQp",
"Cgpsb2NhbCByPWFiLk5ld1JvdW5kRnJhbWUoMTAsIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDApLApUaGVtZVRhZz17SW1hZ2VDb2xvcjM9IlRleHQifSwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKUGFyZW50PWFGLApBdXRvbWF0aWNTaXplPSJZIiwK",
"fSx7CmFjKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClBhZGRpbmc9VURpbS5uZXcoMCwxMCksClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLAp9KSwKcCwKYWMoIlVJUGFkZGluZyIsewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAs",
"MTApLApQYWRkaW5nTGVmdD1VRGltLm5ldygwLDEwKSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsMTApLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsMTApLAp9KSwKYWMoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXco",
"MSwtMzQsMCwwKSwKQXV0b21hdGljU2l6ZT0iWSIsCn0sewphYygiVUlMaXN0TGF5b3V0Iix7CkZpbGxEaXJlY3Rpb249IlZlcnRpY2FsIiwKUGFkZGluZz1VRGltLm5ldygwLDUpLApIb3Jpem9udGFsQWxpZ25tZW50PSJDZW50ZXIiLAp9KSwKYWMoIlRleHRMYWJl",
"bCIsewpUZXh0PWYuVGl0bGUgb3IgZy5OYW1lLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksClRoZW1lVGFnPXtUZXh0Q29sb3IzPSJUZXh0In0sClRleHRUcmFuc3BhcmVu",
"Y3k9MC4wNSwKVGV4dFNpemU9MTgsClNpemU9VURpbTIubmV3KDEsMCwwLDApLApBdXRvbWF0aWNTaXplPSJZIiwKVGV4dFdyYXBwZWQ9dHJ1ZSwKVGV4dFhBbGlnbm1lbnQ9IkxlZnQiLAp9KSwKYWMoIlRleHRMYWJlbCIsewpUZXh0PWYuRGVzYyBvciIiLApCYWNr",
"Z3JvdW5kVHJhbnNwYXJlbmN5PTEsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0LlJlZ3VsYXIpLApUaGVtZVRhZz17VGV4dENvbG9yMz0iVGV4dCJ9LApUZXh0VHJhbnNwYXJlbmN5PTAuMiwKVGV4dFNpemU9MTYsClNpemU9VURpbTIu",
"bmV3KDEsMCwwLDApLApBdXRvbWF0aWNTaXplPSJZIiwKVGV4dFdyYXBwZWQ9dHJ1ZSwKVmlzaWJsZT1mLkRlc2MgYW5kIHRydWUgb3IgZmFsc2UsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKfSkKfSkKfSx0cnVlKQoKYWIuQWRkU2lnbmFsKHIuTW91c2VFbnRlcixm",
"dW5jdGlvbigpCmFkKHIsMC4wOCx7SW1hZ2VUcmFuc3BhcmVuY3k9Ljk1fSk6UGxheSgpCmVuZCkKYWIuQWRkU2lnbmFsKHIuSW5wdXRFbmRlZCxmdW5jdGlvbigpCmFkKHIsMC4wOCx7SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQplbmQpCmFiLkFkZFNpZ25h",
"bChyLk1vdXNlQnV0dG9uMUNsaWNrLGZ1bmN0aW9uKCkKbS5Db3B5KCkKYWcuV2luZFVJOk5vdGlmeXsKVGl0bGU9IktleSBTeXN0ZW0iLApDb250ZW50PSJLZXkgbGluayBjb3BpZWQgdG8gY2xpcGJvYXJkLiIsCkltYWdlPSJrZXkiLAp9CmVuZCkKZW5kCmVuZAoK",
"YWIuQWRkU2lnbmFsKGFDLk1vdXNlQnV0dG9uMUNsaWNrLGZ1bmN0aW9uKCkKaWYgbm90IGFCIHRoZW4KYWQoYiwuMyx7U2l6ZT1VRGltMi5uZXcoMCxhQSwwLGFGLkFic29sdXRlU2l6ZS5ZKzEpfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGly",
"ZWN0aW9uLk91dCk6UGxheSgpCmFkKGFFLC4zLHtSb3RhdGlvbj0xODB9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKZWxzZQphZChiLC4yNSx7U2l6ZT1VRGltMi5uZXcoMCxhQSwwLDApfSxFbnVtLkVhc2lu",
"Z1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmFkKGFFLC4yNSx7Um90YXRpb249MH0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplbmQKYUI9bm90IGFCCmVuZCkKCmVuZAoK",
"bG9jYWwgZnVuY3Rpb24gaGFuZGxlU3VjY2VzcyhhQSkKYWw6Q2xvc2UoKSgpCndyaXRlZmlsZSgoYWcuRm9sZGVyIG9yIlRlbXAiKS4uIi8iLi5haC4uIi5rZXkiLHRvc3RyaW5nKGFBKSkKdGFzay53YWl0KC40KQphaSh0cnVlKQplbmQKCmxvY2FsIGFBPWFlKCJT",
"dWJtaXQiLCJhcnJvdy1yaWdodCIsZnVuY3Rpb24oKQpsb2NhbCBhQT10b3N0cmluZyhhbiBvciJlbXB0eSIpbG9jYWwgYUI9CmFnLkZvbGRlciBvciBhZy5UaXRsZQoKaWYgYWcuS2V5U3lzdGVtLktleVZhbGlkYXRvciB0aGVuCmxvY2FsIGFDPWFnLktleVN5c3Rl",
"bS5LZXlWYWxpZGF0b3IoYUEpCgppZiBhQyB0aGVuCmlmIGFnLktleVN5c3RlbS5TYXZlS2V5IHRoZW4KaGFuZGxlU3VjY2VzcyhhQSkKZWxzZQphbDpDbG9zZSgpKCkKdGFzay53YWl0KC40KQphaSh0cnVlKQplbmQKZWxzZQphZy5XaW5kVUk6Tm90aWZ5ewpUaXRs",
"ZT0iS2V5IFN5c3RlbS4gRXJyb3IiLApDb250ZW50PSJJbnZhbGlkIGtleS4iLApJY29uPSJ0cmlhbmdsZS1hbGVydCIsCn0KZW5kCmVsc2VpZiBub3QgYWcuS2V5U3lzdGVtLkFQSSB0aGVuCmxvY2FsIGFDPXR5cGUoYWcuS2V5U3lzdGVtLktleSk9PSJ0YWJsZSIK",
"YW5kIHRhYmxlLmZpbmQoYWcuS2V5U3lzdGVtLktleSxhQSkKb3IgYWcuS2V5U3lzdGVtLktleT09YUEKCmlmIGFDIHRoZW4KaWYgYWcuS2V5U3lzdGVtLlNhdmVLZXkgdGhlbgpoYW5kbGVTdWNjZXNzKGFBKQplbHNlCmFsOkNsb3NlKCkoKQp0YXNrLndhaXQoLjQp",
"CmFpKHRydWUpCmVuZAplbmQKZWxzZQpsb2NhbCBhQyxhRApmb3IgYUUsYUYgaW4gbmV4dCxhbSBkbwpsb2NhbCBiLGQ9YUYuVmVyaWZ5KGFBKQppZiBiIHRoZW4KYUMsYUQ9dHJ1ZSxkCmJyZWFrCmVuZAphRD1kCmVuZAoKaWYgYUMgdGhlbgpoYW5kbGVTdWNjZXNz",
"KGFBKQplbHNlCmFnLldpbmRVSTpOb3RpZnl7ClRpdGxlPSJLZXkgU3lzdGVtLiBFcnJvciIsCkNvbnRlbnQ9YUQsCkljb249InRyaWFuZ2xlLWFsZXJ0IiwKfQplbmQKZW5kCmVuZCwiUHJpbWFyeSIsYXgpCgphQS5BbmNob3JQb2ludD1WZWN0b3IyLm5ldygxLDAu",
"NSkKYUEuUG9zaXRpb249VURpbTIubmV3KDEsMCwwLjUsMCkKCgoKCgoKCgoKCmFsOk9wZW4oKQplbmQKCnJldHVybiBhYSBlbmQgZnVuY3Rpb24gYS5uKCkKCgoKbG9jYWwgYWE9KGNsb25lcmVmIG9yIGNsb25lcmVmZXJlbmNlIG9yIGZ1bmN0aW9uKGFhKXJldHVy",
"biBhYSBlbmQpCgoKbG9jYWwgZnVuY3Rpb24gbWFwKGFiLGFjLGFkLGFlLGFmKQpyZXR1cm4oYWItYWMpKihhZi1hZSkvKGFkLWFjKSthZQplbmQKCmxvY2FsIGZ1bmN0aW9uIHZpZXdwb3J0UG9pbnRUb1dvcmxkKGFiLGFjKQpsb2NhbCBhZD1hYShnYW1lOkdldFNl",
"cnZpY2UiV29ya3NwYWNlIikuQ3VycmVudENhbWVyYTpTY3JlZW5Qb2ludFRvUmF5KGFiLlgsYWIuWSkKcmV0dXJuIGFkLk9yaWdpbithZC5EaXJlY3Rpb24qYWMKZW5kCgpsb2NhbCBmdW5jdGlvbiBnZXRPZmZzZXQoKQpsb2NhbCBhYj1hYShnYW1lOkdldFNlcnZp",
"Y2UiV29ya3NwYWNlIikuQ3VycmVudENhbWVyYS5WaWV3cG9ydFNpemUuWQpyZXR1cm4gbWFwKGFiLDAsMjU2MCw4LDU2KQplbmQKCnJldHVybnt2aWV3cG9ydFBvaW50VG9Xb3JsZCxnZXRPZmZzZXR9ZW5kIGZ1bmN0aW9uIGEubygpCgoKCmxvY2FsIGFhPShjbG9u",
"ZXJlZiBvciBjbG9uZXJlZmVyZW5jZSBvciBmdW5jdGlvbihhYSlyZXR1cm4gYWEgZW5kKQoKCmxvY2FsIGFiPWEubG9hZCdiJwpsb2NhbCBhYz1hYi5OZXcKCgpsb2NhbCBhZCxhZT11bnBhY2soYS5sb2FkJ24nKQpsb2NhbCBhZj1JbnN0YW5jZS5uZXcoIkZvbGRl",
"ciIsYWEoZ2FtZTpHZXRTZXJ2aWNlIldvcmtzcGFjZSIpLkN1cnJlbnRDYW1lcmEpCgoKbG9jYWwgZnVuY3Rpb24gY3JlYXRlQWNyeWxpYygpCmxvY2FsIGFnPWFjKCJQYXJ0Iix7Ck5hbWU9IkJvZHkiLApDb2xvcj1Db2xvcjMubmV3KDAsMCwwKSwKTWF0ZXJpYWw9",
"RW51bS5NYXRlcmlhbC5HbGFzcywKU2l6ZT1WZWN0b3IzLm5ldygxLDEsMCksCkFuY2hvcmVkPXRydWUsCkNhbkNvbGxpZGU9ZmFsc2UsCkxvY2tlZD10cnVlLApDYXN0U2hhZG93PWZhbHNlLApUcmFuc3BhcmVuY3k9MC45OCwKfSx7CmFjKCJTcGVjaWFsTWVzaCIs",
"ewpNZXNoVHlwZT1FbnVtLk1lc2hUeXBlLkJyaWNrLApPZmZzZXQ9VmVjdG9yMy5uZXcoMCwwLC0xRS02KSwKfSksCn0pCgpyZXR1cm4gYWcKZW5kCgoKbG9jYWwgZnVuY3Rpb24gY3JlYXRlQWNyeWxpY0JsdXIoYWcpCmxvY2FsIGFoPXt9CgphZz1hZyBvciAwLjAw",
"MQpsb2NhbCBhaT17CnRvcExlZnQ9VmVjdG9yMi5uZXcoKSwKdG9wUmlnaHQ9VmVjdG9yMi5uZXcoKSwKYm90dG9tUmlnaHQ9VmVjdG9yMi5uZXcoKSwKfQpsb2NhbCBhaj1jcmVhdGVBY3J5bGljKCkKYWouUGFyZW50PWFmCgpsb2NhbCBmdW5jdGlvbiB1cGRhdGVQ",
"b3NpdGlvbnMoYWssYWwpCmFpLnRvcExlZnQ9YWwKYWkudG9wUmlnaHQ9YWwrVmVjdG9yMi5uZXcoYWsuWCwwKQphaS5ib3R0b21SaWdodD1hbCthawplbmQKCmxvY2FsIGZ1bmN0aW9uIHJlbmRlcigpCmxvY2FsIGFrPWFhKGdhbWU6R2V0U2VydmljZSJXb3Jrc3Bh",
"Y2UiKS5DdXJyZW50Q2FtZXJhCmlmIGFrIHRoZW4KYWs9YWsuQ0ZyYW1lCmVuZApsb2NhbCBhbD1hawppZiBub3QgYWwgdGhlbgphbD1DRnJhbWUubmV3KCkKZW5kCgpsb2NhbCBhbT1hbApsb2NhbCBhbj1haS50b3BMZWZ0CmxvY2FsIGFvPWFpLnRvcFJpZ2h0Cmxv",
"Y2FsIGFwPWFpLmJvdHRvbVJpZ2h0Cgpsb2NhbCBhcT1hZChhbixhZykKbG9jYWwgYXI9YWQoYW8sYWcpCmxvY2FsIGFzPWFkKGFwLGFnKQoKbG9jYWwgYXQ9KGFyLWFxKS5NYWduaXR1ZGUKbG9jYWwgYXU9KGFyLWFzKS5NYWduaXR1ZGUKCmFqLkNGcmFtZT0KQ0Zy",
"YW1lLmZyb21NYXRyaXgoKGFxK2FzKS8yLGFtLlhWZWN0b3IsYW0uWVZlY3RvcixhbS5aVmVjdG9yKQphai5NZXNoLlNjYWxlPVZlY3RvcjMubmV3KGF0LGF1LDApCmVuZAoKbG9jYWwgZnVuY3Rpb24gb25DaGFuZ2UoYWspCmxvY2FsIGFsPWFlKCkKbG9jYWwgYW09",
"YWsuQWJzb2x1dGVTaXplLVZlY3RvcjIubmV3KGFsLGFsKQpsb2NhbCBhbj1hay5BYnNvbHV0ZVBvc2l0aW9uK1ZlY3RvcjIubmV3KGFsLzIsYWwvMikKCnVwZGF0ZVBvc2l0aW9ucyhhbSxhbikKdGFzay5zcGF3bihyZW5kZXIpCmVuZAoKbG9jYWwgZnVuY3Rpb24g",
"cmVuZGVyT25DaGFuZ2UoKQpsb2NhbCBhaz1hYShnYW1lOkdldFNlcnZpY2UiV29ya3NwYWNlIikuQ3VycmVudENhbWVyYQppZiBub3QgYWsgdGhlbgpyZXR1cm4KZW5kCgp0YWJsZS5pbnNlcnQoYWgsYWs6R2V0UHJvcGVydHlDaGFuZ2VkU2lnbmFsIkNGcmFtZSI6",
"Q29ubmVjdChyZW5kZXIpKQp0YWJsZS5pbnNlcnQoYWgsYWs6R2V0UHJvcGVydHlDaGFuZ2VkU2lnbmFsIlZpZXdwb3J0U2l6ZSI6Q29ubmVjdChyZW5kZXIpKQp0YWJsZS5pbnNlcnQoYWgsYWs6R2V0UHJvcGVydHlDaGFuZ2VkU2lnbmFsIkZpZWxkT2ZWaWV3IjpD",
"b25uZWN0KHJlbmRlcikpCnRhc2suc3Bhd24ocmVuZGVyKQplbmQKCmFqLkRlc3Ryb3lpbmc6Q29ubmVjdChmdW5jdGlvbigpCmZvciBhayxhbCBpbiBhaCBkbwpwY2FsbChmdW5jdGlvbigpCmFsOkRpc2Nvbm5lY3QoKQplbmQpCmVuZAplbmQpCgpyZW5kZXJPbkNo",
"YW5nZSgpCgpyZXR1cm4gb25DaGFuZ2UsYWoKZW5kCgpyZXR1cm4gZnVuY3Rpb24oYWcpCmxvY2FsIGFoPXt9CmxvY2FsIGFpLGFqPWNyZWF0ZUFjcnlsaWNCbHVyKGFnKQoKbG9jYWwgYWs9YWMoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6",
"ZT1VRGltMi5mcm9tU2NhbGUoMSwxKSwKfSkKCmFiLkFkZFNpZ25hbChhazpHZXRQcm9wZXJ0eUNoYW5nZWRTaWduYWwiQWJzb2x1dGVQb3NpdGlvbiIsZnVuY3Rpb24oKQphaShhaykKZW5kKQoKYWIuQWRkU2lnbmFsKGFrOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25h",
"bCJBYnNvbHV0ZVNpemUiLGZ1bmN0aW9uKCkKYWkoYWspCmVuZCkKCmFoLkFkZFBhcmVudD1mdW5jdGlvbihhbCkKYWIuQWRkU2lnbmFsKGFsOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJWaXNpYmxlIixmdW5jdGlvbigpCmFoLlNldFZpc2liaWxpdHkoYWwuVmlz",
"aWJsZSkKZW5kKQplbmQKCmFoLlNldFZpc2liaWxpdHk9ZnVuY3Rpb24oYWwpCmFqLlRyYW5zcGFyZW5jeT1hbCBhbmQgMC45OCBvciAxCmVuZAoKYWguRnJhbWU9YWsKYWguTW9kZWw9YWoKCnJldHVybiBhaAplbmQgZW5kIGZ1bmN0aW9uIGEucCgpCgoKCmxvY2Fs",
"IGFhPWEubG9hZCdiJwpsb2NhbCBhYj1hLmxvYWQnbycKCmxvY2FsIGFjPWFhLk5ldwoKcmV0dXJuIGZ1bmN0aW9uKGFkKQpsb2NhbCBhZT17fQoKYWUuRnJhbWU9YWMoIkZyYW1lIix7ClNpemU9VURpbTIuZnJvbVNjYWxlKDEsMSksCkJhY2tncm91bmRUcmFuc3Bh",
"cmVuY3k9MSwKQmFja2dyb3VuZENvbG9yMz1Db2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSksCkJvcmRlclNpemVQaXhlbD0wLAp9LHsKCgoKCgoKCgoKCgoKYWMoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygwLDgpLAp9KSwKCmFjKCJGcmFtZSIs",
"ewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIuZnJvbVNjYWxlKDEsMSksCk5hbWU9IkJhY2tncm91bmQiLApUaGVtZVRhZz17CkJhY2tncm91bmRDb2xvcjM9IkFjcnlsaWNNYWluIiwKfSwKfSx7CmFjKCJVSUNvcm5lciIsewpDb3JuZXJSYWRp",
"dXM9VURpbS5uZXcoMCw4KSwKfSksCn0pLAoKYWMoIkZyYW1lIix7CkJhY2tncm91bmRDb2xvcjM9Q29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIuZnJvbVNjYWxlKDEsMSksCn0sewoKCgoKCgoK",
"CgoKfSksCgphYygiSW1hZ2VMYWJlbCIsewpJbWFnZT0icmJ4YXNzZXRpZDovLzk5NjgzNDQxMDUiLApJbWFnZVRyYW5zcGFyZW5jeT0wLjk4LApTY2FsZVR5cGU9RW51bS5TY2FsZVR5cGUuVGlsZSwKVGlsZVNpemU9VURpbTIubmV3KDAsMTI4LDAsMTI4KSwKU2l6",
"ZT1VRGltMi5mcm9tU2NhbGUoMSwxKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKYWMoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygwLDgpLAp9KSwKfSksCgphYygiSW1hZ2VMYWJlbCIsewpJbWFnZT0icmJ4YXNzZXRpZDovLzk5Njgz",
"NDQyMjciLApJbWFnZVRyYW5zcGFyZW5jeT0wLjksClNjYWxlVHlwZT1FbnVtLlNjYWxlVHlwZS5UaWxlLApUaWxlU2l6ZT1VRGltMi5uZXcoMCwxMjgsMCwxMjgpLApTaXplPVVEaW0yLmZyb21TY2FsZSgxLDEpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRo",
"ZW1lVGFnPXsKSW1hZ2VUcmFuc3BhcmVuY3k9IkFjcnlsaWNOb2lzZSIsCn0sCn0sewphYygiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsOCksCn0pLAp9KSwKCmFjKCJGcmFtZSIsewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURp",
"bTIuZnJvbVNjYWxlKDEsMSksClpJbmRleD0yLAp9LHsKCgoKCgoKCgoKCn0pLAp9KQoKCmxvY2FsIGFmCgp0YXNrLndhaXQoKQppZiBhZC5Vc2VBY3J5bGljIHRoZW4KYWY9YWIoKQoKYWYuRnJhbWUuUGFyZW50PWFlLkZyYW1lCmFlLk1vZGVsPWFmLk1vZGVsCmFl",
"LkFkZFBhcmVudD1hZi5BZGRQYXJlbnQKYWUuU2V0VmlzaWJpbGl0eT1hZi5TZXRWaXNpYmlsaXR5CmVuZAoKcmV0dXJuIGFlLGFmCmVuZCBlbmQgZnVuY3Rpb24gYS5xKCkKCgoKbG9jYWwgYWE9KGNsb25lcmVmIG9yIGNsb25lcmVmZXJlbmNlIG9yIGZ1bmN0aW9u",
"KGFhKXJldHVybiBhYSBlbmQpCgoKbG9jYWwgYWI9ewpBY3J5bGljQmx1cj1hLmxvYWQnbycsCgpBY3J5bGljUGFpbnQ9YS5sb2FkJ3AnLAp9CgpmdW5jdGlvbiBhYi5pbml0KCkKbG9jYWwgYWM9SW5zdGFuY2UubmV3IkRlcHRoT2ZGaWVsZEVmZmVjdCIKYWMuRmFy",
"SW50ZW5zaXR5PTAKYWMuSW5Gb2N1c1JhZGl1cz0wLjEKYWMuTmVhckludGVuc2l0eT0xCgpsb2NhbCBhZD17fQoKZnVuY3Rpb24gYWIuRW5hYmxlKCkKZm9yIGFlLGFmIGluIHBhaXJzKGFkKWRvCmFmLkVuYWJsZWQ9ZmFsc2UKZW5kCmFjLlBhcmVudD1hYShnYW1l",
"OkdldFNlcnZpY2UiTGlnaHRpbmciKQplbmQKCmZ1bmN0aW9uIGFiLkRpc2FibGUoKQpmb3IgYWUsYWYgaW4gcGFpcnMoYWQpZG8KYWYuRW5hYmxlZD1hZi5lbmFibGVkCmVuZAphYy5QYXJlbnQ9bmlsCmVuZAoKbG9jYWwgZnVuY3Rpb24gcmVnaXN0ZXJEZWZhdWx0",
"cygpCmxvY2FsIGZ1bmN0aW9uIHJlZ2lzdGVyKGFlKQppZiBhZTpJc0EiRGVwdGhPZkZpZWxkRWZmZWN0InRoZW4KYWRbYWVdPXtlbmFibGVkPWFlLkVuYWJsZWR9CmVuZAplbmQKCmZvciBhZSxhZiBpbiBwYWlycyhhYShnYW1lOkdldFNlcnZpY2UiTGlnaHRpbmci",
"KTpHZXRDaGlsZHJlbigpKWRvCnJlZ2lzdGVyKGFmKQplbmQKCmlmIGFhKGdhbWU6R2V0U2VydmljZSJXb3Jrc3BhY2UiKS5DdXJyZW50Q2FtZXJhIHRoZW4KZm9yIGFnLGFoIGluIHBhaXJzKGFhKGdhbWU6R2V0U2VydmljZSJXb3Jrc3BhY2UiKS5DdXJyZW50Q2Ft",
"ZXJhOkdldENoaWxkcmVuKCkpZG8KcmVnaXN0ZXIoYWgpCmVuZAplbmQKZW5kCgpyZWdpc3RlckRlZmF1bHRzKCkKYWIuRW5hYmxlKCkKZW5kCgpyZXR1cm4gYWIgZW5kIGZ1bmN0aW9uIGEucigpCgpsb2NhbCBhYT17fQoKbG9jYWwgYWI9YS5sb2FkJ2InCmxvY2Fs",
"IGFjPWFiLk5ldyBsb2NhbCBhZD0KYWIuVHdlZW4KCgpmdW5jdGlvbiBhYS5uZXcoYWUpCmxvY2FsIGFmPXsKVGl0bGU9YWUuVGl0bGUgb3IiRGlhbG9nIiwKQ29udGVudD1hZS5Db250ZW50LApJY29uPWFlLkljb24sCkljb25UaGVtZWQ9YWUuSWNvblRoZW1lZCwK",
"VGh1bWJuYWlsPWFlLlRodW1ibmFpbCwKQnV0dG9ucz1hZS5CdXR0b25zLAoKSWNvblNpemU9MjIsCn0KCmxvY2FsIGFnPWEubG9hZCdsJy5Jbml0KG5pbCxhZS5XaW5kVUkuU2NyZWVuR3VpLlBvcHVwcykKbG9jYWwgYWg9YWcuQ3JlYXRlKHRydWUsIlBvcHVwIikK",
"CmxvY2FsIGFpPTIwMAoKbG9jYWwgYWo9NDMwCmlmIGFmLlRodW1ibmFpbCBhbmQgYWYuVGh1bWJuYWlsLkltYWdlIHRoZW4KYWo9NDMwKyhhaS8yKQplbmQKCmFoLlVJRWxlbWVudHMuTWFpbi5BdXRvbWF0aWNTaXplPSJZIgphaC5VSUVsZW1lbnRzLk1haW4uU2l6",
"ZT1VRGltMi5uZXcoMCxhaiwwLDApCgoKCmxvY2FsIGFrCgppZiBhZi5JY29uIHRoZW4KYWs9YWIuSW1hZ2UoCmFmLkljb24sCmFmLlRpdGxlLi4iOiIuLmFmLkljb24sCjAsCmFlLldpbmRVSS5XaW5kb3csCiJQb3B1cCIsCnRydWUsCmFlLkljb25UaGVtZWQsCiJQ",
"b3B1cEljb24iCikKYWsuU2l6ZT1VRGltMi5uZXcoMCxhZi5JY29uU2l6ZSwwLGFmLkljb25TaXplKQphay5MYXlvdXRPcmRlcj0tMQplbmQKCgpsb2NhbCBhbD1hYygiVGV4dExhYmVsIix7CkF1dG9tYXRpY1NpemU9IlkiLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5",
"PTEsClRleHQ9YWYuVGl0bGUsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKRm9udEZhY2U9Rm9udC5uZXcoYWIuRm9udCxFbnVtLkZvbnRXZWlnaHQuU2VtaUJvbGQpLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlBvcHVwVGl0bGUiLAp9LApUZXh0U2l6ZT0yMCwKVGV4",
"dFdyYXBwZWQ9dHJ1ZSwKU2l6ZT1VRGltMi5uZXcoMSxhayBhbmQtYWYuSWNvblNpemUtMTQgb3IgMCwwLDApCn0pCgpsb2NhbCBhbT1hYygiRnJhbWUiLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApBdXRvbWF0aWNTaXplPSJYWSIsCn0sewphYygiVUlMaXN0",
"TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCwxNCksCkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIgp9KSwKYWssYWwKfSkKCmxvY2FsIGFuPWFjKCJGcmFtZSIsewpBdXRvbWF0aWNTaXplPSJZIiwKU2l6ZT1V",
"RGltMi5uZXcoMSwwLDAsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKfSx7CgoKCgoKYW0sCn0pCgpsb2NhbCBhbwppZiBhZi5Db250ZW50IGFuZCBhZi5Db250ZW50fj0iInRoZW4KYW89YWMoIlRleHRMYWJlbCIsewpTaXplPVVEaW0yLm5ldygxLDAsMCww",
"KSwKQXV0b21hdGljU2l6ZT0iWSIsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKVGV4dD1hZi5Db250ZW50LApUZXh0U2l6ZT0xOCwKVGV4dFRyYW5zcGFyZW5jeT0uMiwKVGhl",
"bWVUYWc9ewpUZXh0Q29sb3IzPSJQb3B1cENvbnRlbnQiLAp9LApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClJpY2hUZXh0PXRydWUsClRleHRXcmFwcGVkPXRydWUsCn0pCmVuZAoKbG9jYWwgYXA9YWMoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDQy",
"KSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKYWMoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsOSksCkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApIb3Jpem9udGFsQWxpZ25tZW50PSJSaWdodCIKfSkKfSkKCmxvY2FsIGFxCmlm",
"IGFmLlRodW1ibmFpbCBhbmQgYWYuVGh1bWJuYWlsLkltYWdlIHRoZW4KbG9jYWwgYXIKaWYgYWYuVGh1bWJuYWlsLlRpdGxlIHRoZW4KYXI9YWMoIlRleHRMYWJlbCIsewpUZXh0PWFmLlRodW1ibmFpbC5UaXRsZSwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJUZXh0",
"IiwKfSwKVGV4dFNpemU9MTgsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQXV0b21hdGljU2l6ZT0iWFkiLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMC41KSwK",
"UG9zaXRpb249VURpbTIubmV3KDAuNSwwLDAuNSwwKSwKfSkKZW5kCmFxPWFjKCJJbWFnZUxhYmVsIix7CkltYWdlPWFmLlRodW1ibmFpbC5JbWFnZSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygwLGFpLDEsMCksClBhcmVudD1haC5V",
"SUVsZW1lbnRzLk1haW4sClNjYWxlVHlwZT0iQ3JvcCIKfSx7CmFyLAphYygiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsMCksCn0pCn0pCmVuZAoKYWMoIkZyYW1lIix7CgpTaXplPVVEaW0yLm5ldygxLGFxIGFuZC1haSBvciAwLDEsMCksClBv",
"c2l0aW9uPVVEaW0yLm5ldygwLGFxIGFuZCBhaSBvciAwLDAsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUGFyZW50PWFoLlVJRWxlbWVudHMuTWFpbgp9LHsKYWMoIkZyYW1lIix7CgpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKQmFja2dyb3VuZFRyYW5z",
"cGFyZW5jeT0xLAp9LHsKYWMoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsMTgpLApGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsCn0pLAphbiwKYW8sCmFwLAphYygiVUlQYWRkaW5nIix7ClBhZGRpbmdUb3A9VURpbS5uZXcoMCwxNiksClBhZGRp",
"bmdMZWZ0PVVEaW0ubmV3KDAsMTYpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCwxNiksClBhZGRpbmdCb3R0b209VURpbS5uZXcoMCwxNiksCn0pCn0pLAp9KQoKbG9jYWwgYXI9YS5sb2FkJ2onLk5ldwoKZm9yIGFzLGF0IGluIG5leHQsYWYuQnV0dG9ucyBkbwph",
"cihhdC5UaXRsZSxhdC5JY29uLGF0LkNhbGxiYWNrLGF0LlZhcmlhbnQsYXAsYWgpCmVuZAoKYWg6T3BlbigpCgoKcmV0dXJuIGFmCmVuZAoKcmV0dXJuIGFhIGVuZCBmdW5jdGlvbiBhLnMoKQpyZXR1cm4gZnVuY3Rpb24oYWEpCnJldHVybnsKRGFyaz17Ck5hbWU9",
"IkRhcmsiLAoKQWNjZW50PUNvbG9yMy5mcm9tSGV4IiMxODE4MWIiLApEaWFsb2c9Q29sb3IzLmZyb21IZXgiIzE2MTYxNiIsCk91dGxpbmU9Q29sb3IzLmZyb21IZXgiI0ZGRkZGRiIsClRleHQ9Q29sb3IzLmZyb21IZXgiI0ZGRkZGRiIsClBsYWNlaG9sZGVyPUNv",
"bG9yMy5mcm9tSGV4IiM3YTdhN2EiLApCYWNrZ3JvdW5kPUNvbG9yMy5mcm9tSGV4IiMxMDEwMTAiLApCdXR0b249Q29sb3IzLmZyb21IZXgiIzUyNTI1YiIsCkljb249Q29sb3IzLmZyb21IZXgiI2ExYTFhYSIsClRvZ2dsZT1Db2xvcjMuZnJvbUhleCIjMzNDNzU5",
"IiwKU2xpZGVyPUNvbG9yMy5mcm9tSGV4IiMwMDkxRkYiLApDaGVja2JveD1Db2xvcjMuZnJvbUhleCIjMDA5MUZGIiwKfSwKTGlnaHQ9ewpOYW1lPSJMaWdodCIsCgpBY2NlbnQ9Q29sb3IzLmZyb21IZXgiI0ZGRkZGRiIsCkRpYWxvZz1Db2xvcjMuZnJvbUhleCIj",
"ZjRmNGY1IiwKT3V0bGluZT1Db2xvcjMuZnJvbUhleCIjMDkwOTBiIiwKVGV4dD1Db2xvcjMuZnJvbUhleCIjMDAwMDAwIiwKUGxhY2Vob2xkZXI9Q29sb3IzLmZyb21IZXgiIzU1NTU1NSIsCkJhY2tncm91bmQ9Q29sb3IzLmZyb21IZXgiI2U0ZTRlNyIsCkJ1dHRv",
"bj1Db2xvcjMuZnJvbUhleCIjMTgxODFiIiwKSWNvbj1Db2xvcjMuZnJvbUhleCIjNTI1MjViIiwKfSwKUm9zZT17Ck5hbWU9IlJvc2UiLAoKQWNjZW50PUNvbG9yMy5mcm9tSGV4IiNiZTE4NWQiLApEaWFsb2c9Q29sb3IzLmZyb21IZXgiIzRjMDUxOSIsCk91dGxp",
"bmU9Q29sb3IzLmZyb21IZXgiI2ZlY2RkMyIsClRleHQ9Q29sb3IzLmZyb21IZXgiI2ZkZjJmOCIsClBsYWNlaG9sZGVyPUNvbG9yMy5mcm9tSGV4IiNkNjdhYTYiLApCYWNrZ3JvdW5kPUNvbG9yMy5mcm9tSGV4IiMxZjAzMDgiLApCdXR0b249Q29sb3IzLmZyb21I",
"ZXgiI2UxMWQ0OCIsCkljb249Q29sb3IzLmZyb21IZXgiI2ZiNzE4NSIsCn0sClBsYW50PXsKTmFtZT0iUGxhbnQiLAoKQWNjZW50PUNvbG9yMy5mcm9tSGV4IiMxNjY1MzQiLApEaWFsb2c9Q29sb3IzLmZyb21IZXgiIzA1MmUxNiIsCk91dGxpbmU9Q29sb3IzLmZy",
"b21IZXgiI2JiZjdkMCIsClRleHQ9Q29sb3IzLmZyb21IZXgiI2YwZmRmNCIsClBsYWNlaG9sZGVyPUNvbG9yMy5mcm9tSGV4IiM0ZmJmN2EiLApCYWNrZ3JvdW5kPUNvbG9yMy5mcm9tSGV4IiMwYTFiMGYiLApCdXR0b249Q29sb3IzLmZyb21IZXgiIzE2YTM0YSIs",
"Ckljb249Q29sb3IzLmZyb21IZXgiIzRhZGU4MCIsCn0sClJlZD17Ck5hbWU9IlJlZCIsCgpBY2NlbnQ9Q29sb3IzLmZyb21IZXgiIzk5MWIxYiIsCkRpYWxvZz1Db2xvcjMuZnJvbUhleCIjNDUwYTBhIiwKT3V0bGluZT1Db2xvcjMuZnJvbUhleCIjZmVjYWNhIiwK",
"VGV4dD1Db2xvcjMuZnJvbUhleCIjZmVmMmYyIiwKUGxhY2Vob2xkZXI9Q29sb3IzLmZyb21IZXgiI2Q5NTM1MyIsCkJhY2tncm91bmQ9Q29sb3IzLmZyb21IZXgiIzFjMDYwNiIsCkJ1dHRvbj1Db2xvcjMuZnJvbUhleCIjZGMyNjI2IiwKSWNvbj1Db2xvcjMuZnJv",
"bUhleCIjZWY0NDQ0IiwKfSwKSW5kaWdvPXsKTmFtZT0iSW5kaWdvIiwKCkFjY2VudD1Db2xvcjMuZnJvbUhleCIjMzczMGEzIiwKRGlhbG9nPUNvbG9yMy5mcm9tSGV4IiMxZTFiNGIiLApPdXRsaW5lPUNvbG9yMy5mcm9tSGV4IiNjN2QyZmUiLApUZXh0PUNvbG9y",
"My5mcm9tSGV4IiNmMWY1ZjkiLApQbGFjZWhvbGRlcj1Db2xvcjMuZnJvbUhleCIjNzA3OGQ5IiwKQmFja2dyb3VuZD1Db2xvcjMuZnJvbUhleCIjMGYwYTJlIiwKQnV0dG9uPUNvbG9yMy5mcm9tSGV4IiM0ZjQ2ZTUiLApJY29uPUNvbG9yMy5mcm9tSGV4IiM2MzY2",
"ZjEiLAp9LApTa3k9ewpOYW1lPSJTa3kiLAoKQWNjZW50PUNvbG9yMy5mcm9tSGV4IiMwMzY5YTEiLApEaWFsb2c9Q29sb3IzLmZyb21IZXgiIzBjNGE2ZSIsCk91dGxpbmU9Q29sb3IzLmZyb21IZXgiI2JhZTZmZCIsClRleHQ9Q29sb3IzLmZyb21IZXgiI2YwZjlm",
"ZiIsClBsYWNlaG9sZGVyPUNvbG9yMy5mcm9tSGV4IiM0ZmI2ZDkiLApCYWNrZ3JvdW5kPUNvbG9yMy5mcm9tSGV4IiMwNDFmMmUiLApCdXR0b249Q29sb3IzLmZyb21IZXgiIzAyODRjNyIsCkljb249Q29sb3IzLmZyb21IZXgiIzBlYTVlOSIsCn0sClZpb2xldD17",
"Ck5hbWU9IlZpb2xldCIsCgpBY2NlbnQ9Q29sb3IzLmZyb21IZXgiIzZkMjhkOSIsCkRpYWxvZz1Db2xvcjMuZnJvbUhleCIjM2MxMzYxIiwKT3V0bGluZT1Db2xvcjMuZnJvbUhleCIjZGRkNmZlIiwKVGV4dD1Db2xvcjMuZnJvbUhleCIjZmFmNWZmIiwKUGxhY2Vo",
"b2xkZXI9Q29sb3IzLmZyb21IZXgiIzhmN2VlMCIsCkJhY2tncm91bmQ9Q29sb3IzLmZyb21IZXgiIzFlMGEzZSIsCkJ1dHRvbj1Db2xvcjMuZnJvbUhleCIjN2MzYWVkIiwKSWNvbj1Db2xvcjMuZnJvbUhleCIjOGI1Y2Y2IiwKfSwKQW1iZXI9ewpOYW1lPSJBbWJl",
"ciIsCgpBY2NlbnQ9Q29sb3IzLmZyb21IZXgiI2I0NTMwOSIsCkRpYWxvZz1Db2xvcjMuZnJvbUhleCIjNDUxYTAzIiwKT3V0bGluZT1Db2xvcjMuZnJvbUhleCIjZmRlNjhhIiwKVGV4dD1Db2xvcjMuZnJvbUhleCIjZmZmYmViIiwKUGxhY2Vob2xkZXI9Q29sb3Iz",
"LmZyb21IZXgiI2QxYTMyNiIsCkJhY2tncm91bmQ9Q29sb3IzLmZyb21IZXgiIzFjMTAwMyIsCkJ1dHRvbj1Db2xvcjMuZnJvbUhleCIjZDk3NzA2IiwKSWNvbj1Db2xvcjMuZnJvbUhleCIjZjU5ZTBiIiwKfSwKRW1lcmFsZD17Ck5hbWU9IkVtZXJhbGQiLAoKQWNj",
"ZW50PUNvbG9yMy5mcm9tSGV4IiMwNDc4NTciLApEaWFsb2c9Q29sb3IzLmZyb21IZXgiIzAyMmMyMiIsCk91dGxpbmU9Q29sb3IzLmZyb21IZXgiI2E3ZjNkMCIsClRleHQ9Q29sb3IzLmZyb21IZXgiI2VjZmRmNSIsClBsYWNlaG9sZGVyPUNvbG9yMy5mcm9tSGV4",
"IiMzZmJmOGYiLApCYWNrZ3JvdW5kPUNvbG9yMy5mcm9tSGV4IiMwMTE0MTEiLApCdXR0b249Q29sb3IzLmZyb21IZXgiIzA1OTY2OSIsCkljb249Q29sb3IzLmZyb21IZXgiIzEwYjk4MSIsCn0sCk1pZG5pZ2h0PXsKTmFtZT0iTWlkbmlnaHQiLAoKQWNjZW50PUNv",
"bG9yMy5mcm9tSGV4IiMxZTNhOGEiLApEaWFsb2c9Q29sb3IzLmZyb21IZXgiIzBjMWU0MiIsCk91dGxpbmU9Q29sb3IzLmZyb21IZXgiI2JmZGJmZSIsClRleHQ9Q29sb3IzLmZyb21IZXgiI2RiZWFmZSIsClBsYWNlaG9sZGVyPUNvbG9yMy5mcm9tSGV4IiMyZjc0",
"ZDEiLApCYWNrZ3JvdW5kPUNvbG9yMy5mcm9tSGV4IiMwYTBmMWUiLApCdXR0b249Q29sb3IzLmZyb21IZXgiIzI1NjNlYiIsCkljb249Q29sb3IzLmZyb21IZXgiIzNiODJmNiIsCn0sCkNyaW1zb249ewpOYW1lPSJDcmltc29uIiwKCkFjY2VudD1Db2xvcjMuZnJv",
"bUhleCIjYjkxYzFjIiwKRGlhbG9nPUNvbG9yMy5mcm9tSGV4IiM0NTBhMGEiLApPdXRsaW5lPUNvbG9yMy5mcm9tSGV4IiNmY2E1YTUiLApUZXh0PUNvbG9yMy5mcm9tSGV4IiNmZWYyZjIiLApQbGFjZWhvbGRlcj1Db2xvcjMuZnJvbUhleCIjNmY3NTdiIiwKQmFj",
"a2dyb3VuZD1Db2xvcjMuZnJvbUhleCIjMGMwNDA0IiwKQnV0dG9uPUNvbG9yMy5mcm9tSGV4IiM5OTFiMWIiLApJY29uPUNvbG9yMy5mcm9tSGV4IiNkYzI2MjYiLAp9LApNb25va2FpUHJvPXsKTmFtZT0iTW9ub2thaSBQcm8iLAoKQWNjZW50PUNvbG9yMy5mcm9t",
"SGV4IiNmYzk4NjciLApEaWFsb2c9Q29sb3IzLmZyb21IZXgiIzFlMWUxZSIsCk91dGxpbmU9Q29sb3IzLmZyb21IZXgiIzc4ZGNlOCIsClRleHQ9Q29sb3IzLmZyb21IZXgiI2ZjZmNmYSIsClBsYWNlaG9sZGVyPUNvbG9yMy5mcm9tSGV4IiM2ZjZmNmYiLApCYWNr",
"Z3JvdW5kPUNvbG9yMy5mcm9tSGV4IiMxOTE2MjIiLApCdXR0b249Q29sb3IzLmZyb21IZXgiI2FiOWRmMiIsCkljb249Q29sb3IzLmZyb21IZXgiI2E5ZGM3NiIsCn0sCkNvdHRvbkNhbmR5PXsKTmFtZT0iQ290dG9uIENhbmR5IiwKCkFjY2VudD1Db2xvcjMuZnJv",
"bUhleCIjZWM0ODk5IiwKRGlhbG9nPUNvbG9yMy5mcm9tSGV4IiMyZDFiM2QiLApPdXRsaW5lPUNvbG9yMy5mcm9tSGV4IiNmOWE4ZDQiLApUZXh0PUNvbG9yMy5mcm9tSGV4IiNmZGYyZjgiLApQbGFjZWhvbGRlcj1Db2xvcjMuZnJvbUhleCIjOGE1ZmQzIiwKQmFj",
"a2dyb3VuZD1Db2xvcjMuZnJvbUhleCIjMWEwYjJlIiwKQnV0dG9uPUNvbG9yMy5mcm9tSGV4IiNkOTQ2ZWYiLApJY29uPUNvbG9yMy5mcm9tSGV4IiMwNmI2ZDQiLAp9LApSYWluYm93PXsKTmFtZT0iUmFpbmJvdyIsCgpBY2NlbnQ9YWE6R3JhZGllbnQoewpbIjAi",
"XT17Q29sb3I9Q29sb3IzLmZyb21IZXgiIzAwZmY0MSIsVHJhbnNwYXJlbmN5PTB9LApbIjMzIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiMwMGZmZmYiLFRyYW5zcGFyZW5jeT0wfSwKWyI2NiJdPXtDb2xvcj1Db2xvcjMuZnJvbUhleCIjMDA4MGZmIixUcmFuc3Bh",
"cmVuY3k9MH0sClsiMTAwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiM4MDAwZmYiLFRyYW5zcGFyZW5jeT0wfSwKfSx7ClJvdGF0aW9uPTQ1LAp9KSwKCkRpYWxvZz1hYTpHcmFkaWVudCh7ClsiMCJdPXtDb2xvcj1Db2xvcjMuZnJvbUhleCIjZmYwMDgwIixUcmFu",
"c3BhcmVuY3k9MH0sClsiMjUiXT17Q29sb3I9Q29sb3IzLmZyb21IZXgiIzgwMDBmZiIsVHJhbnNwYXJlbmN5PTB9LApbIjUwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiMwMDgwZmYiLFRyYW5zcGFyZW5jeT0wfSwKWyI3NSJdPXtDb2xvcj1Db2xvcjMuZnJvbUhl",
"eCIjMDBmZjgwIixUcmFuc3BhcmVuY3k9MH0sClsiMTAwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiNmZjgwMDAiLFRyYW5zcGFyZW5jeT0wfSwKfSx7ClJvdGF0aW9uPTEzNSwKfSksCgpPdXRsaW5lPUNvbG9yMy5mcm9tSGV4IiNmZmZmZmYiLApUZXh0PUNvbG9y",
"My5mcm9tSGV4IiNmZmZmZmYiLAoKUGxhY2Vob2xkZXI9Q29sb3IzLmZyb21IZXgiIzAwZmY4MCIsCgpCYWNrZ3JvdW5kPWFhOkdyYWRpZW50KHsKWyIwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiNmZjAwNDAiLFRyYW5zcGFyZW5jeT0wfSwKWyIyMCJdPXtDb2xv",
"cj1Db2xvcjMuZnJvbUhleCIjZmY0MDAwIixUcmFuc3BhcmVuY3k9MH0sClsiNDAiXT17Q29sb3I9Q29sb3IzLmZyb21IZXgiI2ZmZmYwMCIsVHJhbnNwYXJlbmN5PTB9LApbIjYwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiMwMGZmNDAiLFRyYW5zcGFyZW5jeT0w",
"fSwKWyI4MCJdPXtDb2xvcj1Db2xvcjMuZnJvbUhleCIjMDA0MGZmIixUcmFuc3BhcmVuY3k9MH0sClsiMTAwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiM0MDAwZmYiLFRyYW5zcGFyZW5jeT0wfSwKfSx7ClJvdGF0aW9uPTkwLAp9KSwKCkJ1dHRvbj1hYTpHcmFk",
"aWVudCh7ClsiMCJdPXtDb2xvcj1Db2xvcjMuZnJvbUhleCIjZmYwMDgwIixUcmFuc3BhcmVuY3k9MH0sClsiMjUiXT17Q29sb3I9Q29sb3IzLmZyb21IZXgiI2ZmODAwMCIsVHJhbnNwYXJlbmN5PTB9LApbIjUwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiNmZmZm",
"MDAiLFRyYW5zcGFyZW5jeT0wfSwKWyI3NSJdPXtDb2xvcj1Db2xvcjMuZnJvbUhleCIjODBmZjAwIixUcmFuc3BhcmVuY3k9MH0sClsiMTAwIl09e0NvbG9yPUNvbG9yMy5mcm9tSGV4IiMwMGZmZmYiLFRyYW5zcGFyZW5jeT0wfSwKfSx7ClJvdGF0aW9uPTYwLAp9",
"KSwKCkljb249Q29sb3IzLmZyb21IZXgiI2ZmZmZmZiIsCn0sCn0KZW5kIGVuZCBmdW5jdGlvbiBhLnQoKQpsb2NhbCBhYT17fQoKbG9jYWwgYWI9YS5sb2FkJ2InCmxvY2FsIGFjPWFiLk5ldyBsb2NhbCBhZD0KYWIuVHdlZW4KCgpmdW5jdGlvbiBhYS5OZXcoYWUs",
"YWYsYWcsYWgsYWkpCmxvY2FsIGFqPWFpIG9yIDEwCmxvY2FsIGFrCmlmIGFmIGFuZCBhZn49IiJ0aGVuCmFrPWFjKCJJbWFnZUxhYmVsIix7CkltYWdlPWFiLkljb24oYWYpWzFdLApJbWFnZVJlY3RTaXplPWFiLkljb24oYWYpWzJdLkltYWdlUmVjdFNpemUsCklt",
"YWdlUmVjdE9mZnNldD1hYi5JY29uKGFmKVsyXS5JbWFnZVJlY3RQb3NpdGlvbiwKU2l6ZT1VRGltMi5uZXcoMCwyMSwwLDIxKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJJY29uIiwKfQp9KQplbmQKCmxvY2FsIGFs",
"PWFjKCJUZXh0TGFiZWwiLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApUZXh0U2l6ZT0xNywKRm9udEZhY2U9Rm9udC5uZXcoYWIuRm9udCxFbnVtLkZvbnRXZWlnaHQuUmVndWxhciksClNpemU9VURpbTIubmV3KDEsYWsgYW5kLTI5IG9yIDAsMSwwKSwKVGV4",
"dFhBbGlnbm1lbnQ9IkxlZnQiLApUaGVtZVRhZz17ClRleHRDb2xvcjM9YWggYW5kIlBsYWNlaG9sZGVyIm9yIlRleHQiLAp9LApUZXh0PWFlLAp9KQoKbG9jYWwgYW09YWMoIlRleHRCdXR0b24iLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsNDIpLApQYXJlbnQ9YWcs",
"CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKVGV4dD0iIiwKfSx7CmFjKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKYWIuTmV3Um91bmRGcmFtZShhaiwiU3F1aXJjbGUiLHsKVGhlbWVUYWc9",
"ewpJbWFnZUNvbG9yMz0iQWNjZW50IiwKfSwKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlVHJhbnNwYXJlbmN5PS45NywKfSksCmFiLk5ld1JvdW5kRnJhbWUoYWosIlNxdWlyY2xlT3V0bGluZSIsewpUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJPdXRsaW5l",
"IiwKfSwKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlVHJhbnNwYXJlbmN5PS45NSwKfSx7CmFjKCJVSUdyYWRpZW50Iix7ClJvdGF0aW9uPTcwLApDb2xvcj1Db2xvclNlcXVlbmNlLm5ld3sKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsQ29sb3Iz",
"LmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKfSwKVHJh",
"bnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ld3sKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC4wLDAuMSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSwxKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMS4wLDAuMSksCn0KfSkKfSksCmFi",
"Lk5ld1JvdW5kRnJhbWUoYWosIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApOYW1lPSJGcmFtZSIsCkltYWdlQ29sb3IzPUNvbG9yMy5uZXcoMSwxLDEpLApJbWFnZVRyYW5zcGFyZW5jeT0uOTUKfSx7CmFjKCJVSVBhZGRpbmciLHsKUGFkZGlu",
"Z0xlZnQ9VURpbS5uZXcoMCwxMiksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLDEyKSwKfSksCmFjKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClBhZGRpbmc9VURpbS5uZXcoMCw4KSwKVmVydGljYWxBbGlnbm1lbnQ9IkNlbnRl",
"ciIsCkhvcml6b250YWxBbGlnbm1lbnQ9IkxlZnQiLAp9KSwKYWssCmFsLAp9KQp9KQp9KQoKcmV0dXJuIGFtCmVuZAoKCnJldHVybiBhYSBlbmQgZnVuY3Rpb24gYS51KCkKbG9jYWwgYWE9e30KCmxvY2FsIGFiPShjbG9uZXJlZiBvciBjbG9uZXJlZmVyZW5jZSBv",
"ciBmdW5jdGlvbihhYilyZXR1cm4gYWIgZW5kKQoKCmxvY2FsIGFjPWFiKGdhbWU6R2V0U2VydmljZSJVc2VySW5wdXRTZXJ2aWNlIikKCmxvY2FsIGFkPWEubG9hZCdiJwpsb2NhbCBhZT1hZC5OZXcgbG9jYWwgYWY9CmFkLlR3ZWVuCgoKZnVuY3Rpb24gYWEuTmV3",
"KGFnLGFoLGFpLGFqKQpsb2NhbCBhaz1hZSgiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMCxhaiwxLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBvc2l0aW9uPVVEaW0yLm5ldygxLDAsMCwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMSwwKSwKUGFy",
"ZW50PWFoLApaSW5kZXg9OTk5LApBY3RpdmU9dHJ1ZSwKfSkKCmxvY2FsIGFsPWFkLk5ld1JvdW5kRnJhbWUoYWovMiwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkltYWdlVHJhbnNwYXJlbmN5PTAuODUsClRoZW1lVGFnPXtJbWFnZUNvbG9y",
"Mz0iVGV4dCJ9LApQYXJlbnQ9YWssCn0pCgpsb2NhbCBhbT1hZSgiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwxMiwxLDEyKSwKUG9zaXRpb249VURpbTIubmV3KDAuNSwwLDAuNSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksCkJhY2tncm91",
"bmRUcmFuc3BhcmVuY3k9MSwKQWN0aXZlPXRydWUsClpJbmRleD05OTksClBhcmVudD1hbCwKfSkKCmxvY2FsIGFuPWZhbHNlCmxvY2FsIGFvPTAKCmxvY2FsIGZ1bmN0aW9uIHVwZGF0ZVNsaWRlclNpemUoKQpsb2NhbCBhcD1hZwpsb2NhbCBhcT1hcC5BYnNvbHV0",
"ZUNhbnZhc1NpemUuWQpsb2NhbCBhcj1hcC5BYnNvbHV0ZVdpbmRvd1NpemUuWQoKaWYgYXE8PWFyIHRoZW4KYWwuVmlzaWJsZT1mYWxzZQpyZXR1cm4KZW5kCgpsb2NhbCBhcz1tYXRoLmNsYW1wKGFyL2FxLDAuMSwxKQphbC5TaXplPVVEaW0yLm5ldygxLDAsYXMs",
"MCkKYWwuVmlzaWJsZT10cnVlCmVuZAoKbG9jYWwgZnVuY3Rpb24gdXBkYXRlU2Nyb2xsaW5nRnJhbWVQb3NpdGlvbigpCmxvY2FsIGFwPWFsLlBvc2l0aW9uLlkuU2NhbGUKbG9jYWwgYXE9YWcuQWJzb2x1dGVDYW52YXNTaXplLlkKbG9jYWwgYXI9YWcuQWJzb2x1",
"dGVXaW5kb3dTaXplLlkKbG9jYWwgYXM9bWF0aC5tYXgoYXEtYXIsMCkKCmlmIGFzPD0wIHRoZW4gcmV0dXJuIGVuZAoKbG9jYWwgYXQ9bWF0aC5tYXgoMS1hbC5TaXplLlkuU2NhbGUsMCkKaWYgYXQ8PTAgdGhlbiByZXR1cm4gZW5kCgpsb2NhbCBhdT1hcC9hdAoK",
"YWcuQ2FudmFzUG9zaXRpb249VmVjdG9yMi5uZXcoCmFnLkNhbnZhc1Bvc2l0aW9uLlgsCmF1KmFzCikKZW5kCgpsb2NhbCBmdW5jdGlvbiB1cGRhdGVUaHVtYlBvc2l0aW9uKCkKaWYgYW4gdGhlbiByZXR1cm4gZW5kCgpsb2NhbCBhcD1hZy5DYW52YXNQb3NpdGlv",
"bi5ZCmxvY2FsIGFxPWFnLkFic29sdXRlQ2FudmFzU2l6ZS5ZCmxvY2FsIGFyPWFnLkFic29sdXRlV2luZG93U2l6ZS5ZCmxvY2FsIGFzPW1hdGgubWF4KGFxLWFyLDApCgppZiBhczw9MCB0aGVuCmFsLlBvc2l0aW9uPVVEaW0yLm5ldygwLDAsMCwwKQpyZXR1cm4K",
"ZW5kCgpsb2NhbCBhdD1hcC9hcwpsb2NhbCBhdT1tYXRoLm1heCgxLWFsLlNpemUuWS5TY2FsZSwwKQpsb2NhbCBhdj1tYXRoLmNsYW1wKGF0KmF1LDAsYXUpCgphbC5Qb3NpdGlvbj1VRGltMi5uZXcoMCwwLGF2LDApCmVuZAoKYWQuQWRkU2lnbmFsKGFrLklucHV0",
"QmVnYW4sZnVuY3Rpb24oYXApCmlmKGFwLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1dHRvbjEgb3IgYXAuVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoKXRoZW4KbG9jYWwgYXE9YWwuQWJzb2x1dGVQb3NpdGlv",
"bi5ZCmxvY2FsIGFyPWFxK2FsLkFic29sdXRlU2l6ZS5ZCgppZiBub3QoYXAuUG9zaXRpb24uWT49YXEgYW5kIGFwLlBvc2l0aW9uLlk8PWFyKXRoZW4KbG9jYWwgYXM9YWsuQWJzb2x1dGVQb3NpdGlvbi5ZCmxvY2FsIGF0PWFrLkFic29sdXRlU2l6ZS5ZCmxvY2Fs",
"IGF1PWFsLkFic29sdXRlU2l6ZS5ZCgpsb2NhbCBhdj1hcC5Qb3NpdGlvbi5ZLWFzLWF1LzIKbG9jYWwgYXc9YXQtYXUKCmxvY2FsIGF4PW1hdGguY2xhbXAoYXYvYXcsMCwxLWFsLlNpemUuWS5TY2FsZSkKCmFsLlBvc2l0aW9uPVVEaW0yLm5ldygwLDAsYXgsMCkK",
"dXBkYXRlU2Nyb2xsaW5nRnJhbWVQb3NpdGlvbigpCmVuZAplbmQKZW5kKQoKYWQuQWRkU2lnbmFsKGFtLklucHV0QmVnYW4sZnVuY3Rpb24oYXApCmlmIGFwLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1dHRvbjEgb3IgYXAuVXNlcklu",
"cHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoIHRoZW4KYW49dHJ1ZQphbz1hcC5Qb3NpdGlvbi5ZLWFsLkFic29sdXRlUG9zaXRpb24uWQoKbG9jYWwgYXEKbG9jYWwgYXIKCmFxPWFjLklucHV0Q2hhbmdlZDpDb25uZWN0KGZ1bmN0aW9uKGFzKQppZiBh",
"cy5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuTW91c2VNb3ZlbWVudCBvciBhcy5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuVG91Y2ggdGhlbgpsb2NhbCBhdD1hay5BYnNvbHV0ZVBvc2l0aW9uLlkKbG9jYWwgYXU9YWsuQWJzb2x1",
"dGVTaXplLlkKbG9jYWwgYXY9YWwuQWJzb2x1dGVTaXplLlkKCmxvY2FsIGF3PWFzLlBvc2l0aW9uLlktYXQtYW8KbG9jYWwgYXg9YXUtYXYKCmxvY2FsIGF5PW1hdGguY2xhbXAoYXcvYXgsMCwxLWFsLlNpemUuWS5TY2FsZSkKCmFsLlBvc2l0aW9uPVVEaW0yLm5l",
"dygwLDAsYXksMCkKdXBkYXRlU2Nyb2xsaW5nRnJhbWVQb3NpdGlvbigpCmVuZAplbmQpCgphcj1hYy5JbnB1dEVuZGVkOkNvbm5lY3QoZnVuY3Rpb24oYXMpCmlmIGFzLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1dHRvbjEgb3IgYXMu",
"VXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoIHRoZW4KYW49ZmFsc2UKaWYgYXEgdGhlbiBhcTpEaXNjb25uZWN0KCllbmQKaWYgYXIgdGhlbiBhcjpEaXNjb25uZWN0KCllbmQKZW5kCmVuZCkKZW5kCmVuZCkKCmFkLkFkZFNpZ25hbChhZzpH",
"ZXRQcm9wZXJ0eUNoYW5nZWRTaWduYWwiQWJzb2x1dGVXaW5kb3dTaXplIixmdW5jdGlvbigpCnVwZGF0ZVNsaWRlclNpemUoKQp1cGRhdGVUaHVtYlBvc2l0aW9uKCkKZW5kKQoKYWQuQWRkU2lnbmFsKGFnOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJBYnNvbHV0",
"ZUNhbnZhc1NpemUiLGZ1bmN0aW9uKCkKdXBkYXRlU2xpZGVyU2l6ZSgpCnVwZGF0ZVRodW1iUG9zaXRpb24oKQplbmQpCgphZC5BZGRTaWduYWwoYWc6R2V0UHJvcGVydHlDaGFuZ2VkU2lnbmFsIkNhbnZhc1Bvc2l0aW9uIixmdW5jdGlvbigpCmlmIG5vdCBhbiB0",
"aGVuCnVwZGF0ZVRodW1iUG9zaXRpb24oKQplbmQKZW5kKQoKdXBkYXRlU2xpZGVyU2l6ZSgpCnVwZGF0ZVRodW1iUG9zaXRpb24oKQoKcmV0dXJuIGFrCmVuZAoKCnJldHVybiBhYSBlbmQgZnVuY3Rpb24gYS52KCkKbG9jYWwgYWE9e30KCgpsb2NhbCBhYj1hLmxv",
"YWQnYicKbG9jYWwgYWM9YWIuTmV3CmxvY2FsIGFkPWFiLlR3ZWVuCgoKZnVuY3Rpb24gYWEuTmV3KGFlLGFmLGFnKQpsb2NhbCBhaD17ClRpdGxlPWFmLlRpdGxlIG9yIlRhZyIsCkljb249YWYuSWNvbiwKQ29sb3I9YWYuQ29sb3Igb3IgQ29sb3IzLmZyb21IZXgi",
"IzMxNWRmZiIsClJhZGl1cz1hZi5SYWRpdXMgb3IgOTk5LAoKVGFnRnJhbWU9bmlsLApIZWlnaHQ9MjYsClBhZGRpbmc9MTAsClRleHRTaXplPTE0LApJY29uU2l6ZT0xNiwKfQoKbG9jYWwgYWkKaWYgYWguSWNvbiB0aGVuCmFpPWFiLkltYWdlKAphaC5JY29uLAph",
"aC5JY29uLAowLAphZi5XaW5kb3csCiJUYWciLApmYWxzZQopCgphaS5TaXplPVVEaW0yLm5ldygwLGFoLkljb25TaXplLDAsYWguSWNvblNpemUpCmFpLkltYWdlTGFiZWwuSW1hZ2VDb2xvcjM9dHlwZW9mKGFoLkNvbG9yKT09IkNvbG9yMyJhbmQgYWIuR2V0VGV4",
"dENvbG9yRm9ySFNCKGFoLkNvbG9yKW9yIG5pbAplbmQKCmxvY2FsIGFqPWFjKCJUZXh0TGFiZWwiLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApBdXRvbWF0aWNTaXplPSJYWSIsClRleHRTaXplPWFoLlRleHRTaXplLApGb250RmFjZT1Gb250Lm5ldyhhYi5G",
"b250LEVudW0uRm9udFdlaWdodC5TZW1pQm9sZCksClRleHQ9YWguVGl0bGUsClRleHRDb2xvcjM9dHlwZW9mKGFoLkNvbG9yKT09IkNvbG9yMyJhbmQgYWIuR2V0VGV4dENvbG9yRm9ySFNCKGFoLkNvbG9yKW9yIG5pbCwKfSkKCmxvY2FsIGFrCgppZiB0eXBlb2Yo",
"YWguQ29sb3IpPT0idGFibGUidGhlbgoKYWs9YWMiVUlHcmFkaWVudCIKZm9yIGFsLGFtIGluIG5leHQsYWguQ29sb3IgZG8KYWtbYWxdPWFtCmVuZAoKYWouVGV4dENvbG9yMz1hYi5HZXRUZXh0Q29sb3JGb3JIU0IoYWIuR2V0QXZlcmFnZUNvbG9yKGFrKSkKaWYg",
"YWkgdGhlbgphaS5JbWFnZUxhYmVsLkltYWdlQ29sb3IzPWFiLkdldFRleHRDb2xvckZvckhTQihhYi5HZXRBdmVyYWdlQ29sb3IoYWspKQplbmQKZW5kCgoKCmxvY2FsIGFsPWFiLk5ld1JvdW5kRnJhbWUoYWguUmFkaXVzLCJTcXVpcmNsZSIsewpBdXRvbWF0aWNT",
"aXplPSJYIiwKU2l6ZT1VRGltMi5uZXcoMCwwLDAsYWguSGVpZ2h0KSwKUGFyZW50PWFnLApJbWFnZUNvbG9yMz10eXBlb2YoYWguQ29sb3IpPT0iQ29sb3IzImFuZCBhaC5Db2xvciBvciBDb2xvcjMubmV3KDEsMSwxKSwKfSx7CmFrLAphYygiVUlQYWRkaW5nIix7",
"ClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYWguUGFkZGluZyksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLGFoLlBhZGRpbmcpLAp9KSwKYWksCmFqLAphYygiVUlMaXN0TGF5b3V0Iix7CkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApWZXJ0aWNhbEFsaWdubWVu",
"dD0iQ2VudGVyIiwKUGFkZGluZz1VRGltLm5ldygwLGFoLlBhZGRpbmcvMS41KQp9KQp9KQoKCmZ1bmN0aW9uIGFoLlNldFRpdGxlKGFtLGFuKQphaC5UaXRsZT1hbgphai5UZXh0PWFuCmVuZAoKZnVuY3Rpb24gYWguU2V0Q29sb3IoYW0sYW4pCmFoLkNvbG9yPWFu",
"CmlmIHR5cGVvZihhbik9PSJ0YWJsZSJ0aGVuCmxvY2FsIGFvPWFiLkdldEF2ZXJhZ2VDb2xvcihhbikKYWQoYWosLjA2LHtUZXh0Q29sb3IzPWFiLkdldFRleHRDb2xvckZvckhTQihhbyl9KTpQbGF5KCkKbG9jYWwgYXA9YWw6RmluZEZpcnN0Q2hpbGRPZkNsYXNz",
"IlVJR3JhZGllbnQib3IgYWMoIlVJR3JhZGllbnQiLHtQYXJlbnQ9YWx9KQpmb3IgYXEsYXIgaW4gbmV4dCxhbiBkbyBhcFthcV09YXIgZW5kCmFkKGFsLC4wNix7SW1hZ2VDb2xvcjM9Q29sb3IzLm5ldygxLDEsMSl9KTpQbGF5KCkKZWxzZQppZiBhayB0aGVuCmFr",
"OkRlc3Ryb3koKQplbmQKYWQoYWosLjA2LHtUZXh0Q29sb3IzPWFiLkdldFRleHRDb2xvckZvckhTQihhbil9KTpQbGF5KCkKaWYgYWkgdGhlbgphZChhaS5JbWFnZUxhYmVsLC4wNix7SW1hZ2VDb2xvcjM9YWIuR2V0VGV4dENvbG9yRm9ySFNCKGFuKX0pOlBsYXko",
"KQplbmQKYWQoYWwsLjA2LHtJbWFnZUNvbG9yMz1hbn0pOlBsYXkoKQplbmQKZW5kCgoKcmV0dXJuIGFoCmVuZAoKCnJldHVybiBhYSBlbmQgZnVuY3Rpb24gYS53KCkKbG9jYWwgYWE9KGNsb25lcmVmIG9yIGNsb25lcmVmZXJlbmNlIG9yIGZ1bmN0aW9uKGFhKXJl",
"dHVybiBhYSBlbmQpCgoKbG9jYWwgYWI9YWEoZ2FtZTpHZXRTZXJ2aWNlIkh0dHBTZXJ2aWNlIikKCmxvY2FsIGFjCgpsb2NhbCBhZAphZD17CkZvbGRlcj1uaWwsClBhdGg9bmlsLApDb25maWdzPXt9LApQYXJzZXI9ewpDb2xvcnBpY2tlcj17ClNhdmU9ZnVuY3Rp",
"b24oYWUpCnJldHVybnsKX190eXBlPWFlLl9fdHlwZSwKdmFsdWU9YWUuRGVmYXVsdDpUb0hleCgpLAp0cmFuc3BhcmVuY3k9YWUuVHJhbnNwYXJlbmN5IG9yIG5pbCwKfQplbmQsCkxvYWQ9ZnVuY3Rpb24oYWUsYWYpCmlmIGFlIGFuZCBhZS5VcGRhdGUgdGhlbgph",
"ZTpVcGRhdGUoQ29sb3IzLmZyb21IZXgoYWYudmFsdWUpLGFmLnRyYW5zcGFyZW5jeSBvciBuaWwpCmVuZAplbmQKfSwKRHJvcGRvd249ewpTYXZlPWZ1bmN0aW9uKGFlKQpyZXR1cm57Cl9fdHlwZT1hZS5fX3R5cGUsCnZhbHVlPWFlLlZhbHVlLAp9CmVuZCwKTG9h",
"ZD1mdW5jdGlvbihhZSxhZikKaWYgYWUgYW5kIGFlLlNlbGVjdCB0aGVuCmFlOlNlbGVjdChhZi52YWx1ZSkKZW5kCmVuZAp9LApJbnB1dD17ClNhdmU9ZnVuY3Rpb24oYWUpCnJldHVybnsKX190eXBlPWFlLl9fdHlwZSwKdmFsdWU9YWUuVmFsdWUsCn0KZW5kLApM",
"b2FkPWZ1bmN0aW9uKGFlLGFmKQppZiBhZSBhbmQgYWUuU2V0IHRoZW4KYWU6U2V0KGFmLnZhbHVlKQplbmQKZW5kCn0sCktleWJpbmQ9ewpTYXZlPWZ1bmN0aW9uKGFlKQpyZXR1cm57Cl9fdHlwZT1hZS5fX3R5cGUsCnZhbHVlPWFlLlZhbHVlLAp9CmVuZCwKTG9h",
"ZD1mdW5jdGlvbihhZSxhZikKaWYgYWUgYW5kIGFlLlNldCB0aGVuCmFlOlNldChhZi52YWx1ZSkKZW5kCmVuZAp9LApTbGlkZXI9ewpTYXZlPWZ1bmN0aW9uKGFlKQpyZXR1cm57Cl9fdHlwZT1hZS5fX3R5cGUsCnZhbHVlPWFlLlZhbHVlLkRlZmF1bHQsCn0KZW5k",
"LApMb2FkPWZ1bmN0aW9uKGFlLGFmKQppZiBhZSBhbmQgYWUuU2V0IHRoZW4KYWU6U2V0KHRvbnVtYmVyKGFmLnZhbHVlKSkKZW5kCmVuZAp9LApUb2dnbGU9ewpTYXZlPWZ1bmN0aW9uKGFlKQpyZXR1cm57Cl9fdHlwZT1hZS5fX3R5cGUsCnZhbHVlPWFlLlZhbHVl",
"LAp9CmVuZCwKTG9hZD1mdW5jdGlvbihhZSxhZikKaWYgYWUgYW5kIGFlLlNldCB0aGVuCmFlOlNldChhZi52YWx1ZSkKZW5kCmVuZAp9LAp9Cn0KCmZ1bmN0aW9uIGFkLkluaXQoYWUsYWYpCmlmIG5vdCBhZi5Gb2xkZXIgdGhlbgp3YXJuIlsgV2luZFVJLkNvbmZp",
"Z01hbmFnZXIgXSBXaW5kb3cuRm9sZGVyIGlzIG5vdCBzcGVjaWZpZWQuIgpyZXR1cm4gZmFsc2UKZW5kCgphYz1hZgphZC5Gb2xkZXI9YWMuRm9sZGVyCmFkLlBhdGg9IldpbmRVSS8iLi50b3N0cmluZyhhZC5Gb2xkZXIpLi4iL2NvbmZpZy8iCgppZiBub3QgaXNm",
"b2xkZXIoIldpbmRVSS8iLi5hZC5Gb2xkZXIpdGhlbgptYWtlZm9sZGVyKCJXaW5kVUkvIi4uYWQuRm9sZGVyKQppZiBub3QgaXNmb2xkZXIoIldpbmRVSS8iLi5hZC5Gb2xkZXIuLiIvY29uZmlnLyIpdGhlbgptYWtlZm9sZGVyKCJXaW5kVUkvIi4uYWQuRm9sZGVy",
"Li4iL2NvbmZpZy8iKQplbmQKZW5kCgpsb2NhbCBhZz1hZDpBbGxDb25maWdzKCkKCmZvciBhaCxhaSBpbiBuZXh0LGFnIGRvCmlmIGlzZmlsZSBhbmQgcmVhZGZpbGUgYW5kIGlzZmlsZShhaS4uIi5qc29uIil0aGVuCmFkLkNvbmZpZ3NbYWldPXJlYWRmaWxlKGFp",
"Li4iLmpzb24iKQplbmQKZW5kCgpyZXR1cm4gYWQKZW5kCgpmdW5jdGlvbiBhZC5DcmVhdGVDb25maWcoYWUsYWYsYWcpCmxvY2FsIGFoPXsKUGF0aD1hZC5QYXRoLi5hZi4uIi5qc29uIiwKRWxlbWVudHM9e30sCkN1c3RvbURhdGE9e30sCkF1dG9Mb2FkPWFnIG9y",
"IGZhbHNlLApWZXJzaW9uPTEuMiwKfQoKaWYgbm90IGFmIHRoZW4KcmV0dXJuIGZhbHNlLCJObyBjb25maWcgZmlsZSBpcyBzZWxlY3RlZCIKZW5kCgpmdW5jdGlvbiBhaC5TZXRBc0N1cnJlbnQoYWkpCmFjOlNldEN1cnJlbnRDb25maWcoYWgpCmVuZAoKZnVuY3Rp",
"b24gYWguUmVnaXN0ZXIoYWksYWosYWspCmFoLkVsZW1lbnRzW2FqXT1hawplbmQKCmZ1bmN0aW9uIGFoLlNldChhaSxhaixhaykKYWguQ3VzdG9tRGF0YVthal09YWsKZW5kCgpmdW5jdGlvbiBhaC5HZXQoYWksYWopCnJldHVybiBhaC5DdXN0b21EYXRhW2FqXQpl",
"bmQKCmZ1bmN0aW9uIGFoLlNldEF1dG9Mb2FkKGFpLGFqKQphaC5BdXRvTG9hZD1hagplbmQKCmZ1bmN0aW9uIGFoLlNhdmUoYWkpCmlmIGFjLlBlbmRpbmdGbGFncyB0aGVuCmZvciBhaixhayBpbiBuZXh0LGFjLlBlbmRpbmdGbGFncyBkbwphaDpSZWdpc3Rlcihh",
"aixhaykKZW5kCmVuZAoKbG9jYWwgYWo9ewpfX3ZlcnNpb249YWguVmVyc2lvbiwKX19lbGVtZW50cz17fSwKX19hdXRvbG9hZD1haC5BdXRvTG9hZCwKX19jdXN0b209YWguQ3VzdG9tRGF0YQp9Cgpmb3IgYWssYWwgaW4gbmV4dCxhaC5FbGVtZW50cyBkbwppZiBh",
"ZC5QYXJzZXJbYWwuX190eXBlXXRoZW4KYWouX19lbGVtZW50c1t0b3N0cmluZyhhayldPWFkLlBhcnNlclthbC5fX3R5cGVdLlNhdmUoYWwpCmVuZAplbmQKCmxvY2FsIGFtPWFiOkpTT05FbmNvZGUoYWopCmlmIHdyaXRlZmlsZSB0aGVuCndyaXRlZmlsZShhaC5Q",
"YXRoLGFtKQplbmQKCnJldHVybiBhagplbmQKCmZ1bmN0aW9uIGFoLkxvYWQoYWkpCmlmIGlzZmlsZSBhbmQgbm90IGlzZmlsZShhaC5QYXRoKXRoZW4KcmV0dXJuIGZhbHNlLCJDb25maWcgZmlsZSBkb2VzIG5vdCBleGlzdCIKZW5kCgpsb2NhbCBhaixhaz1wY2Fs",
"bChmdW5jdGlvbigpCmxvY2FsIGFqPXJlYWRmaWxlIG9yIGZ1bmN0aW9uKCkKd2FybiJbIFdpbmRVSS5Db25maWdNYW5hZ2VyIF0gVGhlIGNvbmZpZyBzeXN0ZW0gZG9lc24ndCB3b3JrIGluIHRoZSBzdHVkaW8uIgpyZXR1cm4gbmlsCmVuZApyZXR1cm4gYWI6SlNP",
"TkRlY29kZShhaihhaC5QYXRoKSkKZW5kKQoKaWYgbm90IGFqIHRoZW4KcmV0dXJuIGZhbHNlLCJGYWlsZWQgdG8gcGFyc2UgY29uZmlnIGZpbGUiCmVuZAoKaWYgbm90IGFrLl9fdmVyc2lvbiB0aGVuCmxvY2FsIGFsPXsKX192ZXJzaW9uPWFoLlZlcnNpb24sCl9f",
"ZWxlbWVudHM9YWssCl9fY3VzdG9tPXt9Cn0KYWs9YWwKZW5kCgppZiBhYy5QZW5kaW5nRmxhZ3MgdGhlbgpmb3IgYWwsYW0gaW4gbmV4dCxhYy5QZW5kaW5nRmxhZ3MgZG8KYWg6UmVnaXN0ZXIoYWwsYW0pCmVuZAplbmQKCmZvciBhbCxhbSBpbiBuZXh0LChhay5f",
"X2VsZW1lbnRzIG9ye30pZG8KaWYgYWguRWxlbWVudHNbYWxdYW5kIGFkLlBhcnNlclthbS5fX3R5cGVddGhlbgp0YXNrLnNwYXduKGZ1bmN0aW9uKCkKYWQuUGFyc2VyW2FtLl9fdHlwZV0uTG9hZChhaC5FbGVtZW50c1thbF0sYW0pCmVuZCkKZW5kCmVuZAoKYWgu",
"Q3VzdG9tRGF0YT1hay5fX2N1c3RvbSBvcnt9CgpyZXR1cm4gYWguQ3VzdG9tRGF0YQplbmQKCmZ1bmN0aW9uIGFoLkRlbGV0ZShhaSkKaWYgbm90IGRlbGZpbGUgdGhlbgpyZXR1cm4gZmFsc2UsImRlbGZpbGUgZnVuY3Rpb24gaXMgbm90IGF2YWlsYWJsZSIKZW5k",
"CgppZiBub3QgaXNmaWxlKGFoLlBhdGgpdGhlbgpyZXR1cm4gZmFsc2UsIkNvbmZpZyBmaWxlIGRvZXMgbm90IGV4aXN0IgplbmQKCmxvY2FsIGFqLGFrPXBjYWxsKGZ1bmN0aW9uKCkKZGVsZmlsZShhaC5QYXRoKQplbmQpCgppZiBub3QgYWogdGhlbgpyZXR1cm4g",
"ZmFsc2UsIkZhaWxlZCB0byBkZWxldGUgY29uZmlnIGZpbGU6ICIuLnRvc3RyaW5nKGFrKQplbmQKCmFkLkNvbmZpZ3NbYWZdPW5pbAoKaWYgYWMuQ3VycmVudENvbmZpZz09YWggdGhlbgphYy5DdXJyZW50Q29uZmlnPW5pbAplbmQKCnJldHVybiB0cnVlLCJDb25m",
"aWcgZGVsZXRlZCBzdWNjZXNzZnVsbHkiCmVuZAoKZnVuY3Rpb24gYWguR2V0RGF0YShhaSkKcmV0dXJuewplbGVtZW50cz1haC5FbGVtZW50cywKY3VzdG9tPWFoLkN1c3RvbURhdGEsCmF1dG9sb2FkPWFoLkF1dG9Mb2FkCn0KZW5kCgoKaWYgaXNmaWxlKGFoLlBh",
"dGgpdGhlbgpsb2NhbCBhaSxhaj1wY2FsbChmdW5jdGlvbigpCnJldHVybiBhYjpKU09ORGVjb2RlKHJlYWRmaWxlKGFoLlBhdGgpKQplbmQpCgppZiBhaSBhbmQgYWogYW5kIGFqLl9fYXV0b2xvYWQgdGhlbgphaC5BdXRvTG9hZD10cnVlCgp0YXNrLnNwYXduKGZ1",
"bmN0aW9uKCkKdGFzay53YWl0KDAuNSkKbG9jYWwgYWssYWw9cGNhbGwoZnVuY3Rpb24oKQpyZXR1cm4gYWg6TG9hZCgpCmVuZCkKaWYgYWsgdGhlbgppZiBhYy5EZWJ1ZyB0aGVuIHByaW50KCJbIFdpbmRVSS5Db25maWdNYW5hZ2VyIF0gQXV0b0xvYWRlZCBjb25m",
"aWc6ICIuLmFmKWVuZAplbHNlCndhcm4oIlsgV2luZFVJLkNvbmZpZ01hbmFnZXIgXSBGYWlsZWQgdG8gQXV0b0xvYWQgY29uZmlnOiAiLi5hZi4uIiAtICIuLnRvc3RyaW5nKGFsKSkKZW5kCmVuZCkKZW5kCmVuZAoKCmFoOlNldEFzQ3VycmVudCgpCmFkLkNvbmZp",
"Z3NbYWZdPWFoCnJldHVybiBhaAplbmQKCmZ1bmN0aW9uIGFkLkNvbmZpZyhhZSxhZixhZykKcmV0dXJuIGFkOkNyZWF0ZUNvbmZpZyhhZixhZykKZW5kCgpmdW5jdGlvbiBhZC5HZXRBdXRvTG9hZENvbmZpZ3MoYWUpCmxvY2FsIGFmPXt9Cgpmb3IgYWcsYWggaW4g",
"cGFpcnMoYWQuQ29uZmlncylkbwppZiBhaC5BdXRvTG9hZCB0aGVuCnRhYmxlLmluc2VydChhZixhZykKZW5kCmVuZAoKcmV0dXJuIGFmCmVuZAoKZnVuY3Rpb24gYWQuRGVsZXRlQ29uZmlnKGFlLGFmKQppZiBub3QgZGVsZmlsZSB0aGVuCnJldHVybiBmYWxzZSwi",
"ZGVsZmlsZSBmdW5jdGlvbiBpcyBub3QgYXZhaWxhYmxlIgplbmQKCmxvY2FsIGFnPWFkLlBhdGguLmFmLi4iLmpzb24iCgppZiBub3QgaXNmaWxlKGFnKXRoZW4KcmV0dXJuIGZhbHNlLCJDb25maWcgZmlsZSBkb2VzIG5vdCBleGlzdCIKZW5kCgpsb2NhbCBhaCxh",
"aT1wY2FsbChmdW5jdGlvbigpCmRlbGZpbGUoYWcpCmVuZCkKCmlmIG5vdCBhaCB0aGVuCnJldHVybiBmYWxzZSwiRmFpbGVkIHRvIGRlbGV0ZSBjb25maWcgZmlsZTogIi4udG9zdHJpbmcoYWkpCmVuZAoKYWQuQ29uZmlnc1thZl09bmlsCgppZiBhYy5DdXJyZW50",
"Q29uZmlnIGFuZCBhYy5DdXJyZW50Q29uZmlnLlBhdGg9PWFnIHRoZW4KYWMuQ3VycmVudENvbmZpZz1uaWwKZW5kCgpyZXR1cm4gdHJ1ZSwiQ29uZmlnIGRlbGV0ZWQgc3VjY2Vzc2Z1bGx5IgplbmQKCmZ1bmN0aW9uIGFkLkFsbENvbmZpZ3MoYWUpCmlmIG5vdCBs",
"aXN0ZmlsZXMgdGhlbiByZXR1cm57fWVuZAoKbG9jYWwgYWY9e30KaWYgbm90IGlzZm9sZGVyKGFkLlBhdGgpdGhlbgptYWtlZm9sZGVyKGFkLlBhdGgpCnJldHVybiBhZgplbmQKCmZvciBhZyxhaCBpbiBuZXh0LGxpc3RmaWxlcyhhZC5QYXRoKWRvCmxvY2FsIGFp",
"PWFoOm1hdGNoIihbXlxcL10rKSUuanNvbiQiCmlmIGFpIHRoZW4KdGFibGUuaW5zZXJ0KGFmLGFpKQplbmQKZW5kCgpyZXR1cm4gYWYKZW5kCgpmdW5jdGlvbiBhZC5HZXRDb25maWcoYWUsYWYpCnJldHVybiBhZC5Db25maWdzW2FmXQplbmQKCnJldHVybiBhZCBl",
"bmQgZnVuY3Rpb24gYS54KCkKbG9jYWwgYWE9e30KCmxvY2FsIGFiPWEubG9hZCdiJwpsb2NhbCBhYz1hYi5OZXcKbG9jYWwgYWQ9YWIuVHdlZW4KCgpsb2NhbCBhZT0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWUpcmV0dXJuIGFlIGVu",
"ZCkKCgphZShnYW1lOkdldFNlcnZpY2UiVXNlcklucHV0U2VydmljZSIpCgoKZnVuY3Rpb24gYWEuTmV3KGFmKQpsb2NhbCBhZz17CkJ1dHRvbj1uaWwKfQoKbG9jYWwgYWgKCgoKCgoKCgoKCgoKCmxvY2FsIGFpPWFjKCJUZXh0TGFiZWwiLHsKVGV4dD1hZi5UaXRs",
"ZSwKVGV4dFNpemU9MTcsCkZvbnRGYWNlPUZvbnQubmV3KGFiLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQXV0b21hdGljU2l6ZT0iWFkiLAp9KQoKbG9jYWwgYWo9YWMoIkZyYW1lIix7ClNpemU9VURpbTIu",
"bmV3KDAsMzYsMCwzNiksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKTmFtZT0iRHJhZyIsCn0sewphYygiSW1hZ2VMYWJlbCIsewpJbWFnZT1hYi5JY29uIm1vdmUiWzFdLApJbWFnZVJlY3RPZmZzZXQ9YWIuSWNvbiJtb3ZlIlsyXS5JbWFnZVJlY3RQb3NpdGlv",
"biwKSW1hZ2VSZWN0U2l6ZT1hYi5JY29uIm1vdmUiWzJdLkltYWdlUmVjdFNpemUsClNpemU9VURpbTIubmV3KDAsMTgsMCwxOCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUG9zaXRpb249VURpbTIubmV3KDAuNSwwLDAuNSwwKSwKQW5jaG9yUG9pbnQ9VmVj",
"dG9yMi5uZXcoMC41LDAuNSksClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9Ikljb24iLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0uMywKfSkKfSkKbG9jYWwgYWs9YWMoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDAsMSwxLDApLApQb3NpdGlvbj1VRGltMi5uZXcoMCwz",
"NiwwLjUsMCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAsMC41KSwKQmFja2dyb3VuZENvbG9yMz1Db2xvcjMubmV3KDEsMSwxKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0uOSwKfSkKCmxvY2FsIGFsPWFjKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygwLDAs",
"MCwwKSwKUG9zaXRpb249VURpbTIubmV3KDAuNSwwLDAsMjgpLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMC41KSwKUGFyZW50PWFmLlBhcmVudCwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApBY3RpdmU9dHJ1ZSwKVmlzaWJsZT1mYWxzZSwKfSkKbG9j",
"YWwgYW09YWMoIlRleHRCdXR0b24iLHsKU2l6ZT1VRGltMi5uZXcoMCwwLDAsNDQpLApBdXRvbWF0aWNTaXplPSJYIiwKUGFyZW50PWFsLApBY3RpdmU9ZmFsc2UsCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9LjI1LApaSW5kZXg9OTksCkJhY2tncm91bmRDb2xvcjM9",
"Q29sb3IzLm5ldygwLDAsMCksCn0sewphYygiVUlTY2FsZSIsewpTY2FsZT0xLAp9KSwKYWMoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygxLDApCn0pLAphYygiVUlTdHJva2UiLHsKVGhpY2tuZXNzPTEsCkFwcGx5U3Ryb2tlTW9kZT0iQm9yZGVy",
"IiwKQ29sb3I9Q29sb3IzLm5ldygxLDEsMSksClRyYW5zcGFyZW5jeT0wLAp9LHsKYWMoIlVJR3JhZGllbnQiLHsKQ29sb3I9Q29sb3JTZXF1ZW5jZS5uZXcoQ29sb3IzLmZyb21IZXgiNDBjOWZmIixDb2xvcjMuZnJvbUhleCJlODFjZmYiKQp9KQp9KSwKYWosCmFr",
"LAoKYWMoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsNCksCkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIiwKfSksCgphYygiVGV4dEJ1dHRvbiIsewpBdXRvbWF0aWNTaXplPSJYWSIsCkFjdGl2",
"ZT10cnVlLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIubmV3KDAsMCwwLDM2KSwKCkJhY2tncm91bmRDb2xvcjM9Q29sb3IzLm5ldygxLDEsMSksCn0sewphYygiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDEsLTQpCn0pLAph",
"aCwKYWMoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsYWYuVUlQYWRkaW5nKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLAp9KSwKYWksCmFjKCJVSVBhZGRpbmciLHsKUGFkZGluZ0xlZnQ9",
"VURpbS5uZXcoMCwxMSksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLDExKSwKfSksCn0pLAphYygiVUlQYWRkaW5nIix7ClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsNCksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLDQpLAp9KQp9KQoKYWcuQnV0dG9uPWFtCgoKCmZ1",
"bmN0aW9uIGFnLlNldEljb24oYW4sYW8pCmlmIGFoIHRoZW4KYWg6RGVzdHJveSgpCmVuZAppZiBhbyB0aGVuCmFoPWFiLkltYWdlKAphbywKYWYuVGl0bGUsCjAsCmFmLkZvbGRlciwKIk9wZW5CdXR0b24iLAp0cnVlLAphZi5JY29uVGhlbWVkCikKYWguU2l6ZT1V",
"RGltMi5uZXcoMCwyMiwwLDIyKQphaC5MYXlvdXRPcmRlcj0tMQphaC5QYXJlbnQ9YWcuQnV0dG9uLlRleHRCdXR0b24KZW5kCmVuZAoKaWYgYWYuSWNvbiB0aGVuCmFnOlNldEljb24oYWYuSWNvbikKZW5kCgoKCmFiLkFkZFNpZ25hbChhbTpHZXRQcm9wZXJ0eUNo",
"YW5nZWRTaWduYWwiQWJzb2x1dGVTaXplIixmdW5jdGlvbigpCmFsLlNpemU9VURpbTIubmV3KAowLGFtLkFic29sdXRlU2l6ZS5YLAowLGFtLkFic29sdXRlU2l6ZS5ZCikKZW5kKQoKYWIuQWRkU2lnbmFsKGFtLlRleHRCdXR0b24uTW91c2VFbnRlcixmdW5jdGlv",
"bigpCmFkKGFtLlRleHRCdXR0b24sLjEse0JhY2tncm91bmRUcmFuc3BhcmVuY3k9LjkzfSk6UGxheSgpCmVuZCkKYWIuQWRkU2lnbmFsKGFtLlRleHRCdXR0b24uTW91c2VMZWF2ZSxmdW5jdGlvbigpCmFkKGFtLlRleHRCdXR0b24sLjEse0JhY2tncm91bmRUcmFu",
"c3BhcmVuY3k9MX0pOlBsYXkoKQplbmQpCgpsb2NhbCBhbj1hYi5EcmFnKGFsKQoKCmZ1bmN0aW9uIGFnLlZpc2libGUoYW8sYXApCmFsLlZpc2libGU9YXAKZW5kCgpmdW5jdGlvbiBhZy5FZGl0KGFvLGFwKQpsb2NhbCBhcT17ClRpdGxlPWFwLlRpdGxlLApJY29u",
"PWFwLkljb24sCkVuYWJsZWQ9YXAuRW5hYmxlZCwKUG9zaXRpb249YXAuUG9zaXRpb24sCk9ubHlJY29uPWFwLk9ubHlJY29uIG9yIGZhbHNlLApEcmFnZ2FibGU9YXAuRHJhZ2dhYmxlIG9yIG5pbCwKT25seU1vYmlsZT1hcC5Pbmx5TW9iaWxlLApDb3JuZXJSYWRp",
"dXM9YXAuQ29ybmVyUmFkaXVzIG9yIFVEaW0ubmV3KDEsMCksClN0cm9rZVRoaWNrbmVzcz1hcC5TdHJva2VUaGlja25lc3Mgb3IgMiwKQ29sb3I9YXAuQ29sb3IKb3IgQ29sb3JTZXF1ZW5jZS5uZXcoQ29sb3IzLmZyb21IZXgiNDBjOWZmIixDb2xvcjMuZnJvbUhl",
"eCJlODFjZmYiKSwKfQoKCgppZiBhcS5FbmFibGVkPT1mYWxzZSB0aGVuCmFmLklzT3BlbkJ1dHRvbkVuYWJsZWQ9ZmFsc2UKZW5kCgppZiBhcS5Pbmx5TW9iaWxlfj1mYWxzZSB0aGVuCmFxLk9ubHlNb2JpbGU9dHJ1ZQplbHNlCmFmLklzUEM9ZmFsc2UKZW5kCgoK",
"aWYgYXEuRHJhZ2dhYmxlPT1mYWxzZSBhbmQgYWogYW5kIGFrIHRoZW4KYWouVmlzaWJsZT1hcS5EcmFnZ2FibGUKYWsuVmlzaWJsZT1hcS5EcmFnZ2FibGUKCmlmIGFuIHRoZW4KYW46U2V0KGFxLkRyYWdnYWJsZSkKZW5kCmVuZAoKaWYgYXEuUG9zaXRpb24gYW5k",
"IGFsIHRoZW4KYWwuUG9zaXRpb249YXEuUG9zaXRpb24KZW5kCgppZiBhcS5Pbmx5SWNvbj09dHJ1ZSBhbmQgYWkgdGhlbgphaS5WaXNpYmxlPWZhbHNlCmFtLlRleHRCdXR0b24uVUlQYWRkaW5nLlBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsNykKYW0uVGV4dEJ1dHRv",
"bi5VSVBhZGRpbmcuUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsNykKZWxzZWlmIGFxLk9ubHlJY29uPT1mYWxzZSB0aGVuCmFpLlZpc2libGU9dHJ1ZQphbS5UZXh0QnV0dG9uLlVJUGFkZGluZy5QYWRkaW5nTGVmdD1VRGltLm5ldygwLDExKQphbS5UZXh0QnV0dG9u",
"LlVJUGFkZGluZy5QYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCwxMSkKZW5kCgoKCgoKaWYgYWkgdGhlbgppZiBhcS5UaXRsZSB0aGVuCmFpLlRleHQ9YXEuVGl0bGUKYWI6Q2hhbmdlVHJhbnNsYXRpb25LZXkoYWksYXEuVGl0bGUpCmVsc2VpZiBhcS5UaXRsZT09bmls",
"IHRoZW4KCmVuZAplbmQKCmlmIGFxLkljb24gdGhlbgphZzpTZXRJY29uKGFxLkljb24pCmVuZAoKYW0uVUlTdHJva2UuVUlHcmFkaWVudC5Db2xvcj1hcS5Db2xvcgppZiBHbG93IHRoZW4KR2xvdy5VSUdyYWRpZW50LkNvbG9yPWFxLkNvbG9yCmVuZAoKYW0uVUlD",
"b3JuZXIuQ29ybmVyUmFkaXVzPWFxLkNvcm5lclJhZGl1cwphbS5UZXh0QnV0dG9uLlVJQ29ybmVyLkNvcm5lclJhZGl1cz1VRGltLm5ldyhhcS5Db3JuZXJSYWRpdXMuU2NhbGUsYXEuQ29ybmVyUmFkaXVzLk9mZnNldC00KQphbS5VSVN0cm9rZS5UaGlja25lc3M9",
"YXEuU3Ryb2tlVGhpY2tuZXNzCmVuZAoKcmV0dXJuIGFnCmVuZAoKCgpyZXR1cm4gYWEgZW5kIGZ1bmN0aW9uIGEueSgpCmxvY2FsIGFhPXt9Cgpsb2NhbCBhYj1hLmxvYWQnYicKbG9jYWwgYWM9YWIuTmV3CmxvY2FsIGFkPWFiLlR3ZWVuCgoKZnVuY3Rpb24gYWEu",
"TmV3KGFlLGFmLGFnLGFoLGFpLGFqKQpsb2NhbCBhaz17CkNvbnRhaW5lcj1uaWwsClRvb2x0aXBTaXplPTE2LAoKVG9vbHRpcEFycm93U2l6ZVg9YWk9PSJTbWFsbCJhbmQgMTYgb3IgMjQsClRvb2x0aXBBcnJvd1NpemVZPWFpPT0iU21hbGwiYW5kIDYgb3IgOSwK",
"ClBhZGRpbmdYPWFpPT0iU21hbGwiYW5kIDEyIG9yIDE0LApQYWRkaW5nWT1haT09IlNtYWxsImFuZCA3IG9yIDksCgpSYWRpdXM9OTk5LAoKVGl0bGVGcmFtZT1uaWwsCn0KCmFoPWFoIG9yIiIKYWo9YWp+PWZhbHNlCgpsb2NhbCBhbD1hYygiVGV4dExhYmVsIix7",
"CkF1dG9tYXRpY1NpemU9IlhZIiwKVGV4dFdyYXBwZWQ9YWosCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKRm9udEZhY2U9Rm9udC5uZXcoYWIuRm9udCxFbnVtLkZvbnRXZWlnaHQuTWVkaXVtKSwKVGV4dD1hZSwKVGV4dFNpemU9YWk9PSJTbWFsbCJhbmQgMTUg",
"b3IgMTcsClRleHRUcmFuc3BhcmVuY3k9MSwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJUb29sdGlwIi4uYWguLiJUZXh0IiwKfQp9KQoKYWsuVGl0bGVGcmFtZT1hbAoKbG9jYWwgYW09YWMoIlVJU2NhbGUiLHsKU2NhbGU9LjkKfSkKCmxvY2FsIGFuPWFjKCJGcmFt",
"ZSIsewpBbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMCksCkF1dG9tYXRpY1NpemU9IlhZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApQYXJlbnQ9YWYsCgpWaXNpYmxlPWZhbHNlCn0sewphYygiVUlTaXplQ29uc3RyYWludCIsewpNYXhTaXplPVZlY3Rv",
"cjIubmV3KDQwMCxtYXRoLmh1Z2UpCn0pLAphYygiRnJhbWUiLHsKQXV0b21hdGljU2l6ZT0iWFkiLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkxheW91dE9yZGVyPTk5LApWaXNpYmxlPWFnLApOYW1lPSJBcnJvdyIsCn0sewphYygiSW1hZ2VMYWJlbCIsewpT",
"aXplPVVEaW0yLm5ldygwLGFrLlRvb2x0aXBBcnJvd1NpemVYLDAsYWsuVG9vbHRpcEFycm93U2l6ZVkpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCgpJbWFnZT0icmJ4YXNzZXRpZDovLzEwNTg1NDA3MDUxMzMzMCIsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9",
"IlRvb2x0aXAiLi5haCwKfSwKfSx7CgoKCgoKCgoKCgp9KSwKfSksCmFiLk5ld1JvdW5kRnJhbWUoYWsuUmFkaXVzLCJTcXVpcmNsZSIsewpBdXRvbWF0aWNTaXplPSJYWSIsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlRvb2x0aXAiLi5haCwKfSwKSW1hZ2VUcmFu",
"c3BhcmVuY3k9MSwKTmFtZT0iQmFja2dyb3VuZCIsCn0sewoKCgphYygiRnJhbWUiLHsKCgoKQXV0b21hdGljU2l6ZT0iWFkiLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewphYygiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsMTYpLAp9",
"KSwKYWMoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsMTIpLApGaWxsRGlyZWN0aW9uPSJIb3Jpem9udGFsIiwKVmVydGljYWxBbGlnbm1lbnQ9IkNlbnRlciIKfSksCgphbCwKYWMoIlVJUGFkZGluZyIsewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAs",
"YWsuUGFkZGluZ1kpLApQYWRkaW5nTGVmdD1VRGltLm5ldygwLGFrLlBhZGRpbmdYKSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsYWsuUGFkZGluZ1gpLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsYWsuUGFkZGluZ1kpLAp9KSwKfSkKfSksCmFtLAphYygiVUlM",
"aXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCwwKSwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIiwKSG9yaXpvbnRhbEFsaWdubWVudD0iQ2VudGVyIiwKfSksCn0pCmFrLkNvbnRhaW5lcj1hbgoKZnVuY3Rp",
"b24gYWsuT3BlbihhbykKYW4uVmlzaWJsZT10cnVlCgoKYWQoYW4uQmFja2dyb3VuZCwuMix7SW1hZ2VUcmFuc3BhcmVuY3k9MH0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQphZChhbi5BcnJvdy5JbWFnZUxh",
"YmVsLC4yLHtJbWFnZVRyYW5zcGFyZW5jeT0wfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmFkKGFsLC4yLHtUZXh0VHJhbnNwYXJlbmN5PTB9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5FYXNpbmdE",
"aXJlY3Rpb24uT3V0KTpQbGF5KCkKYWQoYW0sLjIyLHtTY2FsZT0xfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmVuZAoKZnVuY3Rpb24gYWsuQ2xvc2UoYW8sYXApCgphZChhbi5CYWNrZ3JvdW5kLC4zLHtJ",
"bWFnZVRyYW5zcGFyZW5jeT0xfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmFkKGFuLkFycm93LkltYWdlTGFiZWwsLjIse0ltYWdlVHJhbnNwYXJlbmN5PTF9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51",
"bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKYWQoYWwsLjMse1RleHRUcmFuc3BhcmVuY3k9MX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQphZChhbSwuMzUse1NjYWxlPS45fSxFbnVtLkVhc2luZ1N0",
"eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLkluKTpQbGF5KCkKCmFwPWFwfj1mYWxzZQppZiBhcCB0aGVuCnRhc2sud2FpdCguMzUpCgphbi5WaXNpYmxlPWZhbHNlCmFuOkRlc3Ryb3koKQplbmQKZW5kCgpyZXR1cm4gYWsKZW5kCgoKCnJldHVybiBhYSBl",
"bmQgZnVuY3Rpb24gYS56KCkKbG9jYWwgYWE9YS5sb2FkJ2InCmxvY2FsIGFiPWFhLk5ldwpsb2NhbCBhYz1hYS5OZXdSb3VuZEZyYW1lCmxvY2FsIGFkPWFhLlR3ZWVuCgpsb2NhbCBhZT0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWUp",
"cmV0dXJuIGFlIGVuZCkKCgphZShnYW1lOkdldFNlcnZpY2UiVXNlcklucHV0U2VydmljZSIpCgoKbG9jYWwgZnVuY3Rpb24gQ29sb3IzVG9IU0IoYWYpCmxvY2FsIGFnLGFoLGFpPWFmLlIsYWYuRyxhZi5CCmxvY2FsIGFqPW1hdGgubWF4KGFnLGFoLGFpKQpsb2Nh",
"bCBhaz1tYXRoLm1pbihhZyxhaCxhaSkKbG9jYWwgYWw9YWotYWsKCmxvY2FsIGFtPTAKaWYgYWx+PTAgdGhlbgppZiBhaj09YWcgdGhlbgphbT0oYWgtYWkpL2FsJTYKZWxzZWlmIGFqPT1haCB0aGVuCmFtPShhaS1hZykvYWwrMgplbHNlCmFtPShhZy1haCkvYWwr",
"NAplbmQKYW09YW0qNjAKZWxzZQphbT0wCmVuZAoKbG9jYWwgYW49KGFqPT0wKWFuZCAwIG9yKGFsL2FqKQpsb2NhbCBhbz1hagoKcmV0dXJuewpoPW1hdGguZmxvb3IoYW0rMC41KSwKcz1hbiwKYj1hbwp9CmVuZAoKbG9jYWwgZnVuY3Rpb24gR2V0UGVyY2VpdmVk",
"QnJpZ2h0bmVzcyhhZikKbG9jYWwgYWc9YWYuUgpsb2NhbCBhaD1hZi5HCmxvY2FsIGFpPWFmLkIKcmV0dXJuIDAuMjk5KmFnKzAuNTg3KmFoKzAuMTE0KmFpCmVuZAoKbG9jYWwgZnVuY3Rpb24gR2V0VGV4dENvbG9yRm9ySFNCKGFmKQpsb2NhbCBhZz1Db2xvcjNU",
"b0hTQihhZilsb2NhbAphaCwgYWksIGFqPWFnLmgsIGFnLnMsIGFnLmIKaWYgR2V0UGVyY2VpdmVkQnJpZ2h0bmVzcyhhZik+MC41IHRoZW4KcmV0dXJuIENvbG9yMy5mcm9tSFNWKGFoLzM2MCwwLDAuMDUpCmVsc2UKcmV0dXJuIENvbG9yMy5mcm9tSFNWKGFoLzM2",
"MCwwLDAuOTgpCmVuZAplbmQKCgpsb2NhbCBmdW5jdGlvbiBnZXRFbGVtZW50UG9zaXRpb24oYWYsYWcpCmlmIHR5cGUoYWcpfj0ibnVtYmVyIm9yIGFnfj1tYXRoLmZsb29yKGFnKXRoZW4KcmV0dXJuIG5pbCwxCmVuZAoKCgoKCgpsb2NhbCBhaD0jYWYKCgppZiBh",
"aD09MCBvciBhZzwxIG9yIGFnPmFoIHRoZW4KcmV0dXJuIG5pbCwyCmVuZAoKbG9jYWwgZnVuY3Rpb24gaXNEZWxpbWl0ZXIoYWkpCmlmIGFpPT1uaWwgdGhlbiByZXR1cm4gdHJ1ZSBlbmQKbG9jYWwgYWo9YWkuX190eXBlCnJldHVybiBhaj09IkRpdmlkZXIib3Ig",
"YWo9PSJTcGFjZSJvciBhaj09IlNlY3Rpb24ib3IgYWo9PSJDb2RlIgplbmQKCmlmIGlzRGVsaW1pdGVyKGFmW2FnXSl0aGVuCnJldHVybiBuaWwsMwplbmQKCmxvY2FsIGZ1bmN0aW9uIGNhbGN1bGF0ZShhaSxhaikKaWYgYWo9PTEgdGhlbiByZXR1cm4iU3F1aXJj",
"bGUiZW5kCmlmIGFpPT0xIHRoZW4gcmV0dXJuIlNxdWlyY2xlLVRMLVRSImVuZAppZiBhaT09YWogdGhlbiByZXR1cm4iU3F1aXJjbGUtQkwtQlIiZW5kCnJldHVybiJTcXVhcmUiCmVuZAoKbG9jYWwgYWk9MQpsb2NhbCBhaj0wCgpmb3IgYWs9MSxhaCBkbwpsb2Nh",
"bCBhbD1hZltha10KaWYgaXNEZWxpbWl0ZXIoYWwpdGhlbgppZiBhZz49YWkgYW5kIGFnPD1hay0xIHRoZW4KbG9jYWwgYW09YWctYWkrMQpyZXR1cm4gY2FsY3VsYXRlKGFtLGFqKQplbmQKYWk9YWsrMQphaj0wCmVsc2UKYWo9YWorMQplbmQKZW5kCgoKaWYgYWc+",
"PWFpIGFuZCBhZzw9YWggdGhlbgpsb2NhbCBhaz1hZy1haSsxCnJldHVybiBjYWxjdWxhdGUoYWssYWopCmVuZAoKcmV0dXJuIG5pbCw0CmVuZAoKCnJldHVybiBmdW5jdGlvbihhZikKbG9jYWwgYWc9ewpUaXRsZT1hZi5UaXRsZSwKRGVzYz1hZi5EZXNjIG9yIG5p",
"bCwKSG92ZXI9YWYuSG92ZXIsClRodW1ibmFpbD1hZi5UaHVtYm5haWwsClRodW1ibmFpbFNpemU9YWYuVGh1bWJuYWlsU2l6ZSBvciA4MCwKSW1hZ2U9YWYuSW1hZ2UsCkljb25UaGVtZWQ9YWYuSWNvblRoZW1lZCBvciBmYWxzZSwKSW1hZ2VTaXplPWFmLkltYWdl",
"U2l6ZSBvciAzMCwKQ29sb3I9YWYuQ29sb3IsClNjYWxhYmxlPWFmLlNjYWxhYmxlLApQYXJlbnQ9YWYuUGFyZW50LApKdXN0aWZ5PWFmLkp1c3RpZnkgb3IiQmV0d2VlbiIsClVJUGFkZGluZz1hZi5XaW5kb3cuRWxlbWVudENvbmZpZy5VSVBhZGRpbmcsClVJQ29y",
"bmVyPWFmLldpbmRvdy5FbGVtZW50Q29uZmlnLlVJQ29ybmVyLApVSUVsZW1lbnRzPXt9LAoKSW5kZXg9YWYuSW5kZXgKfQoKbG9jYWwgYWg9YWcuSW1hZ2VTaXplCmxvY2FsIGFpPWFnLlRodW1ibmFpbFNpemUKbG9jYWwgYWo9dHJ1ZQoKCmxvY2FsIGFrPTAKCmxv",
"Y2FsIGFsCmxvY2FsIGFtCmlmIGFnLlRodW1ibmFpbCB0aGVuCmFsPWFhLkltYWdlKAphZy5UaHVtYm5haWwsCmFnLlRpdGxlLAphZi5XaW5kb3cuTmV3RWxlbWVudHMgYW5kIGFnLlVJQ29ybmVyLTExIG9yKGFnLlVJQ29ybmVyLTQpLAphZi5XaW5kb3cuRm9sZGVy",
"LAoiVGh1bWJuYWlsIiwKZmFsc2UsCmFnLkljb25UaGVtZWQKKQphbC5TaXplPVVEaW0yLm5ldygxLDAsMCxhaSkKZW5kCmlmIGFnLkltYWdlIHRoZW4KYW09YWEuSW1hZ2UoCmFnLkltYWdlLAphZy5UaXRsZSwKYWYuV2luZG93Lk5ld0VsZW1lbnRzIGFuZCBhZy5V",
"SUNvcm5lci0xMSBvcihhZy5VSUNvcm5lci00KSwKYWYuV2luZG93LkZvbGRlciwKIkltYWdlIiwKYWcuSWNvblRoZW1lZCwKbm90IGFnLkNvbG9yIGFuZCB0cnVlIG9yIGZhbHNlLAoiRWxlbWVudEljb24iCikKaWYgdHlwZW9mKGFnLkNvbG9yKT09InN0cmluZyJ0",
"aGVuCmFtLkltYWdlTGFiZWwuSW1hZ2VDb2xvcjM9R2V0VGV4dENvbG9yRm9ySFNCKENvbG9yMy5mcm9tSGV4KGFhLkNvbG9yc1thZy5Db2xvcl0pKQplbHNlaWYgdHlwZW9mKGFnLkNvbG9yKT09IkNvbG9yMyJ0aGVuCmFtLkltYWdlTGFiZWwuSW1hZ2VDb2xvcjM9",
"R2V0VGV4dENvbG9yRm9ySFNCKGFnLkNvbG9yKQplbmQKCmFtLlNpemU9VURpbTIubmV3KDAsYWgsMCxhaCkKCmFrPWFoCmVuZAoKbG9jYWwgZnVuY3Rpb24gQ3JlYXRlVGV4dChhbixhbykKbG9jYWwgYXA9dHlwZW9mKGFnLkNvbG9yKT09InN0cmluZyIKYW5kIEdl",
"dFRleHRDb2xvckZvckhTQihDb2xvcjMuZnJvbUhleChhYS5Db2xvcnNbYWcuQ29sb3JdKSkKb3IgdHlwZW9mKGFnLkNvbG9yKT09IkNvbG9yMyIKYW5kIEdldFRleHRDb2xvckZvckhTQihhZy5Db2xvcikKCnJldHVybiBhYigiVGV4dExhYmVsIix7CkJhY2tncm91",
"bmRUcmFuc3BhcmVuY3k9MSwKVGV4dD1hbiBvciIiLApUZXh0U2l6ZT1hbz09IkRlc2MiYW5kIDE1IG9yIDE3LApUZXh0WEFsaWdubWVudD0iTGVmdCIsClRoZW1lVGFnPXsKVGV4dENvbG9yMz1ub3QgYWcuQ29sb3IgYW5kKCJFbGVtZW50Ii4uYW8pb3IgbmlsLAp9",
"LApUZXh0Q29sb3IzPWFnLkNvbG9yIGFuZCBhcCBvciBuaWwsClRleHRUcmFuc3BhcmVuY3k9YW89PSJEZXNjImFuZC4zIG9yIDAsClRleHRXcmFwcGVkPXRydWUsClNpemU9VURpbTIubmV3KGFnLkp1c3RpZnk9PSJCZXR3ZWVuImFuZCAxIG9yIDAsMCwwLDApLApB",
"dXRvbWF0aWNTaXplPWFnLkp1c3RpZnk9PSJCZXR3ZWVuImFuZCJZIm9yIlhZIiwKRm9udEZhY2U9Rm9udC5uZXcoYWEuRm9udCxhbz09IkRlc2MiYW5kIEVudW0uRm9udFdlaWdodC5NZWRpdW0gb3IgRW51bS5Gb250V2VpZ2h0LlNlbWlCb2xkKQp9KQplbmQKCmxv",
"Y2FsIGFuPUNyZWF0ZVRleHQoYWcuVGl0bGUsIlRpdGxlIikKbG9jYWwgYW89Q3JlYXRlVGV4dChhZy5EZXNjLCJEZXNjIikKaWYgbm90IGFnLlRpdGxlIG9yIGFnLlRpdGxlPT0iInRoZW4KYW8uVmlzaWJsZT1mYWxzZQplbmQKaWYgbm90IGFnLkRlc2Mgb3IgYWcu",
"RGVzYz09IiJ0aGVuCmFvLlZpc2libGU9ZmFsc2UKZW5kCgphZy5VSUVsZW1lbnRzLlRpdGxlPWFuCmFnLlVJRWxlbWVudHMuRGVzYz1hbwoKYWcuVUlFbGVtZW50cy5Db250YWluZXI9YWIoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApBdXRvbWF0",
"aWNTaXplPSJZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKYWIoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsYWcuVUlQYWRkaW5nKSwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIiwK",
"SG9yaXpvbnRhbEFsaWdubWVudD1hZy5KdXN0aWZ5PT0iQmV0d2VlbiJhbmQiTGVmdCJvciJDZW50ZXIiLAp9KSwKYWwsCmFiKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygKYWcuSnVzdGlmeT09IkJldHdlZW4iYW5kIDEgb3IgMCwKYWcuSnVzdGlmeT09IkJldHdl",
"ZW4iYW5kLWFmLlRleHRPZmZzZXQgb3IgMCwKMCwKMAopLApBdXRvbWF0aWNTaXplPWFnLkp1c3RpZnk9PSJCZXR3ZWVuImFuZCJZIm9yIlhZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApOYW1lPSJUaXRsZUZyYW1lIiwKfSx7CmFiKCJVSUxpc3RMYXlvdXQi",
"LHsKUGFkZGluZz1VRGltLm5ldygwLGFnLlVJUGFkZGluZyksCkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApWZXJ0aWNhbEFsaWdubWVudD1hZi5XaW5kb3cuTmV3RWxlbWVudHMgYW5kKGFnLkp1c3RpZnk9PSJCZXR3ZWVuImFuZCJUb3Aib3IiQ2VudGVyIilv",
"ciJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PWFnLkp1c3RpZnl+PSJCZXR3ZWVuImFuZCBhZy5KdXN0aWZ5IG9yIkNlbnRlciIsCn0pLAphbSwKYWIoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQXV0b21hdGljU2l6ZT1hZy5KdXN0aWZ5",
"PT0iQmV0d2VlbiJhbmQiWSJvciJYWSIsClNpemU9VURpbTIubmV3KAphZy5KdXN0aWZ5PT0iQmV0d2VlbiJhbmQgMSBvciAwLAphZy5KdXN0aWZ5PT0iQmV0d2VlbiJhbmQoYW0gYW5kLWFrLWFnLlVJUGFkZGluZyBvci1haylvciAwLAoxLAowCiksCk5hbWU9IlRp",
"dGxlRnJhbWUiLAp9LHsKYWIoIlVJUGFkZGluZyIsewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAsYWYuV2luZG93Lk5ld0VsZW1lbnRzIGFuZCBhZy5VSVBhZGRpbmcvMiBvciAwKSwKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCxhZi5XaW5kb3cuTmV3RWxlbWVudHMgYW5k",
"IGFnLlVJUGFkZGluZy8yIG9yIDApLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCxhZi5XaW5kb3cuTmV3RWxlbWVudHMgYW5kIGFnLlVJUGFkZGluZy8yIG9yIDApLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsYWYuV2luZG93Lk5ld0VsZW1lbnRzIGFuZCBhZy5V",
"SVBhZGRpbmcvMiBvciAwKSwKfSksCmFiKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDYpLApGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PSJMZWZ0IiwKfSks",
"CmFuLAphbwp9KSwKfSkKfSkKCgoKCgoKbG9jYWwgYXA9YWEuSW1hZ2UoCiJsb2NrIiwKImxvY2siLAowLAphZi5XaW5kb3cuRm9sZGVyLAoiTG9jayIsCmZhbHNlCikKYXAuU2l6ZT1VRGltMi5uZXcoMCwyMCwwLDIwKQphcC5JbWFnZUxhYmVsLkltYWdlQ29sb3Iz",
"PUNvbG9yMy5uZXcoMSwxLDEpCmFwLkltYWdlTGFiZWwuSW1hZ2VUcmFuc3BhcmVuY3k9LjQKCmxvY2FsIGFxPWFiKCJUZXh0TGFiZWwiLHsKVGV4dD0iTG9ja2VkIiwKVGV4dFNpemU9MTgsCkZvbnRGYWNlPUZvbnQubmV3KGFhLkZvbnQsRW51bS5Gb250V2VpZ2h0",
"Lk1lZGl1bSksCkF1dG9tYXRpY1NpemU9IlhZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApUZXh0Q29sb3IzPUNvbG9yMy5uZXcoMSwxLDEpLApUZXh0VHJhbnNwYXJlbmN5PS4wNSwKfSkKCmxvY2FsIGFyPWFiKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygx",
"LGFnLlVJUGFkZGluZyoyLDEsYWcuVUlQYWRkaW5nKjIpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApaSW5kZXg9OTk5OTk5OSwKfSkKCmxv",
"Y2FsIGFzLGF0PWFjKGFnLlVJQ29ybmVyLCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VUcmFuc3BhcmVuY3k9LjI1LApJbWFnZUNvbG9yMz1Db2xvcjMubmV3KDAsMCwwKSwKVmlzaWJsZT1mYWxzZSwKQWN0aXZlPWZhbHNlLApQYXJl",
"bnQ9YXIsCn0sewphYigiVUlMaXN0TGF5b3V0Iix7CkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIiwKSG9yaXpvbnRhbEFsaWdubWVudD0iQ2VudGVyIiwKUGFkZGluZz1VRGltLm5ldygwLDgpCn0pLAphcCxhcQp9",
"LG5pbCx0cnVlKQoKbG9jYWwgYXUsYXY9YWMoYWcuVUlDb3JuZXIsIlNxdWlyY2xlLU91dGxpbmUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlVHJhbnNwYXJlbmN5PTEsCkFjdGl2ZT1mYWxzZSwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iVGV4dCIs",
"Cn0sClBhcmVudD1hciwKfSx7CmFiKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PSJDZW50ZXIiLApQYWRkaW5nPVVEaW0ubmV3KDAsOCkKfSks",
"Cn0sbmlsLHRydWUpCgpsb2NhbCBhdyxheD1hYyhhZy5VSUNvcm5lciwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlVHJhbnNwYXJlbmN5PTEsCkFjdGl2ZT1mYWxzZSwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iVGV4dCIsCn0sClBh",
"cmVudD1hciwKfSx7CmFiKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PSJDZW50ZXIiLApQYWRkaW5nPVVEaW0ubmV3KDAsOCkKfSksCn0sbmls",
"LHRydWUpCgoKbG9jYWwgYXksYXo9YWMoYWcuVUlDb3JuZXIsIlNxdWlyY2xlLU91dGxpbmUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlVHJhbnNwYXJlbmN5PTEsCkFjdGl2ZT1mYWxzZSwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iVGV4dCIsCn0s",
"ClBhcmVudD1hciwKfSx7CmFiKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PSJDZW50ZXIiLApQYWRkaW5nPVVEaW0ubmV3KDAsOCkKfSksCmFi",
"KCJVSUdyYWRpZW50Iix7Ck5hbWU9IkhvdmVyR3JhZGllbnQiLApDb2xvcj1Db2xvclNlcXVlbmNlLm5ld3sKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLENvbG9yMy5uZXcoMSwxLDEpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsQ29sb3IzLm5l",
"dygxLDEsMSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDEsQ29sb3IzLm5ldygxLDEsMSkpCn0sClRyYW5zcGFyZW5jeT1OdW1iZXJTZXF1ZW5jZS5uZXd7Ck51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAsMSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQu",
"bmV3KDAuMjUsMC45KSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LDAuMyksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNzUsMC45KSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMSwxKQp9LAp9KSwKfSxuaWwsdHJ1ZSkKCmxvY2FsIGFB",
"LGFCPWFjKGFnLlVJQ29ybmVyLCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKQWN0aXZlPWZhbHNlLApUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJUZXh0IiwKfSwKUGFyZW50PWFyLAp9LHsKYWIoIlVJR3Jh",
"ZGllbnQiLHsKTmFtZT0iSG92ZXJHcmFkaWVudCIsCkNvbG9yPUNvbG9yU2VxdWVuY2UubmV3ewpDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAsQ29sb3IzLm5ldygxLDEsMSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSxDb2xvcjMubmV3KDEsMSwx",
"KSksCkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMSxDb2xvcjMubmV3KDEsMSwxKSkKfSwKVHJhbnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ld3sKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMCwxKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC4y",
"NSwwLjkpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsMC4zKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC43NSwwLjkpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLDEpCn0sCn0pLAphYigiVUlMaXN0TGF5b3V0Iix7CkZpbGxEaXJl",
"Y3Rpb249Ikhvcml6b250YWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIiwKSG9yaXpvbnRhbEFsaWdubWVudD0iQ2VudGVyIiwKUGFkZGluZz1VRGltLm5ldygwLDgpCn0pLAp9LG5pbCx0cnVlKQoKbG9jYWwgYUMsYUQ9YWMoYWcuVUlDb3JuZXIsIlNxdWly",
"Y2xlIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDApLApBdXRvbWF0aWNTaXplPSJZIiwKSW1hZ2VUcmFuc3BhcmVuY3k9YWcuQ29sb3IgYW5kLjA1IG9yLjkzLAoKCgpQYXJlbnQ9YWYuUGFyZW50LApUaGVtZVRhZz17CkltYWdlQ29sb3IzPW5vdCBhZy5Db2xvciBh",
"bmQiRWxlbWVudEJhY2tncm91bmQib3IgbmlsCn0sCkltYWdlQ29sb3IzPWFnLkNvbG9yIGFuZAooCnR5cGVvZihhZy5Db2xvcik9PSJzdHJpbmciCmFuZCBDb2xvcjMuZnJvbUhleChhYS5Db2xvcnNbYWcuQ29sb3JdKQpvciB0eXBlb2YoYWcuQ29sb3IpPT0iQ29s",
"b3IzIgphbmQgYWcuQ29sb3IKKW9yIG5pbAp9LHsKYWcuVUlFbGVtZW50cy5Db250YWluZXIsCmFyLAphYigiVUlQYWRkaW5nIix7ClBhZGRpbmdUb3A9VURpbS5uZXcoMCxhZy5VSVBhZGRpbmcpLApQYWRkaW5nTGVmdD1VRGltLm5ldygwLGFnLlVJUGFkZGluZyks",
"ClBhZGRpbmdSaWdodD1VRGltLm5ldygwLGFnLlVJUGFkZGluZyksClBhZGRpbmdCb3R0b209VURpbS5uZXcoMCxhZy5VSVBhZGRpbmcpLAp9KSwKfSx0cnVlLHRydWUpCgphZy5VSUVsZW1lbnRzLk1haW49YUMKYWcuVUlFbGVtZW50cy5Mb2NrZWQ9YXMKCmlmIGFn",
"LkhvdmVyIHRoZW4KYWEuQWRkU2lnbmFsKGFDLk1vdXNlRW50ZXIsZnVuY3Rpb24oKQppZiBhaiB0aGVuCmFkKGFDLC4xMix7SW1hZ2VUcmFuc3BhcmVuY3k9YWcuQ29sb3IgYW5kLjE1IG9yLjl9KTpQbGF5KCkKYWQoYUEsLjEyLHtJbWFnZVRyYW5zcGFyZW5jeT0u",
"OX0pOlBsYXkoKQphZChheSwuMTIse0ltYWdlVHJhbnNwYXJlbmN5PS44fSk6UGxheSgpCmFhLkFkZFNpZ25hbChhQy5Nb3VzZU1vdmVkLGZ1bmN0aW9uKGFFLGFGKQphQS5Ib3ZlckdyYWRpZW50Lk9mZnNldD1WZWN0b3IyLm5ldygoKGFFLWFDLkFic29sdXRlUG9z",
"aXRpb24uWCkvYUMuQWJzb2x1dGVTaXplLlgpLTAuNSwwKQpheS5Ib3ZlckdyYWRpZW50Lk9mZnNldD1WZWN0b3IyLm5ldygoKGFFLWFDLkFic29sdXRlUG9zaXRpb24uWCkvYUMuQWJzb2x1dGVTaXplLlgpLTAuNSwwKQplbmQpCmVuZAplbmQpCmFhLkFkZFNpZ25h",
"bChhQy5JbnB1dEVuZGVkLGZ1bmN0aW9uKCkKaWYgYWogdGhlbgphZChhQywuMTIse0ltYWdlVHJhbnNwYXJlbmN5PWFnLkNvbG9yIGFuZC4wNSBvci45M30pOlBsYXkoKQphZChhQSwuMTIse0ltYWdlVHJhbnNwYXJlbmN5PTF9KTpQbGF5KCkKYWQoYXksLjEyLHtJ",
"bWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgpCmVuZAplbmQpCmVuZAoKZnVuY3Rpb24gYWcuU2V0VGl0bGUoYUUsYUYpCmFnLlRpdGxlPWFGCmFuLlRleHQ9YUYKZW5kCgpmdW5jdGlvbiBhZy5TZXREZXNjKGFFLGFGKQphZy5EZXNjPWFGCmFvLlRleHQ9YUYgb3Ii",
"IgppZiBub3QgYUYgdGhlbgphby5WaXNpYmxlPWZhbHNlCmVsc2VpZiBub3QgYW8uVmlzaWJsZSB0aGVuCmFvLlZpc2libGU9dHJ1ZQplbmQKZW5kCgoKZnVuY3Rpb24gYWcuQ29sb3JpemUoYUUsYUYsYikKaWYgYWcuQ29sb3IgdGhlbgphRltiXT10eXBlb2YoYWcu",
"Q29sb3IpPT0ic3RyaW5nIgphbmQgR2V0VGV4dENvbG9yRm9ySFNCKENvbG9yMy5mcm9tSGV4KGFhLkNvbG9yc1thZy5Db2xvcl0pKQpvciB0eXBlb2YoYWcuQ29sb3IpPT0iQ29sb3IzIgphbmQgR2V0VGV4dENvbG9yRm9ySFNCKGFnLkNvbG9yKQpvciBuaWwKZW5k",
"CmVuZAoKaWYgYWYuRWxlbWVudFRhYmxlIHRoZW4KYWEuQWRkU2lnbmFsKGFuOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJUZXh0IixmdW5jdGlvbigpCmlmIGFnLlRpdGxlfj1hbi5UZXh0IHRoZW4KYWc6U2V0VGl0bGUoYW4uVGV4dCkKYWYuRWxlbWVudFRhYmxl",
"LlRpdGxlPWFuLlRleHQKZW5kCmVuZCkKYWEuQWRkU2lnbmFsKGFvOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJUZXh0IixmdW5jdGlvbigpCmlmIGFnLkRlc2N+PWFvLlRleHQgdGhlbgphZzpTZXREZXNjKGFvLlRleHQpCmFmLkVsZW1lbnRUYWJsZS5EZXNjPWFv",
"LlRleHQKZW5kCmVuZCkKZW5kCgoKCgoKZnVuY3Rpb24gYWcuU2V0VGh1bWJuYWlsKGFFLGFGLGIpCmFnLlRodW1ibmFpbD1hRgppZiBiIHRoZW4KYWcuVGh1bWJuYWlsU2l6ZT1iCmFpPWIKZW5kCgppZiBhbCB0aGVuCmlmIGFGIHRoZW4KYWw6RGVzdHJveSgpCmFs",
"PWFhLkltYWdlKAphRiwKYWcuVGl0bGUsCmFnLlVJQ29ybmVyLTMsCmFmLldpbmRvdy5Gb2xkZXIsCiJUaHVtYm5haWwiLApmYWxzZSwKYWcuSWNvblRoZW1lZAopCmFsLlNpemU9VURpbTIubmV3KDEsMCwwLGFpKQphbC5QYXJlbnQ9YWcuVUlFbGVtZW50cy5Db250",
"YWluZXIKbG9jYWwgZD1hZy5VSUVsZW1lbnRzLkNvbnRhaW5lcjpGaW5kRmlyc3RDaGlsZCJVSUxpc3RMYXlvdXQiCmlmIGQgdGhlbgphbC5MYXlvdXRPcmRlcj0tMQplbmQKZWxzZQphbC5WaXNpYmxlPWZhbHNlCmVuZAplbHNlCmlmIGFGIHRoZW4KYWw9YWEuSW1h",
"Z2UoCmFGLAphZy5UaXRsZSwKYWcuVUlDb3JuZXItMywKYWYuV2luZG93LkZvbGRlciwKIlRodW1ibmFpbCIsCmZhbHNlLAphZy5JY29uVGhlbWVkCikKYWwuU2l6ZT1VRGltMi5uZXcoMSwwLDAsYWkpCmFsLlBhcmVudD1hZy5VSUVsZW1lbnRzLkNvbnRhaW5lcgps",
"b2NhbCBkPWFnLlVJRWxlbWVudHMuQ29udGFpbmVyOkZpbmRGaXJzdENoaWxkIlVJTGlzdExheW91dCIKaWYgZCB0aGVuCmFsLkxheW91dE9yZGVyPS0xCmVuZAplbmQKZW5kCmVuZAoKZnVuY3Rpb24gYWcuU2V0SW1hZ2UoYUUsYUYsYikKYWcuSW1hZ2U9YUYKaWYg",
"YiB0aGVuCmFnLkltYWdlU2l6ZT1iCmFoPWIKZW5kCgppZiBhRiB0aGVuCmFtPWFhLkltYWdlKAphRiwKYWcuVGl0bGUsCmFnLlVJQ29ybmVyLTMsCmFmLldpbmRvdy5Gb2xkZXIsCiJJbWFnZSIsCm5vdCBhZy5Db2xvciBhbmQgdHJ1ZSBvciBmYWxzZQopCgppZiB0",
"eXBlb2YoYWcuQ29sb3IpPT0ic3RyaW5nInRoZW4KYW0uSW1hZ2VMYWJlbC5JbWFnZUNvbG9yMz1HZXRUZXh0Q29sb3JGb3JIU0IoQ29sb3IzLmZyb21IZXgoYWEuQ29sb3JzW2FnLkNvbG9yXSkpCmVsc2VpZiB0eXBlb2YoYWcuQ29sb3IpPT0iQ29sb3IzInRoZW4K",
"YW0uSW1hZ2VMYWJlbC5JbWFnZUNvbG9yMz1HZXRUZXh0Q29sb3JGb3JIU0IoYWcuQ29sb3IpCmVuZAoKYW0uVmlzaWJsZT10cnVlCgphbS5TaXplPVVEaW0yLm5ldygwLGFoLDAsYWgpCmFrPWFoCgplbHNlCmlmIGFtIHRoZW4KYW0uVmlzaWJsZT10cnVlCmVuZAph",
"az0wCmVuZAoKYWcuVUlFbGVtZW50cy5Db250YWluZXIuVGl0bGVGcmFtZS5UaXRsZUZyYW1lLlNpemU9VURpbTIubmV3KDEsLWFrLDEsMCkKZW5kCgpmdW5jdGlvbiBhZy5EZXN0cm95KGFFKQphQzpEZXN0cm95KCkKZW5kCgoKZnVuY3Rpb24gYWcuTG9jayhhRSkK",
"YWo9ZmFsc2UKYXMuQWN0aXZlPXRydWUKYXMuVmlzaWJsZT10cnVlCmVuZAoKZnVuY3Rpb24gYWcuVW5sb2NrKGFFKQphaj10cnVlCmFzLkFjdGl2ZT1mYWxzZQphcy5WaXNpYmxlPWZhbHNlCmVuZAoKZnVuY3Rpb24gYWcuSGlnaGxpZ2h0KGFFKQpsb2NhbCBhRj1h",
"YigiVUlHcmFkaWVudCIsewpDb2xvcj1Db2xvclNlcXVlbmNlLm5ld3sKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLENvbG9yMy5uZXcoMSwxLDEpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsQ29sb3IzLm5ldygxLDEsMSkpLApDb2xvclNlcXVl",
"bmNlS2V5cG9pbnQubmV3KDEsQ29sb3IzLm5ldygxLDEsMSkpCn0sClRyYW5zcGFyZW5jeT1OdW1iZXJTZXF1ZW5jZS5uZXd7Ck51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAsMSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMSwwLjkpLApOdW1iZXJT",
"ZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsMC4zKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC45LDAuOSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDEsMSkKfSwKUm90YXRpb249MCwKT2Zmc2V0PVZlY3RvcjIubmV3KC0xLDApLApQYXJlbnQ9YXUK",
"fSkKCmxvY2FsIGI9YWIoIlVJR3JhZGllbnQiLHsKQ29sb3I9Q29sb3JTZXF1ZW5jZS5uZXd7CkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMCxDb2xvcjMubmV3KDEsMSwxKSksCkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LENvbG9yMy5uZXcoMSwxLDEp",
"KSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygxLENvbG9yMy5uZXcoMSwxLDEpKQp9LApUcmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLDEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjE1",
"LDAuOCksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSwwLjEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjg1LDAuOCksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDEsMSkKfSwKUm90YXRpb249MCwKT2Zmc2V0PVZlY3RvcjIubmV3KC0x",
"LDApLApQYXJlbnQ9YXcKfSkKCmF1LkltYWdlVHJhbnNwYXJlbmN5PTAuNjUKYXcuSW1hZ2VUcmFuc3BhcmVuY3k9MC44OAoKYWQoYUYsMC43NSx7Ck9mZnNldD1WZWN0b3IyLm5ldygxLDApCn0pOlBsYXkoKQoKYWQoYiwwLjc1LHsKT2Zmc2V0PVZlY3RvcjIubmV3",
"KDEsMCkKfSk6UGxheSgpCgoKdGFzay5zcGF3bihmdW5jdGlvbigpCnRhc2sud2FpdCguNzUpCmF1LkltYWdlVHJhbnNwYXJlbmN5PTEKYXcuSW1hZ2VUcmFuc3BhcmVuY3k9MQphRjpEZXN0cm95KCkKYjpEZXN0cm95KCkKZW5kKQplbmQKCgpmdW5jdGlvbiBhZy5V",
"cGRhdGVTaGFwZShhRSkKaWYgYWYuV2luZG93Lk5ld0VsZW1lbnRzIHRoZW4KbG9jYWwgYUYKaWYgYWYuUGFyZW50Q29uZmlnLlBhcmVudFR5cGU9PSJHcm91cCJ0aGVuCmFGPSJTcXVpcmNsZSIKZWxzZQphRj1nZXRFbGVtZW50UG9zaXRpb24oYUUuRWxlbWVudHMs",
"YWcuSW5kZXgpCmVuZAoKaWYgYUYgYW5kIGFDIHRoZW4KYUQ6U2V0VHlwZShhRikKYXQ6U2V0VHlwZShhRikKYXg6U2V0VHlwZShhRikKYXY6U2V0VHlwZShhRi4uIi1PdXRsaW5lIikKYUI6U2V0VHlwZShhRikKYXo6U2V0VHlwZShhRi4uIi1PdXRsaW5lIikKZW5k",
"CmVuZAplbmQKCgoKCgpyZXR1cm4gYWcKZW5kIGVuZCBmdW5jdGlvbiBhLkEoKQpsb2NhbCBhYT1hLmxvYWQnYicKbG9jYWwgYWI9YWEuTmV3Cgpsb2NhbCBhYz17fQoKbG9jYWwgYWQ9YS5sb2FkJ2onLk5ldwoKZnVuY3Rpb24gYWMuTmV3KGFlLGFmKQphZi5Ib3Zl",
"cj1mYWxzZQphZi5UZXh0T2Zmc2V0PTAKYWYuUGFyZW50Q29uZmlnPWFmCmFmLklzQnV0dG9ucz1hZi5CdXR0b25zIGFuZCNhZi5CdXR0b25zPjAgYW5kIHRydWUgb3IgZmFsc2UKCmxvY2FsIGFnPXsKX190eXBlPSJQYXJhZ3JhcGgiLApUaXRsZT1hZi5UaXRsZSBv",
"ciJQYXJhZ3JhcGgiLApEZXNjPWFmLkRlc2Mgb3IgbmlsLAoKTG9ja2VkPWFmLkxvY2tlZCBvciBmYWxzZSwKfQpsb2NhbCBhaD1hLmxvYWQneicoYWYpCgphZy5QYXJhZ3JhcGhGcmFtZT1haAppZiBhZi5CdXR0b25zIGFuZCNhZi5CdXR0b25zPjAgdGhlbgpsb2Nh",
"bCBhaT1hYigiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMzgpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkF1dG9tYXRpY1NpemU9IlkiLApQYXJlbnQ9YWguVUlFbGVtZW50cy5Db250YWluZXIKfSx7CmFiKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGlu",
"Zz1VRGltLm5ldygwLDEwKSwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLAp9KQp9KQoKCmZvciBhaixhayBpbiBuZXh0LGFmLkJ1dHRvbnMgZG8KbG9jYWwgYWw9YWQoYWsuVGl0bGUsYWsuSWNvbixhay5DYWxsYmFjaywiV2hpdGUiLGFpLG5pbCxuaWwsYWYuV2lu",
"ZG93Lk5ld0VsZW1lbnRzIGFuZCAxMiBvciAxMCkKYWwuU2l6ZT1VRGltMi5uZXcoMSwwLDAsMzgpCgplbmQKZW5kCgpyZXR1cm4gYWcuX190eXBlLGFnCgplbmQKCnJldHVybiBhYyBlbmQgZnVuY3Rpb24gYS5CKCkKbG9jYWwgYWE9YS5sb2FkJ2InbG9jYWwgYWI9",
"CmFhLk5ldwoKbG9jYWwgYWM9e30KCmZ1bmN0aW9uIGFjLk5ldyhhZCxhZSkKbG9jYWwgYWY9ewpfX3R5cGU9IkJ1dHRvbiIsClRpdGxlPWFlLlRpdGxlIG9yIkJ1dHRvbiIsCkRlc2M9YWUuRGVzYyBvciBuaWwsCkljb249YWUuSWNvbiBvciJtb3VzZS1wb2ludGVy",
"LWNsaWNrIiwKSWNvblRoZW1lZD1hZS5JY29uVGhlbWVkIG9yIGZhbHNlLApDb2xvcj1hZS5Db2xvciwKSnVzdGlmeT1hZS5KdXN0aWZ5IG9yIkJldHdlZW4iLApJY29uQWxpZ249YWUuSWNvbkFsaWduIG9yIlJpZ2h0IiwKTG9ja2VkPWFlLkxvY2tlZCBvciBmYWxz",
"ZSwKQ2FsbGJhY2s9YWUuQ2FsbGJhY2sgb3IgZnVuY3Rpb24oKWVuZCwKVUlFbGVtZW50cz17fQp9Cgpsb2NhbCBhZz10cnVlCgphZi5CdXR0b25GcmFtZT1hLmxvYWQneid7ClRpdGxlPWFmLlRpdGxlLApEZXNjPWFmLkRlc2MsClBhcmVudD1hZS5QYXJlbnQsCgoK",
"CgpXaW5kb3c9YWUuV2luZG93LApDb2xvcj1hZi5Db2xvciwKSnVzdGlmeT1hZi5KdXN0aWZ5LApUZXh0T2Zmc2V0PTIwLApIb3Zlcj10cnVlLApTY2FsYWJsZT10cnVlLApUYWI9YWUuVGFiLApJbmRleD1hZS5JbmRleCwKRWxlbWVudFRhYmxlPWFmLApQYXJlbnRD",
"b25maWc9YWUsCn0KCgoKCgoKCgoKCgoKCgphZi5VSUVsZW1lbnRzLkJ1dHRvbkljb249YWEuSW1hZ2UoCmFmLkljb24sCmFmLkljb24sCjAsCmFlLldpbmRvdy5Gb2xkZXIsCiJCdXR0b24iLApub3QgYWYuQ29sb3IgYW5kIHRydWUgb3IgbmlsLAphZi5JY29uVGhl",
"bWVkCikKCmFmLlVJRWxlbWVudHMuQnV0dG9uSWNvbi5TaXplPVVEaW0yLm5ldygwLDIwLDAsMjApCmFmLlVJRWxlbWVudHMuQnV0dG9uSWNvbi5QYXJlbnQ9YWYuSnVzdGlmeT09IkJldHdlZW4iYW5kIGFmLkJ1dHRvbkZyYW1lLlVJRWxlbWVudHMuTWFpbiBvciBh",
"Zi5CdXR0b25GcmFtZS5VSUVsZW1lbnRzLkNvbnRhaW5lci5UaXRsZUZyYW1lCmFmLlVJRWxlbWVudHMuQnV0dG9uSWNvbi5MYXlvdXRPcmRlcj1hZi5JY29uQWxpZ249PSJMZWZ0ImFuZC05OTk5OSBvciA5OTk5OQphZi5VSUVsZW1lbnRzLkJ1dHRvbkljb24uQW5j",
"aG9yUG9pbnQ9VmVjdG9yMi5uZXcoMSwwLjUpCmFmLlVJRWxlbWVudHMuQnV0dG9uSWNvbi5Qb3NpdGlvbj1VRGltMi5uZXcoMSwwLDAuNSwwKQoKYWYuQnV0dG9uRnJhbWU6Q29sb3JpemUoYWYuVUlFbGVtZW50cy5CdXR0b25JY29uLkltYWdlTGFiZWwsIkltYWdl",
"Q29sb3IzIikKCmZ1bmN0aW9uIGFmLkxvY2soYWgpCmFmLkxvY2tlZD10cnVlCmFnPWZhbHNlCnJldHVybiBhZi5CdXR0b25GcmFtZTpMb2NrKCkKZW5kCmZ1bmN0aW9uIGFmLlVubG9jayhhaCkKYWYuTG9ja2VkPWZhbHNlCmFnPXRydWUKcmV0dXJuIGFmLkJ1dHRv",
"bkZyYW1lOlVubG9jaygpCmVuZAoKaWYgYWYuTG9ja2VkIHRoZW4KYWY6TG9jaygpCmVuZAoKYWEuQWRkU2lnbmFsKGFmLkJ1dHRvbkZyYW1lLlVJRWxlbWVudHMuTWFpbi5Nb3VzZUJ1dHRvbjFDbGljayxmdW5jdGlvbigpCmlmIGFnIHRoZW4KdGFzay5zcGF3bihm",
"dW5jdGlvbigpCmFhLlNhZmVDYWxsYmFjayhhZi5DYWxsYmFjaykKZW5kKQplbmQKZW5kKQpyZXR1cm4gYWYuX190eXBlLGFmCmVuZAoKcmV0dXJuIGFjIGVuZCBmdW5jdGlvbiBhLkMoKQpsb2NhbCBhYT17fQoKbG9jYWwgYWI9YS5sb2FkJ2InCmxvY2FsIGFjPWFi",
"Lk5ldwpsb2NhbCBhZD1hYi5Ud2VlbgoKbG9jYWwgYWU9Z2FtZTpHZXRTZXJ2aWNlIlVzZXJJbnB1dFNlcnZpY2UiCgpmdW5jdGlvbiBhYS5OZXcoYWYsYWcsYWgsYWksYWosYWssYWwpCmxvY2FsIGFtPXt9Cgpsb2NhbCBhbj0xMgpsb2NhbCBhbwppZiBhZyBhbmQg",
"YWd+PSIidGhlbgphbz1hYygiSW1hZ2VMYWJlbCIsewpTaXplPVVEaW0yLm5ldygwLDEzLDAsMTMpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDAp",
"LApJbWFnZT1hYi5JY29uKGFnKVsxXSwKSW1hZ2VSZWN0T2Zmc2V0PWFiLkljb24oYWcpWzJdLkltYWdlUmVjdFBvc2l0aW9uLApJbWFnZVJlY3RTaXplPWFiLkljb24oYWcpWzJdLkltYWdlUmVjdFNpemUsCkltYWdlVHJhbnNwYXJlbmN5PTEsCkltYWdlQ29sb3Iz",
"PUNvbG9yMy5uZXcoMCwwLDApLAp9KQplbmQKCmxvY2FsIGFwPWFjKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygwLDIsMCwyNiksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUGFyZW50PWFpLAp9KQoKbG9jYWwgYXE9YWIuTmV3Um91bmRGcmFtZShhbiwiU3F1",
"aXJjbGUiLHsKSW1hZ2VUcmFuc3BhcmVuY3k9Ljg1LApUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJUZXh0Igp9LApQYXJlbnQ9YXAsClNpemU9VURpbTIubmV3KDAsYWsgYW5kKDUyKW9yKDQwLjgpLDAsMjQpLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygxLDAuNSks",
"ClBvc2l0aW9uPVVEaW0yLm5ldygwLDAsMC41LDApLAp9LHsKYWIuTmV3Um91bmRGcmFtZShhbiwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCk5hbWU9IkxheWVyIiwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iVG9nZ2xlIiwKfSwKSW1hZ2VU",
"cmFuc3BhcmVuY3k9MSwKfSksCmFiLk5ld1JvdW5kRnJhbWUoYW4sIlNxdWlyY2xlT3V0bGluZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKTmFtZT0iU3Ryb2tlIiwKSW1hZ2VDb2xvcjM9Q29sb3IzLm5ldygxLDEsMSksCkltYWdlVHJhbnNwYXJlbmN5PTEs",
"Cn0sewphYygiVUlHcmFkaWVudCIsewpSb3RhdGlvbj05MCwKVHJhbnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ld3sKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMCwwKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMSwxKSwKfQp9KQp9KSwKCgphYi5O",
"ZXdSb3VuZEZyYW1lKGFuLCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygwLGFrIGFuZCAzMCBvciAyMCwwLDIwKSwKUG9zaXRpb249VURpbTIubmV3KDAsMiwwLjUsMCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAsMC41KSwKSW1hZ2VUcmFuc3BhcmVuY3k9",
"MSwKTmFtZT0iRnJhbWUiLAp9LHsKYWIuTmV3Um91bmRGcmFtZShhbiwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlVHJhbnNwYXJlbmN5PTAsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlRvZ2dsZUJhciIsCn0sCkFuY2hvclBvaW50",
"PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApOYW1lPSJCYXIiCn0sewphYi5OZXdSb3VuZEZyYW1lKGFuLCJTcXVpcmNsZU91dGxpbmUyIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApJbWFnZUNvbG9yMz1D",
"b2xvcjMubmV3KDEsMSwxKSwKTmFtZT0iSGlnaGxpZ2h0IiwKSW1hZ2VUcmFuc3BhcmVuY3k9LjQ1LAp9LHsKYWMoIlVJR3JhZGllbnQiLHsKUm90YXRpb249NjAsCkNvbG9yPUNvbG9yU2VxdWVuY2UubmV3ewpDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMCxD",
"b2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDEuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLAp9",
"LApUcmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsMC4xKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LDEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsMC4xKSwKfQp9KSwK",
"fSksCmFvLAphYygiVUlTY2FsZSIsewpTY2FsZT0xLAp9KQp9KSwKfSkKfSkKCmxvY2FsIGFyCmxvY2FsIGFzCgpsb2NhbCBhdD1hayBhbmQgMzAgb3IgMjAKbG9jYWwgYXU9YXEuU2l6ZS5YLk9mZnNldAoKZnVuY3Rpb24gYW0uU2V0KGF2LGF3LGF4LGF5KQppZiBu",
"b3QgYXkgdGhlbgppZiBhdyB0aGVuCmFkKGFxLkZyYW1lLDAuMTUsewpQb3NpdGlvbj1VRGltMi5uZXcoMCxhdS1hdC0yLDAuNSwwKSwKfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmVsc2UKYWQoYXEuRnJh",
"bWUsMC4xNSx7ClBvc2l0aW9uPVVEaW0yLm5ldygwLDIsMC41LDApLAp9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKZW5kCmVuZAoKaWYgYXcgdGhlbgphZChhcS5MYXllciwwLjEsewpJbWFnZVRyYW5zcGFy",
"ZW5jeT0wLAp9KTpQbGF5KCkKCmlmIGFvIHRoZW4KYWQoYW8sMC4xLHsKSW1hZ2VUcmFuc3BhcmVuY3k9MCwKfSk6UGxheSgpCmVuZAplbHNlCmFkKGFxLkxheWVyLDAuMSx7CkltYWdlVHJhbnNwYXJlbmN5PTEsCn0pOlBsYXkoKQoKaWYgYW8gdGhlbgphZChhbyww",
"LjEsewpJbWFnZVRyYW5zcGFyZW5jeT0xLAp9KTpQbGF5KCkKZW5kCmVuZAoKYXg9YXh+PWZhbHNlCgp0YXNrLnNwYXduKGZ1bmN0aW9uKCkKaWYgYWogYW5kIGF4IHRoZW4KYWIuU2FmZUNhbGxiYWNrKGFqLGF3KQplbmQKZW5kKQplbmQKCgpmdW5jdGlvbiBhbS5B",
"bmltYXRlKGF2LGF3LGF4KQppZiBub3QgYWwuV2luZG93LklzVG9nZ2xlRHJhZ2dpbmcgdGhlbgphbC5XaW5kb3cuSXNUb2dnbGVEcmFnZ2luZz10cnVlCgpsb2NhbCBheT1hdy5Qb3NpdGlvbi5YCmxvY2FsIGF6PWF3LlBvc2l0aW9uLlkKbG9jYWwgYUE9YXEuRnJh",
"bWUuUG9zaXRpb24uWC5PZmZzZXQKbG9jYWwgYUI9ZmFsc2UKCmFkKGFxLkZyYW1lLkJhci5VSVNjYWxlLDAuMjgse1NjYWxlPTEuNX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQphZChhcS5GcmFtZS5CYXIs",
"MC4yOCx7SW1hZ2VUcmFuc3BhcmVuY3k9Ljg1fSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCgppZiBhciB0aGVuCmFyOkRpc2Nvbm5lY3QoKQplbmQKCmFyPWFlLklucHV0Q2hhbmdlZDpDb25uZWN0KGZ1bmN0",
"aW9uKGFDKQppZiBhbC5XaW5kb3cuSXNUb2dnbGVEcmFnZ2luZyBhbmQoYUMuVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlTW92ZW1lbnQgb3IgYUMuVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoKXRoZW4KaWYgYUIg",
"dGhlbgpyZXR1cm4KZW5kCgpsb2NhbCBhRD1tYXRoLmFicyhhQy5Qb3NpdGlvbi5YLWF5KQpsb2NhbCBhRT1tYXRoLmFicyhhQy5Qb3NpdGlvbi5ZLWF6KQoKaWYgYUU+YUQgYW5kIGFFPjEwIHRoZW4KYUI9dHJ1ZQphbC5XaW5kb3cuSXNUb2dnbGVEcmFnZ2luZz1m",
"YWxzZQoKaWYgYXIgdGhlbgphcjpEaXNjb25uZWN0KCkKYXI9bmlsCmVuZAppZiBhcyB0aGVuCmFzOkRpc2Nvbm5lY3QoKQphcz1uaWwKZW5kCgphZChhcS5GcmFtZSwwLjE1LHsKUG9zaXRpb249VURpbTIubmV3KDAsYUEsMC41LDApCn0sRW51bS5FYXNpbmdTdHls",
"ZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQoKYWQoYXEuRnJhbWUuQmFyLlVJU2NhbGUsMC4yMyx7U2NhbGU9MX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQphZChhcS5GcmFtZS5C",
"YXIsMC4yMyx7SW1hZ2VUcmFuc3BhcmVuY3k9MH0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQpyZXR1cm4KZW5kCgpsb2NhbCBhRj1hQy5Qb3NpdGlvbi5YLWF5CmxvY2FsIGI9bWF0aC5tYXgoMixtYXRoLm1p",
"bihhQSthRixhdS1hdC0yKSlsb2NhbCBkPQoKKGFxLkZyYW1lLlBvc2l0aW9uLlguT2Zmc2V0LTIpLyhhdS1hdC00KQoKYWQoYXEuRnJhbWUsMC4wNSx7ClBvc2l0aW9uPVVEaW0yLm5ldygwLGIsMC41LDApCn0sRW51bS5FYXNpbmdTdHlsZS5MaW5lYXIsRW51bS5F",
"YXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKCgoKCgplbmQKZW5kKQoKaWYgYXMgdGhlbgphczpEaXNjb25uZWN0KCkKZW5kCgphcz1hZS5JbnB1dEVuZGVkOkNvbm5lY3QoZnVuY3Rpb24oYUMpCmlmIGFsLldpbmRvdy5Jc1RvZ2dsZURyYWdnaW5nIGFuZChhQy5V",
"c2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuTW91c2VCdXR0b24xIG9yIGFDLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Ub3VjaCl0aGVuCmFsLldpbmRvdy5Jc1RvZ2dsZURyYWdnaW5nPWZhbHNlCgppZiBhciB0aGVuCmFyOkRpc2Nv",
"bm5lY3QoKQphcj1uaWwKZW5kCgppZiBhcyB0aGVuCmFzOkRpc2Nvbm5lY3QoKQphcz1uaWwKZW5kCgppZiBhQiB0aGVuCnJldHVybgplbmQKCmxvY2FsIGFEPWFxLkZyYW1lLlBvc2l0aW9uLlguT2Zmc2V0CmxvY2FsIGFFPW1hdGguYWJzKGFDLlBvc2l0aW9uLlgt",
"YXkpCgppZiBhRTwxMCB0aGVuCmxvY2FsIGFGPW5vdCBheC5WYWx1ZQpheDpTZXQoYUYsdHJ1ZSxmYWxzZSkKZWxzZQpsb2NhbCBhRj1hRCthdC8yCmxvY2FsIGI9YXUvMgpsb2NhbCBkPWFGPmIKYXg6U2V0KGQsdHJ1ZSxmYWxzZSkKZW5kCgphZChhcS5GcmFtZS5C",
"YXIuVUlTY2FsZSwwLjIzLHtTY2FsZT0xfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmFkKGFxLkZyYW1lLkJhciwwLjIzLHtJbWFnZVRyYW5zcGFyZW5jeT0wfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVu",
"dW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmVuZAplbmQpCmVuZAplbmQKCnJldHVybiBhcCxhbQplbmQKCnJldHVybiBhYSBlbmQgZnVuY3Rpb24gYS5EKCkKbG9jYWwgYWE9e30KCmxvY2FsIGFiPWEubG9hZCdiJwpsb2NhbCBhYz1hYi5OZXcKbG9jYWwg",
"YWQ9YWIuVHdlZW4KCgpmdW5jdGlvbiBhYS5OZXcoYWUsYWYsYWcsYWgsYWksYWopCmxvY2FsIGFrPXt9CgphZj1hZiBvciJzZnN5bWJvbHM6Y2hlY2ttYXJrIgoKbG9jYWwgYWw9OQoKbG9jYWwgYW09YWIuSW1hZ2UoCmFmLAphZiwKMCwKKGFqIGFuZCBhai5XaW5k",
"b3cuRm9sZGVyIG9yIlRlbXAiKSwKIkNoZWNrYm94IiwKdHJ1ZSwKZmFsc2UsCiJDaGVja2JveEljb24iCikKYW0uU2l6ZT1VRGltMi5uZXcoMSwtMjYrYWcsMSwtMjYrYWcpCmFtLkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpCmFtLlBvc2l0aW9uPVVE",
"aW0yLm5ldygwLjUsMCwwLjUsMCkKCgpsb2NhbCBhbj1hYi5OZXdSb3VuZEZyYW1lKGFsLCJTcXVpcmNsZSIsewpJbWFnZVRyYW5zcGFyZW5jeT0uODUsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlRleHQiCn0sClBhcmVudD1haCwKU2l6ZT1VRGltMi5uZXcoMCwy",
"NiwwLDI2KSwKfSx7CmFiLk5ld1JvdW5kRnJhbWUoYWwsIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApOYW1lPSJMYXllciIsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IkNoZWNrYm94IiwKfSwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKfSksCmFi",
"Lk5ld1JvdW5kRnJhbWUoYWwsIlNxdWlyY2xlT3V0bGluZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKTmFtZT0iU3Ryb2tlIiwKSW1hZ2VDb2xvcjM9Q29sb3IzLm5ldygxLDEsMSksCkltYWdlVHJhbnNwYXJlbmN5PTEsCn0sewphYygiVUlHcmFkaWVudCIs",
"ewpSb3RhdGlvbj05MCwKVHJhbnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ld3sKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMCwwKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMSwxKSwKfQp9KQp9KSwKCmFtLAp9KQoKZnVuY3Rpb24gYWsuU2V0KGFv",
"LGFwKQppZiBhcCB0aGVuCmFkKGFuLkxheWVyLDAuMDYsewpJbWFnZVRyYW5zcGFyZW5jeT0wLAp9KTpQbGF5KCkKCgoKYWQoYW0uSW1hZ2VMYWJlbCwwLjA2LHsKSW1hZ2VUcmFuc3BhcmVuY3k9MCwKfSk6UGxheSgpCmVsc2UKYWQoYW4uTGF5ZXIsMC4wNSx7Cklt",
"YWdlVHJhbnNwYXJlbmN5PTEsCn0pOlBsYXkoKQoKCgphZChhbS5JbWFnZUxhYmVsLDAuMDYsewpJbWFnZVRyYW5zcGFyZW5jeT0xLAp9KTpQbGF5KCkKZW5kCgp0YXNrLnNwYXduKGZ1bmN0aW9uKCkKaWYgYWkgdGhlbgphYi5TYWZlQ2FsbGJhY2soYWksYXApCmVu",
"ZAplbmQpCmVuZAoKcmV0dXJuIGFuLGFrCmVuZAoKCnJldHVybiBhYSBlbmQgZnVuY3Rpb24gYS5FKCkKbG9jYWwgYWE9YS5sb2FkJ2InbG9jYWwgYWI9CmFhLk5ldyBsb2NhbCBhYz0KYWEuVHdlZW4KCmxvY2FsIGFkPWEubG9hZCdDJy5OZXcKbG9jYWwgYWU9YS5s",
"b2FkJ0QnLk5ldwoKbG9jYWwgYWY9e30KCmZ1bmN0aW9uIGFmLk5ldyhhZyxhaCkKbG9jYWwgYWk9ewpfX3R5cGU9IlRvZ2dsZSIsClRpdGxlPWFoLlRpdGxlIG9yIlRvZ2dsZSIsCkRlc2M9YWguRGVzYyBvciBuaWwsCkxvY2tlZD1haC5Mb2NrZWQgb3IgZmFsc2Us",
"ClZhbHVlPWFoLlZhbHVlLApJY29uPWFoLkljb24gb3IgbmlsLApJY29uU2l6ZT1haC5JY29uU2l6ZSBvciAyMywKVHlwZT1haC5UeXBlIG9yIlRvZ2dsZSIsCkNhbGxiYWNrPWFoLkNhbGxiYWNrIG9yIGZ1bmN0aW9uKCllbmQsClVJRWxlbWVudHM9e30KfQphaS5U",
"b2dnbGVGcmFtZT1hLmxvYWQneid7ClRpdGxlPWFpLlRpdGxlLApEZXNjPWFpLkRlc2MsCgoKCgpXaW5kb3c9YWguV2luZG93LApQYXJlbnQ9YWguUGFyZW50LApUZXh0T2Zmc2V0PSg1MiksCkhvdmVyPWZhbHNlLApUYWI9YWguVGFiLApJbmRleD1haC5JbmRleCwK",
"RWxlbWVudFRhYmxlPWFpLApQYXJlbnRDb25maWc9YWgsCn0KCmxvY2FsIGFqPXRydWUKCmlmIGFpLlZhbHVlPT1uaWwgdGhlbgphaS5WYWx1ZT1mYWxzZQplbmQKCgoKZnVuY3Rpb24gYWkuTG9jayhhaykKYWkuTG9ja2VkPXRydWUKYWo9ZmFsc2UKcmV0dXJuIGFp",
"LlRvZ2dsZUZyYW1lOkxvY2soKQplbmQKZnVuY3Rpb24gYWkuVW5sb2NrKGFrKQphaS5Mb2NrZWQ9ZmFsc2UKYWo9dHJ1ZQpyZXR1cm4gYWkuVG9nZ2xlRnJhbWU6VW5sb2NrKCkKZW5kCgppZiBhaS5Mb2NrZWQgdGhlbgphaTpMb2NrKCkKZW5kCgpsb2NhbCBhaz1h",
"aS5WYWx1ZQoKbG9jYWwgYWwsYW0KaWYgYWkuVHlwZT09IlRvZ2dsZSJ0aGVuCmFsLGFtPWFkKGFrLGFpLkljb24sYWkuSWNvblNpemUsYWkuVG9nZ2xlRnJhbWUuVUlFbGVtZW50cy5NYWluLGFpLkNhbGxiYWNrLGFoLldpbmRvdy5OZXdFbGVtZW50cyxhaCkKZWxz",
"ZWlmIGFpLlR5cGU9PSJDaGVja2JveCJ0aGVuCmFsLGFtPWFlKGFrLGFpLkljb24sYWkuSWNvblNpemUsYWkuVG9nZ2xlRnJhbWUuVUlFbGVtZW50cy5NYWluLGFpLkNhbGxiYWNrLGFoKQplbHNlCmVycm9yKCJVbmtub3duIFRvZ2dsZSBUeXBlOiAiLi50b3N0cmlu",
"ZyhhaS5UeXBlKSkKZW5kCgphbC5BbmNob3JQb2ludD1WZWN0b3IyLm5ldygxLGFoLldpbmRvdy5OZXdFbGVtZW50cyBhbmQgMCBvciAwLjUpCmFsLlBvc2l0aW9uPVVEaW0yLm5ldygxLDAsYWguV2luZG93Lk5ld0VsZW1lbnRzIGFuZCAwIG9yIDAuNSwwKQoKZnVu",
"Y3Rpb24gYWkuU2V0KGFuLGFvLGFwLGFxKQppZiBhaiB0aGVuCmFtOlNldChhbyxhcCxhcSBvciBmYWxzZSkKYWs9YW8KYWkuVmFsdWU9YW8KZW5kCmVuZAoKYWk6U2V0KGFrLGZhbHNlLGFoLldpbmRvdy5OZXdFbGVtZW50cykKCgppZiBhaC5XaW5kb3cuTmV3RWxl",
"bWVudHMgYW5kIGFtLkFuaW1hdGUgdGhlbgphYS5BZGRTaWduYWwoYWkuVG9nZ2xlRnJhbWUuVUlFbGVtZW50cy5NYWluLklucHV0QmVnYW4sZnVuY3Rpb24oYW4pCmlmIG5vdCBhaC5XaW5kb3cuSXNUb2dnbGVEcmFnZ2luZyBhbmQgYW4uVXNlcklucHV0VHlwZT09",
"RW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlQnV0dG9uMSBvciBhbi5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuVG91Y2ggdGhlbgphbTpBbmltYXRlKGFuLGFpKQplbmQKZW5kKQoKCgoKCgplbHNlCmFhLkFkZFNpZ25hbChhaS5Ub2dnbGVGcmFtZS5V",
"SUVsZW1lbnRzLk1haW4uTW91c2VCdXR0b24xQ2xpY2ssZnVuY3Rpb24oKQphaTpTZXQobm90IGFpLlZhbHVlLG5pbCxhaC5XaW5kb3cuTmV3RWxlbWVudHMpCmVuZCkKZW5kCgpyZXR1cm4gYWkuX190eXBlLGFpCmVuZAoKcmV0dXJuIGFmIGVuZCBmdW5jdGlvbiBh",
"LkYoKQpsb2NhbCBhYT1jbG9uZXJlZihnYW1lOkdldFNlcnZpY2UiVXNlcklucHV0U2VydmljZSIpCmxvY2FsIGFjPWNsb25lcmVmKGdhbWU6R2V0U2VydmljZSJSdW5TZXJ2aWNlIikKCmxvY2FsIGFkPWEubG9hZCdiJwpsb2NhbCBhZT1hZC5OZXcKbG9jYWwgYWY9",
"YWQuVHdlZW4KCgoKbG9jYWwgYWc9e30KCmxvY2FsIGFoPWZhbHNlCgpmdW5jdGlvbiBhZy5OZXcoYWksYWopCmxvY2FsIGFrPXsKX190eXBlPSJTbGlkZXIiLApUaXRsZT1hai5UaXRsZSBvciBuaWwsCkRlc2M9YWouRGVzYyBvciBuaWwsCkxvY2tlZD1hai5Mb2Nr",
"ZWQgb3IgbmlsLApWYWx1ZT1hai5WYWx1ZSBvcnt9LApJY29ucz1hai5JY29ucyBvciBuaWwsCklzVG9vbHRpcD1hai5Jc1Rvb2x0aXAgb3IgZmFsc2UsCklzVGV4dGJveD1hai5Jc1RleHRib3gsClN0ZXA9YWouU3RlcCBvciAxLApDYWxsYmFjaz1hai5DYWxsYmFj",
"ayBvciBmdW5jdGlvbigpZW5kLApVSUVsZW1lbnRzPXt9LApJc0ZvY3VzaW5nPWZhbHNlLAoKV2lkdGg9YWouV2lkdGggb3IgMTMwLApUZXh0Qm94V2lkdGg9YWouV2luZG93Lk5ld0VsZW1lbnRzIGFuZCA0MCBvciAzMCwKVGh1bWJTaXplPTEzLApJY29uU2l6ZT0y",
"NiwKfQppZiBhay5JY29ucz09e310aGVuCmFrLkljb25zPXsKRnJvbT0ic2ZzeW1ib2xzOnN1bk1pbkZpbGwiLApUbz0ic2ZzeW1ib2xzOnN1bk1heEZpbGwiLAp9CmVuZAppZiBhay5Jc1RleHRib3g9PW5pbCBhbmQgYWsuVGl0bGU9PW5pbCB0aGVuIGFrLklzVGV4",
"dGJveD1mYWxzZSBlbHNlIGFrLklzVGV4dGJveD1hay5Jc1RleHRib3h+PWZhbHNlIGVuZAoKbG9jYWwgYWwKbG9jYWwgYW0KbG9jYWwgYW4KbG9jYWwgYW89YWsuVmFsdWUuRGVmYXVsdCBvciBhay5WYWx1ZS5NaW4gb3IgMAoKbG9jYWwgYXA9YW8KbG9jYWwgYXE9",
"KGFvLShhay5WYWx1ZS5NaW4gb3IgMCkpLygoYWsuVmFsdWUuTWF4IG9yIDEwMCktKGFrLlZhbHVlLk1pbiBvciAwKSkKCmxvY2FsIGFyPXRydWUKbG9jYWwgYXM9YWsuU3RlcCUxfj0wCgpsb2NhbCBmdW5jdGlvbiBGb3JtYXRWYWx1ZShhdCkKaWYgYXMgdGhlbgpy",
"ZXR1cm4gc3RyaW5nLmZvcm1hdCgiJS4yZiIsYXQpCmVsc2UKcmV0dXJuIHRvbnVtYmVyKG1hdGguZmxvb3IoYXQrMC41KSkKZW5kCmVuZAoKbG9jYWwgZnVuY3Rpb24gQ2FsY3VsYXRlVmFsdWUoYXQpCmlmIGFzIHRoZW4KcmV0dXJuIG1hdGguZmxvb3IoYXQvYWsu",
"U3RlcCswLjUpKmFrLlN0ZXAKZWxzZQpyZXR1cm4gbWF0aC5mbG9vcihhdC9hay5TdGVwKzAuNSkqYWsuU3RlcAplbmQKZW5kCgpsb2NhbCBhdCxhdQpsb2NhbCBhdj0zMgppZiBhay5JY29ucyB0aGVuCmlmIGFrLkljb25zLkZyb20gdGhlbgphdD1hZC5JbWFnZSgK",
"YWsuSWNvbnMuRnJvbSwKYWsuSWNvbnMuRnJvbSwKMCwKYWouV2luZG93LkZvbGRlciwKIlNsaWRlckljb25Gcm9tIiwKdHJ1ZSwKdHJ1ZSwKIlNsaWRlckljb25Gcm9tIgopCmF0LlNpemU9VURpbTIubmV3KDAsYWsuSWNvblNpemUsMCxhay5JY29uU2l6ZSkKYXY9",
"YXYrYWsuSWNvblNpemUtMgplbmQKaWYgYWsuSWNvbnMuVG8gdGhlbgphdT1hZC5JbWFnZSgKYWsuSWNvbnMuVG8sCmFrLkljb25zLlRvLAowLAphai5XaW5kb3cuRm9sZGVyLAoiU2xpZGVySWNvblRvIiwKdHJ1ZSwKdHJ1ZSwKIlNsaWRlckljb25UbyIKKQphdS5T",
"aXplPVVEaW0yLm5ldygwLGFrLkljb25TaXplLDAsYWsuSWNvblNpemUpCmF2PWF2K2FrLkljb25TaXplLTIKZW5kCmVuZAphay5TbGlkZXJGcmFtZT1hLmxvYWQneid7ClRpdGxlPWFrLlRpdGxlLApEZXNjPWFrLkRlc2MsClBhcmVudD1hai5QYXJlbnQsClRleHRP",
"ZmZzZXQ9YWsuV2lkdGgsCkhvdmVyPWZhbHNlLApUYWI9YWouVGFiLApJbmRleD1hai5JbmRleCwKV2luZG93PWFqLldpbmRvdywKRWxlbWVudFRhYmxlPWFrLApQYXJlbnRDb25maWc9YWosCn0KCgphay5VSUVsZW1lbnRzLlNsaWRlckljb249YWQuTmV3Um91bmRG",
"cmFtZSg5OSwiU3F1aXJjbGUiLHsKSW1hZ2VUcmFuc3BhcmVuY3k9Ljk1LApTaXplPVVEaW0yLm5ldygxLG5vdCBhay5Jc1RleHRib3ggYW5kLWF2IG9yKC1hay5UZXh0Qm94V2lkdGgtOCksMCw0KSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksClBv",
"c2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLjUsMCksCk5hbWU9IkZyYW1lIiwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iVGV4dCIsCn0sCn0sewphZC5OZXdSb3VuZEZyYW1lKDk5LCJTcXVpcmNsZSIsewpOYW1lPSJGcmFtZSIsClNpemU9VURpbTIubmV3KGFxLDAs",
"MSwwKSwKSW1hZ2VUcmFuc3BhcmVuY3k9LjEsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlNsaWRlciIsCn0sCn0sewphZC5OZXdSb3VuZEZyYW1lKDk5LCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygwLGFqLldpbmRvdy5OZXdFbGVtZW50cyBhbmQoYWsuVGh1",
"bWJTaXplKjIpb3IoYWsuVGh1bWJTaXplKzIpLDAsYWouV2luZG93Lk5ld0VsZW1lbnRzIGFuZChhay5UaHVtYlNpemUrNClvcihhay5UaHVtYlNpemUrMikpLApQb3NpdGlvbj1VRGltMi5uZXcoMSwwLDAuNSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41",
"LDAuNSksClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlNsaWRlclRodW1iIiwKfSwKTmFtZT0iVGh1bWIiLAp9LHsKYWQuTmV3Um91bmRGcmFtZSg5OSwiU3F1aXJjbGVPdXRsaW5lMiIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VDb2xvcjM9Q29sb3Iz",
"Lm5ldygxLDEsMSksCk5hbWU9IkhpZ2hsaWdodCIsCkltYWdlVHJhbnNwYXJlbmN5PS40NSwKfSx7CmFlKCJVSUdyYWRpZW50Iix7ClJvdGF0aW9uPTYwLApDb2xvcj1Db2xvclNlcXVlbmNlLm5ld3sKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsQ29sb3Iz",
"LmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKfSwKVHJh",
"bnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ld3sKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC4wLDAuMSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSwxKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMS4wLDAuMSksCn0KfSksCn0pLAp9",
"KQp9KQp9KQoKYWsuVUlFbGVtZW50cy5TbGlkZXJDb250YWluZXI9YWUoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KGFrLlRpdGxlPT1uaWwgYW5kIDEgb3IgMCxhay5UaXRsZT09bmlsIGFuZCAwIG9yIGFrLldpZHRoLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApQ",
"b3NpdGlvbj1VRGltMi5uZXcoMSxhay5Jc1RleHRib3ggYW5kKGFqLldpbmRvdy5OZXdFbGVtZW50cyBhbmQtMTYgb3IgMClvciAwLDAuNSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMSwwLjUpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBhcmVudD1h",
"ay5TbGlkZXJGcmFtZS5VSUVsZW1lbnRzLk1haW4sCn0sewphZSgiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCxhay5UaXRsZX49bmlsIGFuZCA4IG9yIDEyKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJD",
"ZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PWFrLkljb25zIGFuZChhay5JY29ucy5Gcm9tIGFuZChhay5JY29ucy5UbyBhbmQiQ2VudGVyIm9yIkxlZnQiKW9yIGFrLkljb25zLlRvIGFuZCJSaWdodCIpb3IiQ2VudGVyIiwKfSksCmF0LAphay5VSUVsZW1lbnRz",
"LlNsaWRlckljb24sCmF1LAphZSgiVGV4dEJveCIsewpTaXplPVVEaW0yLm5ldygwLGFrLlRleHRCb3hXaWR0aCwwLDApLApUZXh0WEFsaWdubWVudD0iTGVmdCIsClRleHQ9Rm9ybWF0VmFsdWUoYW8pLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiCn0sClRl",
"eHRUcmFuc3BhcmVuY3k9LjQsCkF1dG9tYXRpY1NpemU9IlkiLApUZXh0U2l6ZT0xNSwKRm9udEZhY2U9Rm9udC5uZXcoYWQuRm9udCxFbnVtLkZvbnRXZWlnaHQuTWVkaXVtKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApMYXlvdXRPcmRlcj0tMSwKVmlzaWJs",
"ZT1hay5Jc1RleHRib3gsCn0pCn0pCgpsb2NhbCBhdwppZiBhay5Jc1Rvb2x0aXAgdGhlbgphdz1hLmxvYWQneScuTmV3KGFvLGFrLlVJRWxlbWVudHMuU2xpZGVySWNvbi5GcmFtZS5UaHVtYix0cnVlLCJTZWNvbmRhcnkiLCJTbWFsbCIsZmFsc2UpCmF3LkNvbnRh",
"aW5lci5BbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMSkKYXcuQ29udGFpbmVyLlBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLC04KQplbmQKCmZ1bmN0aW9uIGFrLkxvY2soYXgpCmFrLkxvY2tlZD10cnVlCmFyPWZhbHNlCnJldHVybiBhay5TbGlkZXJGcmFt",
"ZTpMb2NrKCkKZW5kCmZ1bmN0aW9uIGFrLlVubG9jayhheCkKYWsuTG9ja2VkPWZhbHNlCmFyPXRydWUKcmV0dXJuIGFrLlNsaWRlckZyYW1lOlVubG9jaygpCmVuZAoKaWYgYWsuTG9ja2VkIHRoZW4KYWs6TG9jaygpCmVuZAoKCmxvY2FsIGF4PWFqLlRhYi5VSUVs",
"ZW1lbnRzLkNvbnRhaW5lckZyYW1lCgpmdW5jdGlvbiBhay5TZXQoYXksYXosYUEpCmlmIGFyIHRoZW4KaWYgbm90IGFrLklzRm9jdXNpbmcgYW5kIG5vdCBhaCBhbmQobm90IGFBIG9yKGFBLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1",
"dHRvbjEgb3IgYUEuVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoKSl0aGVuCmlmIGFBIHRoZW4KYWw9KGFBLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Ub3VjaCkKYXguU2Nyb2xsaW5nRW5hYmxlZD1mYWxzZQphaD10cnVl",
"Cgpsb2NhbCBhQj1hbCBhbmQgYUEuUG9zaXRpb24uWCBvciBhYTpHZXRNb3VzZUxvY2F0aW9uKCkuWApsb2NhbCBhQz1tYXRoLmNsYW1wKChhQi1hay5VSUVsZW1lbnRzLlNsaWRlckljb24uQWJzb2x1dGVQb3NpdGlvbi5YKS9hay5VSUVsZW1lbnRzLlNsaWRlcklj",
"b24uQWJzb2x1dGVTaXplLlgsMCwxKQphej1DYWxjdWxhdGVWYWx1ZShhay5WYWx1ZS5NaW4rYUMqKGFrLlZhbHVlLk1heC1hay5WYWx1ZS5NaW4pKQphej1tYXRoLmNsYW1wKGF6LGFrLlZhbHVlLk1pbiBvciAwLGFrLlZhbHVlLk1heCBvciAxMDApCgppZiBhen49",
"YXAgdGhlbgphZihhay5VSUVsZW1lbnRzLlNsaWRlckljb24uRnJhbWUsMC4wNSx7U2l6ZT1VRGltMi5uZXcoYUMsMCwxLDApfSk6UGxheSgpCmFrLlVJRWxlbWVudHMuU2xpZGVyQ29udGFpbmVyLlRleHRCb3guVGV4dD1Gb3JtYXRWYWx1ZShheikKaWYgYXcgdGhl",
"biBhdy5UaXRsZUZyYW1lLlRleHQ9Rm9ybWF0VmFsdWUoYXopZW5kCmFrLlZhbHVlLkRlZmF1bHQ9Rm9ybWF0VmFsdWUoYXopCmFwPWF6CmFkLlNhZmVDYWxsYmFjayhhay5DYWxsYmFjayxGb3JtYXRWYWx1ZShheikpCmVuZAoKYW09YWMuUmVuZGVyU3RlcHBlZDpD",
"b25uZWN0KGZ1bmN0aW9uKCkKbG9jYWwgYUQ9YWwgYW5kIGFBLlBvc2l0aW9uLlggb3IgYWE6R2V0TW91c2VMb2NhdGlvbigpLlgKbG9jYWwgYUU9bWF0aC5jbGFtcCgoYUQtYWsuVUlFbGVtZW50cy5TbGlkZXJJY29uLkFic29sdXRlUG9zaXRpb24uWCkvYWsuVUlF",
"bGVtZW50cy5TbGlkZXJJY29uLkFic29sdXRlU2l6ZS5YLDAsMSkKYXo9Q2FsY3VsYXRlVmFsdWUoYWsuVmFsdWUuTWluK2FFKihhay5WYWx1ZS5NYXgtYWsuVmFsdWUuTWluKSkKCmlmIGF6fj1hcCB0aGVuCmFmKGFrLlVJRWxlbWVudHMuU2xpZGVySWNvbi5GcmFt",
"ZSwwLjA1LHtTaXplPVVEaW0yLm5ldyhhRSwwLDEsMCl9KTpQbGF5KCkKYWsuVUlFbGVtZW50cy5TbGlkZXJDb250YWluZXIuVGV4dEJveC5UZXh0PUZvcm1hdFZhbHVlKGF6KQppZiBhdyB0aGVuIGF3LlRpdGxlRnJhbWUuVGV4dD1Gb3JtYXRWYWx1ZShheillbmQK",
"YWsuVmFsdWUuRGVmYXVsdD1Gb3JtYXRWYWx1ZShheikKYXA9YXoKYWQuU2FmZUNhbGxiYWNrKGFrLkNhbGxiYWNrLEZvcm1hdFZhbHVlKGF6KSkKZW5kCmVuZCkKCgphbj1hYS5JbnB1dEVuZGVkOkNvbm5lY3QoZnVuY3Rpb24oYUQpCmlmKGFELlVzZXJJbnB1dFR5",
"cGU9PUVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1dHRvbjEgb3IgYUQuVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoKWFuZCBhQT09YUQgdGhlbgphbTpEaXNjb25uZWN0KCkKYW46RGlzY29ubmVjdCgpCmFoPWZhbHNlCmF4LlNjcm9sbGlu",
"Z0VuYWJsZWQ9dHJ1ZQoKaWYgYWouV2luZG93Lk5ld0VsZW1lbnRzIHRoZW4KYWYoYWsuVUlFbGVtZW50cy5TbGlkZXJJY29uLkZyYW1lLlRodW1iLC4yLHtJbWFnZVRyYW5zcGFyZW5jeT0wLFNpemU9VURpbTIubmV3KDAsYWouV2luZG93Lk5ld0VsZW1lbnRzIGFu",
"ZChhay5UaHVtYlNpemUqMilvcihhay5UaHVtYlNpemUrMiksMCxhai5XaW5kb3cuTmV3RWxlbWVudHMgYW5kKGFrLlRodW1iU2l6ZSs0KW9yKGFrLlRodW1iU2l6ZSsyKSl9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5FYXNpbmdEaXJlY3Rpb24uSW5PdXQp",
"OlBsYXkoKQplbmQKaWYgYXcgdGhlbiBhdzpDbG9zZShmYWxzZSllbmQKZW5kCmVuZCkKZWxzZQphej1tYXRoLmNsYW1wKGF6LGFrLlZhbHVlLk1pbiBvciAwLGFrLlZhbHVlLk1heCBvciAxMDApCgpsb2NhbCBhQj1tYXRoLmNsYW1wKChhei0oYWsuVmFsdWUuTWlu",
"IG9yIDApKS8oKGFrLlZhbHVlLk1heCBvciAxMDApLShhay5WYWx1ZS5NaW4gb3IgMCkpLDAsMSkKYXo9Q2FsY3VsYXRlVmFsdWUoYWsuVmFsdWUuTWluK2FCKihhay5WYWx1ZS5NYXgtYWsuVmFsdWUuTWluKSkKCmlmIGF6fj1hcCB0aGVuCmFmKGFrLlVJRWxlbWVu",
"dHMuU2xpZGVySWNvbi5GcmFtZSwwLjA1LHtTaXplPVVEaW0yLm5ldyhhQiwwLDEsMCl9KTpQbGF5KCkKYWsuVUlFbGVtZW50cy5TbGlkZXJDb250YWluZXIuVGV4dEJveC5UZXh0PUZvcm1hdFZhbHVlKGF6KQppZiBhdyB0aGVuIGF3LlRpdGxlRnJhbWUuVGV4dD1G",
"b3JtYXRWYWx1ZShheillbmQKYWsuVmFsdWUuRGVmYXVsdD1Gb3JtYXRWYWx1ZShheikKYXA9YXoKYWQuU2FmZUNhbGxiYWNrKGFrLkNhbGxiYWNrLEZvcm1hdFZhbHVlKGF6KSkKZW5kCmVuZAplbmQKZW5kCmVuZAoKZnVuY3Rpb24gYWsuU2V0TWF4KGF5LGF6KQph",
"ay5WYWx1ZS5NYXg9YXoKCmxvY2FsIGFBPXRvbnVtYmVyKGFrLlZhbHVlLkRlZmF1bHQpb3IgYXAKaWYgYUE+YXogdGhlbgphazpTZXQoYXopCmVsc2UKbG9jYWwgYUI9bWF0aC5jbGFtcCgoYUEtKGFrLlZhbHVlLk1pbiBvciAwKSkvKGF6LShhay5WYWx1ZS5NaW4g",
"b3IgMCkpLDAsMSkKYWYoYWsuVUlFbGVtZW50cy5TbGlkZXJJY29uLkZyYW1lLDAuMSx7U2l6ZT1VRGltMi5uZXcoYUIsMCwxLDApfSk6UGxheSgpCmVuZAplbmQKCmZ1bmN0aW9uIGFrLlNldE1pbihheSxheikKYWsuVmFsdWUuTWluPWF6Cgpsb2NhbCBhQT10b251",
"bWJlcihhay5WYWx1ZS5EZWZhdWx0KW9yIGFwCmlmIGFBPGF6IHRoZW4KYWs6U2V0KGF6KQplbHNlCmxvY2FsIGFCPW1hdGguY2xhbXAoKGFBLWF6KS8oKGFrLlZhbHVlLk1heCBvciAxMDApLWF6KSwwLDEpCmFmKGFrLlVJRWxlbWVudHMuU2xpZGVySWNvbi5GcmFt",
"ZSwwLjEse1NpemU9VURpbTIubmV3KGFCLDAsMSwwKX0pOlBsYXkoKQplbmQKZW5kCgphZC5BZGRTaWduYWwoYWsuVUlFbGVtZW50cy5TbGlkZXJDb250YWluZXIuVGV4dEJveC5Gb2N1c0xvc3QsZnVuY3Rpb24oYXkpCmlmIGF5IHRoZW4KbG9jYWwgYXo9dG9udW1i",
"ZXIoYWsuVUlFbGVtZW50cy5TbGlkZXJDb250YWluZXIuVGV4dEJveC5UZXh0KQppZiBheiB0aGVuCmFrOlNldChheikKZWxzZQphay5VSUVsZW1lbnRzLlNsaWRlckNvbnRhaW5lci5UZXh0Qm94LlRleHQ9Rm9ybWF0VmFsdWUoYXApCmlmIGF3IHRoZW4gYXcuVGl0",
"bGVGcmFtZS5UZXh0PUZvcm1hdFZhbHVlKGFwKWVuZAplbmQKZW5kCmVuZCkKCmFkLkFkZFNpZ25hbChhay5VSUVsZW1lbnRzLlNsaWRlckNvbnRhaW5lci5JbnB1dEJlZ2FuLGZ1bmN0aW9uKGF5KQppZiBhay5Mb2NrZWQgb3IgYWggdGhlbgpyZXR1cm4KZW5kCgph",
"azpTZXQoYW8sYXkpCgppZiBheS5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuTW91c2VCdXR0b24xIG9yIGF5LlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Ub3VjaCB0aGVuCgppZiBhai5XaW5kb3cuTmV3RWxlbWVudHMgdGhlbgph",
"Zihhay5VSUVsZW1lbnRzLlNsaWRlckljb24uRnJhbWUuVGh1bWIsLjI0LHtJbWFnZVRyYW5zcGFyZW5jeT0uODUsU2l6ZT1VRGltMi5uZXcoMCwoYWouV2luZG93Lk5ld0VsZW1lbnRzIGFuZChhay5UaHVtYlNpemUqMilvcihhay5UaHVtYlNpemUpKSs4LDAsYWsu",
"VGh1bWJTaXplKzgpfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmVuZAppZiBhdyB0aGVuIGF3Ok9wZW4oKWVuZApwcmludCJwaXNrYWEiCmVuZAplbmQpCgpyZXR1cm4gYWsuX190eXBlLGFrCmVuZAoKcmV0",
"dXJuIGFnIGVuZCBmdW5jdGlvbiBhLkcoKQpsb2NhbCBhYT0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWEpcmV0dXJuIGFhIGVuZCkKCmxvY2FsIGFjPWFhKGdhbWU6R2V0U2VydmljZSJVc2VySW5wdXRTZXJ2aWNlIikKCmxvY2FsIGFk",
"PWEubG9hZCdiJwpsb2NhbCBhZT1hZC5OZXcgbG9jYWwgYWY9CmFkLlR3ZWVuCgpsb2NhbCBhZz17ClVJQ29ybmVyPTYsClVJUGFkZGluZz04LAp9Cgpsb2NhbCBhaD1hLmxvYWQndCcuTmV3CgpmdW5jdGlvbiBhZy5OZXcoYWksYWopCmxvY2FsIGFrPXsKX190eXBl",
"PSJLZXliaW5kIiwKVGl0bGU9YWouVGl0bGUgb3IiS2V5YmluZCIsCkRlc2M9YWouRGVzYyBvciBuaWwsCkxvY2tlZD1hai5Mb2NrZWQgb3IgZmFsc2UsClZhbHVlPWFqLlZhbHVlIG9yIkYiLApDYWxsYmFjaz1hai5DYWxsYmFjayBvciBmdW5jdGlvbigpZW5kLApD",
"YW5DaGFuZ2U9YWouQ2FuQ2hhbmdlIG9yIHRydWUsClBpY2tpbmc9ZmFsc2UsClVJRWxlbWVudHM9e30sCn0KCmxvY2FsIGFsPXRydWUKCmFrLktleWJpbmRGcmFtZT1hLmxvYWQneid7ClRpdGxlPWFrLlRpdGxlLApEZXNjPWFrLkRlc2MsClBhcmVudD1hai5QYXJl",
"bnQsClRleHRPZmZzZXQ9ODUsCkhvdmVyPWFrLkNhbkNoYW5nZSwKVGFiPWFqLlRhYiwKSW5kZXg9YWouSW5kZXgsCldpbmRvdz1hai5XaW5kb3csCkVsZW1lbnRUYWJsZT1haywKUGFyZW50Q29uZmlnPWFqLAp9Cgphay5VSUVsZW1lbnRzLktleWJpbmQ9YWgoYWsu",
"VmFsdWUsbmlsLGFrLktleWJpbmRGcmFtZS5VSUVsZW1lbnRzLk1haW4pCgphay5VSUVsZW1lbnRzLktleWJpbmQuU2l6ZT1VRGltMi5uZXcoCjAsMjQKK2FrLlVJRWxlbWVudHMuS2V5YmluZC5GcmFtZS5GcmFtZS5UZXh0TGFiZWwuVGV4dEJvdW5kcy5YLAowLAo0",
"MgopCmFrLlVJRWxlbWVudHMuS2V5YmluZC5BbmNob3JQb2ludD1WZWN0b3IyLm5ldygxLDAuNSkKYWsuVUlFbGVtZW50cy5LZXliaW5kLlBvc2l0aW9uPVVEaW0yLm5ldygxLDAsMC41LDApCgphZSgiVUlTY2FsZSIsewpQYXJlbnQ9YWsuVUlFbGVtZW50cy5LZXli",
"aW5kLApTY2FsZT0uODUsCn0pCgphZC5BZGRTaWduYWwoYWsuVUlFbGVtZW50cy5LZXliaW5kLkZyYW1lLkZyYW1lLlRleHRMYWJlbDpHZXRQcm9wZXJ0eUNoYW5nZWRTaWduYWwiVGV4dEJvdW5kcyIsZnVuY3Rpb24oKQphay5VSUVsZW1lbnRzLktleWJpbmQuU2l6",
"ZT1VRGltMi5uZXcoCjAsMjQKK2FrLlVJRWxlbWVudHMuS2V5YmluZC5GcmFtZS5GcmFtZS5UZXh0TGFiZWwuVGV4dEJvdW5kcy5YLAowLAo0MgopCmVuZCkKCmZ1bmN0aW9uIGFrLkxvY2soYW0pCmFrLkxvY2tlZD10cnVlCmFsPWZhbHNlCnJldHVybiBhay5LZXli",
"aW5kRnJhbWU6TG9jaygpCmVuZApmdW5jdGlvbiBhay5VbmxvY2soYW0pCmFrLkxvY2tlZD1mYWxzZQphbD10cnVlCnJldHVybiBhay5LZXliaW5kRnJhbWU6VW5sb2NrKCkKZW5kCgpmdW5jdGlvbiBhay5TZXQoYW0sYW4pCmFrLlZhbHVlPWFuCmFrLlVJRWxlbWVu",
"dHMuS2V5YmluZC5GcmFtZS5GcmFtZS5UZXh0TGFiZWwuVGV4dD1hbgplbmQKCmlmIGFrLkxvY2tlZCB0aGVuCmFrOkxvY2soKQplbmQKCmFkLkFkZFNpZ25hbChhay5LZXliaW5kRnJhbWUuVUlFbGVtZW50cy5NYWluLk1vdXNlQnV0dG9uMUNsaWNrLGZ1bmN0aW9u",
"KCkKaWYgYWwgdGhlbgppZiBhay5DYW5DaGFuZ2UgdGhlbgphay5QaWNraW5nPXRydWUKYWsuVUlFbGVtZW50cy5LZXliaW5kLkZyYW1lLkZyYW1lLlRleHRMYWJlbC5UZXh0PSIuLi4iCgp0YXNrLndhaXQoMC4yKQoKbG9jYWwgYW0KYW09YWMuSW5wdXRCZWdhbjpD",
"b25uZWN0KGZ1bmN0aW9uKGFuKQpsb2NhbCBhbwoKaWYgYW4uVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLktleWJvYXJkIHRoZW4KYW89YW4uS2V5Q29kZS5OYW1lCmVsc2VpZiBhbi5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuTW91",
"c2VCdXR0b24xIHRoZW4KYW89Ik1vdXNlTGVmdCIKZWxzZWlmIGFuLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1dHRvbjIgdGhlbgphbz0iTW91c2VSaWdodCIKZW5kCgpsb2NhbCBhcAphcD1hYy5JbnB1dEVuZGVkOkNvbm5lY3QoZnVu",
"Y3Rpb24oYXEpCmlmIGFxLktleUNvZGUuTmFtZT09YW8gb3IgYW89PSJNb3VzZUxlZnQiYW5kIGFxLlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1dHRvbjEgb3IgYW89PSJNb3VzZVJpZ2h0ImFuZCBhcS5Vc2VySW5wdXRUeXBlPT1FbnVt",
"LlVzZXJJbnB1dFR5cGUuTW91c2VCdXR0b24yIHRoZW4KYWsuUGlja2luZz1mYWxzZQoKYWsuVUlFbGVtZW50cy5LZXliaW5kLkZyYW1lLkZyYW1lLlRleHRMYWJlbC5UZXh0PWFvCmFrLlZhbHVlPWFvCgphbTpEaXNjb25uZWN0KCkKYXA6RGlzY29ubmVjdCgpCmVu",
"ZAplbmQpCmVuZCkKZW5kCmVuZAplbmQpCgphZC5BZGRTaWduYWwoYWMuSW5wdXRCZWdhbixmdW5jdGlvbihhbSxhbikKaWYgYWM6R2V0Rm9jdXNlZFRleHRCb3goKXRoZW4KcmV0dXJuCmVuZAoKaWYgbm90IGFsIHRoZW4KcmV0dXJuCmVuZAoKaWYgYW0uVXNlcklu",
"cHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLktleWJvYXJkIHRoZW4KaWYgYW0uS2V5Q29kZS5OYW1lPT1hay5WYWx1ZSB0aGVuCmFkLlNhZmVDYWxsYmFjayhhay5DYWxsYmFjayxhbS5LZXlDb2RlLk5hbWUpCmVuZAplbHNlaWYgYW0uVXNlcklucHV0VHlwZT09",
"RW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlQnV0dG9uMSBhbmQgYWsuVmFsdWU9PSJNb3VzZUxlZnQidGhlbgphZC5TYWZlQ2FsbGJhY2soYWsuQ2FsbGJhY2ssIk1vdXNlTGVmdCIpCmVsc2VpZiBhbS5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuTW91",
"c2VCdXR0b24yIGFuZCBhay5WYWx1ZT09Ik1vdXNlUmlnaHQidGhlbgphZC5TYWZlQ2FsbGJhY2soYWsuQ2FsbGJhY2ssIk1vdXNlUmlnaHQiKQplbmQKZW5kKQoKcmV0dXJuIGFrLl9fdHlwZSxhawplbmQKCnJldHVybiBhZyBlbmQgZnVuY3Rpb24gYS5IKCkKbG9j",
"YWwgYWE9YS5sb2FkJ2InCmxvY2FsIGFjPWFhLk5ldyBsb2NhbCBhZD0KYWEuVHdlZW4KCmxvY2FsIGFlPXsKVUlDb3JuZXI9OCwKVUlQYWRkaW5nPTgsCn1sb2NhbCBhZj1hLmxvYWQnaicKCgouTmV3CmxvY2FsIGFnPWEubG9hZCdrJy5OZXcKCmZ1bmN0aW9uIGFl",
"Lk5ldyhhaCxhaSkKbG9jYWwgYWo9ewpfX3R5cGU9IklucHV0IiwKVGl0bGU9YWkuVGl0bGUgb3IiSW5wdXQiLApEZXNjPWFpLkRlc2Mgb3IgbmlsLApUeXBlPWFpLlR5cGUgb3IiSW5wdXQiLApMb2NrZWQ9YWkuTG9ja2VkIG9yIGZhbHNlLApJbnB1dEljb249YWku",
"SW5wdXRJY29uIG9yIGZhbHNlLApQbGFjZWhvbGRlcj1haS5QbGFjZWhvbGRlciBvciJFbnRlciBUZXh0Li4uIiwKVmFsdWU9YWkuVmFsdWUgb3IiIiwKQ2FsbGJhY2s9YWkuQ2FsbGJhY2sgb3IgZnVuY3Rpb24oKWVuZCwKQ2xlYXJUZXh0T25Gb2N1cz1haS5DbGVh",
"clRleHRPbkZvY3VzIG9yIGZhbHNlLApVSUVsZW1lbnRzPXt9LAoKV2lkdGg9MTUwLAp9Cgpsb2NhbCBhaz10cnVlCgphai5JbnB1dEZyYW1lPWEubG9hZCd6J3sKVGl0bGU9YWouVGl0bGUsCkRlc2M9YWouRGVzYywKUGFyZW50PWFpLlBhcmVudCwKVGV4dE9mZnNl",
"dD1hai5XaWR0aCwKSG92ZXI9ZmFsc2UsClRhYj1haS5UYWIsCkluZGV4PWFpLkluZGV4LApXaW5kb3c9YWkuV2luZG93LApFbGVtZW50VGFibGU9YWosClBhcmVudENvbmZpZz1haSwKfQoKbG9jYWwgYWw9YWcoCmFqLlBsYWNlaG9sZGVyLAphai5JbnB1dEljb24s",
"CmFqLlR5cGU9PSJUZXh0YXJlYSJhbmQgYWouSW5wdXRGcmFtZS5VSUVsZW1lbnRzLkNvbnRhaW5lciBvciBhai5JbnB1dEZyYW1lLlVJRWxlbWVudHMuTWFpbiwKYWouVHlwZSwKZnVuY3Rpb24oYWwpCmFqOlNldChhbCx0cnVlKQplbmQsCm5pbCwKYWkuV2luZG93",
"Lk5ld0VsZW1lbnRzIGFuZCAxMiBvciAxMCwKYWouQ2xlYXJUZXh0T25Gb2N1cwopCgppZiBhai5UeXBlPT0iSW5wdXQidGhlbgphbC5TaXplPVVEaW0yLm5ldygwLGFqLldpZHRoLDAsMzYpCmFsLlBvc2l0aW9uPVVEaW0yLm5ldygxLDAsYWkuV2luZG93Lk5ld0Vs",
"ZW1lbnRzIGFuZCAwIG9yIDAuNSwwKQphbC5BbmNob3JQb2ludD1WZWN0b3IyLm5ldygxLGFpLldpbmRvdy5OZXdFbGVtZW50cyBhbmQgMCBvciAwLjUpCmVsc2UKYWwuU2l6ZT1VRGltMi5uZXcoMSwwLDAsMTQ4KQplbmQKCmFjKCJVSVNjYWxlIix7ClBhcmVudD1h",
"bCwKU2NhbGU9MSwKfSkKCmZ1bmN0aW9uIGFqLkxvY2soYW0pCmFqLkxvY2tlZD10cnVlCmFrPWZhbHNlCnJldHVybiBhai5JbnB1dEZyYW1lOkxvY2soKQplbmQKZnVuY3Rpb24gYWouVW5sb2NrKGFtKQphai5Mb2NrZWQ9ZmFsc2UKYWs9dHJ1ZQpyZXR1cm4gYWou",
"SW5wdXRGcmFtZTpVbmxvY2soKQplbmQKCgpmdW5jdGlvbiBhai5TZXQoYW0sYW4sYW8pCmlmIGFrIHRoZW4KYWouVmFsdWU9YW4KYWEuU2FmZUNhbGxiYWNrKGFqLkNhbGxiYWNrLGFuKQoKaWYgbm90IGFvIHRoZW4KYWwuRnJhbWUuRnJhbWUuVGV4dEJveC5UZXh0",
"PWFuCmVuZAplbmQKZW5kCgpmdW5jdGlvbiBhai5TZXRQbGFjZWhvbGRlcihhbSxhbikKYWwuRnJhbWUuRnJhbWUuVGV4dEJveC5QbGFjZWhvbGRlclRleHQ9YW4KYWouUGxhY2Vob2xkZXI9YW4KZW5kCgphajpTZXQoYWouVmFsdWUpCgppZiBhai5Mb2NrZWQgdGhl",
"bgphajpMb2NrKCkKZW5kCgpyZXR1cm4gYWouX190eXBlLGFqCmVuZAoKcmV0dXJuIGFlIGVuZCBmdW5jdGlvbiBhLkkoKQpsb2NhbCBhYT1hLmxvYWQnYicKbG9jYWwgYWM9YWEuTmV3Cgpsb2NhbCBhZT17fQoKZnVuY3Rpb24gYWUuTmV3KGFmLGFnKQpsb2NhbCBh",
"aD1hYygiRnJhbWUiLHsKU2l6ZT1hZy5QYXJlbnRUeXBlfj0iR3JvdXAiYW5kIFVEaW0yLm5ldygxLDAsMCwxKW9yIFVEaW0yLm5ldygwLDEsMSwwKSwKUG9zaXRpb249VURpbTIubmV3KDAuNSwwLDAuNSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAu",
"NSksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9LjksClRoZW1lVGFnPXsKQmFja2dyb3VuZENvbG9yMz0iVGV4dCIKfQp9KQpsb2NhbCBhaT1hYygiRnJhbWUiLHsKUGFyZW50PWFnLlBhcmVudCwKU2l6ZT1hZy5QYXJlbnRUeXBlfj0iR3JvdXAiYW5kIFVEaW0yLm5l",
"dygxLC03LDAsNylvciBVRGltMi5uZXcoMCw3LDEsLTcpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewphaAp9KQoKcmV0dXJuIkRpdmlkZXIiLHtfX3R5cGU9IkRpdmlkZXIiLEVsZW1lbnRGcmFtZT1haX0KZW5kCgpyZXR1cm4gYWUgZW5kIGZ1bmN0aW9u",
"IGEuSigpCmxvY2FsIGFhPXt9Cgpsb2NhbCBhYz0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWMpcmV0dXJuIGFjIGVuZCkKCmxvY2FsIGFlPWFjKGdhbWU6R2V0U2VydmljZSJVc2VySW5wdXRTZXJ2aWNlIikKbG9jYWwgYWY9YWMoZ2Ft",
"ZTpHZXRTZXJ2aWNlIlBsYXllcnMiKS5Mb2NhbFBsYXllcjpHZXRNb3VzZSgpCmxvY2FsIGFnPWFjKGdhbWU6R2V0U2VydmljZSJXb3Jrc3BhY2UiKS5DdXJyZW50Q2FtZXJhCgpsb2NhbCBhaD13b3Jrc3BhY2UuQ3VycmVudENhbWVyYQoKbG9jYWwgYWk9YS5sb2Fk",
"J2snLk5ldwoKbG9jYWwgYWo9YS5sb2FkJ2InCmxvY2FsIGFrPWFqLk5ldwpsb2NhbCBhbD1hai5Ud2VlbgoKZnVuY3Rpb24gYWEuTmV3KGFtLGFuLGFvLGFwLGFxKQpsb2NhbCBhcj17fQoKaWYgbm90IGFuLkNhbGxiYWNrIHRoZW4KYXE9Ik1lbnUiCmVuZAoKYW4u",
"VUlFbGVtZW50cy5VSUxpc3RMYXlvdXQ9YWsoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsYW8uTWVudVBhZGRpbmcvMS41KSwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLApIb3Jpem9udGFsQWxpZ25tZW50PSJDZW50ZXIiLAp9KQoKYW4uVUlF",
"bGVtZW50cy5NZW51PWFqLk5ld1JvdW5kRnJhbWUoYW8uTWVudUNvcm5lciwiU3F1aXJjbGUiLHsKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iQmFja2dyb3VuZCIsCn0sCkltYWdlVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIubmV3KDEsMCwxLDApLApBbmNob3JQ",
"b2ludD1WZWN0b3IyLm5ldygxLDApLApQb3NpdGlvbj1VRGltMi5uZXcoMSwwLDAsMCksCn0sewphaygiVUlQYWRkaW5nIix7ClBhZGRpbmdUb3A9VURpbS5uZXcoMCxhby5NZW51UGFkZGluZyksClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYW8uTWVudVBhZGRpbmcp",
"LApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCxhby5NZW51UGFkZGluZyksClBhZGRpbmdCb3R0b209VURpbS5uZXcoMCxhby5NZW51UGFkZGluZyksCn0pLAphaygiVUlMaXN0TGF5b3V0Iix7CkZpbGxEaXJlY3Rpb249IlZlcnRpY2FsIiwKUGFkZGluZz1VRGltLm5l",
"dygwLGFvLk1lbnVQYWRkaW5nKQp9KSwKYWsoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwwLDEsYW4uU2VhcmNoQmFyRW5hYmxlZCBhbmQtYW8uTWVudVBhZGRpbmctYW8uU2VhcmNoQmFySGVpZ2h0KSwKCkNsaXBz",
"RGVzY2VuZGFudHM9dHJ1ZSwKTGF5b3V0T3JkZXI9OTk5LAp9LHsKYWsoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygwLGFvLk1lbnVDb3JuZXItYW8uTWVudVBhZGRpbmcpLAp9KSwKYWsoIlNjcm9sbGluZ0ZyYW1lIix7ClNpemU9VURpbTIubmV3",
"KDEsMCwxLDApLApTY3JvbGxCYXJUaGlja25lc3M9MCwKU2Nyb2xsaW5nRGlyZWN0aW9uPSJZIiwKQXV0b21hdGljQ2FudmFzU2l6ZT0iWSIsCkNhbnZhc1NpemU9VURpbTIubmV3KDAsMCwwLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNjcm9sbEJhcklt",
"YWdlVHJhbnNwYXJlbmN5PTEsCn0sewphbi5VSUVsZW1lbnRzLlVJTGlzdExheW91dCwKfSkKfSkKfSkKCmFuLlVJRWxlbWVudHMuTWVudUNhbnZhcz1haygiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMCxhbi5NZW51V2lkdGgsMCwzMDApLApCYWNrZ3JvdW5kVHJh",
"bnNwYXJlbmN5PTEsClBvc2l0aW9uPVVEaW0yLm5ldygtMTAsMCwtMTAsMCksClZpc2libGU9ZmFsc2UsCkFjdGl2ZT1mYWxzZSwKClBhcmVudD1hbS5XaW5kVUkuRHJvcGRvd25HdWksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDEsMCksCn0sewphbi5VSUVsZW1l",
"bnRzLk1lbnUsCmFrKCJVSVNpemVDb25zdHJhaW50Iix7Ck1pblNpemU9VmVjdG9yMi5uZXcoMTcwLDApLApNYXhTaXplPVZlY3RvcjIubmV3KDMwMCw0MDApLAp9KQp9KQoKbG9jYWwgZnVuY3Rpb24gUmVjYWxjdWxhdGVDYW52YXNTaXplKCkKYW4uVUlFbGVtZW50",
"cy5NZW51LkZyYW1lLlNjcm9sbGluZ0ZyYW1lLkNhbnZhc1NpemU9VURpbTIuZnJvbU9mZnNldCgwLGFuLlVJRWxlbWVudHMuVUlMaXN0TGF5b3V0LkFic29sdXRlQ29udGVudFNpemUuWSkKZW5kCgpsb2NhbCBmdW5jdGlvbiBSZWNhbGN1bGF0ZUxpc3RTaXplKCkK",
"bG9jYWwgYXM9YWguVmlld3BvcnRTaXplLlkqMC42Cgpsb2NhbCBhdD1hbi5VSUVsZW1lbnRzLlVJTGlzdExheW91dC5BYnNvbHV0ZUNvbnRlbnRTaXplLlkKbG9jYWwgYXU9YW4uU2VhcmNoQmFyRW5hYmxlZCBhbmQoYW8uU2VhcmNoQmFySGVpZ2h0Kyhhby5NZW51",
"UGFkZGluZyozKSlvcihhby5NZW51UGFkZGluZyoyKQpsb2NhbCBhdj0oYXQpK2F1CgppZiBhdj5hcyB0aGVuCmFuLlVJRWxlbWVudHMuTWVudUNhbnZhcy5TaXplPVVEaW0yLmZyb21PZmZzZXQoCmFuLlVJRWxlbWVudHMuTWVudUNhbnZhcy5BYnNvbHV0ZVNpemUu",
"WCwKYXMKKQplbHNlCmFuLlVJRWxlbWVudHMuTWVudUNhbnZhcy5TaXplPVVEaW0yLmZyb21PZmZzZXQoCmFuLlVJRWxlbWVudHMuTWVudUNhbnZhcy5BYnNvbHV0ZVNpemUuWCwKYXYKKQplbmQKZW5kCgpmdW5jdGlvbiBVcGRhdGVQb3NpdGlvbigpCmxvY2FsIGFz",
"PWFuLlVJRWxlbWVudHMuRHJvcGRvd24gb3IgYW4uRHJvcGRvd25GcmFtZS5VSUVsZW1lbnRzLk1haW4KbG9jYWwgYXQ9YW4uVUlFbGVtZW50cy5NZW51Q2FudmFzCgpsb2NhbCBhdT1hZy5WaWV3cG9ydFNpemUuWS0oYXMuQWJzb2x1dGVQb3NpdGlvbi5ZK2FzLkFi",
"c29sdXRlU2l6ZS5ZKS1hby5NZW51UGFkZGluZy01NApsb2NhbCBhdj1hdC5BYnNvbHV0ZVNpemUuWSthby5NZW51UGFkZGluZwoKbG9jYWwgYXc9LTU0CmlmIGF1PGF2IHRoZW4KYXc9YXYtYXUtNTQKZW5kCgphdC5Qb3NpdGlvbj1VRGltMi5uZXcoCjAsCmFzLkFi",
"c29sdXRlUG9zaXRpb24uWCthcy5BYnNvbHV0ZVNpemUuWCwKMCwKYXMuQWJzb2x1dGVQb3NpdGlvbi5ZK2FzLkFic29sdXRlU2l6ZS5ZLWF3Kyhhby5NZW51UGFkZGluZyoyKQopCmVuZAoKbG9jYWwgYXMKCmZ1bmN0aW9uIGFyLkRpc3BsYXkoYXQpCmxvY2FsIGF1",
"PWFuLlZhbHVlcwpsb2NhbCBhdj0iIgoKaWYgYW4uTXVsdGkgdGhlbgpsb2NhbCBhdz17fQppZiB0eXBlb2YoYW4uVmFsdWUpPT0idGFibGUidGhlbgpmb3IgYXgsYXkgaW4gaXBhaXJzKGFuLlZhbHVlKWRvCmxvY2FsIGF6PXR5cGVvZihheSk9PSJ0YWJsZSJhbmQg",
"YXkuVGl0bGUgb3IgYXkKYXdbYXpdPXRydWUKZW5kCmVuZAoKZm9yIGF4LGF5IGluIGlwYWlycyhhdSlkbwpsb2NhbCBhej10eXBlb2YoYXkpPT0idGFibGUiYW5kIGF5LlRpdGxlIG9yIGF5CmlmIGF3W2F6XXRoZW4KYXY9YXYuLmF6Li4iLCAiCmVuZAplbmQKCmlm",
"I2F2PjAgdGhlbgphdj1hdjpzdWIoMSwjYXYtMikKZW5kCmVsc2UKYXY9dHlwZW9mKGFuLlZhbHVlKT09InRhYmxlImFuZCBhbi5WYWx1ZS5UaXRsZSBvciBhbi5WYWx1ZSBvciIiCmVuZAoKaWYgYW4uVUlFbGVtZW50cy5Ecm9wZG93biB0aGVuCmFuLlVJRWxlbWVu",
"dHMuRHJvcGRvd24uRnJhbWUuRnJhbWUuVGV4dExhYmVsLlRleHQ9KGF2PT0iImFuZCItLSJvciBhdikKZW5kCmVuZAoKbG9jYWwgZnVuY3Rpb24gQ2FsbGJhY2soYXQpCmFyOkRpc3BsYXkoKQppZiBhbi5DYWxsYmFjayB0aGVuCnRhc2suc3Bhd24oZnVuY3Rpb24o",
"KQphai5TYWZlQ2FsbGJhY2soYW4uQ2FsbGJhY2ssYW4uVmFsdWUpCmVuZCkKZWxzZQp0YXNrLnNwYXduKGZ1bmN0aW9uKCkKYWouU2FmZUNhbGxiYWNrKGF0KQplbmQpCmVuZAplbmQKCmZ1bmN0aW9uIGFyLkxvY2tWYWx1ZXMoYXQsYXUpCmlmIG5vdCBhdSB0aGVu",
"IHJldHVybiBlbmQKCmZvciBhdixhdyBpbiBuZXh0LGFuLlRhYnMgZG8KaWYgYXcgYW5kIGF3LlVJRWxlbWVudHMgYW5kIGF3LlVJRWxlbWVudHMuVGFiSXRlbSB0aGVuCmxvY2FsIGF4PWF3Lk5hbWUKbG9jYWwgYXk9ZmFsc2UKCmZvciBheixhQSBpbiBuZXh0LGF1",
"IGRvCmlmIGF4PT1hQSB0aGVuCmF5PXRydWUKYnJlYWsKZW5kCmVuZAoKaWYgYXkgdGhlbgphbChhdy5VSUVsZW1lbnRzLlRhYkl0ZW0sMC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgpCmFsKGF3LlVJRWxlbWVudHMuVGFiSXRlbS5IaWdobGlnaHQsMC4x",
"LHtJbWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgpCmFsKGF3LlVJRWxlbWVudHMuVGFiSXRlbS5GcmFtZS5UaXRsZS5UZXh0TGFiZWwsMC4xLHtUZXh0VHJhbnNwYXJlbmN5PTAuNn0pOlBsYXkoKQppZiBhdy5VSUVsZW1lbnRzLlRhYkljb24gdGhlbgphbChhdy5V",
"SUVsZW1lbnRzLlRhYkljb24uSW1hZ2VMYWJlbCwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PTAuNn0pOlBsYXkoKQplbmQKCmF3LlVJRWxlbWVudHMuVGFiSXRlbS5BY3RpdmU9ZmFsc2UKYXcuTG9ja2VkPXRydWUKZWxzZQppZiBhdy5TZWxlY3RlZCB0aGVuCmFsKGF3",
"LlVJRWxlbWVudHMuVGFiSXRlbSwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PTAuOTV9KTpQbGF5KCkKYWwoYXcuVUlFbGVtZW50cy5UYWJJdGVtLkhpZ2hsaWdodCwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PTAuNzV9KTpQbGF5KCkKYWwoYXcuVUlFbGVtZW50cy5UYWJJ",
"dGVtLkZyYW1lLlRpdGxlLlRleHRMYWJlbCwwLjEse1RleHRUcmFuc3BhcmVuY3k9MH0pOlBsYXkoKQppZiBhdy5VSUVsZW1lbnRzLlRhYkljb24gdGhlbgphbChhdy5VSUVsZW1lbnRzLlRhYkljb24uSW1hZ2VMYWJlbCwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PTB9",
"KTpQbGF5KCkKZW5kCmVsc2UKYWwoYXcuVUlFbGVtZW50cy5UYWJJdGVtLDAuMSx7SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQphbChhdy5VSUVsZW1lbnRzLlRhYkl0ZW0uSGlnaGxpZ2h0LDAuMSx7SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQphbChh",
"dy5VSUVsZW1lbnRzLlRhYkl0ZW0uRnJhbWUuVGl0bGUuVGV4dExhYmVsLDAuMSx7VGV4dFRyYW5zcGFyZW5jeT1hcT09IkRyb3Bkb3duImFuZCAwLjQgb3IgMC4wNX0pOlBsYXkoKQppZiBhdy5VSUVsZW1lbnRzLlRhYkljb24gdGhlbgphbChhdy5VSUVsZW1lbnRz",
"LlRhYkljb24uSW1hZ2VMYWJlbCwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PWFxPT0iRHJvcGRvd24iYW5kIDAuMiBvciAwfSk6UGxheSgpCmVuZAplbmQKCmF3LlVJRWxlbWVudHMuVGFiSXRlbS5BY3RpdmU9dHJ1ZQphdy5Mb2NrZWQ9ZmFsc2UKZW5kCmVuZAplbmQK",
"ZW5kCgpmdW5jdGlvbiBhci5SZWZyZXNoKGF0LGF1KQpmb3IgYXYsYXcgaW4gbmV4dCxhbi5VSUVsZW1lbnRzLk1lbnUuRnJhbWUuU2Nyb2xsaW5nRnJhbWU6R2V0Q2hpbGRyZW4oKWRvCmlmIG5vdCBhdzpJc0EiVUlMaXN0TGF5b3V0InRoZW4KYXc6RGVzdHJveSgp",
"CmVuZAplbmQKCmFuLlRhYnM9e30KCmlmIGFuLlNlYXJjaEJhckVuYWJsZWQgdGhlbgppZiBub3QgYXMgdGhlbgphcz1haSgiU2VhcmNoLi4uIiwic2VhcmNoIixhbi5VSUVsZW1lbnRzLk1lbnUsbmlsLGZ1bmN0aW9uKGF4KQpmb3IgYXksYXogaW4gbmV4dCxhbi5U",
"YWJzIGRvCmlmIHN0cmluZy5maW5kKHN0cmluZy5sb3dlcihhei5OYW1lKSxzdHJpbmcubG93ZXIoYXgpLDEsdHJ1ZSl0aGVuCmF6LlVJRWxlbWVudHMuVGFiSXRlbS5WaXNpYmxlPXRydWUKZWxzZQphei5VSUVsZW1lbnRzLlRhYkl0ZW0uVmlzaWJsZT1mYWxzZQpl",
"bmQKUmVjYWxjdWxhdGVMaXN0U2l6ZSgpClJlY2FsY3VsYXRlQ2FudmFzU2l6ZSgpCmVuZAplbmQsdHJ1ZSkKYXMuU2l6ZT1VRGltMi5uZXcoMSwwLDAsYW8uU2VhcmNoQmFySGVpZ2h0KQphcy5Qb3NpdGlvbj1VRGltMi5uZXcoMCwwLDAsMCkKYXMuTmFtZT0iU2Vh",
"cmNoQmFyIgplbmQKZW5kCgpmb3IgYXgsYXkgaW4gbmV4dCxhdSBkbwppZihheS5UeXBlfj0iRGl2aWRlciIpdGhlbgpsb2NhbCBhej17Ck5hbWU9dHlwZW9mKGF5KT09InRhYmxlImFuZCBheS5UaXRsZSBvciBheSwKRGVzYz10eXBlb2YoYXkpPT0idGFibGUiYW5k",
"IGF5LkRlc2Mgb3IgbmlsLApJY29uPXR5cGVvZihheSk9PSJ0YWJsZSJhbmQgYXkuSWNvbiBvciBuaWwsCk9yaWdpbmFsPWF5LApTZWxlY3RlZD1mYWxzZSwKTG9ja2VkPXR5cGVvZihheSk9PSJ0YWJsZSJhbmQgYXkuTG9ja2VkIG9yIGZhbHNlLApVSUVsZW1lbnRz",
"PXt9LAp9CmxvY2FsIGFBCmlmIGF6Lkljb24gdGhlbgphQT1hai5JbWFnZSgKYXouSWNvbiwKYXouSWNvbiwKMCwKYW0uV2luZG93LkZvbGRlciwKIkRyb3Bkb3duIiwKdHJ1ZQopCmFBLlNpemU9VURpbTIubmV3KDAsYW8uVGFiSWNvbiwwLGFvLlRhYkljb24pCmFB",
"LkltYWdlTGFiZWwuSW1hZ2VUcmFuc3BhcmVuY3k9YXE9PSJEcm9wZG93biJhbmQuMiBvciAwCmF6LlVJRWxlbWVudHMuVGFiSWNvbj1hQQplbmQKYXouVUlFbGVtZW50cy5UYWJJdGVtPWFqLk5ld1JvdW5kRnJhbWUoYW8uTWVudUNvcm5lci1hby5NZW51UGFkZGlu",
"ZywiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMzYpLApBdXRvbWF0aWNTaXplPWF6LkRlc2MgYW5kIlkiLApJbWFnZVRyYW5zcGFyZW5jeT0xLApQYXJlbnQ9YW4uVUlFbGVtZW50cy5NZW51LkZyYW1lLlNjcm9sbGluZ0ZyYW1lLApJbWFnZUNvbG9y",
"Mz1Db2xvcjMubmV3KDEsMSwxKSwKQWN0aXZlPW5vdCBhei5Mb2NrZWQsCn0sewphai5OZXdSb3VuZEZyYW1lKGFvLk1lbnVDb3JuZXItYW8uTWVudVBhZGRpbmcsIlNxdWlyY2xlT3V0bGluZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VDb2xvcjM9",
"Q29sb3IzLm5ldygxLDEsMSksCkltYWdlVHJhbnNwYXJlbmN5PTEsCk5hbWU9IkhpZ2hsaWdodCIsCn0sewphaygiVUlHcmFkaWVudCIsewpSb3RhdGlvbj04MCwKQ29sb3I9Q29sb3JTZXF1ZW5jZS5uZXd7CkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMC4wLENv",
"bG9yMy5mcm9tUkdCKDI1NSwyNTUsMjU1KSksCkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LENvbG9yMy5mcm9tUkdCKDI1NSwyNTUsMjU1KSksCkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMS4wLENvbG9yMy5mcm9tUkdCKDI1NSwyNTUsMjU1KSksCn0s",
"ClRyYW5zcGFyZW5jeT1OdW1iZXJTZXF1ZW5jZS5uZXd7Ck51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMCwwLjEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsMSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDEuMCwwLjEpLAp9Cn0pLAp9",
"KSwKYWsoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewphaygiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCxhby5UYWJQYWRkaW5nKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRh",
"bCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLAp9KSwKYWsoIlVJUGFkZGluZyIsewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAsYW8uVGFiUGFkZGluZyksClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYW8uVGFiUGFkZGluZyksClBhZGRpbmdSaWdodD1VRGltLm5l",
"dygwLGFvLlRhYlBhZGRpbmcpLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsYW8uVGFiUGFkZGluZyksCn0pLAphaygiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsYW8uTWVudUNvcm5lci1hby5NZW51UGFkZGluZykKfSksCmFBLAphaygiRnJh",
"bWUiLHsKU2l6ZT1VRGltMi5uZXcoMSxhQSBhbmQtYW8uVGFiUGFkZGluZy1hby5UYWJJY29uIG9yIDAsMCwwKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApBdXRvbWF0aWNTaXplPSJZIiwKTmFtZT0iVGl0bGUiLAp9LHsKYWsoIlRleHRMYWJlbCIsewpUZXh0",
"PWF6Lk5hbWUsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKRm9udEZhY2U9Rm9udC5uZXcoYWouRm9udCxFbnVtLkZvbnRXZWlnaHQuTWVkaXVtKSwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJUZXh0IiwKQmFja2dyb3VuZENvbG9yMz0iVGV4dCIKfSwKVGV4dFNpemU9",
"MTUsCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKVGV4dFRyYW5zcGFyZW5jeT1hcT09IkRyb3Bkb3duImFuZC40IG9yLjA1LApMYXlvdXRPcmRlcj05OTksCkF1dG9tYXRpY1NpemU9IlkiLApTaXplPVVEaW0yLm5ldygxLDAsMCwwKSwKfSksCmFrKCJUZXh0TGFi",
"ZWwiLHsKVGV4dD1hei5EZXNjIG9yIiIsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKRm9udEZhY2U9Rm9udC5uZXcoYWouRm9udCxFbnVtLkZvbnRXZWlnaHQuUmVndWxhciksClRoZW1lVGFnPXsKVGV4dENvbG9yMz0iVGV4dCIsCkJhY2tncm91bmRDb2xvcjM9IlRl",
"eHQiCn0sClRleHRTaXplPTE1LApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRleHRUcmFuc3BhcmVuY3k9YXE9PSJEcm9wZG93biJhbmQuNiBvci4zNSwKTGF5b3V0T3JkZXI9OTk5LApBdXRvbWF0aWNTaXplPSJZIiwKVGV4dFdyYXBwZWQ9dHJ1ZSwKU2l6ZT1V",
"RGltMi5uZXcoMSwwLDAsMCksClZpc2libGU9YXouRGVzYyBhbmQgdHJ1ZSBvciBmYWxzZSwKTmFtZT0iRGVzYyIsCn0pLAphaygiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCxhby5UYWJQYWRkaW5nLzMpLApGaWxsRGlyZWN0aW9uPSJWZXJ0aWNh",
"bCIsCn0pLAp9KQp9KQp9LHRydWUpCgppZiBhei5Mb2NrZWQgdGhlbgphei5VSUVsZW1lbnRzLlRhYkl0ZW0uRnJhbWUuVGl0bGUuVGV4dExhYmVsLlRleHRUcmFuc3BhcmVuY3k9MC42CmlmIGF6LlVJRWxlbWVudHMuVGFiSWNvbiB0aGVuCmF6LlVJRWxlbWVudHMu",
"VGFiSWNvbi5JbWFnZUxhYmVsLkltYWdlVHJhbnNwYXJlbmN5PTAuNgplbmQKZW5kCgppZiBhbi5NdWx0aSBhbmQgdHlwZW9mKGFuLlZhbHVlKT09InN0cmluZyJ0aGVuCmZvciBhQixhQyBpbiBuZXh0LGFuLlZhbHVlcyBkbwppZiB0eXBlb2YoYUMpPT0idGFibGUi",
"dGhlbgppZiBhQy5UaXRsZT09YW4uVmFsdWUgdGhlbiBhbi5WYWx1ZT17YUN9ZW5kCmVsc2UKaWYgYUM9PWFuLlZhbHVlIHRoZW4gYW4uVmFsdWU9e2FuLlZhbHVlfWVuZAplbmQKZW5kCmVuZAoKaWYgYW4uTXVsdGkgdGhlbgpsb2NhbCBhQj1mYWxzZQppZiB0eXBl",
"b2YoYW4uVmFsdWUpPT0idGFibGUidGhlbgpmb3IgYUMsYUQgaW4gaXBhaXJzKGFuLlZhbHVlKWRvCmxvY2FsIGFFPXR5cGVvZihhRCk9PSJ0YWJsZSJhbmQgYUQuVGl0bGUgb3IgYUQKaWYgYUU9PWF6Lk5hbWUgdGhlbgphQj10cnVlCmJyZWFrCmVuZAplbmQKZW5k",
"CmF6LlNlbGVjdGVkPWFCCmVsc2UKbG9jYWwgYUI9dHlwZW9mKGFuLlZhbHVlKT09InRhYmxlImFuZCBhbi5WYWx1ZS5UaXRsZSBvciBhbi5WYWx1ZQphei5TZWxlY3RlZD1hQj09YXouTmFtZQplbmQKCmlmIGF6LlNlbGVjdGVkIGFuZCBub3QgYXouTG9ja2VkIHRo",
"ZW4KYXouVUlFbGVtZW50cy5UYWJJdGVtLkltYWdlVHJhbnNwYXJlbmN5PS45NQphei5VSUVsZW1lbnRzLlRhYkl0ZW0uSGlnaGxpZ2h0LkltYWdlVHJhbnNwYXJlbmN5PS43NQphei5VSUVsZW1lbnRzLlRhYkl0ZW0uRnJhbWUuVGl0bGUuVGV4dExhYmVsLlRleHRU",
"cmFuc3BhcmVuY3k9MAppZiBhei5VSUVsZW1lbnRzLlRhYkljb24gdGhlbgphei5VSUVsZW1lbnRzLlRhYkljb24uSW1hZ2VMYWJlbC5JbWFnZVRyYW5zcGFyZW5jeT0wCmVuZAplbmQKCmFuLlRhYnNbYXhdPWF6CgphcjpEaXNwbGF5KCkKCmlmIGFxPT0iRHJvcGRv",
"d24idGhlbgphai5BZGRTaWduYWwoYXouVUlFbGVtZW50cy5UYWJJdGVtLk1vdXNlQnV0dG9uMUNsaWNrLGZ1bmN0aW9uKCkKaWYgYXouTG9ja2VkIHRoZW4gcmV0dXJuIGVuZAoKaWYgYW4uTXVsdGkgdGhlbgppZiBub3QgYXouU2VsZWN0ZWQgdGhlbgphei5TZWxl",
"Y3RlZD10cnVlCmFsKGF6LlVJRWxlbWVudHMuVGFiSXRlbSwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PS45NX0pOlBsYXkoKQphbChhei5VSUVsZW1lbnRzLlRhYkl0ZW0uSGlnaGxpZ2h0LDAuMSx7SW1hZ2VUcmFuc3BhcmVuY3k9Ljc1fSk6UGxheSgpCmFsKGF6LlVJ",
"RWxlbWVudHMuVGFiSXRlbS5GcmFtZS5UaXRsZS5UZXh0TGFiZWwsMC4xLHtUZXh0VHJhbnNwYXJlbmN5PTB9KTpQbGF5KCkKaWYgYXouVUlFbGVtZW50cy5UYWJJY29uIHRoZW4KYWwoYXouVUlFbGVtZW50cy5UYWJJY29uLkltYWdlTGFiZWwsMC4xLHtJbWFnZVRy",
"YW5zcGFyZW5jeT0wfSk6UGxheSgpCmVuZAp0YWJsZS5pbnNlcnQoYW4uVmFsdWUsYXouT3JpZ2luYWwpCmVsc2UKaWYgbm90IGFuLkFsbG93Tm9uZSBhbmQjYW4uVmFsdWU9PTEgdGhlbgpyZXR1cm4KZW5kCmF6LlNlbGVjdGVkPWZhbHNlCmFsKGF6LlVJRWxlbWVu",
"dHMuVGFiSXRlbSwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PTF9KTpQbGF5KCkKYWwoYXouVUlFbGVtZW50cy5UYWJJdGVtLkhpZ2hsaWdodCwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PTF9KTpQbGF5KCkKYWwoYXouVUlFbGVtZW50cy5UYWJJdGVtLkZyYW1lLlRpdGxl",
"LlRleHRMYWJlbCwwLjEse1RleHRUcmFuc3BhcmVuY3k9LjR9KTpQbGF5KCkKaWYgYXouVUlFbGVtZW50cy5UYWJJY29uIHRoZW4KYWwoYXouVUlFbGVtZW50cy5UYWJJY29uLkltYWdlTGFiZWwsMC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0uMn0pOlBsYXkoKQplbmQK",
"CmZvciBhQixhQyBpbiBuZXh0LGFuLlZhbHVlIGRvCmlmIHR5cGVvZihhQyk9PSJ0YWJsZSJhbmQoYUMuVGl0bGU9PWF6Lk5hbWUpb3IoYUM9PWF6Lk5hbWUpdGhlbgp0YWJsZS5yZW1vdmUoYW4uVmFsdWUsYUIpCmJyZWFrCmVuZAplbmQKZW5kCmVsc2UKZm9yIGFC",
"LGFDIGluIG5leHQsYW4uVGFicyBkbwphbChhQy5VSUVsZW1lbnRzLlRhYkl0ZW0sMC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgpCmFsKGFDLlVJRWxlbWVudHMuVGFiSXRlbS5IaWdobGlnaHQsMC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgp",
"CmFsKGFDLlVJRWxlbWVudHMuVGFiSXRlbS5GcmFtZS5UaXRsZS5UZXh0TGFiZWwsMC4xLHtUZXh0VHJhbnNwYXJlbmN5PS40fSk6UGxheSgpCmlmIGFDLlVJRWxlbWVudHMuVGFiSWNvbiB0aGVuCmFsKGFDLlVJRWxlbWVudHMuVGFiSWNvbi5JbWFnZUxhYmVsLDAu",
"MSx7SW1hZ2VUcmFuc3BhcmVuY3k9LjJ9KTpQbGF5KCkKZW5kCmFDLlNlbGVjdGVkPWZhbHNlCmVuZAphei5TZWxlY3RlZD10cnVlCmFsKGF6LlVJRWxlbWVudHMuVGFiSXRlbSwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PS45NX0pOlBsYXkoKQphbChhei5VSUVsZW1l",
"bnRzLlRhYkl0ZW0uSGlnaGxpZ2h0LDAuMSx7SW1hZ2VUcmFuc3BhcmVuY3k9Ljc1fSk6UGxheSgpCmFsKGF6LlVJRWxlbWVudHMuVGFiSXRlbS5GcmFtZS5UaXRsZS5UZXh0TGFiZWwsMC4xLHtUZXh0VHJhbnNwYXJlbmN5PTB9KTpQbGF5KCkKaWYgYXouVUlFbGVt",
"ZW50cy5UYWJJY29uIHRoZW4KYWwoYXouVUlFbGVtZW50cy5UYWJJY29uLkltYWdlTGFiZWwsMC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0wfSk6UGxheSgpCmVuZAphbi5WYWx1ZT1hei5PcmlnaW5hbAplbmQKQ2FsbGJhY2soKQplbmQpCmVsc2VpZiBhcT09Ik1lbnUi",
"dGhlbgppZiBub3QgYXouTG9ja2VkIHRoZW4KYWouQWRkU2lnbmFsKGF6LlVJRWxlbWVudHMuVGFiSXRlbS5Nb3VzZUVudGVyLGZ1bmN0aW9uKCkKYWwoYXouVUlFbGVtZW50cy5UYWJJdGVtLDAuMDgse0ltYWdlVHJhbnNwYXJlbmN5PS45NX0pOlBsYXkoKQplbmQp",
"CmFqLkFkZFNpZ25hbChhei5VSUVsZW1lbnRzLlRhYkl0ZW0uSW5wdXRFbmRlZCxmdW5jdGlvbigpCmFsKGF6LlVJRWxlbWVudHMuVGFiSXRlbSwwLjA4LHtJbWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgpCmVuZCkKZW5kCmFqLkFkZFNpZ25hbChhei5VSUVsZW1l",
"bnRzLlRhYkl0ZW0uTW91c2VCdXR0b24xQ2xpY2ssZnVuY3Rpb24oKQppZiBhei5Mb2NrZWQgdGhlbiByZXR1cm4gZW5kCkNhbGxiYWNrKGF5LkNhbGxiYWNrIG9yIGZ1bmN0aW9uKCllbmQpCmVuZCkKZW5kCgpSZWNhbGN1bGF0ZUNhbnZhc1NpemUoKQpSZWNhbGN1",
"bGF0ZUxpc3RTaXplKCkKZWxzZSBhLmxvYWQnSScKOk5ld3tQYXJlbnQ9YW4uVUlFbGVtZW50cy5NZW51LkZyYW1lLlNjcm9sbGluZ0ZyYW1lfQplbmQKZW5kCgpsb2NhbCBhej1hbi5NZW51V2lkdGggb3IgMAppZiBhej09MCB0aGVuCmZvciBhQSxhQiBpbiBuZXh0",
"LGFuLlRhYnMgZG8KaWYgYUIuVUlFbGVtZW50cy5UYWJJdGVtLkZyYW1lLlVJTGlzdExheW91dCB0aGVuCmF6PW1hdGgubWF4KGF6LGFCLlVJRWxlbWVudHMuVGFiSXRlbS5GcmFtZS5VSUxpc3RMYXlvdXQuQWJzb2x1dGVDb250ZW50U2l6ZS5YKQplbmQKZW5kCmVu",
"ZAoKYW4uVUlFbGVtZW50cy5NZW51Q2FudmFzLlNpemU9VURpbTIubmV3KDAsYXorNis2KzUrNSsxOCs2KzYsYW4uVUlFbGVtZW50cy5NZW51Q2FudmFzLlNpemUuWS5TY2FsZSxhbi5VSUVsZW1lbnRzLk1lbnVDYW52YXMuU2l6ZS5ZLk9mZnNldCkKQ2FsbGJhY2so",
"KQoKYW4uVmFsdWVzPWF1CmVuZAoKYXI6UmVmcmVzaChhbi5WYWx1ZXMpCgpmdW5jdGlvbiBhci5TZWxlY3QoYXQsYXUpCmlmIGF1IHRoZW4KYW4uVmFsdWU9YXUKZWxzZQppZiBhbi5NdWx0aSB0aGVuCmFuLlZhbHVlPXt9CmVsc2UKYW4uVmFsdWU9bmlsCmVuZApl",
"bmQKYXI6UmVmcmVzaChhbi5WYWx1ZXMpCmVuZAoKUmVjYWxjdWxhdGVMaXN0U2l6ZSgpClJlY2FsY3VsYXRlQ2FudmFzU2l6ZSgpCgpmdW5jdGlvbiBhci5PcGVuKGF0KQppZiBhcCB0aGVuCmFuLlVJRWxlbWVudHMuTWVudS5WaXNpYmxlPXRydWUKYW4uVUlFbGVt",
"ZW50cy5NZW51Q2FudmFzLlZpc2libGU9dHJ1ZQphbi5VSUVsZW1lbnRzLk1lbnVDYW52YXMuQWN0aXZlPXRydWUKYW4uVUlFbGVtZW50cy5NZW51LlNpemU9VURpbTIubmV3KAoxLDAsCjAsMAopCmFsKGFuLlVJRWxlbWVudHMuTWVudSwwLjEsewpTaXplPVVEaW0y",
"Lm5ldygKMSwwLAoxLDAKKSwKSW1hZ2VUcmFuc3BhcmVuY3k9MC4wNQp9LEVudW0uRWFzaW5nU3R5bGUuUXVhcnQsRW51bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQp0YXNrLndhaXQoLjEpCmFuLk9wZW5lZD10cnVl",
"CmVuZCkKClVwZGF0ZVBvc2l0aW9uKCkKZW5kCmVuZAoKZnVuY3Rpb24gYXIuQ2xvc2UoYXQpCmFuLk9wZW5lZD1mYWxzZQoKYWwoYW4uVUlFbGVtZW50cy5NZW51LDAuMjUsewpTaXplPVVEaW0yLm5ldygKMSwwLAowLDAKKSwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwK",
"fSxFbnVtLkVhc2luZ1N0eWxlLlF1YXJ0LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCgp0YXNrLnNwYXduKGZ1bmN0aW9uKCkKdGFzay53YWl0KC4xKQphbi5VSUVsZW1lbnRzLk1lbnUuVmlzaWJsZT1mYWxzZQplbmQpCgp0YXNrLnNwYXduKGZ1bmN0",
"aW9uKCkKdGFzay53YWl0KC4yNSkKYW4uVUlFbGVtZW50cy5NZW51Q2FudmFzLlZpc2libGU9ZmFsc2UKYW4uVUlFbGVtZW50cy5NZW51Q2FudmFzLkFjdGl2ZT1mYWxzZQplbmQpCmVuZAoKYWouQWRkU2lnbmFsKChhbi5VSUVsZW1lbnRzLkRyb3Bkb3duIGFuZCBh",
"bi5VSUVsZW1lbnRzLkRyb3Bkb3duLk1vdXNlQnV0dG9uMUNsaWNrIG9yIGFuLkRyb3Bkb3duRnJhbWUuVUlFbGVtZW50cy5NYWluLk1vdXNlQnV0dG9uMUNsaWNrKSxmdW5jdGlvbigpCmFyOk9wZW4oKQplbmQpCgphai5BZGRTaWduYWwoYWUuSW5wdXRCZWdhbixm",
"dW5jdGlvbihhdCkKaWYgYXQuVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlQnV0dG9uMSBvciBhdC5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuVG91Y2ggdGhlbgpsb2NhbCBhdT1hbi5VSUVsZW1lbnRzLk1lbnVDYW52YXMK",
"bG9jYWwgYXYsYXc9YXUuQWJzb2x1dGVQb3NpdGlvbixhdS5BYnNvbHV0ZVNpemUKCmxvY2FsIGF4PWFuLlVJRWxlbWVudHMuRHJvcGRvd24gb3IgYW4uRHJvcGRvd25GcmFtZS5VSUVsZW1lbnRzLk1haW4KbG9jYWwgYXk9YXguQWJzb2x1dGVQb3NpdGlvbgpsb2Nh",
"bCBhej1heC5BYnNvbHV0ZVNpemUKCmxvY2FsIGFBPQphZi5YPj1heS5YIGFuZAphZi5YPD1heS5YK2F6LlggYW5kCmFmLlk+PWF5LlkgYW5kCmFmLlk8PWF5LlkrYXouWQoKbG9jYWwgYUI9CmFmLlg+PWF2LlggYW5kCmFmLlg8PWF2LlgrYXcuWCBhbmQKYWYuWT49",
"YXYuWSBhbmQKYWYuWTw9YXYuWSthdy5ZCgppZiBhbS5XaW5kb3cuQ2FuRHJvcGRvd24gYW5kIGFuLk9wZW5lZCBhbmQgbm90IGFBIGFuZCBub3QgYUIgdGhlbgphcjpDbG9zZSgpCmVuZAplbmQKZW5kKQoKYWouQWRkU2lnbmFsKAphbi5VSUVsZW1lbnRzLkRyb3Bk",
"b3duIGFuZCBhbi5VSUVsZW1lbnRzLkRyb3Bkb3duOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJBYnNvbHV0ZVBvc2l0aW9uIm9yCmFuLkRyb3Bkb3duRnJhbWUuVUlFbGVtZW50cy5NYWluOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJBYnNvbHV0ZVBvc2l0aW9u",
"IiwKVXBkYXRlUG9zaXRpb24KKQoKcmV0dXJuIGFyCmVuZAoKcmV0dXJuIGFhIGVuZCBmdW5jdGlvbiBhLksoKQoKbG9jYWwgYWE9KGNsb25lcmVmIG9yIGNsb25lcmVmZXJlbmNlIG9yIGZ1bmN0aW9uKGFhKXJldHVybiBhYSBlbmQpCgphYShnYW1lOkdldFNlcnZp",
"Y2UiVXNlcklucHV0U2VydmljZSIpCmFhKGdhbWU6R2V0U2VydmljZSJQbGF5ZXJzIikuTG9jYWxQbGF5ZXI6R2V0TW91c2UoKWxvY2FsIGFjPQphYShnYW1lOkdldFNlcnZpY2UiV29ya3NwYWNlIikuQ3VycmVudENhbWVyYQoKbG9jYWwgYWU9YS5sb2FkJ2InCmxv",
"Y2FsIGFmPWFlLk5ldyBsb2NhbCBhZz0KYWUuVHdlZW4KCmxvY2FsIGFoPWEubG9hZCd0Jy5OZXcgbG9jYWwgYWk9YS5sb2FkJ2snCi5OZXcKbG9jYWwgYWo9YS5sb2FkJ0onLk5ldyBsb2NhbCBhaz0KCndvcmtzcGFjZS5DdXJyZW50Q2FtZXJhCgpsb2NhbCBhbD17",
"ClVJQ29ybmVyPTEwLApVSVBhZGRpbmc9MTIsCk1lbnVDb3JuZXI9MTUsCk1lbnVQYWRkaW5nPTUsClRhYlBhZGRpbmc9MTAsClNlYXJjaEJhckhlaWdodD0zOSwKVGFiSWNvbj0xOCwKfQoKZnVuY3Rpb24gYWwuTmV3KGFtLGFuKQpsb2NhbCBhbz17Cl9fdHlwZT0i",
"RHJvcGRvd24iLApUaXRsZT1hbi5UaXRsZSBvciJEcm9wZG93biIsCkRlc2M9YW4uRGVzYyBvciBuaWwsCkxvY2tlZD1hbi5Mb2NrZWQgb3IgZmFsc2UsClZhbHVlcz1hbi5WYWx1ZXMgb3J7fSwKTWVudVdpZHRoPWFuLk1lbnVXaWR0aCwKVmFsdWU9YW4uVmFsdWUs",
"CkFsbG93Tm9uZT1hbi5BbGxvd05vbmUsClNlYXJjaEJhckVuYWJsZWQ9YW4uU2VhcmNoQmFyRW5hYmxlZCBvciBmYWxzZSwKTXVsdGk9YW4uTXVsdGksCkNhbGxiYWNrPWFuLkNhbGxiYWNrIG9yIG5pbCwKClVJRWxlbWVudHM9e30sCgpPcGVuZWQ9ZmFsc2UsClRh",
"YnM9e30sCgpXaWR0aD0xNTAsCn0KCmlmIGFvLk11bHRpIGFuZCBub3QgYW8uVmFsdWUgdGhlbgphby5WYWx1ZT17fQplbmQKCmxvY2FsIGFwPXRydWUKCmFvLkRyb3Bkb3duRnJhbWU9YS5sb2FkJ3onewpUaXRsZT1hby5UaXRsZSwKRGVzYz1hby5EZXNjLApQYXJl",
"bnQ9YW4uUGFyZW50LApUZXh0T2Zmc2V0PWFvLkNhbGxiYWNrIGFuZCBhby5XaWR0aCBvciAyMCwKSG92ZXI9bm90IGFvLkNhbGxiYWNrIGFuZCB0cnVlIG9yIGZhbHNlLApUYWI9YW4uVGFiLApJbmRleD1hbi5JbmRleCwKV2luZG93PWFuLldpbmRvdywKRWxlbWVu",
"dFRhYmxlPWFvLApQYXJlbnRDb25maWc9YW4sCn0KCgppZiBhby5DYWxsYmFjayB0aGVuCmFvLlVJRWxlbWVudHMuRHJvcGRvd249YWgoIiIsbmlsLGFvLkRyb3Bkb3duRnJhbWUuVUlFbGVtZW50cy5NYWluLG5pbCxhbi5XaW5kb3cuTmV3RWxlbWVudHMgYW5kIDEy",
"IG9yIDEwKQoKYW8uVUlFbGVtZW50cy5Ecm9wZG93bi5GcmFtZS5GcmFtZS5UZXh0TGFiZWwuVGV4dFRydW5jYXRlPSJBdEVuZCIKYW8uVUlFbGVtZW50cy5Ecm9wZG93bi5GcmFtZS5GcmFtZS5UZXh0TGFiZWwuU2l6ZT1VRGltMi5uZXcoMSxhby5VSUVsZW1lbnRz",
"LkRyb3Bkb3duLkZyYW1lLkZyYW1lLlRleHRMYWJlbC5TaXplLlguT2Zmc2V0LTE4LTEyLTEyLDAsMCkKCmFvLlVJRWxlbWVudHMuRHJvcGRvd24uU2l6ZT1VRGltMi5uZXcoMCxhby5XaWR0aCwwLDM2KQphby5VSUVsZW1lbnRzLkRyb3Bkb3duLlBvc2l0aW9uPVVE",
"aW0yLm5ldygxLDAsYW4uV2luZG93Lk5ld0VsZW1lbnRzIGFuZCAwIG9yIDAuNSwwKQphby5VSUVsZW1lbnRzLkRyb3Bkb3duLkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDEsYW4uV2luZG93Lk5ld0VsZW1lbnRzIGFuZCAwIG9yIDAuNSkKCgoKCgoKCgplbmQKCmFv",
"LkRyb3Bkb3duTWVudT1haihhbixhbyxhbCxhcCwiRHJvcGRvd24iKQoKCmFvLkRpc3BsYXk9YW8uRHJvcGRvd25NZW51LkRpc3BsYXkKYW8uUmVmcmVzaD1hby5Ecm9wZG93bk1lbnUuUmVmcmVzaAphby5TZWxlY3Q9YW8uRHJvcGRvd25NZW51LlNlbGVjdAphby5P",
"cGVuPWFvLkRyb3Bkb3duTWVudS5PcGVuCmFvLkNsb3NlPWFvLkRyb3Bkb3duTWVudS5DbG9zZQoKYWYoIkltYWdlTGFiZWwiLHsKSW1hZ2U9YWUuSWNvbiJjaGV2cm9ucy11cC1kb3duIlsxXSwKSW1hZ2VSZWN0T2Zmc2V0PWFlLkljb24iY2hldnJvbnMtdXAtZG93",
"biJbMl0uSW1hZ2VSZWN0UG9zaXRpb24sCkltYWdlUmVjdFNpemU9YWUuSWNvbiJjaGV2cm9ucy11cC1kb3duIlsyXS5JbWFnZVJlY3RTaXplLApTaXplPVVEaW0yLm5ldygwLDE4LDAsMTgpLApQb3NpdGlvbj1VRGltMi5uZXcoCjEsCmFvLlVJRWxlbWVudHMuRHJv",
"cGRvd24gYW5kLTEyIG9yIDAsCjAuNSwKMAopLApUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJJY29uIgp9LApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygxLDAuNSksClBhcmVudD1hby5VSUVsZW1lbnRzLkRyb3Bkb3duIGFuZCBhby5VSUVsZW1lbnRzLkRyb3Bkb3du",
"LkZyYW1lIG9yIGFvLkRyb3Bkb3duRnJhbWUuVUlFbGVtZW50cy5NYWluCn0pCgoKCmZ1bmN0aW9uIGFvLkxvY2soYXEpCmFvLkxvY2tlZD10cnVlCmFwPWZhbHNlCnJldHVybiBhby5Ecm9wZG93bkZyYW1lOkxvY2soKQplbmQKZnVuY3Rpb24gYW8uVW5sb2NrKGFx",
"KQphby5Mb2NrZWQ9ZmFsc2UKYXA9dHJ1ZQpyZXR1cm4gYW8uRHJvcGRvd25GcmFtZTpVbmxvY2soKQplbmQKCmlmIGFvLkxvY2tlZCB0aGVuCmFvOkxvY2soKQplbmQKCgpyZXR1cm4gYW8uX190eXBlLGFvCmVuZAoKcmV0dXJuIGFsIGVuZCBmdW5jdGlvbiBhLkwo",
"KQoKCgoKCgpsb2NhbCBhYT17fQpsb2NhbCBhZT17Cmx1YT17CiJhbmQiLCJicmVhayIsIm9yIiwiZWxzZSIsImVsc2VpZiIsImlmIiwidGhlbiIsInVudGlsIiwicmVwZWF0Iiwid2hpbGUiLCJkbyIsImZvciIsImluIiwiZW5kIiwKImxvY2FsIiwicmV0dXJuIiwi",
"ZnVuY3Rpb24iLCJleHBvcnQiLAp9LApyYng9ewoiZ2FtZSIsIndvcmtzcGFjZSIsInNjcmlwdCIsIm1hdGgiLCJzdHJpbmciLCJ0YWJsZSIsInRhc2siLCJ3YWl0Iiwic2VsZWN0IiwibmV4dCIsIkVudW0iLAoidGljayIsImFzc2VydCIsInNoYXJlZCIsImxvYWRz",
"dHJpbmciLCJ0b251bWJlciIsInRvc3RyaW5nIiwidHlwZSIsCiJ0eXBlb2YiLCJ1bnBhY2siLCJJbnN0YW5jZSIsIkNGcmFtZSIsIlZlY3RvcjMiLCJWZWN0b3IyIiwiQ29sb3IzIiwiVURpbSIsIlVEaW0yIiwiUmF5IiwiQnJpY2tDb2xvciIsCiJPdmVybGFwUGFy",
"YW1zIiwiUmF5Y2FzdFBhcmFtcyIsIkF4ZXMiLCJSYW5kb20iLCJSZWdpb24zIiwiUmVjdCIsIlR3ZWVuSW5mbyIsCiJjb2xsZWN0Z2FyYmFnZSIsIm5vdCIsInV0ZjgiLCJwY2FsbCIsInhwY2FsbCIsIl9HIiwic2V0bWV0YXRhYmxlIiwiZ2V0bWV0YXRhYmxlIiwi",
"b3MiLCJwYWlycyIsImlwYWlycyIKfSwKb3BlcmF0b3JzPXsKIiMiLCIrIiwiLSIsIioiLCIlIiwiLyIsIl4iLCI9IiwifiIsIj0iLCI8IiwiPiIsCn0KfQoKbG9jYWwgYWY9ewpudW1iZXJzPUNvbG9yMy5mcm9tSGV4IiNGQUIzODciLApib29sZWFuPUNvbG9yMy5m",
"cm9tSGV4IiNGQUIzODciLApvcGVyYXRvcj1Db2xvcjMuZnJvbUhleCIjOTRFMkQ1IiwKbHVhPUNvbG9yMy5mcm9tSGV4IiNDQkE2RjciLApyYng9Q29sb3IzLmZyb21IZXgiI0YzOEJBOCIsCnN0cj1Db2xvcjMuZnJvbUhleCIjQTZFM0ExIiwKY29tbWVudD1Db2xv",
"cjMuZnJvbUhleCIjOTM5OUIyIiwKbnVsbD1Db2xvcjMuZnJvbUhleCIjRjM4QkE4IiwKY2FsbD1Db2xvcjMuZnJvbUhleCIjODlCNEZBIiwKc2VsZl9jYWxsPUNvbG9yMy5mcm9tSGV4IiM4OUI0RkEiLApsb2NhbF9wcm9wZXJ0eT1Db2xvcjMuZnJvbUhleCIjQ0JB",
"NkY3IiwKfQoKbG9jYWwgZnVuY3Rpb24gY3JlYXRlS2V5d29yZFNldChhaCkKbG9jYWwgYWo9e30KZm9yIGFrLGFsIGluIGlwYWlycyhhaClkbwphalthbF09dHJ1ZQplbmQKcmV0dXJuIGFqCmVuZAoKbG9jYWwgYWg9Y3JlYXRlS2V5d29yZFNldChhZS5sdWEpCmxv",
"Y2FsIGFqPWNyZWF0ZUtleXdvcmRTZXQoYWUucmJ4KQpsb2NhbCBhaz1jcmVhdGVLZXl3b3JkU2V0KGFlLm9wZXJhdG9ycykKCmxvY2FsIGZ1bmN0aW9uIGdldEhpZ2hsaWdodChhbCxhbSkKbG9jYWwgYW49YWxbYW1dCgppZiBhZlthbi4uIl9jb2xvciJddGhlbgpy",
"ZXR1cm4gYWZbYW4uLiJfY29sb3IiXQplbmQKCmlmIHRvbnVtYmVyKGFuKXRoZW4KcmV0dXJuIGFmLm51bWJlcnMKZWxzZWlmIGFuPT0ibmlsInRoZW4KcmV0dXJuIGFmLm51bGwKZWxzZWlmIGFuOnN1YigxLDIpPT0iLS0idGhlbgpyZXR1cm4gYWYuY29tbWVudApl",
"bHNlaWYgYWtbYW5ddGhlbgpyZXR1cm4gYWYub3BlcmF0b3IKZWxzZWlmIGFoW2FuXXRoZW4KcmV0dXJuIGFmLmx1YQplbHNlaWYgYWpbYW5ddGhlbgpyZXR1cm4gYWYucmJ4CmVsc2VpZiBhbjpzdWIoMSwxKT09IlwiIm9yIGFuOnN1YigxLDEpPT0iXCcidGhlbgpy",
"ZXR1cm4gYWYuc3RyCmVsc2VpZiBhbj09InRydWUib3IgYW49PSJmYWxzZSJ0aGVuCnJldHVybiBhZi5ib29sZWFuCmVuZAoKaWYgYWxbYW0rMV09PSIoInRoZW4KaWYgYWxbYW0tMV09PSI6InRoZW4KcmV0dXJuIGFmLnNlbGZfY2FsbAplbmQKCnJldHVybiBhZi5j",
"YWxsCmVuZAoKaWYgYWxbYW0tMV09PSIuInRoZW4KaWYgYWxbYW0tMl09PSJFbnVtInRoZW4KcmV0dXJuIGFmLnJieAplbmQKCnJldHVybiBhZi5sb2NhbF9wcm9wZXJ0eQplbmQKZW5kCgpmdW5jdGlvbiBhYS5ydW4oYWwpCmxvY2FsIGFtPXt9CmxvY2FsIGFuPSIi",
"Cgpsb2NhbCBhbz1mYWxzZQpsb2NhbCBhcD1mYWxzZQpsb2NhbCBhcT1mYWxzZQoKZm9yIGFyPTEsI2FsIGRvCmxvY2FsIGFzPWFsOnN1YihhcixhcikKCmlmIGFwIHRoZW4KaWYgYXM9PSJcbiJhbmQgbm90IGFxIHRoZW4KdGFibGUuaW5zZXJ0KGFtLGFuKQp0YWJs",
"ZS5pbnNlcnQoYW0sYXMpCmFuPSIiCgphcD1mYWxzZQplbHNlaWYgYWw6c3ViKGFyLTEsYXIpPT0iXV0iYW5kIGFxIHRoZW4KYW49YW4uLiJdIgoKdGFibGUuaW5zZXJ0KGFtLGFuKQphbj0iIgoKYXA9ZmFsc2UKYXE9ZmFsc2UKZWxzZQphbj1hbi4uYXMKZW5kCmVs",
"c2VpZiBhbyB0aGVuCmlmIGFzPT1hbyBhbmQgYWw6c3ViKGFyLTEsYXItMSl+PSJcXCJvciBhcz09IlxuInRoZW4KYW49YW4uLmFzCmFvPWZhbHNlCmVsc2UKYW49YW4uLmFzCmVuZAplbHNlCmlmIGFsOnN1YihhcixhcisxKT09Ii0tInRoZW4KdGFibGUuaW5zZXJ0",
"KGFtLGFuKQphbj0iLSIKYXA9dHJ1ZQphcT1hbDpzdWIoYXIrMixhciszKT09IltbIgplbHNlaWYgYXM9PSJcIiJvciBhcz09IlwnInRoZW4KdGFibGUuaW5zZXJ0KGFtLGFuKQphbj1hcwphbz1hcwplbHNlaWYgYWtbYXNddGhlbgp0YWJsZS5pbnNlcnQoYW0sYW4p",
"CnRhYmxlLmluc2VydChhbSxhcykKYW49IiIKZWxzZWlmIGFzOm1hdGNoIlsld19dInRoZW4KYW49YW4uLmFzCmVsc2UKdGFibGUuaW5zZXJ0KGFtLGFuKQp0YWJsZS5pbnNlcnQoYW0sYXMpCmFuPSIiCmVuZAplbmQKZW5kCgp0YWJsZS5pbnNlcnQoYW0sYW4pCgps",
"b2NhbCBhcj17fQoKZm9yIGFzLGF0IGluIGlwYWlycyhhbSlkbwpsb2NhbCBhdT1nZXRIaWdobGlnaHQoYW0sYXMpCgppZiBhdSB0aGVuCmxvY2FsIGF2PXN0cmluZy5mb3JtYXQoIjxmb250IGNvbG9yID0gXCIjJXNcIj4lczwvZm9udD4iLGF1OlRvSGV4KCksYXQ6",
"Z3N1YigiPCIsIiZsdDsiKTpnc3ViKCI+IiwiJmd0OyIpKQoKdGFibGUuaW5zZXJ0KGFyLGF2KQplbHNlCnRhYmxlLmluc2VydChhcixhdCkKZW5kCmVuZAoKcmV0dXJuIHRhYmxlLmNvbmNhdChhcikKZW5kCgpyZXR1cm4gYWEgZW5kIGZ1bmN0aW9uIGEuTSgpCmxv",
"Y2FsIGFhPXt9Cgpsb2NhbCBhZT1hLmxvYWQnYicKbG9jYWwgYWY9YWUuTmV3CmxvY2FsIGFoPWFlLlR3ZWVuCgpsb2NhbCBhaj1hLmxvYWQnTCcKCmZ1bmN0aW9uIGFhLk5ldyhhayxhbCxhbSxhbixhbykKbG9jYWwgYXA9ewpSYWRpdXM9MTIsClBhZGRpbmc9MTAK",
"fQoKbG9jYWwgYXE9YWYoIlRleHRMYWJlbCIsewpUZXh0PSIiLApUZXh0Q29sb3IzPUNvbG9yMy5mcm9tSGV4IiNDREQ2RjQiLApUZXh0VHJhbnNwYXJlbmN5PTAsClRleHRTaXplPTE0LApUZXh0V3JhcHBlZD1mYWxzZSwKTGluZUhlaWdodD0xLjE1LApSaWNoVGV4",
"dD10cnVlLApUZXh0WEFsaWdubWVudD0iTGVmdCIsClNpemU9VURpbTIubmV3KDAsMCwwLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkF1dG9tYXRpY1NpemU9IlhZIiwKfSx7CmFmKCJVSVBhZGRpbmciLHsKUGFkZGluZ1RvcD1VRGltLm5ldygwLGFwLlBh",
"ZGRpbmcrMyksClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYXAuUGFkZGluZyszKSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsYXAuUGFkZGluZyszKSwKUGFkZGluZ0JvdHRvbT1VRGltLm5ldygwLGFwLlBhZGRpbmcrMyksCn0pCn0pCmFxLkZvbnQ9IkNvZGUiCgps",
"b2NhbCBhcj1hZigiU2Nyb2xsaW5nRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKQXV0b21hdGljQ2FudmFzU2l6ZT0iWCIsClNjcm9sbGluZ0RpcmVjdGlvbj0iWCIsCkVsYXN0aWNCZWhhdmlvcj0iTmV2",
"ZXIiLApDYW52YXNTaXplPVVEaW0yLm5ldygwLDAsMCwwKSwKU2Nyb2xsQmFyVGhpY2tuZXNzPTAsCn0sewphcQp9KQoKbG9jYWwgYXM9YWYoIlRleHRCdXR0b24iLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygwLDMwLDAsMzApLApQ",
"b3NpdGlvbj1VRGltMi5uZXcoMSwtYXAuUGFkZGluZy8yLDAsYXAuUGFkZGluZy8yKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMSwwKSwKVmlzaWJsZT1hbiBhbmQgdHJ1ZSBvciBmYWxzZSwKfSx7CmFlLk5ld1JvdW5kRnJhbWUoYXAuUmFkaXVzLTQsIlNxdWly",
"Y2xlIix7CgoKCkltYWdlQ29sb3IzPUNvbG9yMy5mcm9tSGV4IiNmZmZmZmYiLApJbWFnZVRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksClBvc2l0aW9uPVVEaW0yLm5ldygwLjUs",
"MCwwLjUsMCksCk5hbWU9IkJ1dHRvbiIsCn0sewphZigiVUlTY2FsZSIsewpTY2FsZT0xLAp9KSwKYWYoIkltYWdlTGFiZWwiLHsKSW1hZ2U9YWUuSWNvbiJjb3B5IlsxXSwKSW1hZ2VSZWN0U2l6ZT1hZS5JY29uImNvcHkiWzJdLkltYWdlUmVjdFNpemUsCkltYWdl",
"UmVjdE9mZnNldD1hZS5JY29uImNvcHkiWzJdLkltYWdlUmVjdFBvc2l0aW9uLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApTaXplPVVEaW0y",
"Lm5ldygwLDEyLDAsMTIpLAoKCgpJbWFnZUNvbG9yMz1Db2xvcjMuZnJvbUhleCIjZmZmZmZmIiwKSW1hZ2VUcmFuc3BhcmVuY3k9LjEsCn0pCn0pCn0pCgphZS5BZGRTaWduYWwoYXMuTW91c2VFbnRlcixmdW5jdGlvbigpCmFoKGFzLkJ1dHRvbiwuMDUse0ltYWdl",
"VHJhbnNwYXJlbmN5PS45NX0pOlBsYXkoKQphaChhcy5CdXR0b24uVUlTY2FsZSwuMDUse1NjYWxlPS45fSk6UGxheSgpCmVuZCkKYWUuQWRkU2lnbmFsKGFzLklucHV0RW5kZWQsZnVuY3Rpb24oKQphaChhcy5CdXR0b24sLjA4LHtJbWFnZVRyYW5zcGFyZW5jeT0x",
"fSk6UGxheSgpCmFoKGFzLkJ1dHRvbi5VSVNjYWxlLC4wOCx7U2NhbGU9MX0pOlBsYXkoKQplbmQpCgpsb2NhbCBhdD1hZS5OZXdSb3VuZEZyYW1lKGFwLlJhZGl1cywiU3F1aXJjbGUiLHsKCgoKSW1hZ2VDb2xvcjM9Q29sb3IzLmZyb21IZXgiIzIxMjEyMSIsCklt",
"YWdlVHJhbnNwYXJlbmN5PS4wMzUsClNpemU9VURpbTIubmV3KDEsMCwwLDIwKyhhcC5QYWRkaW5nKjIpKSwKQXV0b21hdGljU2l6ZT0iWSIsClBhcmVudD1hbSwKfSx7CmFlLk5ld1JvdW5kRnJhbWUoYXAuUmFkaXVzLCJTcXVpcmNsZU91dGxpbmUiLHsKU2l6ZT1V",
"RGltMi5uZXcoMSwwLDEsMCksCgoKCkltYWdlQ29sb3IzPUNvbG9yMy5mcm9tSGV4IiNmZmZmZmYiLApJbWFnZVRyYW5zcGFyZW5jeT0uOTU1LAp9KSwKYWYoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCks",
"CkF1dG9tYXRpY1NpemU9IlkiLAp9LHsKYWUuTmV3Um91bmRGcmFtZShhcC5SYWRpdXMsIlNxdWlyY2xlLVRMLVRSIix7CgoKCkltYWdlQ29sb3IzPUNvbG9yMy5mcm9tSGV4IiNmZmZmZmYiLApJbWFnZVRyYW5zcGFyZW5jeT0uOTYsClNpemU9VURpbTIubmV3KDEs",
"MCwwLDIwKyhhcC5QYWRkaW5nKjIpKSwKVmlzaWJsZT1hbCBhbmQgdHJ1ZSBvciBmYWxzZQp9LHsKYWYoIkltYWdlTGFiZWwiLHsKU2l6ZT1VRGltMi5uZXcoMCwxOCwwLDE4KSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApJbWFnZT0icmJ4YXNzZXRpZDovLzEz",
"MjQ2NDY5NDI5NDI2OSIsCgoKCkltYWdlQ29sb3IzPUNvbG9yMy5mcm9tSGV4IiNmZmZmZmYiLApJbWFnZVRyYW5zcGFyZW5jeT0uMiwKfSksCmFmKCJUZXh0TGFiZWwiLHsKVGV4dD1hbCwKCgoKVGV4dENvbG9yMz1Db2xvcjMuZnJvbUhleCIjZmZmZmZmIiwKVGV4",
"dFRyYW5zcGFyZW5jeT0uMiwKVGV4dFNpemU9MTYsCkF1dG9tYXRpY1NpemU9IlkiLApGb250RmFjZT1Gb250Lm5ldyhhZS5Gb250LEVudW0uRm9udFdlaWdodC5NZWRpdW0pLApUZXh0WEFsaWdubWVudD0iTGVmdCIsCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwK",
"VGV4dFRydW5jYXRlPSJBdEVuZCIsClNpemU9VURpbTIubmV3KDEsYXMgYW5kLTIwLShhcC5QYWRkaW5nKjIpLDAsMCkKfSksCmFmKCJVSVBhZGRpbmciLHsKClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYXAuUGFkZGluZyszKSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3",
"KDAsYXAuUGFkZGluZyszKSwKCn0pLAphZigiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCxhcC5QYWRkaW5nKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLAp9KQp9KSwKYXIsCmFmKCJVSUxp",
"c3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDApLApGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsCn0pCn0pLAphcywKfSkKCmFwLkNvZGVGcmFtZT1hdAoKYWUuQWRkU2lnbmFsKGFxOkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJUZXh0Qm91bmRzIixmdW5j",
"dGlvbigpCmFyLlNpemU9VURpbTIubmV3KDEsMCwwLChhcS5UZXh0Qm91bmRzLlkvKGFvIG9yIDEpKSsoKGFwLlBhZGRpbmcrMykqMikpCmVuZCkKCmZ1bmN0aW9uIGFwLlNldChhdSkKYXEuVGV4dD1hai5ydW4oYXUpCmVuZAoKZnVuY3Rpb24gYXAuRGVzdHJveSgp",
"CmF0OkRlc3Ryb3koKQphcD1uaWwKZW5kCgphcC5TZXQoYWspCgphZS5BZGRTaWduYWwoYXMuTW91c2VCdXR0b24xQ2xpY2ssZnVuY3Rpb24oKQppZiBhbiB0aGVuCmFuKCkKbG9jYWwgYXU9YWUuSWNvbiJjaGVjayIKYXMuQnV0dG9uLkltYWdlTGFiZWwuSW1hZ2U9",
"YXVbMV0KYXMuQnV0dG9uLkltYWdlTGFiZWwuSW1hZ2VSZWN0U2l6ZT1hdVsyXS5JbWFnZVJlY3RTaXplCmFzLkJ1dHRvbi5JbWFnZUxhYmVsLkltYWdlUmVjdE9mZnNldD1hdVsyXS5JbWFnZVJlY3RQb3NpdGlvbgoKdGFzay53YWl0KDEpCmxvY2FsIGF2PWFlLklj",
"b24iY29weSIKYXMuQnV0dG9uLkltYWdlTGFiZWwuSW1hZ2U9YXZbMV0KYXMuQnV0dG9uLkltYWdlTGFiZWwuSW1hZ2VSZWN0U2l6ZT1hdlsyXS5JbWFnZVJlY3RTaXplCmFzLkJ1dHRvbi5JbWFnZUxhYmVsLkltYWdlUmVjdE9mZnNldD1hdlsyXS5JbWFnZVJlY3RQ",
"b3NpdGlvbgplbmQKZW5kKQpyZXR1cm4gYXAKZW5kCgoKcmV0dXJuIGFhIGVuZCBmdW5jdGlvbiBhLk4oKQpsb2NhbCBhYT1hLmxvYWQnYidsb2NhbCBhZT0KYWEuTmV3CgoKbG9jYWwgYWY9YS5sb2FkJ00nCgpsb2NhbCBhaD17fQoKZnVuY3Rpb24gYWguTmV3KGFq",
"LGFrKQpsb2NhbCBhbD17Cl9fdHlwZT0iQ29kZSIsClRpdGxlPWFrLlRpdGxlLApDb2RlPWFrLkNvZGUsCk9uQ29weT1hay5PbkNvcHksCn0KCmxvY2FsIGFtPW5vdCBhbC5Mb2NrZWQKCgoKCgoKCgoKCgpsb2NhbCBhbj1hZi5OZXcoYWwuQ29kZSxhbC5UaXRsZSxh",
"ay5QYXJlbnQsZnVuY3Rpb24oKQppZiBhbSB0aGVuCmxvY2FsIGFuPWFsLlRpdGxlIG9yImNvZGUiCmxvY2FsIGFvLGFwPXBjYWxsKGZ1bmN0aW9uKCkKdG9jbGlwYm9hcmQoYWwuQ29kZSkKCmlmIGFsLk9uQ29weSB0aGVuIGFsLk9uQ29weSgpZW5kCmVuZCkKaWYg",
"bm90IGFvIHRoZW4KYWsuV2luZFVJOk5vdGlmeXsKVGl0bGU9IkVycm9yIiwKQ29udGVudD0iVGhlICIuLmFuLi4iIGlzIG5vdCBjb3BpZWQuIEVycm9yOiAiLi5hcCwKSWNvbj0ieCIsCkR1cmF0aW9uPTUsCn0KZW5kCmVuZAplbmQsYWsuV2luZFVJLlVJU2NhbGUs",
"YWwpCgpmdW5jdGlvbiBhbC5TZXRDb2RlKGFvLGFwKQphbi5TZXQoYXApCmFsLkNvZGU9YXAKZW5kCgpmdW5jdGlvbiBhbC5EZXN0cm95KGFvKQphbi5EZXN0cm95KCkKYWw9bmlsCmVuZAoKYWwuRWxlbWVudEZyYW1lPWFuLkNvZGVGcmFtZQoKcmV0dXJuIGFsLl9f",
"dHlwZSxhbAplbmQKCnJldHVybiBhaCBlbmQgZnVuY3Rpb24gYS5PKCkKbG9jYWwgYWE9YS5sb2FkJ2InCmxvY2FsIGFlPWFhLk5ldyBsb2NhbCBhZj0KYWEuVHdlZW4KCmxvY2FsIGFoPShjbG9uZXJlZiBvciBjbG9uZXJlZmVyZW5jZSBvciBmdW5jdGlvbihhaCly",
"ZXR1cm4gYWggZW5kKQoKbG9jYWwgYWo9YWgoZ2FtZTpHZXRTZXJ2aWNlIlVzZXJJbnB1dFNlcnZpY2UiKQphaChnYW1lOkdldFNlcnZpY2UiVG91Y2hJbnB1dFNlcnZpY2UiKQpsb2NhbCBhaz1haChnYW1lOkdldFNlcnZpY2UiUnVuU2VydmljZSIpCmxvY2FsIGFs",
"PWFoKGdhbWU6R2V0U2VydmljZSJQbGF5ZXJzIikKCmxvY2FsIGFtPWFrLlJlbmRlclN0ZXBwZWQKbG9jYWwgYW49YWwuTG9jYWxQbGF5ZXIKbG9jYWwgYW89YW46R2V0TW91c2UoKQoKbG9jYWwgYXA9YS5sb2FkJ2onLk5ldwpsb2NhbCBhcT1hLmxvYWQnaycuTmV3",
"Cgpsb2NhbCBhcj17ClVJQ29ybmVyPTksCgp9CgpmdW5jdGlvbiBhci5Db2xvcnBpY2tlcihhcyxhdCxhdSxhdikKbG9jYWwgYXc9ewpfX3R5cGU9IkNvbG9ycGlja2VyIiwKVGl0bGU9YXQuVGl0bGUsCkRlc2M9YXQuRGVzYywKRGVmYXVsdD1hdC5EZWZhdWx0LApD",
"YWxsYmFjaz1hdC5DYWxsYmFjaywKVHJhbnNwYXJlbmN5PWF0LlRyYW5zcGFyZW5jeSwKVUlFbGVtZW50cz1hdC5VSUVsZW1lbnRzLAoKVGV4dFBhZGRpbmc9MTAsCn0KCmZ1bmN0aW9uIGF3LlNldEhTVkZyb21SR0IoYXgsYXkpCmxvY2FsIGF6LGFBLGFCPUNvbG9y",
"My50b0hTVihheSkKYXcuSHVlPWF6CmF3LlNhdD1hQQphdy5WaWI9YUIKZW5kCgphdzpTZXRIU1ZGcm9tUkdCKGF3LkRlZmF1bHQpCgpsb2NhbCBheD1hLmxvYWQnbCcuSW5pdChhdSkKbG9jYWwgYXk9YXguQ3JlYXRlKCkKCmF3LkNvbG9ycGlja2VyRnJhbWU9YXkK",
"CmF5LlVJRWxlbWVudHMuTWFpbi5TaXplPVVEaW0yLm5ldygxLDAsMCwwKQoKCgpsb2NhbCBheixhQSxhQj1hdy5IdWUsYXcuU2F0LGF3LlZpYgoKYXcuVUlFbGVtZW50cy5UaXRsZT1hZSgiVGV4dExhYmVsIix7ClRleHQ9YXcuVGl0bGUsClRleHRTaXplPTIwLApG",
"b250RmFjZT1Gb250Lm5ldyhhYS5Gb250LEVudW0uRm9udFdlaWdodC5TZW1pQm9sZCksClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiCn0s",
"CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUGFyZW50PWF5LlVJRWxlbWVudHMuTWFpbgp9LHsKYWUoIlVJUGFkZGluZyIsewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAsYXcuVGV4dFBhZGRpbmcvMiksClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYXcuVGV4dFBhZGRp",
"bmcvMiksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLGF3LlRleHRQYWRkaW5nLzIpLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsYXcuVGV4dFBhZGRpbmcvMiksCn0pCn0pCgoKCgoKbG9jYWwgYUM9YWUoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDAsMTQsMCwx",
"NCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMCwwKSwKUGFyZW50PUh1ZURyYWdIb2xkZXIsCkJhY2tncm91bmRDb2xvcjM9YXcuRGVmYXVsdAp9LHsKYWUoIlVJU3Ryb2tlIix7ClRoaWNrbmVzcz0y",
"LApUcmFuc3BhcmVuY3k9LjEsClRoZW1lVGFnPXsKQ29sb3I9IlRleHQiLAp9LAp9KSwKYWUoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygxLDApLAp9KQp9KQoKYXcuVUlFbGVtZW50cy5TYXRWaWJNYXA9YWUoIkltYWdlTGFiZWwiLHsKU2l6ZT1V",
"RGltMi5mcm9tT2Zmc2V0KDE2MCwxNTgpLApQb3NpdGlvbj1VRGltMi5mcm9tT2Zmc2V0KDAsNDArYXcuVGV4dFBhZGRpbmcpLApJbWFnZT0icmJ4YXNzZXRpZDovLzQxNTU4MDEyNTIiLApCYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5mcm9tSFNWKGF6LDEsMSksCkJh",
"Y2tncm91bmRUcmFuc3BhcmVuY3k9MCwKUGFyZW50PWF5LlVJRWxlbWVudHMuTWFpbiwKfSx7CmFlKCJVSUNvcm5lciIsewpDb3JuZXJSYWRpdXM9VURpbS5uZXcoMCw4KSwKfSksCmFhLk5ld1JvdW5kRnJhbWUoOCwiU3F1aXJjbGVPdXRsaW5lIix7ClRoZW1lVGFn",
"PXsKSW1hZ2VDb2xvcjM9Ik91dGxpbmUiLAp9LApTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VUcmFuc3BhcmVuY3k9Ljg1LApaSW5kZXg9OTk5OTksCn0sewphZSgiVUlHcmFkaWVudCIsewpSb3RhdGlvbj00NSwKQ29sb3I9Q29sb3JTZXF1ZW5jZS5uZXd7",
"CkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMC4wLENvbG9yMy5mcm9tUkdCKDI1NSwyNTUsMjU1KSksCkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LENvbG9yMy5mcm9tUkdCKDI1NSwyNTUsMjU1KSksCkNvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoMS4w",
"LENvbG9yMy5mcm9tUkdCKDI1NSwyNTUsMjU1KSksCn0sClRyYW5zcGFyZW5jeT1OdW1iZXJTZXF1ZW5jZS5uZXd7Ck51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMCwwLjEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsMSksCk51bWJlclNlcXVl",
"bmNlS2V5cG9pbnQubmV3KDEuMCwwLjEpLAp9Cn0pCn0pLAoKYUMsCn0pCgphdy5VSUVsZW1lbnRzLklucHV0cz1hZSgiRnJhbWUiLHsKQXV0b21hdGljU2l6ZT0iWFkiLApTaXplPVVEaW0yLm5ldygwLDAsMCwwKSwKUG9zaXRpb249VURpbTIuZnJvbU9mZnNldChh",
"dy5UcmFuc3BhcmVuY3kgYW5kIDI0MCBvciAyMTAsNDArYXcuVGV4dFBhZGRpbmcpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBhcmVudD1heS5VSUVsZW1lbnRzLk1haW4KfSx7CmFlKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDQpLApG",
"aWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsCn0pCn0pCgoKCgoKbG9jYWwgYUQ9YWUoIkZyYW1lIix7CkJhY2tncm91bmRDb2xvcjM9YXcuRGVmYXVsdCwKU2l6ZT1VRGltMi5mcm9tU2NhbGUoMSwxKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT1hdy5UcmFuc3BhcmVu",
"Y3ksCn0sewphZSgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsOCksCn0pLAp9KQoKYWUoIkltYWdlTGFiZWwiLHsKSW1hZ2U9Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMDQyMzE1MjIiLApJbWFnZVRyYW5zcGFyZW5jeT0w",
"LjQ1LApTY2FsZVR5cGU9RW51bS5TY2FsZVR5cGUuVGlsZSwKVGlsZVNpemU9VURpbTIuZnJvbU9mZnNldCg0MCw0MCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUG9zaXRpb249VURpbTIuZnJvbU9mZnNldCg4NSwyMDgrYXcuVGV4dFBhZGRpbmcpLApTaXpl",
"PVVEaW0yLmZyb21PZmZzZXQoNzUsMjQpLApQYXJlbnQ9YXkuVUlFbGVtZW50cy5NYWluLAp9LHsKYWUoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygwLDgpLAp9KSwKYWEuTmV3Um91bmRGcmFtZSg4LCJTcXVpcmNsZU91dGxpbmUiLHsKVGhlbWVU",
"YWc9ewpJbWFnZUNvbG9yMz0iT3V0bGluZSIsCn0sClNpemU9VURpbTIubmV3KDEsMCwxLDApLApJbWFnZVRyYW5zcGFyZW5jeT0uODUsClpJbmRleD05OTk5OSwKfSx7CmFlKCJVSUdyYWRpZW50Iix7ClJvdGF0aW9uPTYwLApDb2xvcj1Db2xvclNlcXVlbmNlLm5l",
"d3sKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygx",
"LjAsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKfSwKVHJhbnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ld3sKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC4wLDAuMSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSwxKSwKTnVtYmVyU2Vx",
"dWVuY2VLZXlwb2ludC5uZXcoMS4wLDAuMSksCn0KfSkKfSksCgoKCgoKCgphRCwKfSkKCmxvY2FsIGFFPWFlKCJGcmFtZSIsewpCYWNrZ3JvdW5kQ29sb3IzPWF3LkRlZmF1bHQsClNpemU9VURpbTIuZnJvbVNjYWxlKDEsMSksCkJhY2tncm91bmRUcmFuc3BhcmVu",
"Y3k9MCwKWkluZGV4PTksCn0sewphZSgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsOCksCn0pLAp9KQoKYWUoIkltYWdlTGFiZWwiLHsKSW1hZ2U9Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMDQyMzE1MjIiLApJbWFnZVRy",
"YW5zcGFyZW5jeT0wLjQ1LApTY2FsZVR5cGU9RW51bS5TY2FsZVR5cGUuVGlsZSwKVGlsZVNpemU9VURpbTIuZnJvbU9mZnNldCg0MCw0MCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUG9zaXRpb249VURpbTIuZnJvbU9mZnNldCgwLDIwOCthdy5UZXh0UGFk",
"ZGluZyksClNpemU9VURpbTIuZnJvbU9mZnNldCg3NSwyNCksClBhcmVudD1heS5VSUVsZW1lbnRzLk1haW4sCn0sewphZSgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsOCksCn0pLAoKCgoKCgoKYWEuTmV3Um91bmRGcmFtZSg4LCJTcXVpcmNs",
"ZU91dGxpbmUiLHsKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iT3V0bGluZSIsCn0sClNpemU9VURpbTIubmV3KDEsMCwxLDApLApJbWFnZVRyYW5zcGFyZW5jeT0uODUsClpJbmRleD05OTk5OSwKfSx7CmFlKCJVSUdyYWRpZW50Iix7ClJvdGF0aW9uPTYwLApDb2xv",
"cj1Db2xvclNlcXVlbmNlLm5ld3sKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKQ29sb3JTZXF1",
"ZW5jZUtleXBvaW50Lm5ldygxLjAsQ29sb3IzLmZyb21SR0IoMjU1LDI1NSwyNTUpKSwKfSwKVHJhbnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ld3sKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC4wLDAuMSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3",
"KDAuNSwxKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMS4wLDAuMSksCn0KfSkKfSksCmFFLAp9KQoKbG9jYWwgYUY9e30KCmZvciBiPTAsMSwwLjEgZG8KdGFibGUuaW5zZXJ0KGFGLENvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoYixDb2xvcjMuZnJvbUhT",
"VihiLDEsMSkpKQplbmQKCmxvY2FsIGI9YWUoIlVJR3JhZGllbnQiLHsKQ29sb3I9Q29sb3JTZXF1ZW5jZS5uZXcoYUYpLApSb3RhdGlvbj05MCwKfSkKCmxvY2FsIGQ9YWUoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApQb3NpdGlvbj1VRGltMi5u",
"ZXcoMCwwLDAsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKfSkKCmxvY2FsIGY9YWUoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDAsMTQsMCwxNCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAs",
"MCwwKSwKUGFyZW50PWQsCgoKQmFja2dyb3VuZENvbG9yMz1hdy5EZWZhdWx0Cn0sewphZSgiVUlTdHJva2UiLHsKVGhpY2tuZXNzPTIsClRyYW5zcGFyZW5jeT0uMSwKVGhlbWVUYWc9ewpDb2xvcj0iVGV4dCIsCn0sCn0pLAphZSgiVUlDb3JuZXIiLHsKQ29ybmVy",
"UmFkaXVzPVVEaW0ubmV3KDEsMCksCn0pCn0pCgpsb2NhbCBnPWFlKCJGcmFtZSIsewpTaXplPVVEaW0yLmZyb21PZmZzZXQoNiwxOTIpLApQb3NpdGlvbj1VRGltMi5mcm9tT2Zmc2V0KDE4MCw0MCthdy5UZXh0UGFkZGluZyksClBhcmVudD1heS5VSUVsZW1lbnRz",
"Lk1haW4sCn0sewphZSgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDEsMCksCn0pLApiLApkLAp9KQoKCmZ1bmN0aW9uIENyZWF0ZU5ld0lucHV0KGgsaikKbG9jYWwgbD1hcShoLG5pbCxhdy5VSUVsZW1lbnRzLklucHV0cykKCmFlKCJUZXh0TGFi",
"ZWwiLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApUZXh0VHJhbnNwYXJlbmN5PS40LApUZXh0U2l6ZT0xNywKRm9udEZhY2U9Rm9udC5uZXcoYWEuRm9udCxFbnVtLkZvbnRXZWlnaHQuUmVndWxhciksCkF1dG9tYXRpY1NpemU9IlhZIiwKVGhlbWVUYWc9ewpU",
"ZXh0Q29sb3IzPSJQbGFjZWhvbGRlciIsCn0sCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDEsMC41KSwKUG9zaXRpb249VURpbTIubmV3KDEsLTEyLDAuNSwwKSwKUGFyZW50PWwuRnJhbWUsClRleHQ9aCwKfSkKCmFlKCJVSVNjYWxlIix7ClBhcmVudD1sLApTY2Fs",
"ZT0uODUsCn0pCgpsLkZyYW1lLkZyYW1lLlRleHRCb3guVGV4dD1qCmwuU2l6ZT1VRGltMi5uZXcoMCwxNTAsMCw0MikKCnJldHVybiBsCmVuZAoKbG9jYWwgZnVuY3Rpb24gVG9SR0IoaCkKcmV0dXJuewpSPW1hdGguZmxvb3IoaC5SKjI1NSksCkc9bWF0aC5mbG9v",
"cihoLkcqMjU1KSwKQj1tYXRoLmZsb29yKGguQioyNTUpCn0KZW5kCgpsb2NhbCBoPUNyZWF0ZU5ld0lucHV0KCJIZXgiLCIjIi4uYXcuRGVmYXVsdDpUb0hleCgpKQoKbG9jYWwgaj1DcmVhdGVOZXdJbnB1dCgiUmVkIixUb1JHQihhdy5EZWZhdWx0KS5SKQpsb2Nh",
"bCBsPUNyZWF0ZU5ld0lucHV0KCJHcmVlbiIsVG9SR0IoYXcuRGVmYXVsdCkuRykKbG9jYWwgbT1DcmVhdGVOZXdJbnB1dCgiQmx1ZSIsVG9SR0IoYXcuRGVmYXVsdCkuQikKbG9jYWwgcAppZiBhdy5UcmFuc3BhcmVuY3kgdGhlbgpwPUNyZWF0ZU5ld0lucHV0KCJB",
"bHBoYSIsKCgxLWF3LlRyYW5zcGFyZW5jeSkqMTAwKS4uIiUiKQplbmQKCmxvY2FsIHI9YWUoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDQwKSwKQXV0b21hdGljU2l6ZT0iWSIsClBvc2l0aW9uPVVEaW0yLm5ldygwLDAsMCwyNTQrYXcuVGV4dFBhZGRp",
"bmcpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBhcmVudD1heS5VSUVsZW1lbnRzLk1haW4sCkxheW91dE9yZGVyPTQsCn0sewphZSgiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCw2KSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsCkhv",
"cml6b250YWxBbGlnbm1lbnQ9IlJpZ2h0IiwKfSksCgoKCgoKCn0pCgpsb2NhbCB1PXsKewpUaXRsZT0iQ2FuY2VsIiwKVmFyaWFudD0iU2Vjb25kYXJ5IiwKQ2FsbGJhY2s9ZnVuY3Rpb24oKWVuZAp9LAp7ClRpdGxlPSJBcHBseSIsCkljb249ImNoZXZyb24tcmln",
"aHQiLApWYXJpYW50PSJQcmltYXJ5IiwKQ2FsbGJhY2s9ZnVuY3Rpb24oKWF2KENvbG9yMy5mcm9tSFNWKGF3Lkh1ZSxhdy5TYXQsYXcuVmliKSxhdy5UcmFuc3BhcmVuY3kpZW5kCn0KfQoKZm9yIHYseCBpbiBuZXh0LHUgZG8KbG9jYWwgQj1hcCh4LlRpdGxlLHgu",
"SWNvbix4LkNhbGxiYWNrLHguVmFyaWFudCxyLGF5LGZhbHNlKQpCLlNpemU9VURpbTIubmV3KDAuNSwtMywwLDQwKQpCLkF1dG9tYXRpY1NpemU9Ik5vbmUiCmVuZAoKCgpsb2NhbCBCLEMsRgppZiBhdy5UcmFuc3BhcmVuY3kgdGhlbgpsb2NhbCBHPWFlKCJGcmFt",
"ZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKUG9zaXRpb249VURpbTIuZnJvbU9mZnNldCgwLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0pCgpDPWFlKCJJbWFnZUxhYmVsIix7ClNpemU9VURpbTIubmV3KDAsMTQsMCwxNCksCkFuY2hvclBvaW50",
"PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMCwwKSwKVGhlbWVUYWc9ewpCYWNrZ3JvdW5kQ29sb3IzPSJUZXh0IiwKfSwKUGFyZW50PUcsCgp9LHsKYWUoIlVJU3Ryb2tlIix7ClRoaWNrbmVzcz0yLApUcmFuc3BhcmVuY3k9",
"LjEsClRoZW1lVGFnPXsKQ29sb3I9IlRleHQiLAp9LAp9KSwKYWUoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygxLDApLAp9KQoKfSkKCkY9YWUoIkZyYW1lIix7ClNpemU9VURpbTIuZnJvbVNjYWxlKDEsMSksCn0sewphZSgiVUlHcmFkaWVudCIs",
"ewpUcmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLDApLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLDEpLAp9LApSb3RhdGlvbj0yNzAsCn0pLAphZSgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVz",
"PVVEaW0ubmV3KDAsNiksCn0pLAp9KQoKQj1hZSgiRnJhbWUiLHsKU2l6ZT1VRGltMi5mcm9tT2Zmc2V0KDYsMTkyKSwKUG9zaXRpb249VURpbTIuZnJvbU9mZnNldCgyMTAsNDArYXcuVGV4dFBhZGRpbmcpLApQYXJlbnQ9YXkuVUlFbGVtZW50cy5NYWluLApCYWNr",
"Z3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewphZSgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDEsMCksCn0pLAphZSgiSW1hZ2VMYWJlbCIsewpJbWFnZT0icmJ4YXNzZXRpZDovLzE0MjA0MjMxNTIyIiwKSW1hZ2VUcmFuc3BhcmVuY3k9MC40NSwK",
"U2NhbGVUeXBlPUVudW0uU2NhbGVUeXBlLlRpbGUsClRpbGVTaXplPVVEaW0yLmZyb21PZmZzZXQoNDAsNDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIuZnJvbVNjYWxlKDEsMSksCn0sewphZSgiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVz",
"PVVEaW0ubmV3KDEsMCksCn0pLAp9KSwKRiwKRywKfSkKZW5kCgpmdW5jdGlvbiBhdy5Sb3VuZChHLEgsSikKaWYgSj09MCB0aGVuCnJldHVybiBtYXRoLmZsb29yKEgpCmVuZApIPXRvc3RyaW5nKEgpCnJldHVybiBIOmZpbmQiJS4iYW5kIHRvbnVtYmVyKEg6c3Vi",
"KDEsSDpmaW5kIiUuIitKKSlvciBICmVuZAoKCmZ1bmN0aW9uIGF3LlVwZGF0ZShHLEgsSikKaWYgSCB0aGVuIGF6LGFBLGFCPUNvbG9yMy50b0hTVihIKWVsc2UgYXosYUEsYUI9YXcuSHVlLGF3LlNhdCxhdy5WaWIgZW5kCgphdy5VSUVsZW1lbnRzLlNhdFZpYk1h",
"cC5CYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5mcm9tSFNWKGF6LDEsMSkKYUMuUG9zaXRpb249VURpbTIubmV3KGFBLDAsMS1hQiwwKQphQy5CYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5mcm9tSFNWKGF6LGFBLGFCKQphRS5CYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5m",
"cm9tSFNWKGF6LGFBLGFCKQpmLkJhY2tncm91bmRDb2xvcjM9Q29sb3IzLmZyb21IU1YoYXosMSwxKQpmLlBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCxheiwwKQoKaC5GcmFtZS5GcmFtZS5UZXh0Qm94LlRleHQ9IiMiLi5Db2xvcjMuZnJvbUhTVihheixhQSxhQik6",
"VG9IZXgoKQpqLkZyYW1lLkZyYW1lLlRleHRCb3guVGV4dD1Ub1JHQihDb2xvcjMuZnJvbUhTVihheixhQSxhQikpLlIKbC5GcmFtZS5GcmFtZS5UZXh0Qm94LlRleHQ9VG9SR0IoQ29sb3IzLmZyb21IU1YoYXosYUEsYUIpKS5HCm0uRnJhbWUuRnJhbWUuVGV4dEJv",
"eC5UZXh0PVRvUkdCKENvbG9yMy5mcm9tSFNWKGF6LGFBLGFCKSkuQgoKaWYgSiBvciBhdy5UcmFuc3BhcmVuY3kgdGhlbgphRS5CYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PWF3LlRyYW5zcGFyZW5jeSBvciBKCkYuQmFja2dyb3VuZENvbG9yMz1Db2xvcjMuZnJvbUhT",
"VihheixhQSxhQikKQy5CYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5mcm9tSFNWKGF6LGFBLGFCKQpDLkJhY2tncm91bmRUcmFuc3BhcmVuY3k9YXcuVHJhbnNwYXJlbmN5IG9yIEoKQy5Qb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMS1hdy5UcmFuc3BhcmVuY3kgb3Ig",
"SiwwKQpwLkZyYW1lLkZyYW1lLlRleHRCb3guVGV4dD1hdzpSb3VuZCgoMS1hdy5UcmFuc3BhcmVuY3kgb3IgSikqMTAwLDApLi4iJSIKZW5kCmVuZAoKYXc6VXBkYXRlKGF3LkRlZmF1bHQsYXcuVHJhbnNwYXJlbmN5KQoKCgoKbG9jYWwgZnVuY3Rpb24gR2V0UkdC",
"KCkKbG9jYWwgRz1Db2xvcjMuZnJvbUhTVihhdy5IdWUsYXcuU2F0LGF3LlZpYikKcmV0dXJue1I9bWF0aC5mbG9vcihHLnIqMjU1KSxHPW1hdGguZmxvb3IoRy5nKjI1NSksQj1tYXRoLmZsb29yKEcuYioyNTUpfQplbmQKCgoKbG9jYWwgZnVuY3Rpb24gY2xhbXAo",
"RyxILEopCnJldHVybiBtYXRoLmNsYW1wKHRvbnVtYmVyKEcpb3IgMCxILEopCmVuZAoKYWEuQWRkU2lnbmFsKGguRnJhbWUuRnJhbWUuVGV4dEJveC5Gb2N1c0xvc3QsZnVuY3Rpb24oRykKaWYgRyB0aGVuCmxvY2FsIEg9aC5GcmFtZS5GcmFtZS5UZXh0Qm94LlRl",
"eHQ6Z3N1YigiIyIsIiIpCmxvY2FsIEosTD1wY2FsbChDb2xvcjMuZnJvbUhleCxIKQppZiBKIGFuZCB0eXBlb2YoTCk9PSJDb2xvcjMidGhlbgphdy5IdWUsYXcuU2F0LGF3LlZpYj1Db2xvcjMudG9IU1YoTCkKYXc6VXBkYXRlKCkKYXcuRGVmYXVsdD1MCmVuZApl",
"bmQKZW5kKQoKbG9jYWwgZnVuY3Rpb24gdXBkYXRlQ29sb3JGcm9tSW5wdXQoRyxIKQphYS5BZGRTaWduYWwoRy5GcmFtZS5GcmFtZS5UZXh0Qm94LkZvY3VzTG9zdCxmdW5jdGlvbihKKQppZiBKIHRoZW4KbG9jYWwgTD1HLkZyYW1lLkZyYW1lLlRleHRCb3gKbG9j",
"YWwgTT1HZXRSR0IoKQpsb2NhbCBOPWNsYW1wKEwuVGV4dCwwLDI1NSkKTC5UZXh0PXRvc3RyaW5nKE4pCgpNW0hdPU4KbG9jYWwgTz1Db2xvcjMuZnJvbVJHQihNLlIsTS5HLE0uQikKYXcuSHVlLGF3LlNhdCxhdy5WaWI9Q29sb3IzLnRvSFNWKE8pCmF3OlVwZGF0",
"ZSgpCmVuZAplbmQpCmVuZAoKdXBkYXRlQ29sb3JGcm9tSW5wdXQoaiwiUiIpCnVwZGF0ZUNvbG9yRnJvbUlucHV0KGwsIkciKQp1cGRhdGVDb2xvckZyb21JbnB1dChtLCJCIikKCmlmIGF3LlRyYW5zcGFyZW5jeSB0aGVuCmFhLkFkZFNpZ25hbChwLkZyYW1lLkZy",
"YW1lLlRleHRCb3guRm9jdXNMb3N0LGZ1bmN0aW9uKEcpCmlmIEcgdGhlbgpsb2NhbCBIPXAuRnJhbWUuRnJhbWUuVGV4dEJveApsb2NhbCBKPWNsYW1wKEguVGV4dCwwLDEwMCkKSC5UZXh0PXRvc3RyaW5nKEopCgphdy5UcmFuc3BhcmVuY3k9MS1KKjAuMDEKYXc6",
"VXBkYXRlKG5pbCxhdy5UcmFuc3BhcmVuY3kpCmVuZAplbmQpCmVuZAoKCgpsb2NhbCBHPWF3LlVJRWxlbWVudHMuU2F0VmliTWFwCmFhLkFkZFNpZ25hbChHLklucHV0QmVnYW4sZnVuY3Rpb24oSCkKaWYgSC5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5",
"cGUuTW91c2VCdXR0b24xIG9yIEguVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoIHRoZW4Kd2hpbGUgYWo6SXNNb3VzZUJ1dHRvblByZXNzZWQoRW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlQnV0dG9uMSlkbwpsb2NhbCBKPUcuQWJzb2x1dGVQ",
"b3NpdGlvbi5YCmxvY2FsIEw9SitHLkFic29sdXRlU2l6ZS5YCmxvY2FsIE09bWF0aC5jbGFtcChhby5YLEosTCkKCmxvY2FsIE49Ry5BYnNvbHV0ZVBvc2l0aW9uLlkKbG9jYWwgTz1OK0cuQWJzb2x1dGVTaXplLlkKbG9jYWwgUD1tYXRoLmNsYW1wKGFvLlksTixP",
"KQoKYXcuU2F0PShNLUopLyhMLUopCmF3LlZpYj0xLSgoUC1OKS8oTy1OKSkKYXc6VXBkYXRlKCkKCmFtOldhaXQoKQplbmQKZW5kCmVuZCkKCmFhLkFkZFNpZ25hbChnLklucHV0QmVnYW4sZnVuY3Rpb24oSCkKaWYgSC5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJ",
"bnB1dFR5cGUuTW91c2VCdXR0b24xIG9yIEguVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLlRvdWNoIHRoZW4Kd2hpbGUgYWo6SXNNb3VzZUJ1dHRvblByZXNzZWQoRW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlQnV0dG9uMSlkbwpsb2NhbCBKPWcuQWJz",
"b2x1dGVQb3NpdGlvbi5ZCmxvY2FsIEw9SitnLkFic29sdXRlU2l6ZS5ZCmxvY2FsIE09bWF0aC5jbGFtcChhby5ZLEosTCkKCmF3Lkh1ZT0oKE0tSikvKEwtSikpCmF3OlVwZGF0ZSgpCgphbTpXYWl0KCkKZW5kCmVuZAplbmQpCgppZiBhdy5UcmFuc3BhcmVuY3kg",
"dGhlbgphYS5BZGRTaWduYWwoQi5JbnB1dEJlZ2FuLGZ1bmN0aW9uKEgpCmlmIEguVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlQnV0dG9uMSBvciBILlVzZXJJbnB1dFR5cGU9PUVudW0uVXNlcklucHV0VHlwZS5Ub3VjaCB0aGVuCndoaWxl",
"IGFqOklzTW91c2VCdXR0b25QcmVzc2VkKEVudW0uVXNlcklucHV0VHlwZS5Nb3VzZUJ1dHRvbjEpZG8KbG9jYWwgSj1CLkFic29sdXRlUG9zaXRpb24uWQpsb2NhbCBMPUorQi5BYnNvbHV0ZVNpemUuWQpsb2NhbCBNPW1hdGguY2xhbXAoYW8uWSxKLEwpCgphdy5U",
"cmFuc3BhcmVuY3k9MS0oKE0tSikvKEwtSikpCmF3OlVwZGF0ZSgpCgphbTpXYWl0KCkKZW5kCmVuZAplbmQpCmVuZAoKcmV0dXJuIGF3CmVuZAoKZnVuY3Rpb24gYXIuTmV3KGFzLGF0KQpsb2NhbCBhdT17Cl9fdHlwZT0iQ29sb3JwaWNrZXIiLApUaXRsZT1hdC5U",
"aXRsZSBvciJDb2xvcnBpY2tlciIsCkRlc2M9YXQuRGVzYyBvciBuaWwsCkxvY2tlZD1hdC5Mb2NrZWQgb3IgZmFsc2UsCkRlZmF1bHQ9YXQuRGVmYXVsdCBvciBDb2xvcjMubmV3KDEsMSwxKSwKQ2FsbGJhY2s9YXQuQ2FsbGJhY2sgb3IgZnVuY3Rpb24oKWVuZCwK",
"ClVJU2NhbGU9YXQuVUlTY2FsZSwKVHJhbnNwYXJlbmN5PWF0LlRyYW5zcGFyZW5jeSwKVUlFbGVtZW50cz17fQp9Cgpsb2NhbCBhdj10cnVlCgoKCmF1LkNvbG9ycGlja2VyRnJhbWU9YS5sb2FkJ3onewpUaXRsZT1hdS5UaXRsZSwKRGVzYz1hdS5EZXNjLApQYXJl",
"bnQ9YXQuUGFyZW50LApUZXh0T2Zmc2V0PTQwLApIb3Zlcj1mYWxzZSwKVGFiPWF0LlRhYiwKSW5kZXg9YXQuSW5kZXgsCldpbmRvdz1hdC5XaW5kb3csCkVsZW1lbnRUYWJsZT1hdSwKUGFyZW50Q29uZmlnPWF0LAp9CgphdS5VSUVsZW1lbnRzLkNvbG9ycGlja2Vy",
"PWFhLk5ld1JvdW5kRnJhbWUoYXIuVUlDb3JuZXIsIlNxdWlyY2xlIix7CkltYWdlVHJhbnNwYXJlbmN5PTAsCkFjdGl2ZT10cnVlLApJbWFnZUNvbG9yMz1hdS5EZWZhdWx0LApQYXJlbnQ9YXUuQ29sb3JwaWNrZXJGcmFtZS5VSUVsZW1lbnRzLk1haW4sClNpemU9",
"VURpbTIubmV3KDAsMjYsMCwyNiksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDEsMCksClBvc2l0aW9uPVVEaW0yLm5ldygxLDAsMCwwKSwKWkluZGV4PTIKfSxuaWwsdHJ1ZSkKCgpmdW5jdGlvbiBhdS5Mb2NrKGF3KQphdS5Mb2NrZWQ9dHJ1ZQphdj1mYWxzZQpy",
"ZXR1cm4gYXUuQ29sb3JwaWNrZXJGcmFtZTpMb2NrKCkKZW5kCmZ1bmN0aW9uIGF1LlVubG9jayhhdykKYXUuTG9ja2VkPWZhbHNlCmF2PXRydWUKcmV0dXJuIGF1LkNvbG9ycGlja2VyRnJhbWU6VW5sb2NrKCkKZW5kCgppZiBhdS5Mb2NrZWQgdGhlbgphdTpMb2Nr",
"KCkKZW5kCgoKZnVuY3Rpb24gYXUuVXBkYXRlKGF3LGF4LGF5KQphdS5VSUVsZW1lbnRzLkNvbG9ycGlja2VyLkltYWdlVHJhbnNwYXJlbmN5PWF5IG9yIDAKYXUuVUlFbGVtZW50cy5Db2xvcnBpY2tlci5JbWFnZUNvbG9yMz1heAphdS5EZWZhdWx0PWF4CmlmIGF5",
"IHRoZW4KYXUuVHJhbnNwYXJlbmN5PWF5CmVuZAplbmQKCmZ1bmN0aW9uIGF1LlNldChhdyxheCxheSkKcmV0dXJuIGF1OlVwZGF0ZShheCxheSkKZW5kCgphYS5BZGRTaWduYWwoYXUuVUlFbGVtZW50cy5Db2xvcnBpY2tlci5Nb3VzZUJ1dHRvbjFDbGljayxmdW5j",
"dGlvbigpCmlmIGF2IHRoZW4KYXI6Q29sb3JwaWNrZXIoYXUsYXQuV2luZG93LGZ1bmN0aW9uKGF3LGF4KQphdTpVcGRhdGUoYXcsYXgpCmF1LkRlZmF1bHQ9YXcKYXUuVHJhbnNwYXJlbmN5PWF4CmFhLlNhZmVDYWxsYmFjayhhdS5DYWxsYmFjayxhdyxheCkKZW5k",
"KS5Db2xvcnBpY2tlckZyYW1lOk9wZW4oKQplbmQKZW5kKQoKcmV0dXJuIGF1Ll9fdHlwZSxhdQplbmQKCnJldHVybiBhciBlbmQgZnVuY3Rpb24gYS5QKCkKbG9jYWwgYWE9YS5sb2FkJ2InCmxvY2FsIGFlPWFhLk5ldwpsb2NhbCBhZj1hYS5Ud2VlbgoKbG9jYWwg",
"YWg9e30KCmZ1bmN0aW9uIGFoLk5ldyhhaixhaykKbG9jYWwgYWw9ewpfX3R5cGU9IlNlY3Rpb24iLApUaXRsZT1hay5UaXRsZSBvciJTZWN0aW9uIiwKSWNvbj1hay5JY29uLApUZXh0WEFsaWdubWVudD1hay5UZXh0WEFsaWdubWVudCBvciJMZWZ0IiwKVGV4dFNp",
"emU9YWsuVGV4dFNpemUgb3IgMTksCkJveD1hay5Cb3ggb3IgZmFsc2UsCkZvbnRXZWlnaHQ9YWsuRm9udFdlaWdodCBvciBFbnVtLkZvbnRXZWlnaHQuU2VtaUJvbGQsClRleHRUcmFuc3BhcmVuY3k9YWsuVGV4dFRyYW5zcGFyZW5jeSBvciAwLjA1LApPcGVuZWQ9",
"YWsuT3BlbmVkIG9yIGZhbHNlLApVSUVsZW1lbnRzPXt9LAoKSGVhZGVyU2l6ZT00MiwKSWNvblNpemU9MjAsClBhZGRpbmc9MTAsCgpFbGVtZW50cz17fSwKCkV4cGFuZGFibGU9ZmFsc2UsCn0KCmxvY2FsIGFtCgoKZnVuY3Rpb24gYWwuU2V0SWNvbihhbixhbykK",
"YWwuSWNvbj1hbyBvciBuaWwKaWYgYW0gdGhlbiBhbTpEZXN0cm95KCllbmQKaWYgYW8gdGhlbgphbT1hYS5JbWFnZSgKYW8sCmFvLi4iOiIuLmFsLlRpdGxlLAowLAphay5XaW5kb3cuRm9sZGVyLAphbC5fX3R5cGUsCnRydWUKKQphbS5TaXplPVVEaW0yLm5ldygw",
"LGFsLkljb25TaXplLDAsYWwuSWNvblNpemUpCmVuZAplbmQKCmxvY2FsIGFuPWFlKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygwLGFsLkljb25TaXplLDAsYWwuSWNvblNpemUpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClZpc2libGU9ZmFsc2UKfSx7CmFl",
"KCJJbWFnZUxhYmVsIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkltYWdlPWFhLkljb24iY2hldnJvbi1kb3duIlsxXSwKSW1hZ2VSZWN0U2l6ZT1hYS5JY29uImNoZXZyb24tZG93biJbMl0uSW1hZ2VSZWN0U2l6",
"ZSwKSW1hZ2VSZWN0T2Zmc2V0PWFhLkljb24iY2hldnJvbi1kb3duIlsyXS5JbWFnZVJlY3RQb3NpdGlvbiwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iSWNvbiIsCn0sCkltYWdlVHJhbnNwYXJlbmN5PS43LAp9KQp9KQoKCmlmIGFsLkljb24gdGhlbgphbDpTZXRJ",
"Y29uKGFsLkljb24pCmVuZAoKbG9jYWwgYW89YWUoIlRleHRMYWJlbCIsewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRleHRYQWxpZ25tZW50PWFsLlRleHRYQWxpZ25tZW50LApBdXRvbWF0aWNTaXplPSJZIiwKVGV4dFNpemU9YWwuVGV4dFNpemUsClRleHRU",
"cmFuc3BhcmVuY3k9YWwuVGV4dFRyYW5zcGFyZW5jeSwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJUZXh0IiwKfSwKRm9udEZhY2U9Rm9udC5uZXcoYWEuRm9udCxhbC5Gb250V2VpZ2h0KSwKCgpUZXh0PWFsLlRpdGxlLApTaXplPVVEaW0yLm5ldygKMSwKMCwKMCwK",
"MAopLApUZXh0V3JhcHBlZD10cnVlLAp9KQoKCmxvY2FsIGZ1bmN0aW9uIFVwZGF0ZVRpdGxlU2l6ZSgpCmxvY2FsIGFwPTAKaWYgYW0gdGhlbgphcD1hcC0oYWwuSWNvblNpemUrOCkKZW5kCmlmIGFuLlZpc2libGUgdGhlbgphcD1hcC0oYWwuSWNvblNpemUrOCkK",
"ZW5kCmFvLlNpemU9VURpbTIubmV3KDEsYXAsMCwwKQplbmQKCgpsb2NhbCBhcD1hYS5OZXdSb3VuZEZyYW1lKGFrLldpbmRvdy5FbGVtZW50Q29uZmlnLlVJQ29ybmVyLCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMCwwKSwKQmFja2dyb3VuZFRyYW5z",
"cGFyZW5jeT0xLApQYXJlbnQ9YWsuUGFyZW50LApDbGlwc0Rlc2NlbmRhbnRzPXRydWUsCkF1dG9tYXRpY1NpemU9IlkiLApJbWFnZVRyYW5zcGFyZW5jeT1hbC5Cb3ggYW5kLjkzIG9yIDEsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlRleHQiLAp9LAp9LHsKYWUo",
"IlRleHRCdXR0b24iLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsRXhwYW5kYWJsZSBhbmQgMCBvciBhbC5IZWFkZXJTaXplKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApBdXRvbWF0aWNTaXplPUV4cGFuZGFibGUgYW5kIG5pbCBvciJZIiwKVGV4dD0iIiwKTmFt",
"ZT0iVG9wIiwKfSx7CmFsLkJveCBhbmQgYWUoIlVJUGFkZGluZyIsewpQYWRkaW5nTGVmdD1VRGltLm5ldygwLGFrLldpbmRvdy5FbGVtZW50Q29uZmlnLlVJUGFkZGluZysoYWsuV2luZG93Lk5ld0VsZW1lbnRzIGFuZCA0IG9yIDApKSwKUGFkZGluZ1JpZ2h0PVVE",
"aW0ubmV3KDAsYWsuV2luZG93LkVsZW1lbnRDb25maWcuVUlQYWRkaW5nKyhhay5XaW5kb3cuTmV3RWxlbWVudHMgYW5kIDQgb3IgMCkpLAp9KW9yIG5pbCwKYW0sCmFvLAphZSgiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCw4KSwKRmlsbERpcmVj",
"dGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PSJMZWZ0IiwKfSksCmFuLAp9KSwKYWUoIkZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCks",
"CkF1dG9tYXRpY1NpemU9IlkiLApOYW1lPSJDb250ZW50IiwKVmlzaWJsZT1mYWxzZSwKUG9zaXRpb249VURpbTIubmV3KDAsMCwwLGFsLkhlYWRlclNpemUpCn0sewphbC5Cb3ggYW5kIGFlKCJVSVBhZGRpbmciLHsKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCxhay5X",
"aW5kb3cuRWxlbWVudENvbmZpZy5VSVBhZGRpbmcpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCxhay5XaW5kb3cuRWxlbWVudENvbmZpZy5VSVBhZGRpbmcpLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsYWsuV2luZG93LkVsZW1lbnRDb25maWcuVUlQYWRkaW5n",
"KSwKfSlvciBuaWwsCmFlKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLApQYWRkaW5nPVVEaW0ubmV3KDAsYWsuVGFiLkdhcCksClZlcnRpY2FsQWxpZ25tZW50PSJUb3AiLAp9KSwKfSkKfSkKCgoKCgphbC5FbGVtZW50RnJhbWU9YXAK",
"Cgpsb2NhbCBhcT1hay5FbGVtZW50c01vZHVsZQoKYXEuTG9hZChhbCxhcC5Db250ZW50LGFxLkVsZW1lbnRzLGFrLldpbmRvdyxhay5XaW5kVUksZnVuY3Rpb24oKQppZiBub3QgYWwuRXhwYW5kYWJsZSB0aGVuCmFsLkV4cGFuZGFibGU9dHJ1ZQphbi5WaXNpYmxl",
"PXRydWUKVXBkYXRlVGl0bGVTaXplKCkKZW5kCmVuZCxhcSxhay5VSVNjYWxlLGFrLlRhYikKCgpVcGRhdGVUaXRsZVNpemUoKQoKZnVuY3Rpb24gYWwuU2V0VGl0bGUoYXIsYXMpCmFvLlRleHQ9YXMKZW5kCgpmdW5jdGlvbiBhbC5EZXN0cm95KGFyKQpmb3IgYXMs",
"YXQgaW4gbmV4dCxhbC5FbGVtZW50cyBkbwphdDpEZXN0cm95KCkKZW5kCgoKCgoKCgoKYXA6RGVzdHJveSgpCmVuZAoKZnVuY3Rpb24gYWwuT3BlbihhcikKaWYgYWwuRXhwYW5kYWJsZSB0aGVuCmFsLk9wZW5lZD10cnVlCmFmKGFwLDAuMzMsewpTaXplPVVEaW0y",
"Lm5ldyhhcC5TaXplLlguU2NhbGUsYXAuU2l6ZS5YLk9mZnNldCwwLGFsLkhlYWRlclNpemUrKGFwLkNvbnRlbnQuQWJzb2x1dGVTaXplLlkvYWsuVUlTY2FsZSkpCn0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXko",
"KQoKYWYoYW4uSW1hZ2VMYWJlbCwwLjEse1JvdGF0aW9uPTE4MH0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplbmQKZW5kCmZ1bmN0aW9uIGFsLkNsb3NlKGFyKQppZiBhbC5FeHBhbmRhYmxlIHRoZW4KYWwu",
"T3BlbmVkPWZhbHNlCmFmKGFwLDAuMjYsewpTaXplPVVEaW0yLm5ldyhhcC5TaXplLlguU2NhbGUsYXAuU2l6ZS5YLk9mZnNldCwwLGFsLkhlYWRlclNpemUpCn0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQph",
"Zihhbi5JbWFnZUxhYmVsLDAuMSx7Um90YXRpb249MH0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplbmQKZW5kCgphYS5BZGRTaWduYWwoYXAuVG9wLk1vdXNlQnV0dG9uMUNsaWNrLGZ1bmN0aW9uKCkKaWYg",
"YWwuRXhwYW5kYWJsZSB0aGVuCmlmIGFsLk9wZW5lZCB0aGVuCmFsOkNsb3NlKCkKZWxzZQphbDpPcGVuKCkKZW5kCmVuZAplbmQpCgphYS5BZGRTaWduYWwoYXAuQ29udGVudC5VSUxpc3RMYXlvdXQ6R2V0UHJvcGVydHlDaGFuZ2VkU2lnbmFsIkFic29sdXRlQ29u",
"dGVudFNpemUiLGZ1bmN0aW9uKCkKaWYgYWwuT3BlbmVkIHRoZW4KYWw6T3BlbigpCmVuZAplbmQpCgp0YXNrLnNwYXduKGZ1bmN0aW9uKCkKdGFzay53YWl0KDAuMDIpCmlmIGFsLkV4cGFuZGFibGUgdGhlbgoKCgoKCgoKCmFwLlNpemU9VURpbTIubmV3KGFwLlNp",
"emUuWC5TY2FsZSxhcC5TaXplLlguT2Zmc2V0LDAsYWwuSGVhZGVyU2l6ZSkKYXAuQXV0b21hdGljU2l6ZT0iTm9uZSIKYXAuVG9wLlNpemU9VURpbTIubmV3KDEsMCwwLGFsLkhlYWRlclNpemUpCmFwLlRvcC5BdXRvbWF0aWNTaXplPSJOb25lIgphcC5Db250ZW50",
"LlZpc2libGU9dHJ1ZQplbmQKaWYgYWwuT3BlbmVkIHRoZW4KYWw6T3BlbigpCmVuZAoKZW5kKQoKcmV0dXJuIGFsLl9fdHlwZSxhbAplbmQKCnJldHVybiBhaCBlbmQgZnVuY3Rpb24gYS5RKCkKbG9jYWwgYWE9YS5sb2FkJ2InCmxvY2FsIGFlPWFhLk5ldwoKbG9j",
"YWwgYWY9e30KCmZ1bmN0aW9uIGFmLk5ldyhhaCxhaikKbG9jYWwgYWs9YWUoIkZyYW1lIix7ClBhcmVudD1hai5QYXJlbnQsClNpemU9YWouUGFyZW50VHlwZX49Ikdyb3VwImFuZCBVRGltMi5uZXcoMSwtNywwLDcqKGFqLkNvbHVtbnMgb3IgMSkpb3IgVURpbTIu",
"bmV3KDAsNyooYWouQ29sdW1ucyBvciAxKSwwLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0pCgpyZXR1cm4iU3BhY2UiLHtfX3R5cGU9IlNwYWNlIixFbGVtZW50RnJhbWU9YWt9CmVuZAoKcmV0dXJuIGFmIGVuZCBmdW5jdGlvbiBhLlIoKQpsb2NhbCBh",
"YT1hLmxvYWQnYicKbG9jYWwgYWU9YWEuTmV3Cgpsb2NhbCBhZj17fQoKbG9jYWwgZnVuY3Rpb24gUGFyc2VBc3BlY3RSYXRpbyhhaCkKaWYgdHlwZShhaCk9PSJzdHJpbmcidGhlbgpsb2NhbCBhaixhaz1haDptYXRjaCIoJWQrKTooJWQrKSIKaWYgYWogYW5kIGFr",
"IHRoZW4KcmV0dXJuIHRvbnVtYmVyKGFqKS90b251bWJlcihhaykKZW5kCmVsc2VpZiB0eXBlKGFoKT09Im51bWJlciJ0aGVuCnJldHVybiBhaAplbmQKcmV0dXJuIG5pbAplbmQKCmZ1bmN0aW9uIGFmLk5ldyhhaCxhaikKbG9jYWwgYWs9ewpfX3R5cGU9IkltYWdl",
"IiwKSW1hZ2U9YWouSW1hZ2Ugb3IiIiwKQXNwZWN0UmF0aW89YWouQXNwZWN0UmF0aW8gb3IiMTY6OSIsClJhZGl1cz1hai5SYWRpdXMgb3IgYWouV2luZG93LkVsZW1lbnRDb25maWcuVUlDb3JuZXIsCn0KbG9jYWwgYWw9YWEuSW1hZ2UoCmFrLkltYWdlLAphay5J",
"bWFnZSwKYWsuUmFkaXVzLAphai5XaW5kb3cuRm9sZGVyLAoiSW1hZ2UiLApmYWxzZQopCmFsLlBhcmVudD1hai5QYXJlbnQKYWwuU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCkKYWwuQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xCgoKCgoKCgoKCgoKCmxvY2FsIGFtPVBh",
"cnNlQXNwZWN0UmF0aW8oYWsuQXNwZWN0UmF0aW8pCmxvY2FsIGFuCgppZiBhbSB0aGVuCmFuPWFlKCJVSUFzcGVjdFJhdGlvQ29uc3RyYWludCIsewpQYXJlbnQ9YWwsCkFzcGVjdFJhdGlvPWFtLApBc3BlY3RUeXBlPSJTY2FsZVdpdGhQYXJlbnRTaXplIiwKRG9t",
"aW5hbnRBeGlzPSJXaWR0aCIKfSkKZW5kCgpmdW5jdGlvbiBhay5EZXN0cm95KGFvKQphbDpEZXN0cm95KCkKZW5kCgpyZXR1cm4gYWsuX190eXBlLGFrCmVuZAoKcmV0dXJuIGFmIGVuZCBmdW5jdGlvbiBhLlMoKQpsb2NhbCBhYT1hLmxvYWQnYicKbG9jYWwgYWU9",
"YWEuTmV3Cgpsb2NhbCBhZj17fQoKZnVuY3Rpb24gYWYuTmV3KGFoLGFqKQpsb2NhbCBhaz17Cl9fdHlwZT0iR3JvdXAiLApFbGVtZW50cz17fQp9Cgpsb2NhbCBhbD1hZSgiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkJhY2tncm91bmRUcmFuc3Bh",
"cmVuY3k9MSwKQXV0b21hdGljU2l6ZT0iWSIsClBhcmVudD1hai5QYXJlbnQsCn0sewphZSgiVUlMaXN0TGF5b3V0Iix7CkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApIb3Jpem9udGFsQWxpZ25tZW50PSJDZW50ZXIiLAoKUGFkZGluZz1VRGltLm5ldygwLGFq",
"LlRhYiBhbmQgYWouVGFiLkdhcCBvcihXaW5kb3cuTmV3RWxlbWVudHMgYW5kIDEgb3IgNikpCn0pLAp9KQoKbG9jYWwgYW09YWouRWxlbWVudHNNb2R1bGUKYW0uTG9hZCgKYWssCmFsLAphbS5FbGVtZW50cywKYWouV2luZG93LAphai5XaW5kVUksCmZ1bmN0aW9u",
"KGFuLGFvKQpsb2NhbCBhcD1hai5UYWIgYW5kIGFqLlRhYi5HYXAgb3IoYWouV2luZG93Lk5ld0VsZW1lbnRzIGFuZCAxIG9yIDYpCgpsb2NhbCBhcT17fQpsb2NhbCBhcj0wCgpmb3IgYXMsYXQgaW4gbmV4dCxhbyBkbwppZiBhdC5fX3R5cGU9PSJTcGFjZSJ0aGVu",
"CmFyPWFyKyhhdC5FbGVtZW50RnJhbWUuU2l6ZS5YLk9mZnNldCBvciA2KQplbHNlaWYgYXQuX190eXBlPT0iRGl2aWRlciJ0aGVuCmFyPWFyKyhhdC5FbGVtZW50RnJhbWUuU2l6ZS5YLk9mZnNldCBvciAxKQplbHNlCnRhYmxlLmluc2VydChhcSxhdCkKZW5kCmVu",
"ZAoKbG9jYWwgYXU9I2FxCmlmIGF1PT0wIHRoZW4gcmV0dXJuIGVuZAoKbG9jYWwgYXY9MS9hdQoKbG9jYWwgYXc9YXAqKGF1LTEpCgpsb2NhbCBheD0tKGF3K2FyKQoKbG9jYWwgYXk9bWF0aC5mbG9vcihheC9hdSkKbG9jYWwgYXo9YXgtKGF5KmF1KQoKZm9yIGFB",
"LGFCIGluIG5leHQsYXEgZG8KbG9jYWwgYUM9YXkKaWYgYUE8PW1hdGguYWJzKGF6KXRoZW4KYUM9YUMtMQplbmQKCmlmIGFCLkVsZW1lbnRGcmFtZSB0aGVuCmFCLkVsZW1lbnRGcmFtZS5TaXplPVVEaW0yLm5ldyhhdixhQywxLDApCmVuZAplbmQKZW5kLAphbSwK",
"YWouVUlTY2FsZSwKYWouVGFiCikKCgoKcmV0dXJuIGFrLl9fdHlwZSxhawplbmQKCnJldHVybiBhZiBlbmQgZnVuY3Rpb24gYS5UKCkKcmV0dXJuewpFbGVtZW50cz17ClBhcmFncmFwaD1hLmxvYWQnQScsCkJ1dHRvbj1hLmxvYWQnQicsClRvZ2dsZT1hLmxvYWQn",
"RScsClNsaWRlcj1hLmxvYWQnRicsCktleWJpbmQ9YS5sb2FkJ0cnLApJbnB1dD1hLmxvYWQnSCcsCkRyb3Bkb3duPWEubG9hZCdLJywKQ29kZT1hLmxvYWQnTicsCkNvbG9ycGlja2VyPWEubG9hZCdPJywKU2VjdGlvbj1hLmxvYWQnUCcsCkRpdmlkZXI9YS5sb2Fk",
"J0knLApTcGFjZT1hLmxvYWQnUScsCkltYWdlPWEubG9hZCdSJywKR3JvdXA9YS5sb2FkJ1MnLAoKfSwKTG9hZD1mdW5jdGlvbihhYSxhZSxhZixhaCxhaixhayxhbCxhbSxhbikKZm9yIGFvLGFwIGluIG5leHQsYWYgZG8KYWFbYW9dPWZ1bmN0aW9uKGFxLGFyKQph",
"cj1hciBvcnt9CmFyLlRhYj1hbiBvciBhYQphci5QYXJlbnRUeXBlPWFhLl9fdHlwZQphci5QYXJlbnRUYWJsZT1hYQphci5JbmRleD0jYWEuRWxlbWVudHMrMQphci5HbG9iYWxJbmRleD0jYWguQWxsRWxlbWVudHMrMQphci5QYXJlbnQ9YWUKYXIuV2luZG93PWFo",
"CmFyLldpbmRVST1hagphci5VSVNjYWxlPWFtCmFyLkVsZW1lbnRzTW9kdWxlPWFsIGxvY2FsCgphcywgYXU9YXA6TmV3KGFyKQoKaWYgYXIuRmxhZyBhbmQgdHlwZW9mKGFyLkZsYWcpPT0ic3RyaW5nInRoZW4KaWYgYWguQ3VycmVudENvbmZpZyB0aGVuCmFoLkN1",
"cnJlbnRDb25maWc6UmVnaXN0ZXIoYXIuRmxhZyxhdSkKCmlmIGFoLlBlbmRpbmdDb25maWdEYXRhIGFuZCBhaC5QZW5kaW5nQ29uZmlnRGF0YVthci5GbGFnXXRoZW4KbG9jYWwgYXY9YWguUGVuZGluZ0NvbmZpZ0RhdGFbYXIuRmxhZ10KCmxvY2FsIGF3PWFoLkNv",
"bmZpZ01hbmFnZXIKaWYgYXcuUGFyc2VyW2F2Ll9fdHlwZV10aGVuCnRhc2suZGVmZXIoZnVuY3Rpb24oKQpsb2NhbCBheCxheT1wY2FsbChmdW5jdGlvbigpCmF3LlBhcnNlclthdi5fX3R5cGVdLkxvYWQoYXUsYXYpCmVuZCkKCmlmIGF4IHRoZW4KYWguUGVuZGlu",
"Z0NvbmZpZ0RhdGFbYXIuRmxhZ109bmlsCmVsc2UKd2FybigiWyBXaW5kVUkgXSBGYWlsZWQgdG8gYXBwbHkgcGVuZGluZyBjb25maWcgZm9yICciLi5hci5GbGFnLi4iJzogIi4udG9zdHJpbmcoYXkpKQplbmQKZW5kKQplbmQKZW5kCmVsc2UKYWguUGVuZGluZ0Zs",
"YWdzPWFoLlBlbmRpbmdGbGFncyBvcnt9CmFoLlBlbmRpbmdGbGFnc1thci5GbGFnXT1hdQplbmQKZW5kCgpsb2NhbCBhdgpmb3IgYXcsYXggaW4gbmV4dCxhdSBkbwppZiB0eXBlb2YoYXgpPT0idGFibGUiYW5kIGF3fj0iRWxlbWVudEZyYW1lImFuZCBhdzptYXRj",
"aCJGcmFtZSQidGhlbgphdj1heApicmVhawplbmQKZW5kCgppZiBhdiB0aGVuCmF1LkVsZW1lbnRGcmFtZT1hdi5VSUVsZW1lbnRzLk1haW4KZnVuY3Rpb24gYXUuU2V0VGl0bGUoYXksYXopCmF2OlNldFRpdGxlKGF6KQplbmQKZnVuY3Rpb24gYXUuU2V0RGVzYyhh",
"eSxheikKYXY6U2V0RGVzYyhheikKZW5kCmZ1bmN0aW9uIGF1LkhpZ2hsaWdodChheSkKYXY6SGlnaGxpZ2h0KCkKZW5kCmZ1bmN0aW9uIGF1LkRlc3Ryb3koYXkpCmF2OkRlc3Ryb3koKQoKdGFibGUucmVtb3ZlKGFoLkFsbEVsZW1lbnRzLGFyLkdsb2JhbEluZGV4",
"KQp0YWJsZS5yZW1vdmUoYWEuRWxlbWVudHMsYXIuSW5kZXgpCnRhYmxlLnJlbW92ZShhbi5FbGVtZW50cyxhci5JbmRleCkKYWE6VXBkYXRlQWxsRWxlbWVudFNoYXBlcyhhYSkKZW5kCmVuZAoKCgphaC5BbGxFbGVtZW50c1thci5JbmRleF09YXUKYWEuRWxlbWVu",
"dHNbYXIuSW5kZXhdPWF1CmlmIGFuIHRoZW4gYW4uRWxlbWVudHNbYXIuSW5kZXhdPWF1IGVuZAoKaWYgYWguTmV3RWxlbWVudHMgdGhlbgphYTpVcGRhdGVBbGxFbGVtZW50U2hhcGVzKGFhKQplbmQKCmlmIGFrIHRoZW4KYWsoYXUsYWEuRWxlbWVudHMpCmVuZApy",
"ZXR1cm4gYXUKZW5kCmVuZApmdW5jdGlvbiBhYS5VcGRhdGVBbGxFbGVtZW50U2hhcGVzKGFxLGFyKQpmb3IgYXMsYXUgaW4gbmV4dCxhci5FbGVtZW50cyBkbwpsb2NhbCBhdgpmb3IgYXcsYXggaW4gcGFpcnMoYXUpZG8KaWYgdHlwZW9mKGF4KT09InRhYmxlImFu",
"ZCBhdzptYXRjaCJGcmFtZSQidGhlbgphdj1heApicmVhawplbmQKZW5kCgppZiBhdiB0aGVuCgphdi5JbmRleD1hcwppZiBhdi5VcGRhdGVTaGFwZSB0aGVuCgphdi5VcGRhdGVTaGFwZShhcikKZW5kCmVuZAplbmQKZW5kCmVuZCwKCn1lbmQgZnVuY3Rpb24gYS5V",
"KCkKbG9jYWwgYWE9KGNsb25lcmVmIG9yIGNsb25lcmVmZXJlbmNlIG9yIGZ1bmN0aW9uKGFhKXJldHVybiBhYSBlbmQpCgphYShnYW1lOkdldFNlcnZpY2UiVXNlcklucHV0U2VydmljZSIpCmxvY2FsIGFlPWdhbWUuUGxheWVycy5Mb2NhbFBsYXllcjpHZXRNb3Vz",
"ZSgpCgpsb2NhbCBhZj1hLmxvYWQnYicKbG9jYWwgYWg9YWYuTmV3CmxvY2FsIGFqPWFmLlR3ZWVuCgpsb2NhbCBhaz1hLmxvYWQneScuTmV3CmxvY2FsIGFsPWEubG9hZCd1Jy5OZXcKCgoKCgpsb2NhbCBhbT17CgoKVGFicz17fSwKQ29udGFpbmVycz17fSwKU2Vs",
"ZWN0ZWRUYWI9bmlsLApUYWJDb3VudD0wLApUb29sVGlwUGFyZW50PW5pbCwKVGFiSGlnaGxpZ2h0PW5pbCwKCk9uQ2hhbmdlRnVuYz1mdW5jdGlvbihhbSllbmQKfQoKZnVuY3Rpb24gYW0uSW5pdChhbixhbyxhcCxhcSkKV2luZG93PWFuCldpbmRVST1hbwphbS5U",
"b29sVGlwUGFyZW50PWFwCmFtLlRhYkhpZ2hsaWdodD1hcQpyZXR1cm4gYW0KZW5kCgpmdW5jdGlvbiBhbS5OZXcoYW4sYW8pCmxvY2FsIGFwPXsKX190eXBlPSJUYWIiLApUaXRsZT1hbi5UaXRsZSBvciJUYWIiLApEZXNjPWFuLkRlc2MsCkljb249YW4uSWNvbiwK",
"SWNvbkNvbG9yPWFuLkljb25Db2xvciwKSWNvblNoYXBlPWFuLkljb25TaGFwZSwKSWNvblRoZW1lZD1hbi5JY29uVGhlbWVkLApMb2NrZWQ9YW4uTG9ja2VkLApTaG93VGFiVGl0bGU9YW4uU2hvd1RhYlRpdGxlLApTZWxlY3RlZD1mYWxzZSwKSW5kZXg9bmlsLApQ",
"YXJlbnQ9YW4uUGFyZW50LApVSUVsZW1lbnRzPXt9LApFbGVtZW50cz17fSwKQ29udGFpbmVyRnJhbWU9bmlsLApVSUNvcm5lcj1XaW5kb3cuVUlDb3JuZXItKFdpbmRvdy5VSVBhZGRpbmcvMiksCgpHYXA9V2luZG93Lk5ld0VsZW1lbnRzIGFuZCAxIG9yIDYsCgpU",
"YWJQYWRkaW5nWD00KyhXaW5kb3cuVUlQYWRkaW5nLzIpLApUYWJQYWRkaW5nWT0zKyhXaW5kb3cuVUlQYWRkaW5nLzIpLApUaXRsZVBhZGRpbmdZPTAsCn0KCmlmIGFwLkljb25TaGFwZSB0aGVuCmFwLlRhYlBhZGRpbmdYPTIrKFdpbmRvdy5VSVBhZGRpbmcvNCkK",
"YXAuVGFiUGFkZGluZ1k9MisoV2luZG93LlVJUGFkZGluZy80KQphcC5UaXRsZVBhZGRpbmdZPTIrKFdpbmRvdy5VSVBhZGRpbmcvNCkKZW5kCgphbS5UYWJDb3VudD1hbS5UYWJDb3VudCsxCgpsb2NhbCBhcT1hbS5UYWJDb3VudAphcC5JbmRleD1hcQoKYXAuVUlF",
"bGVtZW50cy5NYWluPWFmLk5ld1JvdW5kRnJhbWUoYXAuVUlDb3JuZXIsIlNxdWlyY2xlIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwtNywwLDApLApBdXRvbWF0aWNTaXplPSJZIiwKUGFyZW50PWFuLlBhcmVudCwKVGhlbWVU",
"YWc9ewpJbWFnZUNvbG9yMz0iVGFiQmFja2dyb3VuZCIsCn0sCkltYWdlVHJhbnNwYXJlbmN5PTEsCn0sewphZi5OZXdSb3VuZEZyYW1lKGFwLlVJQ29ybmVyLCJTcXVpcmNsZU91dGxpbmUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClRoZW1lVGFnPXsKSW1h",
"Z2VDb2xvcjM9IlRleHQiLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0xLApOYW1lPSJPdXRsaW5lIgp9LHsKYWgoIlVJR3JhZGllbnQiLHsKUm90YXRpb249ODAsCkNvbG9yPUNvbG9yU2VxdWVuY2UubmV3ewpDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMCxDb2xv",
"cjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDEuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLAp9LApU",
"cmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsMC4xKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LDEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsMC4xKSwKfQp9KSwKfSks",
"CmFmLk5ld1JvdW5kRnJhbWUoYXAuVUlDb3JuZXIsIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDApLApBdXRvbWF0aWNTaXplPSJZIiwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iVGV4dCIsCn0sCkltYWdlVHJhbnNwYXJlbmN5PTEsCk5hbWU9IkZy",
"YW1lIiwKfSx7CmFoKCJVSUxpc3RMYXlvdXQiLHsKU29ydE9yZGVyPSJMYXlvdXRPcmRlciIsClBhZGRpbmc9VURpbS5uZXcoMCwyKyhXaW5kb3cuVUlQYWRkaW5nLzIpKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50",
"ZXIiLAp9KSwKYWgoIlRleHRMYWJlbCIsewpUZXh0PWFwLlRpdGxlLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRhYlRpdGxlIgp9LApUZXh0VHJhbnNwYXJlbmN5PW5vdCBhcC5Mb2NrZWQgYW5kIDAuNCBvci43LApUZXh0U2l6ZT0xNSwKU2l6ZT1VRGltMi5uZXco",
"MSwwLDAsMCksCkZvbnRGYWNlPUZvbnQubmV3KGFmLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksClRleHRXcmFwcGVkPXRydWUsClJpY2hUZXh0PXRydWUsCkF1dG9tYXRpY1NpemU9IlkiLApMYXlvdXRPcmRlcj0yLApUZXh0WEFsaWdubWVudD0iTGVmdCIs",
"CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKfSx7CmFoKCJVSVBhZGRpbmciLHsKUGFkZGluZ1RvcD1VRGltLm5ldygwLGFwLlRpdGxlUGFkZGluZ1kpLAoKClBhZGRpbmdCb3R0b209VURpbS5uZXcoMCxhcC5UaXRsZVBhZGRpbmdZKQp9KQp9KSwKYWgoIlVJUGFk",
"ZGluZyIsewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAsYXAuVGFiUGFkZGluZ1kpLApQYWRkaW5nTGVmdD1VRGltLm5ldygwLGFwLlRhYlBhZGRpbmdYKSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsYXAuVGFiUGFkZGluZ1gpLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3",
"KDAsYXAuVGFiUGFkZGluZ1kpLAp9KQp9KSwKfSx0cnVlKQoKbG9jYWwgYXI9MApsb2NhbCBhcwpsb2NhbCBhdQoKaWYgYXAuSWNvbiB0aGVuCmFzPWFmLkltYWdlKAphcC5JY29uLAphcC5JY29uLi4iOiIuLmFwLlRpdGxlLAowLApXaW5kb3cuRm9sZGVyLAphcC5f",
"X3R5cGUsCmFwLkljb25Db2xvciBhbmQgZmFsc2Ugb3IgdHJ1ZSwKYXAuSWNvblRoZW1lZCwKIlRhYkljb24iCikKYXMuU2l6ZT1VRGltMi5uZXcoMCwxNiwwLDE2KQppZiBhcC5JY29uQ29sb3IgdGhlbgphcy5JbWFnZUxhYmVsLkltYWdlQ29sb3IzPWFwLkljb25D",
"b2xvcgplbmQKaWYgbm90IGFwLkljb25TaGFwZSB0aGVuCmFzLlBhcmVudD1hcC5VSUVsZW1lbnRzLk1haW4uRnJhbWUKYXAuVUlFbGVtZW50cy5JY29uPWFzCmFzLkltYWdlTGFiZWwuSW1hZ2VUcmFuc3BhcmVuY3k9bm90IGFwLkxvY2tlZCBhbmQgMCBvci43CmFy",
"PS0xOC0oV2luZG93LlVJUGFkZGluZy8yKQphcC5VSUVsZW1lbnRzLk1haW4uRnJhbWUuVGV4dExhYmVsLlNpemU9VURpbTIubmV3KDEsYXIsMCwwKQplbHNlaWYgYXAuSWNvbkNvbG9yIHRoZW4KYWYuTmV3Um91bmRGcmFtZShhcC5JY29uU2hhcGV+PSJDaXJjbGUi",
"YW5kKGFwLlVJQ29ybmVyKzUtKDIrKFdpbmRvdy5VSVBhZGRpbmcvNCkpKW9yIDk5OTksIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDAsMjYsMCwyNiksCkltYWdlQ29sb3IzPWFwLkljb25Db2xvciwKUGFyZW50PWFwLlVJRWxlbWVudHMuTWFpbi5GcmFtZQp9",
"LHsKYXMsCmFmLk5ld1JvdW5kRnJhbWUoYXAuSWNvblNoYXBlfj0iQ2lyY2xlImFuZChhcC5VSUNvcm5lcis1LSgyKyhXaW5kb3cuVUlQYWRkaW5nLzQpKSlvciA5OTk5LCJTcXVpcmNsZU91dGxpbmUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClRoZW1lVGFn",
"PXsKSW1hZ2VDb2xvcjM9IldoaXRlIiwKfSwKSW1hZ2VUcmFuc3BhcmVuY3k9LjM1LApOYW1lPSJPdXRsaW5lIgp9LHsKYWgoIlVJR3JhZGllbnQiLHsKUm90YXRpb249NDUsCkNvbG9yPUNvbG9yU2VxdWVuY2UubmV3ewpDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3",
"KDAuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDEuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1",
"NSkpLAp9LApUcmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsMC4xKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LDEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsMC4xKSwK",
"fQp9KSwKfSksCn0pCmFzLkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpCmFzLlBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLjUsMCkKYXMuSW1hZ2VMYWJlbC5JbWFnZVRyYW5zcGFyZW5jeT0wCmFzLkltYWdlTGFiZWwuSW1hZ2VDb2xvcjM9YWYuR2V0",
"VGV4dENvbG9yRm9ySFNCKGFwLkljb25Db2xvcikKYXI9LTI4LShXaW5kb3cuVUlQYWRkaW5nLzIpCmFwLlVJRWxlbWVudHMuTWFpbi5GcmFtZS5UZXh0TGFiZWwuU2l6ZT1VRGltMi5uZXcoMSxhciwwLDApCmVuZAoKCgoKCmF1PWFmLkltYWdlKAphcC5JY29uLAph",
"cC5JY29uLi4iOiIuLmFwLlRpdGxlLAowLApXaW5kb3cuRm9sZGVyLAphcC5fX3R5cGUsCnRydWUsCmFwLkljb25UaGVtZWQKKQphdS5TaXplPVVEaW0yLm5ldygwLDE2LDAsMTYpCmF1LkltYWdlTGFiZWwuSW1hZ2VUcmFuc3BhcmVuY3k9bm90IGFwLkxvY2tlZCBh",
"bmQgMCBvci43CmFyPS0zMAoKCgoKZW5kCgphcC5VSUVsZW1lbnRzLkNvbnRhaW5lckZyYW1lPWFoKCJTY3JvbGxpbmdGcmFtZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSxhcC5TaG93VGFiVGl0bGUgYW5kLSgoV2luZG93LlVJUGFkZGluZyoyLjQpKzEyKW9yIDAp",
"LApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNjcm9sbEJhclRoaWNrbmVzcz0wLApFbGFzdGljQmVoYXZpb3I9Ik5ldmVyIiwKQ2FudmFzU2l6ZT1VRGltMi5uZXcoMCwwLDAsMCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAsMSksClBvc2l0aW9uPVVEaW0y",
"Lm5ldygwLDAsMSwwKSwKQXV0b21hdGljQ2FudmFzU2l6ZT0iWSIsCgpTY3JvbGxpbmdEaXJlY3Rpb249IlkiLAp9LHsKYWgoIlVJUGFkZGluZyIsewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAsbm90IFdpbmRvdy5IaWRlUGFuZWxCYWNrZ3JvdW5kIGFuZCAyMCBvciAx",
"MCksClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsbm90IFdpbmRvdy5IaWRlUGFuZWxCYWNrZ3JvdW5kIGFuZCAyMCBvciAxMCksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLG5vdCBXaW5kb3cuSGlkZVBhbmVsQmFja2dyb3VuZCBhbmQgMjAgb3IgMTApLApQYWRkaW5n",
"Qm90dG9tPVVEaW0ubmV3KDAsbm90IFdpbmRvdy5IaWRlUGFuZWxCYWNrZ3JvdW5kIGFuZCAyMCBvciAxMCksCn0pLAphaCgiVUlMaXN0TGF5b3V0Iix7ClNvcnRPcmRlcj0iTGF5b3V0T3JkZXIiLApQYWRkaW5nPVVEaW0ubmV3KDAsYXAuR2FwKSwKSG9yaXpvbnRh",
"bEFsaWdubWVudD0iQ2VudGVyIiwKfSkKfSkKCgoKCgphcC5VSUVsZW1lbnRzLkNvbnRhaW5lckZyYW1lQ2FudmFzPWFoKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApWaXNpYmxlPWZhbHNlLApQYXJl",
"bnQ9V2luZG93LlVJRWxlbWVudHMuTWFpbkJhciwKWkluZGV4PTUsCn0sewphcC5VSUVsZW1lbnRzLkNvbnRhaW5lckZyYW1lLAphaCgiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsKChXaW5kb3cuVUlQYWRkaW5nKjIuNCkrMTIpKSwKQmFja2dyb3VuZFRy",
"YW5zcGFyZW5jeT0xLApWaXNpYmxlPWFwLlNob3dUYWJUaXRsZSBvciBmYWxzZSwKTmFtZT0iVGFiVGl0bGUiCn0sewphdSwKYWgoIlRleHRMYWJlbCIsewpUZXh0PWFwLlRpdGxlLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiCn0sClRleHRTaXplPTIwLApU",
"ZXh0VHJhbnNwYXJlbmN5PS4xLApTaXplPVVEaW0yLm5ldygxLC1hciwxLDApLApGb250RmFjZT1Gb250Lm5ldyhhZi5Gb250LEVudW0uRm9udFdlaWdodC5TZW1pQm9sZCksClRleHRUcnVuY2F0ZT0iQXRFbmQiLApSaWNoVGV4dD10cnVlLApMYXlvdXRPcmRlcj0y",
"LApUZXh0WEFsaWdubWVudD0iTGVmdCIsCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKfSksCmFoKCJVSVBhZGRpbmciLHsKUGFkZGluZ1RvcD1VRGltLm5ldygwLDIwKSwKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCwyMCksClBhZGRpbmdSaWdodD1VRGltLm5ldygw",
"LDIwKSwKUGFkZGluZ0JvdHRvbT1VRGltLm5ldygwLDIwKSwKfSksCmFoKCJVSUxpc3RMYXlvdXQiLHsKU29ydE9yZGVyPSJMYXlvdXRPcmRlciIsClBhZGRpbmc9VURpbS5uZXcoMCwxMCksCkZpbGxEaXJlY3Rpb249Ikhvcml6b250YWwiLApWZXJ0aWNhbEFsaWdu",
"bWVudD0iQ2VudGVyIiwKfSkKfSksCmFoKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMCwxKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0uOSwKVGhlbWVUYWc9ewpCYWNrZ3JvdW5kQ29sb3IzPSJUZXh0Igp9LApQb3NpdGlvbj1VRGltMi5uZXcoMCwwLDAs",
"KChXaW5kb3cuVUlQYWRkaW5nKjIuNCkrMTIpKSwKVmlzaWJsZT1hcC5TaG93VGFiVGl0bGUgb3IgZmFsc2UsCn0pCn0pCgphbS5Db250YWluZXJzW2FxXT1hcC5VSUVsZW1lbnRzLkNvbnRhaW5lckZyYW1lQ2FudmFzCmFtLlRhYnNbYXFdPWFwCgphcC5Db250YWlu",
"ZXJGcmFtZT1Db250YWluZXJGcmFtZUNhbnZhcwoKYWYuQWRkU2lnbmFsKGFwLlVJRWxlbWVudHMuTWFpbi5Nb3VzZUJ1dHRvbjFDbGljayxmdW5jdGlvbigpCmlmIG5vdCBhcC5Mb2NrZWQgdGhlbgphbTpTZWxlY3RUYWIoYXEpCmVuZAplbmQpCgppZiBXaW5kb3cu",
"U2Nyb2xsQmFyRW5hYmxlZCB0aGVuCmFsKGFwLlVJRWxlbWVudHMuQ29udGFpbmVyRnJhbWUsYXAuVUlFbGVtZW50cy5Db250YWluZXJGcmFtZUNhbnZhcyxXaW5kb3csMykKZW5kCgpsb2NhbCBhdgpsb2NhbCBhdwpsb2NhbCBheApsb2NhbCBheT1mYWxzZQoKCgpp",
"ZiBhcC5EZXNjIHRoZW4KCgphZi5BZGRTaWduYWwoYXAuVUlFbGVtZW50cy5NYWluLklucHV0QmVnYW4sZnVuY3Rpb24oKQpheT10cnVlCmF3PXRhc2suc3Bhd24oZnVuY3Rpb24oKQp0YXNrLndhaXQoMC4zNSkKaWYgYXkgYW5kIG5vdCBhdiB0aGVuCmF2PWFrKGFw",
"LkRlc2MsYW0uVG9vbFRpcFBhcmVudCx0cnVlKQphdi5Db250YWluZXIuQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSkKCmxvY2FsIGZ1bmN0aW9uIHVwZGF0ZVBvc2l0aW9uKCkKaWYgYXYgdGhlbgphdi5Db250YWluZXIuUG9zaXRpb249VURpbTIubmV3",
"KDAsYWUuWCwwLGFlLlktNCkKZW5kCmVuZAoKdXBkYXRlUG9zaXRpb24oKQpheD1hZS5Nb3ZlOkNvbm5lY3QodXBkYXRlUG9zaXRpb24pCmF2Ok9wZW4oKQplbmQKZW5kKQplbmQpCgplbmQKCmFmLkFkZFNpZ25hbChhcC5VSUVsZW1lbnRzLk1haW4uTW91c2VFbnRl",
"cixmdW5jdGlvbigpCmlmIG5vdCBhcC5Mb2NrZWQgdGhlbgphaihhcC5VSUVsZW1lbnRzLk1haW4uRnJhbWUsMC4wOCx7SW1hZ2VUcmFuc3BhcmVuY3k9Ljk3fSk6UGxheSgpCmVuZAplbmQpCmFmLkFkZFNpZ25hbChhcC5VSUVsZW1lbnRzLk1haW4uSW5wdXRFbmRl",
"ZCxmdW5jdGlvbigpCmlmIGFwLkRlc2MgdGhlbgpheT1mYWxzZQppZiBhdyB0aGVuCnRhc2suY2FuY2VsKGF3KQphdz1uaWwKZW5kCmlmIGF4IHRoZW4KYXg6RGlzY29ubmVjdCgpCmF4PW5pbAplbmQKaWYgYXYgdGhlbgphdjpDbG9zZSgpCmF2PW5pbAplbmQKZW5k",
"CgppZiBub3QgYXAuTG9ja2VkIHRoZW4KYWooYXAuVUlFbGVtZW50cy5NYWluLkZyYW1lLDAuMDgse0ltYWdlVHJhbnNwYXJlbmN5PTF9KTpQbGF5KCkKZW5kCmVuZCkKCgoKZnVuY3Rpb24gYXAuU2Nyb2xsVG9UaGVFbGVtZW50KGF6LGFBKQphcC5VSUVsZW1lbnRz",
"LkNvbnRhaW5lckZyYW1lLlNjcm9sbGluZ0VuYWJsZWQ9ZmFsc2UKYWooYXAuVUlFbGVtZW50cy5Db250YWluZXJGcmFtZSwuNDUsCnsKQ2FudmFzUG9zaXRpb249VmVjdG9yMi5uZXcoCjAsCgphcC5FbGVtZW50c1thQV0uRWxlbWVudEZyYW1lLkFic29sdXRlUG9z",
"aXRpb24uWQotYXAuVUlFbGVtZW50cy5Db250YWluZXJGcmFtZS5BYnNvbHV0ZVBvc2l0aW9uLlkKLWFwLlVJRWxlbWVudHMuQ29udGFpbmVyRnJhbWUuVUlQYWRkaW5nLlBhZGRpbmdUb3AuT2Zmc2V0CikKfSwKRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVh",
"c2luZ0RpcmVjdGlvbi5PdXQKKTpQbGF5KCkKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQp0YXNrLndhaXQoLjQ4KQoKaWYgYXAuRWxlbWVudHNbYUFdLkhpZ2hsaWdodCB0aGVuCmFwLkVsZW1lbnRzW2FBXTpIaWdobGlnaHQoKQphcC5VSUVsZW1lbnRzLkNvbnRhaW5l",
"ckZyYW1lLlNjcm9sbGluZ0VuYWJsZWQ9dHJ1ZQplbmQKZW5kKQoKcmV0dXJuIGFwCmVuZAoKCgoKCmxvY2FsIGF6PWEubG9hZCdUJwoKYXouTG9hZChhcCxhcC5VSUVsZW1lbnRzLkNvbnRhaW5lckZyYW1lLGF6LkVsZW1lbnRzLFdpbmRvdyxXaW5kVUksbmlsLGF6",
"LGFvKQoKCgpmdW5jdGlvbiBhcC5Mb2NrQWxsKGFBKQoKZm9yIGFCLGFDIGluIG5leHQsV2luZG93LkFsbEVsZW1lbnRzIGRvCmlmIGFDLlRhYiBhbmQgYUMuVGFiLkluZGV4IGFuZCBhQy5UYWIuSW5kZXg9PWFwLkluZGV4IGFuZCBhQy5Mb2NrIHRoZW4KYUM6TG9j",
"aygpCmVuZAplbmQKZW5kCmZ1bmN0aW9uIGFwLlVubG9ja0FsbChhQSkKZm9yIGFCLGFDIGluIG5leHQsV2luZG93LkFsbEVsZW1lbnRzIGRvCmlmIGFDLlRhYiBhbmQgYUMuVGFiLkluZGV4IGFuZCBhQy5UYWIuSW5kZXg9PWFwLkluZGV4IGFuZCBhQy5VbmxvY2sg",
"dGhlbgphQzpVbmxvY2soKQplbmQKZW5kCmVuZApmdW5jdGlvbiBhcC5HZXRMb2NrZWQoYUEpCmxvY2FsIGFCPXt9Cgpmb3IgYUMsYUQgaW4gbmV4dCxXaW5kb3cuQWxsRWxlbWVudHMgZG8KaWYgYUQuVGFiIGFuZCBhRC5UYWIuSW5kZXggYW5kIGFELlRhYi5JbmRl",
"eD09YXAuSW5kZXggYW5kIGFELkxvY2tlZD09dHJ1ZSB0aGVuCnRhYmxlLmluc2VydChhQixhRCkKZW5kCmVuZAoKcmV0dXJuIGFCCmVuZApmdW5jdGlvbiBhcC5HZXRVbmxvY2tlZChhQSkKbG9jYWwgYUI9e30KCmZvciBhQyxhRCBpbiBuZXh0LFdpbmRvdy5BbGxF",
"bGVtZW50cyBkbwppZiBhRC5UYWIgYW5kIGFELlRhYi5JbmRleCBhbmQgYUQuVGFiLkluZGV4PT1hcC5JbmRleCBhbmQgYUQuTG9ja2VkPT1mYWxzZSB0aGVuCnRhYmxlLmluc2VydChhQixhRCkKZW5kCmVuZAoKcmV0dXJuIGFCCmVuZAoKZnVuY3Rpb24gYXAuU2Vs",
"ZWN0KGFBKQpyZXR1cm4gYW06U2VsZWN0VGFiKGFwLkluZGV4KQplbmQKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQpsb2NhbCBhQT1haCgiRnJhbWUiLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygxLDAsMSwtV2luZG93LlVJRWxlbWVu",
"dHMuTWFpbi5NYWluLlRvcGJhci5BYnNvbHV0ZVNpemUuWSksClBhcmVudD1hcC5VSUVsZW1lbnRzLkNvbnRhaW5lckZyYW1lCn0sewphaCgiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCw4KSwKU29ydE9yZGVyPSJMYXlvdXRPcmRlciIsClZlcnRp",
"Y2FsQWxpZ25tZW50PSJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PSJDZW50ZXIiLApGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsCn0pLAphaCgiSW1hZ2VMYWJlbCIsewpTaXplPVVEaW0yLm5ldygwLDQ4LDAsNDgpLApJbWFnZT1hZi5JY29uImZyb3duIlsx",
"XSwKSW1hZ2VSZWN0T2Zmc2V0PWFmLkljb24iZnJvd24iWzJdLkltYWdlUmVjdFBvc2l0aW9uLApJbWFnZVJlY3RTaXplPWFmLkljb24iZnJvd24iWzJdLkltYWdlUmVjdFNpemUsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9Ikljb24iCn0sCkJhY2tncm91bmRUcmFu",
"c3BhcmVuY3k9MSwKSW1hZ2VUcmFuc3BhcmVuY3k9LjYsCn0pLAphaCgiVGV4dExhYmVsIix7CkF1dG9tYXRpY1NpemU9IlhZIiwKVGV4dD0iVGhpcyB0YWIgaXMgZW1wdHkiLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiCn0sClRleHRTaXplPTE4LApUZXh0",
"VHJhbnNwYXJlbmN5PS41LApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkZvbnRGYWNlPUZvbnQubmV3KGFmLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksCn0pCn0pCgoKCgoKbG9jYWwgYUIKYUI9YWYuQWRkU2lnbmFsKGFwLlVJRWxlbWVudHMuQ29udGFp",
"bmVyRnJhbWUuQ2hpbGRBZGRlZCxmdW5jdGlvbigpCmFBLlZpc2libGU9ZmFsc2UKYUI6RGlzY29ubmVjdCgpCmVuZCkKZW5kKQoKcmV0dXJuIGFwCmVuZAoKZnVuY3Rpb24gYW0uT25DaGFuZ2UoYW4sYW8pCmFtLk9uQ2hhbmdlRnVuYz1hbwplbmQKCmZ1bmN0aW9u",
"IGFtLlNlbGVjdFRhYihhbixhbykKaWYgbm90IGFtLlRhYnNbYW9dLkxvY2tlZCB0aGVuCmFtLlNlbGVjdGVkVGFiPWFvCgpmb3IgYXAsYXEgaW4gbmV4dCxhbS5UYWJzIGRvCmlmIG5vdCBhcS5Mb2NrZWQgdGhlbgphaihhcS5VSUVsZW1lbnRzLk1haW4sMC4xNSx7",
"SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQoKYWooYXEuVUlFbGVtZW50cy5NYWluLkZyYW1lLlRleHRMYWJlbCwwLjE1LHtUZXh0VHJhbnNwYXJlbmN5PTAuM30pOlBsYXkoKQppZiBhcS5VSUVsZW1lbnRzLkljb24gYW5kIG5vdCBhcS5JY29uQ29sb3IgdGhl",
"bgphaihhcS5VSUVsZW1lbnRzLkljb24uSW1hZ2VMYWJlbCwwLjE1LHtJbWFnZVRyYW5zcGFyZW5jeT0wLjR9KTpQbGF5KCkKZW5kCmFxLlNlbGVjdGVkPWZhbHNlCmVuZAplbmQKYWooYW0uVGFic1thb10uVUlFbGVtZW50cy5NYWluLDAuMTUse0ltYWdlVHJhbnNw",
"YXJlbmN5PTAuOTN9KTpQbGF5KCkKCmFqKGFtLlRhYnNbYW9dLlVJRWxlbWVudHMuTWFpbi5GcmFtZS5UZXh0TGFiZWwsMC4xNSx7VGV4dFRyYW5zcGFyZW5jeT0wfSk6UGxheSgpCmlmIGFtLlRhYnNbYW9dLlVJRWxlbWVudHMuSWNvbiBhbmQgbm90IGFtLlRhYnNb",
"YW9dLkljb25Db2xvciB0aGVuCmFqKGFtLlRhYnNbYW9dLlVJRWxlbWVudHMuSWNvbi5JbWFnZUxhYmVsLDAuMTUse0ltYWdlVHJhbnNwYXJlbmN5PTAuMX0pOlBsYXkoKQplbmQKYW0uVGFic1thb10uU2VsZWN0ZWQ9dHJ1ZQoKCnRhc2suc3Bhd24oZnVuY3Rpb24o",
"KQpmb3IgYXIsYXMgaW4gbmV4dCxhbS5Db250YWluZXJzIGRvCmFzLkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAsMC4wNSkKYXMuVmlzaWJsZT1mYWxzZQplbmQKYW0uQ29udGFpbmVyc1thb10uVmlzaWJsZT10cnVlCmFqKGFtLkNvbnRhaW5lcnNbYW9dLDAuMTUs",
"e0FuY2hvclBvaW50PVZlY3RvcjIubmV3KDAsMCl9LEVudW0uRWFzaW5nU3R5bGUuUXVhcnQsRW51bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKZW5kKQoKYW0uT25DaGFuZ2VGdW5jKGFvKQplbmQKZW5kCgpyZXR1cm4gYW0gZW5kIGZ1bmN0aW9uIGEuVigp",
"CmxvY2FsIGFhPXt9CgoKbG9jYWwgYWU9YS5sb2FkJ2InCmxvY2FsIGFmPWFlLk5ldwpsb2NhbCBhaD1hZS5Ud2VlbgoKbG9jYWwgYWo9YS5sb2FkJ1UnCgpmdW5jdGlvbiBhYS5OZXcoYWssYWwsYW0sYW4sYW8pCmxvY2FsIGFwPXsKVGl0bGU9YWsuVGl0bGUgb3Ii",
"U2VjdGlvbiIsCkljb249YWsuSWNvbiwKSWNvblRoZW1lZD1hay5JY29uVGhlbWVkLApPcGVuZWQ9YWsuT3BlbmVkIG9yIGZhbHNlLAoKSGVhZGVyU2l6ZT00MiwKSWNvblNpemU9MTgsCgpFeHBhbmRhYmxlPWZhbHNlLAp9Cgpsb2NhbCBhcQppZiBhcC5JY29uIHRo",
"ZW4KYXE9YWUuSW1hZ2UoCmFwLkljb24sCmFwLkljb24sCjAsCmFtLAoiU2VjdGlvbiIsCnRydWUsCmFwLkljb25UaGVtZWQKKQoKYXEuU2l6ZT1VRGltMi5uZXcoMCxhcC5JY29uU2l6ZSwwLGFwLkljb25TaXplKQphcS5JbWFnZUxhYmVsLkltYWdlVHJhbnNwYXJl",
"bmN5PS4yNQplbmQKCmxvY2FsIGFyPWFmKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygwLGFwLkljb25TaXplLDAsYXAuSWNvblNpemUpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClZpc2libGU9ZmFsc2UKfSx7CmFmKCJJbWFnZUxhYmVsIix7ClNpemU9VURp",
"bTIubmV3KDEsMCwxLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkltYWdlPWFlLkljb24iY2hldnJvbi1kb3duIlsxXSwKSW1hZ2VSZWN0U2l6ZT1hZS5JY29uImNoZXZyb24tZG93biJbMl0uSW1hZ2VSZWN0U2l6ZSwKSW1hZ2VSZWN0T2Zmc2V0PWFlLklj",
"b24iY2hldnJvbi1kb3duIlsyXS5JbWFnZVJlY3RQb3NpdGlvbiwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iSWNvbiIsCn0sCkltYWdlVHJhbnNwYXJlbmN5PS43LAp9KQp9KQoKbG9jYWwgYXM9YWYoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwwLGFwLkhl",
"YWRlclNpemUpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBhcmVudD1hbCwKQ2xpcHNEZXNjZW5kYW50cz10cnVlLAp9LHsKYWYoIlRleHRCdXR0b24iLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsYXAuSGVhZGVyU2l6ZSksCkJhY2tncm91bmRUcmFuc3BhcmVu",
"Y3k9MSwKVGV4dD0iIiwKfSx7CmFxLAphZigiVGV4dExhYmVsIix7ClRleHQ9YXAuVGl0bGUsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKU2l6ZT1VRGltMi5uZXcoCjEsCmFxIGFuZCgtYXAuSWNvblNpemUtMTApKjIKb3IoLWFwLkljb25TaXplLTEwKSwKCjEsCjAK",
"KSwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJUZXh0IiwKfSwKRm9udEZhY2U9Rm9udC5uZXcoYWUuRm9udCxFbnVtLkZvbnRXZWlnaHQuU2VtaUJvbGQpLApUZXh0U2l6ZT0xNCwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApUZXh0VHJhbnNwYXJlbmN5PS43LAoK",
"VGV4dFdyYXBwZWQ9dHJ1ZQp9KSwKYWYoIlVJTGlzdExheW91dCIsewpGaWxsRGlyZWN0aW9uPSJIb3Jpem9udGFsIiwKVmVydGljYWxBbGlnbm1lbnQ9IkNlbnRlciIsClBhZGRpbmc9VURpbS5uZXcoMCwxMCkKfSksCmFyLAphZigiVUlQYWRkaW5nIix7ClBhZGRp",
"bmdMZWZ0PVVEaW0ubmV3KDAsMTEpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCwxMSksCn0pCn0pLAphZigiRnJhbWUiLHsKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygxLDAsMCwwKSwKQXV0b21hdGljU2l6ZT0iWSIsCk5hbWU9IkNv",
"bnRlbnQiLApWaXNpYmxlPXRydWUsClBvc2l0aW9uPVVEaW0yLm5ldygwLDAsMCxhcC5IZWFkZXJTaXplKQp9LHsKYWYoIlVJTGlzdExheW91dCIsewpGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsClBhZGRpbmc9VURpbS5uZXcoMCxhby5HYXApLApWZXJ0aWNhbEFs",
"aWdubWVudD0iQm90dG9tIiwKfSksCn0pCn0pCgoKZnVuY3Rpb24gYXAuVGFiKGF1LGF2KQppZiBub3QgYXAuRXhwYW5kYWJsZSB0aGVuCmFwLkV4cGFuZGFibGU9dHJ1ZQphci5WaXNpYmxlPXRydWUKZW5kCmF2LlBhcmVudD1hcy5Db250ZW50CnJldHVybiBhai5O",
"ZXcoYXYsYW4pCmVuZAoKZnVuY3Rpb24gYXAuT3BlbihhdSkKaWYgYXAuRXhwYW5kYWJsZSB0aGVuCmFwLk9wZW5lZD10cnVlCmFoKGFzLDAuMzMsewpTaXplPVVEaW0yLm5ldygxLDAsMCxhcC5IZWFkZXJTaXplKyhhcy5Db250ZW50LkFic29sdXRlU2l6ZS5ZL2Fu",
"KSkKfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCgphaChhci5JbWFnZUxhYmVsLDAuMSx7Um90YXRpb249MTgwfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxh",
"eSgpCmVuZAplbmQKZnVuY3Rpb24gYXAuQ2xvc2UoYXUpCmlmIGFwLkV4cGFuZGFibGUgdGhlbgphcC5PcGVuZWQ9ZmFsc2UKYWgoYXMsMC4yNix7ClNpemU9VURpbTIubmV3KDEsMCwwLGFwLkhlYWRlclNpemUpCn0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVt",
"LkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQphaChhci5JbWFnZUxhYmVsLDAuMSx7Um90YXRpb249MH0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplbmQKZW5kCgphZS5BZGRTaWduYWwoYXMuVGV4dEJ1",
"dHRvbi5Nb3VzZUJ1dHRvbjFDbGljayxmdW5jdGlvbigpCmlmIGFwLkV4cGFuZGFibGUgdGhlbgppZiBhcC5PcGVuZWQgdGhlbgphcDpDbG9zZSgpCmVsc2UKYXA6T3BlbigpCmVuZAplbmQKZW5kKQoKYWUuQWRkU2lnbmFsKGFzLkNvbnRlbnQuVUlMaXN0TGF5b3V0",
"OkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJBYnNvbHV0ZUNvbnRlbnRTaXplIixmdW5jdGlvbigpCmlmIGFwLk9wZW5lZCB0aGVuCmFwOk9wZW4oKQplbmQKZW5kKQoKaWYgYXAuT3BlbmVkIHRoZW4KdGFzay5zcGF3bihmdW5jdGlvbigpCnRhc2sud2FpdCgpCmFw",
"Ok9wZW4oKQplbmQpCmVuZAoKCgpyZXR1cm4gYXAKZW5kCgoKcmV0dXJuIGFhIGVuZCBmdW5jdGlvbiBhLlcoKQpyZXR1cm57ClRhYj0idGFibGUtb2YtY29udGVudHMiLApQYXJhZ3JhcGg9InR5cGUiLApCdXR0b249InNxdWFyZS1tb3VzZS1wb2ludGVyIiwKVG9n",
"Z2xlPSJ0b2dnbGUtcmlnaHQiLApTbGlkZXI9InNsaWRlcnMtaG9yaXpvbnRhbCIsCktleWJpbmQ9ImNvbW1hbmQiLApJbnB1dD0idGV4dC1jdXJzb3ItaW5wdXQiLApEcm9wZG93bj0iY2hldnJvbnMtdXAtZG93biIsCkNvZGU9InRlcm1pbmFsIiwKQ29sb3JwaWNr",
"ZXI9InBhbGV0dGUiLAp9ZW5kIGZ1bmN0aW9uIGEuWCgpCmxvY2FsIGFhPShjbG9uZXJlZiBvciBjbG9uZXJlZmVyZW5jZSBvciBmdW5jdGlvbihhYSlyZXR1cm4gYWEgZW5kKQoKYWEoZ2FtZTpHZXRTZXJ2aWNlIlVzZXJJbnB1dFNlcnZpY2UiKQoKbG9jYWwgYWU9",
"ewpNYXJnaW49OCwKUGFkZGluZz05LAp9CgoKbG9jYWwgYWY9YS5sb2FkJ2InCmxvY2FsIGFoPWFmLk5ldwpsb2NhbCBhaj1hZi5Ud2VlbgoKCmZ1bmN0aW9uIGFlLm5ldyhhayxhbCxhbSkKbG9jYWwgYW49ewpJY29uU2l6ZT0xOCwKUGFkZGluZz0xNCwKUmFkaXVz",
"PTIyLApXaWR0aD00MDAsCk1heEhlaWdodD0zODAsCgpJY29ucz1hLmxvYWQnVycKfQoKCmxvY2FsIGFvPWFoKCJUZXh0Qm94Iix7ClRleHQ9IiIsClBsYWNlaG9sZGVyVGV4dD0iU2VhcmNoLi4uIiwKVGhlbWVUYWc9ewpQbGFjZWhvbGRlckNvbG9yMz0iUGxhY2Vo",
"b2xkZXIiLApUZXh0Q29sb3IzPSJUZXh0IiwKfSwKU2l6ZT1VRGltMi5uZXcoCjEsCi0oKGFuLkljb25TaXplKjIpKyhhbi5QYWRkaW5nKjIpKSwKMCwKMAopLApBdXRvbWF0aWNTaXplPSJZIiwKQ2xpcHNEZXNjZW5kYW50cz10cnVlLApDbGVhclRleHRPbkZvY3Vz",
"PWZhbHNlLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKRm9udEZhY2U9Rm9udC5uZXcoYWYuRm9udCxFbnVtLkZvbnRXZWlnaHQuUmVndWxhciksClRleHRTaXplPTE4LAp9KQoKbG9jYWwgYXA9YWgoIkltYWdlTGFiZWwi",
"LHsKSW1hZ2U9YWYuSWNvbiJ4IlsxXSwKSW1hZ2VSZWN0U2l6ZT1hZi5JY29uIngiWzJdLkltYWdlUmVjdFNpemUsCkltYWdlUmVjdE9mZnNldD1hZi5JY29uIngiWzJdLkltYWdlUmVjdFBvc2l0aW9uLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRoZW1lVGFn",
"PXsKSW1hZ2VDb2xvcjM9Ikljb24iLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0uMSwKU2l6ZT1VRGltMi5uZXcoMCxhbi5JY29uU2l6ZSwwLGFuLkljb25TaXplKQp9LHsKYWgoIlRleHRCdXR0b24iLHsKU2l6ZT1VRGltMi5uZXcoMSw4LDEsOCksCkJhY2tncm91bmRU",
"cmFuc3BhcmVuY3k9MSwKQWN0aXZlPXRydWUsClpJbmRleD05OTk5OTk5OTksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApUZXh0PSIiLAp9KQp9KQoKbG9jYWwgYXE9YWgoIlNjcm9sbGlu",
"Z0ZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDApLApBdXRvbWF0aWNDYW52YXNTaXplPSJZIiwKU2Nyb2xsaW5nRGlyZWN0aW9uPSJZIiwKRWxhc3RpY0JlaGF2aW9yPSJOZXZlciIsClNjcm9sbEJhclRoaWNrbmVzcz0wLApDYW52YXNTaXplPVVEaW0yLm5l",
"dygwLDAsMCwwKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApWaXNpYmxlPWZhbHNlCn0sewphaCgiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCwwKSwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLAp9KSwKYWgoIlVJUGFkZGluZyIsewpQYWRk",
"aW5nVG9wPVVEaW0ubmV3KDAsYW4uUGFkZGluZyksClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYW4uUGFkZGluZyksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLGFuLlBhZGRpbmcpLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsYW4uUGFkZGluZyksCn0pCn0pCgps",
"b2NhbCBhcj1hZi5OZXdSb3VuZEZyYW1lKGFuLlJhZGl1cywiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IkJhY2tncm91bmQiLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0wLAp9LHsKYWYuTmV3Um91bmRG",
"cmFtZShhbi5SYWRpdXMsIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCgpWaXNpYmxlPWZhbHNlLApJbWFnZUNvbG9yMz1Db2xvcjMubmV3KDEsMSwxKSwKSW1hZ2VUcmFuc3BhcmVuY3k9Ljk4LApO",
"YW1lPSJGcmFtZSIsCn0sewphaCgiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsNDYpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewoKCgoKCgoKCmFoKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKQmFja2dyb3VuZFRyYW5zcGFy",
"ZW5jeT0xLAp9LHsKYWgoIkltYWdlTGFiZWwiLHsKSW1hZ2U9YWYuSWNvbiJzZWFyY2giWzFdLApJbWFnZVJlY3RTaXplPWFmLkljb24ic2VhcmNoIlsyXS5JbWFnZVJlY3RTaXplLApJbWFnZVJlY3RPZmZzZXQ9YWYuSWNvbiJzZWFyY2giWzJdLkltYWdlUmVjdFBv",
"c2l0aW9uLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9Ikljb24iLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0uMSwKU2l6ZT1VRGltMi5uZXcoMCxhbi5JY29uU2l6ZSwwLGFuLkljb25TaXplKQp9KSwKYW8sCmFwLAphaCgi",
"VUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCxhbi5QYWRkaW5nKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLAp9KSwKYWgoIlVJUGFkZGluZyIsewpQYWRkaW5nTGVmdD1VRGltLm5ldygwLGFu",
"LlBhZGRpbmcpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCxhbi5QYWRkaW5nKSwKfSkKfSkKfSksCmFoKCJGcmFtZSIsewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkF1dG9tYXRpY1NpemU9IlkiLApTaXplPVVEaW0yLm5ldygxLDAsMCwwKSwKTmFtZT0iUmVz",
"dWx0cyIsCn0sewphaCgiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMSksClRoZW1lVGFnPXsKQmFja2dyb3VuZENvbG9yMz0iT3V0bGluZSIsCn0sCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9LjksClZpc2libGU9ZmFsc2UsCn0pLAphcSwKYWgoIlVJU2l6",
"ZUNvbnN0cmFpbnQiLHsKTWF4U2l6ZT1WZWN0b3IyLm5ldyhhbi5XaWR0aCxhbi5NYXhIZWlnaHQpLAp9KSwKfSksCmFoKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDApLApGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsCn0pLAp9KQp9KQoKbG9j",
"YWwgYXM9YWgoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDAsYW4uV2lkdGgsMCwwKSwKQXV0b21hdGljU2l6ZT0iWSIsClBhcmVudD1hbCwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApBbmNob3JQb2lu",
"dD1WZWN0b3IyLm5ldygwLjUsMC41KSwKVmlzaWJsZT1mYWxzZSwKClpJbmRleD05OTk5OTk5OSwKfSx7CmFoKCJVSVNjYWxlIix7ClNjYWxlPS45LAp9KSwKYXIsCmFmLk5ld1JvdW5kRnJhbWUoYW4uUmFkaXVzLCJTcXVpcmNsZU91dGxpbmUyIix7ClNpemU9VURp",
"bTIubmV3KDEsMCwxLDApLApUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJPdXRsaW5lIiwKfSwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKfSx7CmFoKCJVSUdyYWRpZW50Iix7ClJvdGF0aW9uPTQ1LApUcmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJT",
"ZXF1ZW5jZUtleXBvaW50Lm5ldygwLDAuNTUpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjUsMC44KSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMSwwLjYpCn0KfSkKfSkKfSkKCmxvY2FsIGZ1bmN0aW9uIENyZWF0ZVNlYXJjaFRhYihhdSxhdixh",
"dyxheCxheSxheikKbG9jYWwgYUE9YWgoIlRleHRCdXR0b24iLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBhcmVudD1heCBvciBuaWwKfSx7CmFmLk5ld1JvdW5kRnJhbWUoYW4u",
"UmFkaXVzLTExLCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMCwwKSwKUG9zaXRpb249VURpbTIubmV3KDAuNSwwLDAuNSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksCgpUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJUZXh0IiwKfSwK",
"SW1hZ2VUcmFuc3BhcmVuY3k9MSwKTmFtZT0iTWFpbiIKfSx7CmFmLk5ld1JvdW5kRnJhbWUoYW4uUmFkaXVzLTExLCJTcXVpcmNsZU91dGxpbmUyIix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApBbmNo",
"b3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMC41KSwKVGhlbWVUYWc9ewpJbWFnZUNvbG9yMz0iT3V0bGluZSIsCn0sCkltYWdlVHJhbnNwYXJlbmN5PTEsCk5hbWU9Ik91dGxpbmUiLAp9LHsKYWgoIlVJR3JhZGllbnQiLHsKUm90YXRpb249NjUsClRyYW5zcGFyZW5j",
"eT1OdW1iZXJTZXF1ZW5jZS5uZXd7Ck51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAsMC41NSksCk51bWJlclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSwwLjgpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLDAuNikKfQp9KSwKYWgoIlVJUGFkZGluZyIs",
"ewpQYWRkaW5nVG9wPVVEaW0ubmV3KDAsYW4uUGFkZGluZy0yKSwKUGFkZGluZ0xlZnQ9VURpbS5uZXcoMCxhbi5QYWRkaW5nKSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsYW4uUGFkZGluZyksClBhZGRpbmdCb3R0b209VURpbS5uZXcoMCxhbi5QYWRkaW5nLTIp",
"LAp9KSwKYWgoIkltYWdlTGFiZWwiLHsKSW1hZ2U9YWYuSWNvbihhdylbMV0sCkltYWdlUmVjdFNpemU9YWYuSWNvbihhdylbMl0uSW1hZ2VSZWN0U2l6ZSwKSW1hZ2VSZWN0T2Zmc2V0PWFmLkljb24oYXcpWzJdLkltYWdlUmVjdFBvc2l0aW9uLApCYWNrZ3JvdW5k",
"VHJhbnNwYXJlbmN5PTEsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9Ikljb24iLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0uMSwKU2l6ZT1VRGltMi5uZXcoMCxhbi5JY29uU2l6ZSwwLGFuLkljb25TaXplKQp9KSwKYWgoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEs",
"LWFuLkljb25TaXplLWFuLlBhZGRpbmcsMCwwKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKYWgoIlRleHRMYWJlbCIsewpUZXh0PWF1LApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiLAp9LApUZXh0U2l6ZT0xNywKQmFja2dyb3VuZFRyYW5zcGFy",
"ZW5jeT0xLApUZXh0WEFsaWdubWVudD0iTGVmdCIsCkZvbnRGYWNlPUZvbnQubmV3KGFmLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksClNpemU9VURpbTIubmV3KDEsMCwwLDApLApUZXh0VHJ1bmNhdGU9IkF0RW5kIiwKQXV0b21hdGljU2l6ZT0iWSIsCk5h",
"bWU9IlRpdGxlIgp9KSwKYWgoIlRleHRMYWJlbCIsewpUZXh0PWF2IG9yIiIsClZpc2libGU9YXYgYW5kIHRydWUgb3IgZmFsc2UsClRoZW1lVGFnPXsKVGV4dENvbG9yMz0iVGV4dCIsCn0sClRleHRTaXplPTE1LApUZXh0VHJhbnNwYXJlbmN5PS4zLApCYWNrZ3Jv",
"dW5kVHJhbnNwYXJlbmN5PTEsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKRm9udEZhY2U9Rm9udC5uZXcoYWYuRm9udCxFbnVtLkZvbnRXZWlnaHQuTWVkaXVtKSwKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksClRleHRUcnVuY2F0ZT0iQXRFbmQiLApBdXRvbWF0aWNT",
"aXplPSJZIiwKTmFtZT0iRGVzYyIKfSlvciBuaWwsCmFoKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDYpLApGaWxsRGlyZWN0aW9uPSJWZXJ0aWNhbCIsCn0pCn0pLAphaCgiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCxhbi5Q",
"YWRkaW5nKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsCn0pCn0pLAp9LHRydWUpLAphaCgiRnJhbWUiLHsKTmFtZT0iUGFyZW50Q29udGFpbmVyIiwKU2l6ZT1VRGltMi5uZXcoMSwtYW4uUGFkZGluZywwLDApLApBdXRvbWF0aWNTaXplPSJZIiwKQmFja2dy",
"b3VuZFRyYW5zcGFyZW5jeT0xLApWaXNpYmxlPWF5LAoKfSx7CmFmLk5ld1JvdW5kRnJhbWUoOTksIlNxdWlyY2xlIix7ClNpemU9VURpbTIubmV3KDAsMiwxLDApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlRleHQi",
"Cn0sCkltYWdlVHJhbnNwYXJlbmN5PS45LAp9KSwKYWgoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsLWFuLlBhZGRpbmctMiwwLDApLApQb3NpdGlvbj1VRGltMi5uZXcoMCxhbi5QYWRkaW5nKzIsMCwwKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsK",
"YWgoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsMCksCkZpbGxEaXJlY3Rpb249IlZlcnRpY2FsIiwKfSksCn0pLAp9KSwKYWgoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsMCksCkZpbGxEaXJlY3Rpb249IlZlcnRpY2FsIiwK",
"SG9yaXpvbnRhbEFsaWdubWVudD0iUmlnaHQiCn0pCn0pCgoKCmFBLk1haW4uU2l6ZT1VRGltMi5uZXcoCjEsCjAsCjAsCmFBLk1haW4uT3V0bGluZS5GcmFtZS5EZXNjLlZpc2libGUgYW5kKCgoYW4uUGFkZGluZy0yKSoyKSthQS5NYWluLk91dGxpbmUuRnJhbWUu",
"VGl0bGUuVGV4dEJvdW5kcy5ZKzYrYUEuTWFpbi5PdXRsaW5lLkZyYW1lLkRlc2MuVGV4dEJvdW5kcy5ZKQpvcigoKGFuLlBhZGRpbmctMikqMikrYUEuTWFpbi5PdXRsaW5lLkZyYW1lLlRpdGxlLlRleHRCb3VuZHMuWSkKKQoKYWYuQWRkU2lnbmFsKGFBLk1haW4u",
"TW91c2VFbnRlcixmdW5jdGlvbigpCmFqKGFBLk1haW4sLjA0LHtJbWFnZVRyYW5zcGFyZW5jeT0uOTV9KTpQbGF5KCkKYWooYUEuTWFpbi5PdXRsaW5lLC4wNCx7SW1hZ2VUcmFuc3BhcmVuY3k9Ljd9KTpQbGF5KCkKZW5kKQphZi5BZGRTaWduYWwoYUEuTWFpbi5J",
"bnB1dEVuZGVkLGZ1bmN0aW9uKCkKYWooYUEuTWFpbiwuMDgse0ltYWdlVHJhbnNwYXJlbmN5PTF9KTpQbGF5KCkKYWooYUEuTWFpbi5PdXRsaW5lLC4wOCx7SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQplbmQpCmFmLkFkZFNpZ25hbChhQS5NYWluLk1vdXNl",
"QnV0dG9uMUNsaWNrLGZ1bmN0aW9uKCkKaWYgYXogdGhlbgpheigpCmVuZAplbmQpCgpyZXR1cm4gYUEKZW5kCgpsb2NhbCBmdW5jdGlvbiBDb250YWluc1RleHQoYXUsYXYpCmlmIG5vdCBhdiBvciBhdj09IiJ0aGVuCnJldHVybiBmYWxzZQplbmQKCmlmIG5vdCBh",
"dSBvciBhdT09IiJ0aGVuCnJldHVybiBmYWxzZQplbmQKCmxvY2FsIGF3PXN0cmluZy5sb3dlcihhdSkKbG9jYWwgYXg9c3RyaW5nLmxvd2VyKGF2KQoKcmV0dXJuIHN0cmluZy5maW5kKGF3LGF4LDEsdHJ1ZSl+PW5pbAplbmQKCmxvY2FsIGZ1bmN0aW9uIFNlYXJj",
"aChhdSkKaWYgbm90IGF1IG9yIGF1PT0iInRoZW4KcmV0dXJue30KZW5kCgpsb2NhbCBhdj17fQpmb3IgYXcsYXggaW4gbmV4dCxhay5UYWJzIGRvCmxvY2FsIGF5PUNvbnRhaW5zVGV4dChheC5UaXRsZSBvciIiLGF1KQpsb2NhbCBhej17fQoKZm9yIGFBLGFCIGlu",
"IG5leHQsYXguRWxlbWVudHMgZG8KaWYgYUIuX190eXBlfj0iU2VjdGlvbiJ0aGVuCmxvY2FsIGFDPUNvbnRhaW5zVGV4dChhQi5UaXRsZSBvciIiLGF1KQpsb2NhbCBhRD1Db250YWluc1RleHQoYUIuRGVzYyBvciIiLGF1KQoKaWYgYUMgb3IgYUQgdGhlbgphelth",
"QV09ewpUaXRsZT1hQi5UaXRsZSwKRGVzYz1hQi5EZXNjLApPcmlnaW5hbD1hQiwKX190eXBlPWFCLl9fdHlwZSwKSW5kZXg9YUEsCn0KZW5kCmVuZAplbmQKCmlmIGF5IG9yIG5leHQoYXopfj1uaWwgdGhlbgphdlthd109ewpUYWI9YXgsClRpdGxlPWF4LlRpdGxl",
"LApJY29uPWF4Lkljb24sCkVsZW1lbnRzPWF6LAp9CmVuZAplbmQKcmV0dXJuIGF2CmVuZAoKZnVuY3Rpb24gYW4uU2VhcmNoKGF1LGF2KQphdj1hdiBvciIiCgpsb2NhbCBhdz1TZWFyY2goYXYpCgphcS5WaXNpYmxlPXRydWUKYXIuRnJhbWUuUmVzdWx0cy5GcmFt",
"ZS5WaXNpYmxlPXRydWUKZm9yIGF4LGF5IGluIG5leHQsYXE6R2V0Q2hpbGRyZW4oKWRvCmlmIGF5LkNsYXNzTmFtZX49IlVJTGlzdExheW91dCJhbmQgYXkuQ2xhc3NOYW1lfj0iVUlQYWRkaW5nInRoZW4KYXk6RGVzdHJveSgpCmVuZAplbmQKCmlmIGF3IGFuZCBu",
"ZXh0KGF3KX49bmlsIHRoZW4KZm9yIGF6LGFBIGluIG5leHQsYXcgZG8KbG9jYWwgYUI9YW4uSWNvbnMuVGFiCmxvY2FsIGFDPUNyZWF0ZVNlYXJjaFRhYihhQS5UaXRsZSxuaWwsYUIsYXEsdHJ1ZSxmdW5jdGlvbigpCmFuOkNsb3NlKCkKYWs6U2VsZWN0VGFiKGF6",
"KQplbmQpCmlmIGFBLkVsZW1lbnRzIGFuZCBuZXh0KGFBLkVsZW1lbnRzKX49bmlsIHRoZW4KZm9yIGFELGFFIGluIG5leHQsYUEuRWxlbWVudHMgZG8KbG9jYWwgYUY9YW4uSWNvbnNbYUUuX190eXBlXQpDcmVhdGVTZWFyY2hUYWIoYUUuVGl0bGUsYUUuRGVzYyxh",
"RixhQzpGaW5kRmlyc3RDaGlsZCJQYXJlbnRDb250YWluZXIiYW5kIGFDLlBhcmVudENvbnRhaW5lci5GcmFtZSBvciBuaWwsZmFsc2UsZnVuY3Rpb24oKQphbjpDbG9zZSgpCmFrOlNlbGVjdFRhYihheikKaWYgYUEuVGFiLlNjcm9sbFRvVGhlRWxlbWVudCB0aGVu",
"CgphQS5UYWI6U2Nyb2xsVG9UaGVFbGVtZW50KGFFLkluZGV4KQplbmQKCmVuZCkKCmVuZAplbmQKZW5kCmVsc2VpZiBhdn49IiJ0aGVuCmFoKCJUZXh0TGFiZWwiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDAsNzApLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClRl",
"eHQ9Ik5vIHJlc3VsdHMgZm91bmQiLApUZXh0U2l6ZT0xNiwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJUZXh0IiwKfSwKVGV4dFRyYW5zcGFyZW5jeT0uMiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApGb250RmFjZT1Gb250Lm5ldyhhZi5Gb250LEVudW0uRm9u",
"dFdlaWdodC5NZWRpdW0pLApQYXJlbnQ9YXEsCk5hbWU9Ik5vdEZvdW5kIiwKfSkKZWxzZQphcS5WaXNpYmxlPWZhbHNlCmFyLkZyYW1lLlJlc3VsdHMuRnJhbWUuVmlzaWJsZT1mYWxzZQplbmQKZW5kCgphZi5BZGRTaWduYWwoYW86R2V0UHJvcGVydHlDaGFuZ2Vk",
"U2lnbmFsIlRleHQiLGZ1bmN0aW9uKCkKYW46U2VhcmNoKGFvLlRleHQpCmVuZCkKCmFmLkFkZFNpZ25hbChhcS5VSUxpc3RMYXlvdXQ6R2V0UHJvcGVydHlDaGFuZ2VkU2lnbmFsIkFic29sdXRlQ29udGVudFNpemUiLGZ1bmN0aW9uKCkKCmFqKGFxLC4wNix7U2l6",
"ZT1VRGltMi5uZXcoCjEsCjAsCjAsCm1hdGguY2xhbXAoYXEuVUlMaXN0TGF5b3V0LkFic29sdXRlQ29udGVudFNpemUuWSsoYW4uUGFkZGluZyoyKSwwLGFuLk1heEhlaWdodCkKKX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5J",
"bk91dCk6UGxheSgpCgoKCgoKCmVuZCkKCmZ1bmN0aW9uIGFuLk9wZW4oYXUpCnRhc2suc3Bhd24oZnVuY3Rpb24oKQphci5GcmFtZS5WaXNpYmxlPXRydWUKYXMuVmlzaWJsZT10cnVlCmFqKGFzLlVJU2NhbGUsLjEyLHtTY2FsZT0xfSxFbnVtLkVhc2luZ1N0eWxl",
"LlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmVuZCkKZW5kCgpmdW5jdGlvbiBhbi5DbG9zZShhdSkKdGFzay5zcGF3bihmdW5jdGlvbigpCmFtKCkKYXIuRnJhbWUuVmlzaWJsZT1mYWxzZQphaihhcy5VSVNjYWxlLC4xMix7U2NhbGU9MX0s",
"RW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQoKdGFzay53YWl0KC4xMikKYXMuVmlzaWJsZT1mYWxzZQplbmQpCmVuZAoKYWYuQWRkU2lnbmFsKGFwLlRleHRCdXR0b24uTW91c2VCdXR0b24xQ2xpY2ssZnVuY3Rp",
"b24oKQphbjpDbG9zZSgpCmVuZCkKCmFuOk9wZW4oKQoKcmV0dXJuIGFuCmVuZAoKcmV0dXJuIGFlIGVuZCBmdW5jdGlvbiBhLlkoKQpsb2NhbCBhYT0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWEpcmV0dXJuIGFhIGVuZCkKCmxvY2Fs",
"IGFlPWFhKGdhbWU6R2V0U2VydmljZSJVc2VySW5wdXRTZXJ2aWNlIikKYWEoZ2FtZTpHZXRTZXJ2aWNlIlJ1blNlcnZpY2UiKQoKbG9jYWwgYWY9d29ya3NwYWNlLkN1cnJlbnRDYW1lcmEKCmxvY2FsIGFoPWEubG9hZCdxJwoKbG9jYWwgYWo9YS5sb2FkJ2InCmxv",
"Y2FsIGFrPWFqLk5ldwpsb2NhbCBhbD1hai5Ud2VlbgoKCmxvY2FsIGFtPWEubG9hZCd0Jy5OZXcKbG9jYWwgYW49YS5sb2FkJ2onLk5ldwpsb2NhbCBhbz1hLmxvYWQndScuTmV3CmxvY2FsIGFwPWEubG9hZCd2JwoKbG9jYWwgYXE9YS5sb2FkJ3cnCgoKCnJldHVy",
"biBmdW5jdGlvbihhcikKbG9jYWwgYXM9ewpUaXRsZT1hci5UaXRsZSBvciJVSSBMaWJyYXJ5IiwKQXV0aG9yPWFyLkF1dGhvciwKSWNvbj1hci5JY29uLApJY29uU2l6ZT1hci5JY29uU2l6ZSBvciAyMiwKSWNvblRoZW1lZD1hci5JY29uVGhlbWVkLApGb2xkZXI9",
"YXIuRm9sZGVyLApSZXNpemFibGU9YXIuUmVzaXphYmxlfj1mYWxzZSwKQmFja2dyb3VuZD1hci5CYWNrZ3JvdW5kLApCYWNrZ3JvdW5kSW1hZ2VUcmFuc3BhcmVuY3k9YXIuQmFja2dyb3VuZEltYWdlVHJhbnNwYXJlbmN5IG9yIDAsClNoYWRvd1RyYW5zcGFyZW5j",
"eT1hci5TaGFkb3dUcmFuc3BhcmVuY3kgb3IgMC43LApVc2VyPWFyLlVzZXIgb3J7fSwKRm9vdGVyPWFyLkZvb3RlciBvcnt9LApUb3BiYXI9YXIuVG9wYmFyIG9ye0hlaWdodD01MixCdXR0b25zVHlwZT0iRGVmYXVsdCJ9LAoKU2l6ZT1hci5TaXplLAoKTWluU2l6",
"ZT1hci5NaW5TaXplIG9yIFZlY3RvcjIubmV3KDU2MCwzNTApLApNYXhTaXplPWFyLk1heFNpemUgb3IgVmVjdG9yMi5uZXcoODUwLDU2MCksCgpUb3BCYXJCdXR0b25JY29uU2l6ZT1hci5Ub3BCYXJCdXR0b25JY29uU2l6ZSBvciAxNiwKClRvZ2dsZUtleT1hci5U",
"b2dnbGVLZXksCkVsZW1lbnRzUmFkaXVzPWFyLkVsZW1lbnRzUmFkaXVzLApSYWRpdXM9YXIuUmFkaXVzIG9yIDE2LApUcmFuc3BhcmVudD1hci5UcmFuc3BhcmVudCBvciBmYWxzZSwKSGlkZVNlYXJjaEJhcj1hci5IaWRlU2VhcmNoQmFyfj1mYWxzZSwKU2Nyb2xs",
"QmFyRW5hYmxlZD1hci5TY3JvbGxCYXJFbmFibGVkIG9yIGZhbHNlLApTaWRlQmFyV2lkdGg9YXIuU2lkZUJhcldpZHRoIG9yIDIwMCwKQWNyeWxpYz1hci5BY3J5bGljIG9yIGZhbHNlLApOZXdFbGVtZW50cz1hci5OZXdFbGVtZW50cyBvciBmYWxzZSwKSWdub3Jl",
"QWxlcnRzPWFyLklnbm9yZUFsZXJ0cyBvciBmYWxzZSwKSGlkZVBhbmVsQmFja2dyb3VuZD1hci5IaWRlUGFuZWxCYWNrZ3JvdW5kIG9yIGZhbHNlLApBdXRvU2NhbGU9YXIuQXV0b1NjYWxlfj1mYWxzZSwKT3BlbkJ1dHRvbj1hci5PcGVuQnV0dG9uLAoKUG9zaXRp",
"b249VURpbTIubmV3KDAuNSwwLDAuNSwwKSwKVUlDb3JuZXI9bmlsLApVSVBhZGRpbmc9MTQsClVJRWxlbWVudHM9e30sCkNhbkRyb3Bkb3duPXRydWUsCkNsb3NlZD1mYWxzZSwKUGFyZW50PWFyLlBhcmVudCwKRGVzdHJveWVkPWZhbHNlLApJc0Z1bGxzY3JlZW49",
"ZmFsc2UsCkNhblJlc2l6ZT1hci5SZXNpemFibGV+PWZhbHNlLApJc09wZW5CdXR0b25FbmFibGVkPXRydWUsCgpDdXJyZW50Q29uZmlnPW5pbCwKQ29uZmlnTWFuYWdlcj1uaWwsCkFjcnlsaWNQYWludD1uaWwsCkN1cnJlbnRUYWI9bmlsLApUYWJNb2R1bGU9bmls",
"LAoKT25PcGVuQ2FsbGJhY2s9bmlsLApPbkNsb3NlQ2FsbGJhY2s9bmlsLApPbkRlc3Ryb3lDYWxsYmFjaz1uaWwsCgpJc1BDPWZhbHNlLAoKR2FwPTUsCgpUb3BCYXJCdXR0b25zPXt9LApBbGxFbGVtZW50cz17fSwKCkVsZW1lbnRDb25maWc9e30sCgpQZW5kaW5n",
"RmxhZ3M9e30sCgpJc1RvZ2dsZURyYWdnaW5nPWZhbHNlLAp9Cgphcy5VSUNvcm5lcj1hcy5SYWRpdXMKCmFzLkVsZW1lbnRDb25maWc9ewpVSVBhZGRpbmc9KGFzLk5ld0VsZW1lbnRzIGFuZCAxMCBvciAxMyksClVJQ29ybmVyPWFzLkVsZW1lbnRzUmFkaXVzIG9y",
"KGFzLk5ld0VsZW1lbnRzIGFuZCAyMyBvciAxMiksCn0KCmxvY2FsIGF1PWFzLlNpemUgb3IgVURpbTIubmV3KDAsNTgwLDAsNDYwKQphcy5TaXplPVVEaW0yLm5ldygKYXUuWC5TY2FsZSwKbWF0aC5jbGFtcChhdS5YLk9mZnNldCxhcy5NaW5TaXplLlgsYXMuTWF4",
"U2l6ZS5YKSwKYXUuWS5TY2FsZSwKbWF0aC5jbGFtcChhdS5ZLk9mZnNldCxhcy5NaW5TaXplLlksYXMuTWF4U2l6ZS5ZKQopCgppZiBhcy5Ub3BiYXI9PXt9dGhlbgphcy5Ub3BiYXI9e0hlaWdodD01MixCdXR0b25zVHlwZT0iRGVmYXVsdCJ9CmVuZAoKaWYgYXMu",
"Rm9sZGVyIHRoZW4KaWYgbm90IGlzZm9sZGVyKCJXaW5kVUkvIi4uYXMuRm9sZGVyKXRoZW4KbWFrZWZvbGRlcigiV2luZFVJLyIuLmFzLkZvbGRlcikKZW5kCmlmIG5vdCBpc2ZvbGRlcigiV2luZFVJLyIuLmFzLkZvbGRlci4uIi9hc3NldHMiKXRoZW4KbWFrZWZv",
"bGRlcigiV2luZFVJLyIuLmFzLkZvbGRlci4uIi9hc3NldHMiKQplbmQKaWYgbm90IGlzZm9sZGVyKGFzLkZvbGRlcil0aGVuCm1ha2Vmb2xkZXIoYXMuRm9sZGVyKQplbmQKaWYgbm90IGlzZm9sZGVyKGFzLkZvbGRlci4uIi9hc3NldHMiKXRoZW4KbWFrZWZvbGRl",
"cihhcy5Gb2xkZXIuLiIvYXNzZXRzIikKZW5kCmVuZAoKbG9jYWwgYXY9YWsoIlVJQ29ybmVyIix7CkNvcm5lclJhZGl1cz1VRGltLm5ldygwLGFzLlVJQ29ybmVyKQp9KQoKaWYgYXMuRm9sZGVyIHRoZW4KYXMuQ29uZmlnTWFuYWdlcj1hcTpJbml0KGFzKQplbmQK",
"CgppZiBhcy5BY3J5bGljIHRoZW4gbG9jYWwKYXcsIGF4PWFoLkFjcnlsaWNQYWludHtVc2VBY3J5bGljPWFzLkFjcnlsaWN9Cgphcy5BY3J5bGljUGFpbnQ9YXcKZW5kCgpsb2NhbCBhdz1haygiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMCwzMiwwLDMyKSwKUG9z",
"aXRpb249VURpbTIubmV3KDEsMCwxLDApLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldyguNSwuNSksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKWkluZGV4PTk5LApBY3RpdmU9dHJ1ZQp9LHsKYWsoIkltYWdlTGFiZWwiLHsKU2l6ZT1VRGltMi5uZXcoMCw5Niww",
"LDk2KSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApJbWFnZT0icmJ4YXNzZXRpZDovLzEyMDk5NzAzMzQ2ODg4NyIsClBvc2l0aW9uPVVEaW0yLm5ldygwLjUsLTE2LDAuNSwtMTYpLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMC41KSwKSW1hZ2VUcmFu",
"c3BhcmVuY3k9MSwKfSkKfSkKbG9jYWwgYXg9YWouTmV3Um91bmRGcmFtZShhcy5VSUNvcm5lciwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlVHJhbnNwYXJlbmN5PTEsCkltYWdlQ29sb3IzPUNvbG9yMy5uZXcoMCwwLDApLApaSW5k",
"ZXg9OTgsCkFjdGl2ZT1mYWxzZSwKfSx7CmFrKCJJbWFnZUxhYmVsIix7ClNpemU9VURpbTIubmV3KDAsNzAsMCw3MCksCkltYWdlPWFqLkljb24iZXhwYW5kIlsxXSwKSW1hZ2VSZWN0T2Zmc2V0PWFqLkljb24iZXhwYW5kIlsyXS5JbWFnZVJlY3RQb3NpdGlvbiwK",
"SW1hZ2VSZWN0U2l6ZT1hai5JY29uImV4cGFuZCJbMl0uSW1hZ2VSZWN0U2l6ZSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMC41KSwKSW1hZ2VUcmFu",
"c3BhcmVuY3k9MSwKfSksCn0pCgpsb2NhbCBheT1hai5OZXdSb3VuZEZyYW1lKGFzLlVJQ29ybmVyLCJTcXVpcmNsZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMSwwKSwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKSW1hZ2VDb2xvcjM9Q29sb3IzLm5ldygwLDAsMCksClpJ",
"bmRleD05OTksCkFjdGl2ZT1mYWxzZSwKfSkKCgoKCgoKCgoKCmFzLlVJRWxlbWVudHMuU2lkZUJhcj1haygiU2Nyb2xsaW5nRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoCjEsCmFzLlNjcm9sbEJhckVuYWJsZWQgYW5kLTMtKGFzLlVJUGFkZGluZy8yKW9yIDAsCjEs",
"Cm5vdCBhcy5IaWRlU2VhcmNoQmFyIGFuZC00NSBvciAwCiksClBvc2l0aW9uPVVEaW0yLm5ldygwLDAsMSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMCwxKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTY3JvbGxCYXJUaGlja25lc3M9MCwKRWxhc3Rp",
"Y0JlaGF2aW9yPSJOZXZlciIsCkNhbnZhc1NpemU9VURpbTIubmV3KDAsMCwwLDApLApBdXRvbWF0aWNDYW52YXNTaXplPSJZIiwKU2Nyb2xsaW5nRGlyZWN0aW9uPSJZIiwKQ2xpcHNEZXNjZW5kYW50cz10cnVlLApWZXJ0aWNhbFNjcm9sbEJhclBvc2l0aW9uPSJM",
"ZWZ0IiwKfSx7CmFrKCJGcmFtZSIsewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkF1dG9tYXRpY1NpemU9IlkiLApTaXplPVVEaW0yLm5ldygxLDAsMCwwKSwKTmFtZT0iRnJhbWUiLAp9LHsKYWsoIlVJUGFkZGluZyIsewoKCgpQYWRkaW5nQm90dG9tPVVEaW0u",
"bmV3KDAsYXMuVUlQYWRkaW5nLzIpLAp9KSwKYWsoIlVJTGlzdExheW91dCIsewpTb3J0T3JkZXI9IkxheW91dE9yZGVyIiwKUGFkZGluZz1VRGltLm5ldygwLGFzLkdhcCkKfSkKfSksCmFrKCJVSVBhZGRpbmciLHsKClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYXMu",
"VUlQYWRkaW5nLzIpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCxhcy5VSVBhZGRpbmcvMiksCgp9KSwKCn0pCgphcy5VSUVsZW1lbnRzLlNpZGVCYXJDb250YWluZXI9YWsoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDAsYXMuU2lkZUJhcldpZHRoLDEsYXMuVXNl",
"ci5FbmFibGVkIGFuZC1hcy5Ub3BiYXIuSGVpZ2h0LTQyLShhcy5VSVBhZGRpbmcqMilvci1hcy5Ub3BiYXIuSGVpZ2h0KSwKUG9zaXRpb249VURpbTIubmV3KDAsMCwwLGFzLlRvcGJhci5IZWlnaHQpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClZpc2libGU9",
"dHJ1ZSwKfSx7CmFrKCJGcmFtZSIsewpOYW1lPSJDb250ZW50IiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygKMSwKMCwKMSwKbm90IGFzLkhpZGVTZWFyY2hCYXIgYW5kLTQ1LWFzLlVJUGFkZGluZy8yIG9yIDAKKSwKUG9zaXRpb249",
"VURpbTIubmV3KDAsMCwxLDApLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLDEpLAp9KSwKYXMuVUlFbGVtZW50cy5TaWRlQmFyLAp9KQoKaWYgYXMuU2Nyb2xsQmFyRW5hYmxlZCB0aGVuCmFvKGFzLlVJRWxlbWVudHMuU2lkZUJhcixhcy5VSUVsZW1lbnRzLlNp",
"ZGVCYXJDb250YWluZXIuQ29udGVudCxhcywzKQplbmQKCgphcy5VSUVsZW1lbnRzLk1haW5CYXI9YWsoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsLWFzLlVJRWxlbWVudHMuU2lkZUJhckNvbnRhaW5lci5BYnNvbHV0ZVNpemUuWCwxLC1hcy5Ub3BiYXIuSGVp",
"Z2h0KSwKUG9zaXRpb249VURpbTIubmV3KDEsMCwxLDApLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygxLDEpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewphai5OZXdSb3VuZEZyYW1lKGFzLlVJQ29ybmVyLShhcy5VSVBhZGRpbmcvMiksIlNxdWlyY2xl",
"Iix7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLApJbWFnZUNvbG9yMz1Db2xvcjMubmV3KDEsMSwxKSwKWkluZGV4PTMsCkltYWdlVHJhbnNwYXJlbmN5PS45NSwKTmFtZT0iQmFja2dyb3VuZCIsClZpc2libGU9bm90IGFzLkhpZGVQYW5lbEJhY2tncm91bmQKfSks",
"CmFrKCJVSVBhZGRpbmciLHsKClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYXMuVUlQYWRkaW5nLzIpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCxhcy5VSVBhZGRpbmcvMiksClBhZGRpbmdCb3R0b209VURpbS5uZXcoMCxhcy5VSVBhZGRpbmcvMiksCn0pCn0pCgps",
"b2NhbCBhej1haygiSW1hZ2VMYWJlbCIsewpJbWFnZT0icmJ4YXNzZXRpZDovLzg5OTIyMzA2NzciLApUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJXaW5kb3dTaGFkb3ciLAoKfSwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwxMjAsMSwxMTYp",
"LApQb3NpdGlvbj1VRGltMi5uZXcoMCwtNjAsMCwtNTgpLApTY2FsZVR5cGU9IlNsaWNlIiwKU2xpY2VDZW50ZXI9UmVjdC5uZXcoOTksOTksOTksOTkpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClpJbmRleD0tOTk5OTk5OTk5OTk5OTk5LApOYW1lPSJCbHVy",
"IiwKfSkKCgoKaWYgYWUuVG91Y2hFbmFibGVkIGFuZCBub3QgYWUuS2V5Ym9hcmRFbmFibGVkIHRoZW4KYXMuSXNQQz1mYWxzZQplbHNlaWYgYWUuS2V5Ym9hcmRFbmFibGVkIHRoZW4KYXMuSXNQQz10cnVlCmVsc2UKYXMuSXNQQz1uaWwKZW5kCgoKCgoKCgoKCgps",
"b2NhbCBhQQppZiBhcy5Vc2VyIHRoZW4KbG9jYWwgZnVuY3Rpb24gR2V0VXNlclRodW1iKClsb2NhbAphQiwgYUM9YWEoZ2FtZTpHZXRTZXJ2aWNlIlBsYXllcnMiKTpHZXRVc2VyVGh1bWJuYWlsQXN5bmMoCmFzLlVzZXIuQW5vbnltb3VzIGFuZCAxIG9yIGdhbWUu",
"UGxheWVycy5Mb2NhbFBsYXllci5Vc2VySWQsCkVudW0uVGh1bWJuYWlsVHlwZS5IZWFkU2hvdCwKRW51bS5UaHVtYm5haWxTaXplLlNpemU0MjB4NDIwCikKcmV0dXJuIGFCCmVuZAoKCmFBPWFrKCJUZXh0QnV0dG9uIix7ClNpemU9VURpbTIubmV3KDAsCihhcy5V",
"SUVsZW1lbnRzLlNpZGVCYXJDb250YWluZXIuQWJzb2x1dGVTaXplLlgpLShhcy5VSVBhZGRpbmcvMiksCjAsCjQyKyhhcy5VSVBhZGRpbmcpCiksClBvc2l0aW9uPVVEaW0yLm5ldygwLGFzLlVJUGFkZGluZy8yLDEsLShhcy5VSVBhZGRpbmcvMikpLApBbmNob3JQ",
"b2ludD1WZWN0b3IyLm5ldygwLDEpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClZpc2libGU9YXMuVXNlci5FbmFibGVkIG9yIGZhbHNlLAp9LHsKYWouTmV3Um91bmRGcmFtZShhcy5VSUNvcm5lci0oYXMuVUlQYWRkaW5nLzIpLCJTcXVpcmNsZU91dGxpbmUi",
"LHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IlRleHQiLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0xLApOYW1lPSJPdXRsaW5lIgp9LHsKYWsoIlVJR3JhZGllbnQiLHsKUm90YXRpb249NzgsCkNvbG9yPUNvbG9yU2VxdWVu",
"Y2UubmV3ewpDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQu",
"bmV3KDEuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLAp9LApUcmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsMC4xKSwKTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoMC41LDEpLApOdW1i",
"ZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsMC4xKSwKfQp9KSwKfSksCmFqLk5ld1JvdW5kRnJhbWUoYXMuVUlDb3JuZXItKGFzLlVJUGFkZGluZy8yKSwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9",
"IlRleHQiLAp9LApJbWFnZVRyYW5zcGFyZW5jeT0xLApOYW1lPSJVc2VySWNvbiIsCn0sewphaygiSW1hZ2VMYWJlbCIsewpJbWFnZT1HZXRVc2VyVGh1bWIoKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygwLDQyLDAsNDIpLApUaGVt",
"ZVRhZz17CkJhY2tncm91bmRDb2xvcjM9IlRleHQiLAp9LApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PS45MywKfSx7CmFrKCJVSUNvcm5lciIsewpDb3JuZXJSYWRpdXM9VURpbS5uZXcoMSwwKQp9KQp9KSwKYWsoIkZyYW1lIix7CkF1dG9tYXRpY1NpemU9IlhZIiwK",
"QmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLAp9LHsKYWsoIlRleHRMYWJlbCIsewpUZXh0PWFzLlVzZXIuQW5vbnltb3VzIGFuZCJBbm9ueW1vdXMib3IgZ2FtZS5QbGF5ZXJzLkxvY2FsUGxheWVyLkRpc3BsYXlOYW1lLApUZXh0U2l6ZT0xNywKVGhlbWVUYWc9ewpU",
"ZXh0Q29sb3IzPSJUZXh0IiwKfSwKRm9udEZhY2U9Rm9udC5uZXcoYWouRm9udCxFbnVtLkZvbnRXZWlnaHQuU2VtaUJvbGQpLApBdXRvbWF0aWNTaXplPSJZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygxLC0yNywwLDApLApUZXh0",
"VHJ1bmNhdGU9IkF0RW5kIiwKVGV4dFhBbGlnbm1lbnQ9IkxlZnQiLApOYW1lPSJEaXNwbGF5TmFtZSIKfSksCmFrKCJUZXh0TGFiZWwiLHsKVGV4dD1hcy5Vc2VyLkFub255bW91cyBhbmQiYW5vbnltb3VzIm9yIGdhbWUuUGxheWVycy5Mb2NhbFBsYXllci5OYW1l",
"LApUZXh0U2l6ZT0xNSwKVGV4dFRyYW5zcGFyZW5jeT0uNiwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJUZXh0IiwKfSwKRm9udEZhY2U9Rm9udC5uZXcoYWouRm9udCxFbnVtLkZvbnRXZWlnaHQuTWVkaXVtKSwKQXV0b21hdGljU2l6ZT0iWSIsCkJhY2tncm91bmRU",
"cmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwtMjcsMCwwKSwKVGV4dFRydW5jYXRlPSJBdEVuZCIsClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKTmFtZT0iVXNlck5hbWUiCn0pLAphaygiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCw0KSwK",
"SG9yaXpvbnRhbEFsaWdubWVudD0iTGVmdCIsCn0pCn0pLAphaygiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCxhcy5VSVBhZGRpbmcpLApGaWxsRGlyZWN0aW9uPSJIb3Jpem9udGFsIiwKVmVydGljYWxBbGlnbm1lbnQ9IkNlbnRlciIsCn0pLAph",
"aygiVUlQYWRkaW5nIix7ClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsYXMuVUlQYWRkaW5nLzIpLApQYWRkaW5nUmlnaHQ9VURpbS5uZXcoMCxhcy5VSVBhZGRpbmcvMiksCn0pCn0pCn0pCgoKZnVuY3Rpb24gYXMuVXNlci5FbmFibGUoYUIpCmFzLlVzZXIuRW5hYmxl",
"ZD10cnVlCmFsKGFzLlVJRWxlbWVudHMuU2lkZUJhckNvbnRhaW5lciwuMjUse1NpemU9VURpbTIubmV3KDAsYXMuU2lkZUJhcldpZHRoLDEsLWFzLlRvcGJhci5IZWlnaHQtNDItKGFzLlVJUGFkZGluZyoyKSl9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5F",
"YXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKYUEuVmlzaWJsZT10cnVlCmVuZApmdW5jdGlvbiBhcy5Vc2VyLkRpc2FibGUoYUIpCmFzLlVzZXIuRW5hYmxlZD1mYWxzZQphbChhcy5VSUVsZW1lbnRzLlNpZGVCYXJDb250YWluZXIsLjI1LHtTaXplPVVEaW0yLm5l",
"dygwLGFzLlNpZGVCYXJXaWR0aCwxLC1hcy5Ub3BiYXIuSGVpZ2h0KX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQphQS5WaXNpYmxlPWZhbHNlCmVuZApmdW5jdGlvbiBhcy5Vc2VyLlNldEFub255bW91cyhh",
"QixhQykKaWYgYUN+PWZhbHNlIHRoZW4gYUM9dHJ1ZSBlbmQKYXMuVXNlci5Bbm9ueW1vdXM9YUMKYUEuVXNlckljb24uSW1hZ2VMYWJlbC5JbWFnZT1HZXRVc2VyVGh1bWIoKQphQS5Vc2VySWNvbi5GcmFtZS5EaXNwbGF5TmFtZS5UZXh0PWFDIGFuZCJBbm9ueW1v",
"dXMib3IgZ2FtZS5QbGF5ZXJzLkxvY2FsUGxheWVyLkRpc3BsYXlOYW1lCmFBLlVzZXJJY29uLkZyYW1lLlVzZXJOYW1lLlRleHQ9YUMgYW5kImFub255bW91cyJvciBnYW1lLlBsYXllcnMuTG9jYWxQbGF5ZXIuTmFtZQplbmQKCmlmIGFzLlVzZXIuRW5hYmxlZCB0",
"aGVuCmFzLlVzZXI6RW5hYmxlKCkKZWxzZQphcy5Vc2VyOkRpc2FibGUoKQplbmQKCmlmIGFzLlVzZXIuQ2FsbGJhY2sgdGhlbgphai5BZGRTaWduYWwoYUEuTW91c2VCdXR0b24xQ2xpY2ssZnVuY3Rpb24oKQphcy5Vc2VyLkNhbGxiYWNrKCkKZW5kKQphai5BZGRT",
"aWduYWwoYUEuTW91c2VFbnRlcixmdW5jdGlvbigpCmFsKGFBLlVzZXJJY29uLDAuMDQse0ltYWdlVHJhbnNwYXJlbmN5PS45NX0pOlBsYXkoKQphbChhQS5PdXRsaW5lLDAuMDQse0ltYWdlVHJhbnNwYXJlbmN5PS44NX0pOlBsYXkoKQplbmQpCmFqLkFkZFNpZ25h",
"bChhQS5JbnB1dEVuZGVkLGZ1bmN0aW9uKCkKYWwoYUEuVXNlckljb24sMC4wNCx7SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQphbChhQS5PdXRsaW5lLDAuMDQse0ltYWdlVHJhbnNwYXJlbmN5PTF9KTpQbGF5KCkKZW5kKQplbmQKZW5kCgpsb2NhbCBhQgps",
"b2NhbCBhQwoKCmxvY2FsIGFEPWZhbHNlCmxvY2FsIGFFCgpsb2NhbCBhRj10eXBlb2YoYXMuQmFja2dyb3VuZCk9PSJzdHJpbmciYW5kIHN0cmluZy5tYXRjaChhcy5CYWNrZ3JvdW5kLCJedmlkZW86KC4rKSIpb3IgbmlsCmxvY2FsIGI9dHlwZW9mKGFzLkJhY2tn",
"cm91bmQpPT0ic3RyaW5nImFuZCBub3QgYUYgYW5kIHN0cmluZy5tYXRjaChhcy5CYWNrZ3JvdW5kLCJeaHR0cHM/Oi8vLisiKW9yIG5pbAoKbG9jYWwgZnVuY3Rpb24gR2V0SW1hZ2VFeHRlbnNpb24oZCkKbG9jYWwgZj1kOm1hdGNoIiUuKCV3KykkIm9yIGQ6bWF0",
"Y2giJS4oJXcrKSU/IgppZiBmIHRoZW4KZj1mOmxvd2VyKCkKaWYgZj09ImpwZyJvciBmPT0ianBlZyJvciBmPT0icG5nIm9yIGY9PSJ3ZWJwInRoZW4KcmV0dXJuIi4iLi5mCmVuZAplbmQKcmV0dXJuIi5wbmciCmVuZAoKaWYgdHlwZW9mKGFzLkJhY2tncm91bmQp",
"PT0ic3RyaW5nImFuZCBhRiB0aGVuCmFEPXRydWUKCmlmIHN0cmluZy5maW5kKGFGLCJodHRwIil0aGVuCmxvY2FsIGQ9YXMuRm9sZGVyLi4iL2Fzc2V0cy8uIi4uYWouU2FuaXRpemVGaWxlbmFtZShhRikuLiIud2VibSIKaWYgbm90IGlzZmlsZShkKXRoZW4KbG9j",
"YWwgZixnPXBjYWxsKGZ1bmN0aW9uKCkKbG9jYWwgZj1hai5SZXF1ZXN0e1VybD1hRixNZXRob2Q9IkdFVCIsSGVhZGVycz17WyJVc2VyLUFnZW50Il09IlJvYmxveC9FeHBsb2l0In19CndyaXRlZmlsZShkLGYuQm9keSkKZW5kKQppZiBub3QgZiB0aGVuCndhcm4o",
"IlsgV2luZFVJLldpbmRvdy5CYWNrZ3JvdW5kIF0gRmFpbGVkIHRvIGRvd25sb2FkIHZpZGVvOiAiLi50b3N0cmluZyhnKSkKcmV0dXJuCmVuZAplbmQKCmxvY2FsIGYsZz1wY2FsbChmdW5jdGlvbigpCnJldHVybiBnZXRjdXN0b21hc3NldChkKQplbmQpCmlmIG5v",
"dCBmIHRoZW4Kd2FybigiWyBXaW5kVUkuV2luZG93LkJhY2tncm91bmQgXSBGYWlsZWQgdG8gbG9hZCBjdXN0b20gYXNzZXQ6ICIuLnRvc3RyaW5nKGcpKQpyZXR1cm4KZW5kCndhcm4iWyBXaW5kVUkuV2luZG93LkJhY2tncm91bmQgXSBWaWRlb0ZyYW1lIG1heSBu",
"b3Qgd29yayB3aXRoIGN1c3RvbSB2aWRlbyIKYUY9ZwplbmQKCmFFPWFrKCJWaWRlb0ZyYW1lIix7CkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClZpZGVvPWFGLApMb29wZWQ9dHJ1ZSwKVm9sdW1lPTAsCn0sewphaygi",
"VUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsYXMuVUlDb3JuZXIpCn0pLAp9KQphRTpQbGF5KCkKCmVsc2VpZiBiIHRoZW4KbG9jYWwgZD1hcy5Gb2xkZXIuLiIvYXNzZXRzLy4iLi5hai5TYW5pdGl6ZUZpbGVuYW1lKGIpLi5HZXRJbWFnZUV4dGVu",
"c2lvbihiKQppZiBub3QgaXNmaWxlKGQpdGhlbgpsb2NhbCBmLGc9cGNhbGwoZnVuY3Rpb24oKQpsb2NhbCBmPWFqLlJlcXVlc3R7VXJsPWIsTWV0aG9kPSJHRVQiLEhlYWRlcnM9e1siVXNlci1BZ2VudCJdPSJSb2Jsb3gvRXhwbG9pdCJ9fQp3cml0ZWZpbGUoZCxm",
"LkJvZHkpCmVuZCkKaWYgbm90IGYgdGhlbgp3YXJuKCJbIFdpbmRvdy5CYWNrZ3JvdW5kIF0gRmFpbGVkIHRvIGRvd25sb2FkIGltYWdlOiAiLi50b3N0cmluZyhnKSkKcmV0dXJuCmVuZAplbmQKCmxvY2FsIGYsZz1wY2FsbChmdW5jdGlvbigpCnJldHVybiBnZXRj",
"dXN0b21hc3NldChkKQplbmQpCmlmIG5vdCBmIHRoZW4Kd2FybigiWyBXaW5kb3cuQmFja2dyb3VuZCBdIEZhaWxlZCB0byBsb2FkIGN1c3RvbSBhc3NldDogIi4udG9zdHJpbmcoZykpCnJldHVybgplbmQKCmFFPWFrKCJJbWFnZUxhYmVsIix7CkJhY2tncm91bmRU",
"cmFuc3BhcmVuY3k9MSwKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkltYWdlPWcsCkltYWdlVHJhbnNwYXJlbmN5PTAsClNjYWxlVHlwZT0iQ3JvcCIsCn0sewphaygiVUlDb3JuZXIiLHsKQ29ybmVyUmFkaXVzPVVEaW0ubmV3KDAsYXMuVUlDb3JuZXIpCn0pLAp9",
"KQoKZWxzZWlmIGFzLkJhY2tncm91bmQgdGhlbgphRT1haygiSW1hZ2VMYWJlbCIsewpCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClNpemU9VURpbTIubmV3KDEsMCwxLDApLApJbWFnZT10eXBlb2YoYXMuQmFja2dyb3VuZCk9PSJzdHJpbmciYW5kIGFzLkJhY2tn",
"cm91bmQgb3IiIiwKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKU2NhbGVUeXBlPSJDcm9wIiwKfSx7CmFrKCJVSUNvcm5lciIsewpDb3JuZXJSYWRpdXM9VURpbS5uZXcoMCxhcy5VSUNvcm5lcikKfSksCn0pCmVuZAoKCmxvY2FsIGQ9YWouTmV3Um91bmRGcmFtZSg5OSwi",
"U3F1aXJjbGUiLHsKSW1hZ2VUcmFuc3BhcmVuY3k9LjgsCkltYWdlQ29sb3IzPUNvbG9yMy5uZXcoMSwxLDEpLApTaXplPVVEaW0yLm5ldygwLDAsMCw0KSwKUG9zaXRpb249VURpbTIubmV3KDAuNSwwLDEsNCksCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSww",
"KSwKfSx7CmFrKCJUZXh0QnV0dG9uIix7ClNpemU9VURpbTIubmV3KDEsMTIsMSwxMiksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUG9zaXRpb249VURpbTIubmV3KDAuNSwwLDAuNSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksCkFjdGl2",
"ZT10cnVlLApaSW5kZXg9OTksCk5hbWU9IkZyYW1lIiwKfSkKfSkKCmZ1bmN0aW9uIGNyZWF0ZUF1dGhvcihmKQpyZXR1cm4gYWsoIlRleHRMYWJlbCIsewpUZXh0PWYsCkZvbnRGYWNlPUZvbnQubmV3KGFqLkZvbnQsRW51bS5Gb250V2VpZ2h0Lk1lZGl1bSksCkJh",
"Y2tncm91bmRUcmFuc3BhcmVuY3k9MSwKVGV4dFRyYW5zcGFyZW5jeT0wLjM1LApBdXRvbWF0aWNTaXplPSJYWSIsClBhcmVudD1hcy5VSUVsZW1lbnRzLk1haW4gYW5kIGFzLlVJRWxlbWVudHMuTWFpbi5NYWluLlRvcGJhci5MZWZ0LlRpdGxlLApUZXh0WEFsaWdu",
"bWVudD0iTGVmdCIsClRleHRTaXplPTEzLApMYXlvdXRPcmRlcj0yLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IldpbmRvd1RvcGJhckF1dGhvciIKfSwKTmFtZT0iQXV0aG9yIiwKfSkKZW5kCgpsb2NhbCBmCmxvY2FsIGcKCmlmIGFzLkF1dGhvciB0aGVuCmY9Y3Jl",
"YXRlQXV0aG9yKGFzLkF1dGhvcikKZW5kCgoKbG9jYWwgaD1haygiVGV4dExhYmVsIix7ClRleHQ9YXMuVGl0bGUsCkZvbnRGYWNlPUZvbnQubmV3KGFqLkZvbnQsRW51bS5Gb250V2VpZ2h0LlNlbWlCb2xkKSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApBdXRv",
"bWF0aWNTaXplPSJYWSIsCk5hbWU9IlRpdGxlIiwKVGV4dFhBbGlnbm1lbnQ9IkxlZnQiLApUZXh0U2l6ZT0xNiwKVGhlbWVUYWc9ewpUZXh0Q29sb3IzPSJXaW5kb3dUb3BiYXJUaXRsZSIKfQp9KQoKYXMuVUlFbGVtZW50cy5NYWluPWFrKCJGcmFtZSIsewpTaXpl",
"PWFzLlNpemUsClBvc2l0aW9uPWFzLlBvc2l0aW9uLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsClBhcmVudD1hci5QYXJlbnQsCkFuY2hvclBvaW50PVZlY3RvcjIubmV3KDAuNSwwLjUpLApBY3RpdmU9dHJ1ZSwKfSx7CmFyLldpbmRVSS5VSVNjYWxlT2JqLAph",
"cy5BY3J5bGljUGFpbnQgYW5kIGFzLkFjcnlsaWNQYWludC5GcmFtZSBvciBuaWwsCmF6LAphai5OZXdSb3VuZEZyYW1lKGFzLlVJQ29ybmVyLCJTcXVpcmNsZSIsewpJbWFnZVRyYW5zcGFyZW5jeT0xLApTaXplPVVEaW0yLm5ldygxLDAsMSwtMjQwKSwKQW5jaG9y",
"UG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksClBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLjUsMCksCk5hbWU9IkJhY2tncm91bmQiLApUaGVtZVRhZz17CkltYWdlQ29sb3IzPSJXaW5kb3dCYWNrZ3JvdW5kIgp9LAoKfSx7CmFFLApkLAphdywKCgoKfSksClVJ",
"U3Ryb2tlLAphdiwKYXgsCmF5LAphaygiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKTmFtZT0iTWFpbiIsCgpWaXNpYmxlPWZhbHNlLApaSW5kZXg9OTcsCn0sewphaygiVUlDb3JuZXIiLHsKQ29ybmVy",
"UmFkaXVzPVVEaW0ubmV3KDAsYXMuVUlDb3JuZXIpCn0pLAphcy5VSUVsZW1lbnRzLlNpZGVCYXJDb250YWluZXIsCmFzLlVJRWxlbWVudHMuTWFpbkJhciwKCmFBLAoKYUMsCmFrKCJGcmFtZSIsewpTaXplPVVEaW0yLm5ldygxLDAsMCxhcy5Ub3BiYXIuSGVpZ2h0",
"KSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApCYWNrZ3JvdW5kQ29sb3IzPUNvbG9yMy5mcm9tUkdCKDUwLDUwLDUwKSwKTmFtZT0iVG9wYmFyIgp9LHsKYUIsCgoKCgoKCmFrKCJGcmFtZSIsewpBdXRvbWF0aWNTaXplPSJYIiwKU2l6ZT1VRGltMi5uZXcoMCww",
"LDEsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKTmFtZT0iTGVmdCIKfSx7CmFrKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLGFzLlVJUGFkZGluZys0KSwKU29ydE9yZGVyPSJMYXlvdXRPcmRlciIsCkZpbGxEaXJlY3Rpb249Ikhvcml6",
"b250YWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIiwKfSksCmFrKCJGcmFtZSIsewpBdXRvbWF0aWNTaXplPSJYWSIsCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKTmFtZT0iVGl0bGUiLApTaXplPVVEaW0yLm5ldygwLDAsMSwwKSwKTGF5b3V0T3JkZXI9",
"MiwKfSx7CmFrKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDApLApTb3J0T3JkZXI9IkxheW91dE9yZGVyIiwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLApWZXJ0aWNhbEFsaWdubWVudD0iQ2VudGVyIiwKfSksCmgsCmYsCn0pLAphaygiVUlQ",
"YWRkaW5nIix7ClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsNCkKfSkKfSksCmFrKCJTY3JvbGxpbmdGcmFtZSIsewpOYW1lPSJDZW50ZXIiLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCkF1dG9tYXRpY1NpemU9IlkiLApTY3JvbGxCYXJUaGlja25lc3M9MCwKU2Ny",
"b2xsaW5nRGlyZWN0aW9uPSJYIiwKQXV0b21hdGljQ2FudmFzU2l6ZT0iWCIsCkNhbnZhc1NpemU9VURpbTIubmV3KDAsMCwwLDApLApTaXplPVVEaW0yLm5ldygwLDAsMSwwKSwKQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMCwwLjUpLApQb3NpdGlvbj1VRGltMi5u",
"ZXcoMCwwLDAuNSwwKSwKVmlzaWJsZT1mYWxzZSwKfSx7CmFrKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClZlcnRpY2FsQWxpZ25tZW50PSJDZW50ZXIiLApIb3Jpem9udGFsQWxpZ25tZW50PSJMZWZ0IiwKUGFkZGluZz1VRGlt",
"Lm5ldygwLGFzLlVJUGFkZGluZy8yKQp9KQp9KSwKYWsoIkZyYW1lIix7CkF1dG9tYXRpY1NpemU9IlhZIiwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApQb3NpdGlvbj1VRGltMi5uZXcoYXMuVG9wYmFyLkJ1dHRvbnNUeXBlPT0iRGVmYXVsdCJhbmQgMSBvciAw",
"LDAsMC41LDApLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldyhhcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0ImFuZCAxIG9yIDAsMC41KSwKTmFtZT0iUmlnaHQiLAp9LHsKYWsoIlVJTGlzdExheW91dCIsewpQYWRkaW5nPVVEaW0ubmV3KDAsYXMuVG9wYmFy",
"LkJ1dHRvbnNUeXBlPT0iRGVmYXVsdCJhbmQgOSBvciAwKSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClNvcnRPcmRlcj0iTGF5b3V0T3JkZXIiLAp9KSwKCn0pLAphaygiVUlQYWRkaW5nIix7ClBhZGRpbmdUb3A9VURpbS5uZXcoMCxhcy5VSVBhZGRpbmcp",
"LApQYWRkaW5nTGVmdD1VRGltLm5ldygwLGFzLlRvcGJhci5CdXR0b25zVHlwZT09IkRlZmF1bHQiYW5kIGFzLlVJUGFkZGluZyBvciBhcy5VSVBhZGRpbmctMiksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLDgpLApQYWRkaW5nQm90dG9tPVVEaW0ubmV3KDAsYXMu",
"VUlQYWRkaW5nKSwKfSkKfSkKfSkKfSkKCmFqLkFkZFNpZ25hbChhcy5VSUVsZW1lbnRzLk1haW4uTWFpbi5Ub3BiYXIuTGVmdDpHZXRQcm9wZXJ0eUNoYW5nZWRTaWduYWwiQWJzb2x1dGVTaXplIixmdW5jdGlvbigpCmxvY2FsIGo9MApsb2NhbCBsPWFzLlVJRWxl",
"bWVudHMuTWFpbi5NYWluLlRvcGJhci5SaWdodC5VSUxpc3RMYXlvdXQuQWJzb2x1dGVDb250ZW50U2l6ZS5YL2FyLldpbmRVSS5VSVNjYWxlCgoKCgoKaj1hcy5VSUVsZW1lbnRzLk1haW4uTWFpbi5Ub3BiYXIuTGVmdC5BYnNvbHV0ZVNpemUuWC9hci5XaW5kVUku",
"VUlTY2FsZQppZiBhcy5Ub3BiYXIuQnV0dG9uc1R5cGV+PSJEZWZhdWx0InRoZW4Kaj1qK2wrYXMuVUlQYWRkaW5nLTQKZW5kCgoKCmFzLlVJRWxlbWVudHMuTWFpbi5NYWluLlRvcGJhci5DZW50ZXIuUG9zaXRpb249VURpbTIubmV3KAowLApqKyhhcy5VSVBhZGRp",
"bmcvYXIuV2luZFVJLlVJU2NhbGUpLAowLjUsCjAKKQphcy5VSUVsZW1lbnRzLk1haW4uTWFpbi5Ub3BiYXIuQ2VudGVyLlNpemU9VURpbTIubmV3KAoxLAotai1sLSgoYXMuVUlQYWRkaW5nKjIpL2FyLldpbmRVSS5VSVNjYWxlKSwKMSwKMAopCmVuZCkKCmlmIGFz",
"LlRvcGJhci5CdXR0b25zVHlwZX49IkRlZmF1bHQidGhlbgphai5BZGRTaWduYWwoYXMuVUlFbGVtZW50cy5NYWluLk1haW4uVG9wYmFyLlJpZ2h0OkdldFByb3BlcnR5Q2hhbmdlZFNpZ25hbCJBYnNvbHV0ZVNpemUiLGZ1bmN0aW9uKCkKYXMuVUlFbGVtZW50cy5N",
"YWluLk1haW4uVG9wYmFyLkxlZnQuUG9zaXRpb249VURpbTIubmV3KDAsKGFzLlVJRWxlbWVudHMuTWFpbi5NYWluLlRvcGJhci5SaWdodC5BYnNvbHV0ZVNpemUuWC9hci5XaW5kVUkuVUlTY2FsZSkrYXMuVUlQYWRkaW5nLTQsMCwwKQplbmQpCmVuZAoKZnVuY3Rp",
"b24gYXMuQ3JlYXRlVG9wYmFyQnV0dG9uKGosbCxtLHAscix1LHYpCmxvY2FsIHg9YWouSW1hZ2UoCm0sCm0sCjAsCmFzLkZvbGRlciwKIldpbmRvd1RvcGJhckljb24iLAphcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0ImFuZCB0cnVlIG9yIGZhbHNlLAp1",
"LAoiV2luZG93VG9wYmFyQnV0dG9uSWNvbiIKKQp4LlNpemU9YXMuVG9wYmFyLkJ1dHRvbnNUeXBlPT0iRGVmYXVsdCJhbmQgVURpbTIubmV3KDAsYXMuVG9wQmFyQnV0dG9uSWNvblNpemUsMCxhcy5Ub3BCYXJCdXR0b25JY29uU2l6ZSlvciBVRGltMi5uZXcoMCww",
"LDAsMCkKeC5BbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMC41KQp4LlBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLjUsMCkKeC5JbWFnZUxhYmVsLkltYWdlVHJhbnNwYXJlbmN5PWFzLlRvcGJhci5CdXR0b25zVHlwZT09IkRlZmF1bHQiYW5kIDAgb3IgMQpp",
"ZiBhcy5Ub3BiYXIuQnV0dG9uc1R5cGV+PSJEZWZhdWx0InRoZW4KeC5JbWFnZUxhYmVsLkltYWdlQ29sb3IzPWFqLkdldFRleHRDb2xvckZvckhTQih2KQplbmQKCmxvY2FsIEI9YWouTmV3Um91bmRGcmFtZShhcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0",
"ImFuZCBhcy5VSUNvcm5lci0oYXMuVUlQYWRkaW5nLzIpb3IgOTk5LCJTcXVpcmNsZSIsewpTaXplPWFzLlRvcGJhci5CdXR0b25zVHlwZT09IkRlZmF1bHQiYW5kIFVEaW0yLm5ldygwLGFzLlRvcGJhci5IZWlnaHQtMTYsMCxhcy5Ub3BiYXIuSGVpZ2h0LTE2KW9y",
"IFVEaW0yLm5ldygwLDE0LDAsMTQpLApMYXlvdXRPcmRlcj1yIG9yIDk5OSwKUGFyZW50PWFzLlRvcGJhci5CdXR0b25zVHlwZT09IkRlZmF1bHQiYW5kIGFzLlVJRWxlbWVudHMuTWFpbi5NYWluLlRvcGJhci5SaWdodCBvciBuaWwsCgpaSW5kZXg9OTk5OSwKQW5j",
"aG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSksClBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLjUsMCksCkltYWdlQ29sb3IzPWFzLlRvcGJhci5CdXR0b25zVHlwZX49IkRlZmF1bHQiYW5kKHYgb3IgQ29sb3IzLmZyb21IZXgiI2ZmMzAzMCIpb3IgbmlsLApU",
"aGVtZVRhZz1hcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0ImFuZHsKSW1hZ2VDb2xvcjM9IlRleHQiCn1vciBuaWwsCkltYWdlVHJhbnNwYXJlbmN5PWFzLlRvcGJhci5CdXR0b25zVHlwZT09IkRlZmF1bHQiYW5kIDEgb3IgMAp9LHsKYWouTmV3Um91bmRG",
"cmFtZShhcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0ImFuZCBhcy5VSUNvcm5lci0oYXMuVUlQYWRkaW5nLzIpb3IgOTk5LCJTcXVpcmNsZU91dGxpbmUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClRoZW1lVGFnPXsKSW1hZ2VDb2xvcjM9IkJsYWNr",
"IiwKfSwKSW1hZ2VUcmFuc3BhcmVuY3k9YXMuVG9wYmFyLkJ1dHRvbnNUeXBlPT0iRGVmYXVsdCJhbmQgMSBvci44LApOYW1lPSJPdXRsaW5lIgp9LHsKYXMuVG9wYmFyLkJ1dHRvbnNUeXBlPT0iRGVmYXVsdCJhbmQgYWsoIlVJR3JhZGllbnQiLHsKUm90YXRpb249",
"NDUsCkNvbG9yPUNvbG9yU2VxdWVuY2UubmV3ewpDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApDb2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDAuNSxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLApD",
"b2xvclNlcXVlbmNlS2V5cG9pbnQubmV3KDEuMCxDb2xvcjMuZnJvbVJHQigyNTUsMjU1LDI1NSkpLAp9LApUcmFuc3BhcmVuY3k9TnVtYmVyU2VxdWVuY2UubmV3ewpOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygwLjAsMC4xKSwKTnVtYmVyU2VxdWVuY2VLZXlw",
"b2ludC5uZXcoMC41LDEpLApOdW1iZXJTZXF1ZW5jZUtleXBvaW50Lm5ldygxLjAsMC4xKSwKfQp9KW9yIG5pbCwKfSksCngKfSx0cnVlKQoKYWsoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDAsMjQsMCwyNCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUGFy",
"ZW50PWFzLlRvcGJhci5CdXR0b25zVHlwZX49IkRlZmF1bHQiYW5kIGFzLlVJRWxlbWVudHMuTWFpbi5NYWluLlRvcGJhci5SaWdodCBvciBuaWwsCkxheW91dE9yZGVyPXIgb3IgOTk5Cn0sewphcy5Ub3BiYXIuQnV0dG9uc1R5cGV+PSJEZWZhdWx0ImFuZCBCIG9y",
"IG5pbCwKfSkKCgoKYXMuVG9wQmFyQnV0dG9uc1sxMDAtcl09ewpOYW1lPWwsCk9iamVjdD1CCn0KCmFqLkFkZFNpZ25hbChCLk1vdXNlQnV0dG9uMUNsaWNrLGZ1bmN0aW9uKCkKcCgpCmVuZCkKYWouQWRkU2lnbmFsKEIuTW91c2VFbnRlcixmdW5jdGlvbigpCmlm",
"IGFzLlRvcGJhci5CdXR0b25zVHlwZT09IkRlZmF1bHQidGhlbgphbChCLC4xNSx7SW1hZ2VUcmFuc3BhcmVuY3k9LjkzfSk6UGxheSgpCmFsKEIuT3V0bGluZSwuMTUse0ltYWdlVHJhbnNwYXJlbmN5PS43NX0pOlBsYXkoKQoKZWxzZQoKYWwoeC5JbWFnZUxhYmVs",
"LC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0wfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmFsKHgsLjEse1NpemU9VURpbTIubmV3KDAsMTEsMCwxMSl9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5FYXNp",
"bmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKZW5kCmVuZCkKYWouQWRkU2lnbmFsKEIuTW91c2VMZWF2ZSxmdW5jdGlvbigpCmlmIGFzLlRvcGJhci5CdXR0b25zVHlwZT09IkRlZmF1bHQidGhlbgphbChCLC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0xfSk6UGxheSgpCmFs",
"KEIuT3V0bGluZSwuMSx7SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQoKZWxzZQoKYWwoeC5JbWFnZUxhYmVsLC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0xfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmFs",
"KHgsLjEse1NpemU9VURpbTIubmV3KDAsMCwwLDApfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmVuZAplbmQpCgpyZXR1cm4gQgplbmQKCgoKbG9jYWwgaj1hai5EcmFnKAphcy5VSUVsZW1lbnRzLk1haW4s",
"Cnthcy5VSUVsZW1lbnRzLk1haW4uTWFpbi5Ub3BiYXIsZC5GcmFtZX0sCmZ1bmN0aW9uKGosbCkKaWYgbm90IGFzLkNsb3NlZCB0aGVuCmlmIGogYW5kIGw9PWQuRnJhbWUgdGhlbgphbChkLC4xLHtJbWFnZVRyYW5zcGFyZW5jeT0uMzV9KTpQbGF5KCkKZWxzZQph",
"bChkLC4yLHtJbWFnZVRyYW5zcGFyZW5jeT0uOH0pOlBsYXkoKQplbmQKYXMuUG9zaXRpb249YXMuVUlFbGVtZW50cy5NYWluLlBvc2l0aW9uCmFzLkRyYWdnaW5nPWoKZW5kCmVuZAopCgppZiBub3QgYUQgYW5kIGFzLkJhY2tncm91bmQgYW5kIHR5cGVvZihhcy5C",
"YWNrZ3JvdW5kKT09InRhYmxlInRoZW4KCmxvY2FsIGw9YWsiVUlHcmFkaWVudCIKZm9yIG0scCBpbiBuZXh0LGFzLkJhY2tncm91bmQgZG8KbFttXT1wCmVuZAoKYXMuVUlFbGVtZW50cy5CYWNrZ3JvdW5kR3JhZGllbnQ9YWouTmV3Um91bmRGcmFtZShhcy5VSUNv",
"cm5lciwiU3F1aXJjbGUiLHsKU2l6ZT1VRGltMi5uZXcoMSwwLDEsMCksClBhcmVudD1hcy5VSUVsZW1lbnRzLk1haW4uQmFja2dyb3VuZCwKSW1hZ2VUcmFuc3BhcmVuY3k9YXMuVHJhbnNwYXJlbnQgYW5kIGFyLldpbmRVSS5UcmFuc3BhcmVuY3lWYWx1ZSBvciAw",
"Cn0sewpsCn0pCmVuZAoKCgoKCgoKCgoKCgoKCmFzLk9wZW5CdXR0b25NYWluPWEubG9hZCd4Jy5OZXcoYXMpCgoKdGFzay5zcGF3bihmdW5jdGlvbigpCmlmIGFzLkljb24gdGhlbgoKbG9jYWwgbD1haygiRnJhbWUiLHsKU2l6ZT1VRGltMi5uZXcoMCwyMiwwLDIy",
"KSwKQmFja2dyb3VuZFRyYW5zcGFyZW5jeT0xLApQYXJlbnQ9YXMuVUlFbGVtZW50cy5NYWluLk1haW4uVG9wYmFyLkxlZnQsCn0pCgpnPWFqLkltYWdlKAphcy5JY29uLAphcy5UaXRsZSwKMCwKYXMuRm9sZGVyLAoiV2luZG93IiwKdHJ1ZSwKYXMuSWNvblRoZW1l",
"ZCwKIldpbmRvd1RvcGJhckljb24iCikKZy5QYXJlbnQ9bApnLlNpemU9VURpbTIubmV3KDAsYXMuSWNvblNpemUsMCxhcy5JY29uU2l6ZSkKZy5Qb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApCmcuQW5jaG9yUG9pbnQ9VmVjdG9yMi5uZXcoMC41LDAuNSkK",
"CmFzLk9wZW5CdXR0b25NYWluOlNldEljb24oYXMuSWNvbikKCgoKCgoKCgoKCgplbHNlCmFzLk9wZW5CdXR0b25NYWluOlNldEljb24oYXMuSWNvbikKCmVuZAplbmQpCgpmdW5jdGlvbiBhcy5TZXRUb2dnbGVLZXkobCxtKQphcy5Ub2dnbGVLZXk9bQplbmQKCmZ1",
"bmN0aW9uIGFzLlNldFRpdGxlKGwsbSkKYXMuVGl0bGU9bQpoLlRleHQ9bQplbmQKCmZ1bmN0aW9uIGFzLlNldEF1dGhvcihsLG0pCmFzLkF1dGhvcj1tCmlmIG5vdCBmIHRoZW4KZj1jcmVhdGVBdXRob3IoYXMuQXV0aG9yKQplbmQKCmYuVGV4dD1tCmVuZAoKZnVu",
"Y3Rpb24gYXMuU2V0QmFja2dyb3VuZEltYWdlKGwsbSkKYXMuVUlFbGVtZW50cy5NYWluLkJhY2tncm91bmQuSW1hZ2VMYWJlbC5JbWFnZT1tCmVuZApmdW5jdGlvbiBhcy5TZXRCYWNrZ3JvdW5kSW1hZ2VUcmFuc3BhcmVuY3kobCxtKQppZiBhRSBhbmQgYUU6SXNB",
"IkltYWdlTGFiZWwidGhlbgphRS5JbWFnZVRyYW5zcGFyZW5jeT1tYXRoLmZsb29yKG0qMTArMC41KS8xMAplbmQKYXMuQmFja2dyb3VuZEltYWdlVHJhbnNwYXJlbmN5PW1hdGguZmxvb3IobSoxMCswLjUpLzEwCmVuZAoKZnVuY3Rpb24gYXMuU2V0QmFja2dyb3Vu",
"ZFRyYW5zcGFyZW5jeShsLG0pCmxvY2FsIHA9bWF0aC5mbG9vcih0b251bWJlcihtKSoxMCswLjUpLzEwCmFyLldpbmRVSS5UcmFuc3BhcmVuY3lWYWx1ZT1wCmFzOlRvZ2dsZVRyYW5zcGFyZW5jeShwPjApCmVuZAoKbG9jYWwgbApsb2NhbCBtCmFqLkljb24ibWlu",
"aW1pemUiCmFqLkljb24ibWF4aW1pemUiCgphczpDcmVhdGVUb3BiYXJCdXR0b24oIkZ1bGxzY3JlZW4iLCJtYXhpbWl6ZSIsZnVuY3Rpb24oKQphczpUb2dnbGVGdWxsc2NyZWVuKCkKZW5kLChhcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0ImFuZCA5OTgg",
"b3IgOTk5KSxuaWwsQ29sb3IzLmZyb21IZXgiIzYwQzc2MiIpCgpmdW5jdGlvbiBhcy5Ub2dnbGVGdWxsc2NyZWVuKHApCmxvY2FsIHI9YXMuSXNGdWxsc2NyZWVuCgpqOlNldChyKQoKaWYgbm90IHIgdGhlbgpsPWFzLlVJRWxlbWVudHMuTWFpbi5Qb3NpdGlvbgpt",
"PWFzLlVJRWxlbWVudHMuTWFpbi5TaXplCgphcy5DYW5SZXNpemU9ZmFsc2UKZWxzZQppZiBhcy5SZXNpemFibGUgdGhlbgphcy5DYW5SZXNpemU9dHJ1ZQplbmQKZW5kCgphbChhcy5VSUVsZW1lbnRzLk1haW4sMC40NSx7U2l6ZT1yIGFuZCBtIG9yIFVEaW0yLm5l",
"dygxLC0yMCwxLC03Mil9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKCmFsKGFzLlVJRWxlbWVudHMuTWFpbiwwLjQ1LHtQb3NpdGlvbj1yIGFuZCBsIG9yIFVEaW0yLm5ldygwLjUsMCwwLjUsMjYpfSxFbnVt",
"LkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCgoKCmFzLklzRnVsbHNjcmVlbj1ub3QgcgplbmQKCgphczpDcmVhdGVUb3BiYXJCdXR0b24oIk1pbmltaXplIiwibWludXMiLGZ1bmN0aW9uKCkKYXM6Q2xvc2UoKQoKCgoK",
"CgoKCgoKCgoKCgoKCgoKCgoKZW5kLChhcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0ImFuZCA5OTcgb3IgOTk4KSxuaWwsQ29sb3IzLmZyb21IZXgiI0Y0Qzk0OCIpCgpmdW5jdGlvbiBhcy5Pbk9wZW4ocCxyKQphcy5Pbk9wZW5DYWxsYmFjaz1yCmVuZApm",
"dW5jdGlvbiBhcy5PbkNsb3NlKHAscikKYXMuT25DbG9zZUNhbGxiYWNrPXIKZW5kCmZ1bmN0aW9uIGFzLk9uRGVzdHJveShwLHIpCmFzLk9uRGVzdHJveUNhbGxiYWNrPXIKZW5kCgppZiBhci5XaW5kVUkuVXNlQWNyeWxpYyB0aGVuCmFzLkFjcnlsaWNQYWludC5B",
"ZGRQYXJlbnQoYXMuVUlFbGVtZW50cy5NYWluKQplbmQKCmZ1bmN0aW9uIGFzLlNldEljb25TaXplKHAscikKbG9jYWwgdQppZiB0eXBlb2Yocik9PSJudW1iZXIidGhlbgp1PVVEaW0yLm5ldygwLHIsMCxyKQphcy5JY29uU2l6ZT1yCmVsc2VpZiB0eXBlb2Yocik9",
"PSJVRGltMiJ0aGVuCnU9cgphcy5JY29uU2l6ZT1yLlguT2Zmc2V0CmVuZAoKaWYgZyB0aGVuCmcuU2l6ZT11CmVuZAplbmQKCmZ1bmN0aW9uIGFzLk9wZW4ocCkKdGFzay5zcGF3bihmdW5jdGlvbigpCmlmIGFzLk9uT3BlbkNhbGxiYWNrIHRoZW4KdGFzay5zcGF3",
"bihmdW5jdGlvbigpCmFqLlNhZmVDYWxsYmFjayhhcy5Pbk9wZW5DYWxsYmFjaykKZW5kKQplbmQKCgp0YXNrLndhaXQoLjA2KQphcy5DbG9zZWQ9ZmFsc2UKCmFsKGFzLlVJRWxlbWVudHMuTWFpbi5CYWNrZ3JvdW5kLDAuMix7CkltYWdlVHJhbnNwYXJlbmN5PWFz",
"LlRyYW5zcGFyZW50IGFuZCBhci5XaW5kVUkuVHJhbnNwYXJlbmN5VmFsdWUgb3IgMCwKfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCgppZiBhcy5VSUVsZW1lbnRzLkJhY2tncm91bmRHcmFkaWVudCB0aGVu",
"CmFsKGFzLlVJRWxlbWVudHMuQmFja2dyb3VuZEdyYWRpZW50LDAuMix7CkltYWdlVHJhbnNwYXJlbmN5PTAsCn0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplbmQKCmFsKGFzLlVJRWxlbWVudHMuTWFpbi5C",
"YWNrZ3JvdW5kLDAuNCx7ClNpemU9VURpbTIubmV3KDEsMCwxLDApLAp9LEVudW0uRWFzaW5nU3R5bGUuRXhwb25lbnRpYWwsRW51bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKCmlmIGFFIHRoZW4KaWYgYUU6SXNBIlZpZGVvRnJhbWUidGhlbgphRS5WaXNp",
"YmxlPXRydWUKZWxzZQphbChhRSwwLjIsewpJbWFnZVRyYW5zcGFyZW5jeT1hcy5CYWNrZ3JvdW5kSW1hZ2VUcmFuc3BhcmVuY3ksCn0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplbmQKZW5kCgppZiBhcy5P",
"cGVuQnV0dG9uTWFpbiBhbmQgYXMuSXNPcGVuQnV0dG9uRW5hYmxlZCB0aGVuCmFzLk9wZW5CdXR0b25NYWluOlZpc2libGUoZmFsc2UpCmVuZAoKCmFsKGF6LDAuMjUse0ltYWdlVHJhbnNwYXJlbmN5PWFzLlNoYWRvd1RyYW5zcGFyZW5jeX0sRW51bS5FYXNpbmdT",
"dHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQppZiBVSVN0cm9rZSB0aGVuCmFsKFVJU3Ryb2tlLDAuMjUse1RyYW5zcGFyZW5jeT0uOH0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXko",
"KQplbmQKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQp0YXNrLndhaXQoLjMpCmFsKGQsLjQ1LHtTaXplPVVEaW0yLm5ldygwLDIwMCwwLDQpLEltYWdlVHJhbnNwYXJlbmN5PS44fSxFbnVtLkVhc2luZ1N0eWxlLkV4cG9uZW50aWFsLEVudW0uRWFzaW5nRGlyZWN0aW9u",
"Lk91dCk6UGxheSgpCmo6U2V0KHRydWUpCnRhc2sud2FpdCguNDUpCmlmIGFzLlJlc2l6YWJsZSB0aGVuCmFsKGF3LkltYWdlTGFiZWwsLjQ1LHtJbWFnZVRyYW5zcGFyZW5jeT0uOH0sRW51bS5FYXNpbmdTdHlsZS5FeHBvbmVudGlhbCxFbnVtLkVhc2luZ0RpcmVj",
"dGlvbi5PdXQpOlBsYXkoKQphcy5DYW5SZXNpemU9dHJ1ZQplbmQKZW5kKQoKCmFzLkNhbkRyb3Bkb3duPXRydWUKCmFzLlVJRWxlbWVudHMuTWFpbi5WaXNpYmxlPXRydWUKdGFzay5zcGF3bihmdW5jdGlvbigpCnRhc2sud2FpdCguMDUpCmFzLlVJRWxlbWVudHMu",
"TWFpbjpXYWl0Rm9yQ2hpbGQiTWFpbiIuVmlzaWJsZT10cnVlCgphci5XaW5kVUk6VG9nZ2xlQWNyeWxpYyh0cnVlKQplbmQpCmVuZCkKZW5kCmZ1bmN0aW9uIGFzLkNsb3NlKHApCmxvY2FsIHI9e30KCmlmIGFzLk9uQ2xvc2VDYWxsYmFjayB0aGVuCnRhc2suc3Bh",
"d24oZnVuY3Rpb24oKQphai5TYWZlQ2FsbGJhY2soYXMuT25DbG9zZUNhbGxiYWNrKQplbmQpCmVuZAoKYXIuV2luZFVJOlRvZ2dsZUFjcnlsaWMoZmFsc2UpCgphcy5VSUVsZW1lbnRzLk1haW46V2FpdEZvckNoaWxkIk1haW4iLlZpc2libGU9ZmFsc2UKCmFzLkNh",
"bkRyb3Bkb3duPWZhbHNlCmFzLkNsb3NlZD10cnVlCgphbChhcy5VSUVsZW1lbnRzLk1haW4uQmFja2dyb3VuZCwwLjMyLHsKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLkluT3V0KTpQbGF5",
"KCkKaWYgYXMuVUlFbGVtZW50cy5CYWNrZ3JvdW5kR3JhZGllbnQgdGhlbgphbChhcy5VSUVsZW1lbnRzLkJhY2tncm91bmRHcmFkaWVudCwwLjMyLHsKSW1hZ2VUcmFuc3BhcmVuY3k9MSwKfSxFbnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0",
"aW9uLkluT3V0KTpQbGF5KCkKZW5kCgphbChhcy5VSUVsZW1lbnRzLk1haW4uQmFja2dyb3VuZCwwLjQsewpTaXplPVVEaW0yLm5ldygxLDAsMSwtMjQwKSwKfSxFbnVtLkVhc2luZ1N0eWxlLkV4cG9uZW50aWFsLEVudW0uRWFzaW5nRGlyZWN0aW9uLkluT3V0KTpQ",
"bGF5KCkKCgppZiBhRSB0aGVuCmlmIGFFOklzQSJWaWRlb0ZyYW1lInRoZW4KYUUuVmlzaWJsZT1mYWxzZQplbHNlCmFsKGFFLDAuMyx7CkltYWdlVHJhbnNwYXJlbmN5PTEsCn0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQp",
"OlBsYXkoKQplbmQKZW5kCmFsKGF6LDAuMjUse0ltYWdlVHJhbnNwYXJlbmN5PTF9LEVudW0uRWFzaW5nU3R5bGUuUXVpbnQsRW51bS5FYXNpbmdEaXJlY3Rpb24uT3V0KTpQbGF5KCkKaWYgVUlTdHJva2UgdGhlbgphbChVSVN0cm9rZSwwLjI1LHtUcmFuc3BhcmVu",
"Y3k9MX0sRW51bS5FYXNpbmdTdHlsZS5RdWludCxFbnVtLkVhc2luZ0RpcmVjdGlvbi5PdXQpOlBsYXkoKQplbmQKCmFsKGQsLjMse1NpemU9VURpbTIubmV3KDAsMCwwLDQpLEltYWdlVHJhbnNwYXJlbmN5PTF9LEVudW0uRWFzaW5nU3R5bGUuRXhwb25lbnRpYWws",
"RW51bS5FYXNpbmdEaXJlY3Rpb24uSW5PdXQpOlBsYXkoKQphbChhdy5JbWFnZUxhYmVsLC4zLHtJbWFnZVRyYW5zcGFyZW5jeT0xfSxFbnVtLkVhc2luZ1N0eWxlLkV4cG9uZW50aWFsLEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCmo6U2V0KGZhbHNl",
"KQphcy5DYW5SZXNpemU9ZmFsc2UKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQp0YXNrLndhaXQoMC40KQphcy5VSUVsZW1lbnRzLk1haW4uVmlzaWJsZT1mYWxzZQoKaWYgYXMuT3BlbkJ1dHRvbk1haW4gYW5kIG5vdCBhcy5EZXN0cm95ZWQgYW5kIG5vdCBhcy5Jc1BD",
"IGFuZCBhcy5Jc09wZW5CdXR0b25FbmFibGVkIHRoZW4KYXMuT3BlbkJ1dHRvbk1haW46VmlzaWJsZSh0cnVlKQplbmQKZW5kKQoKZnVuY3Rpb24gci5EZXN0cm95KHUpCnRhc2suc3Bhd24oZnVuY3Rpb24oKQppZiBhcy5PbkRlc3Ryb3lDYWxsYmFjayB0aGVuCnRh",
"c2suc3Bhd24oZnVuY3Rpb24oKQphai5TYWZlQ2FsbGJhY2soYXMuT25EZXN0cm95Q2FsbGJhY2spCmVuZCkKZW5kCmlmIGFzLkFjcnlsaWNQYWludCBhbmQgYXMuQWNyeWxpY1BhaW50Lk1vZGVsIHRoZW4KYXMuQWNyeWxpY1BhaW50Lk1vZGVsOkRlc3Ryb3koKQpl",
"bmQKYXMuRGVzdHJveWVkPXRydWUKdGFzay53YWl0KDAuNCkKYXIuV2luZFVJLlNjcmVlbkd1aTpEZXN0cm95KCkKYXIuV2luZFVJLk5vdGlmaWNhdGlvbkd1aTpEZXN0cm95KCkKYXIuV2luZFVJLkRyb3Bkb3duR3VpOkRlc3Ryb3koKQphci5XaW5kVUkuVG9vbHRp",
"cEd1aTpEZXN0cm95KCkKCmFqLkRpc2Nvbm5lY3RBbGwoKQoKcmV0dXJuCmVuZCkKZW5kCgpyZXR1cm4gcgplbmQKZnVuY3Rpb24gYXMuRGVzdHJveShwKQpyZXR1cm4gYXM6Q2xvc2UoKTpEZXN0cm95KCkKZW5kCmZ1bmN0aW9uIGFzLlRvZ2dsZShwKQppZiBhcy5D",
"bG9zZWQgdGhlbgphczpPcGVuKCkKZWxzZQphczpDbG9zZSgpCmVuZAplbmQKCgpmdW5jdGlvbiBhcy5Ub2dnbGVUcmFuc3BhcmVuY3kocCxyKQoKYXMuVHJhbnNwYXJlbnQ9cgphci5XaW5kVUkuVHJhbnNwYXJlbnQ9cgoKYXMuVUlFbGVtZW50cy5NYWluLkJhY2tn",
"cm91bmQuSW1hZ2VUcmFuc3BhcmVuY3k9ciBhbmQgYXIuV2luZFVJLlRyYW5zcGFyZW5jeVZhbHVlIG9yIDAKCmFzLlVJRWxlbWVudHMuTWFpbkJhci5CYWNrZ3JvdW5kLkltYWdlVHJhbnNwYXJlbmN5PXIgYW5kIDAuOTcgb3IgMC45NQoKZW5kCgpmdW5jdGlvbiBh",
"cy5Mb2NrQWxsKHApCmZvciByLHUgaW4gbmV4dCxhcy5BbGxFbGVtZW50cyBkbwppZiB1LkxvY2sgdGhlbiB1OkxvY2soKWVuZAplbmQKZW5kCmZ1bmN0aW9uIGFzLlVubG9ja0FsbChwKQpmb3Igcix1IGluIG5leHQsYXMuQWxsRWxlbWVudHMgZG8KaWYgdS5Vbmxv",
"Y2sgdGhlbiB1OlVubG9jaygpZW5kCmVuZAplbmQKZnVuY3Rpb24gYXMuR2V0TG9ja2VkKHApCmxvY2FsIHI9e30KCmZvciB1LHYgaW4gbmV4dCxhcy5BbGxFbGVtZW50cyBkbwppZiB2LkxvY2tlZCB0aGVuIHRhYmxlLmluc2VydChyLHYpZW5kCmVuZAoKcmV0dXJu",
"IHIKZW5kCmZ1bmN0aW9uIGFzLkdldFVubG9ja2VkKHApCmxvY2FsIHI9e30KCmZvciB1LHYgaW4gbmV4dCxhcy5BbGxFbGVtZW50cyBkbwppZiB2LkxvY2tlZD09ZmFsc2UgdGhlbiB0YWJsZS5pbnNlcnQocix2KWVuZAplbmQKCnJldHVybiByCmVuZAoKZnVuY3Rp",
"b24gYXMuR2V0VUlTY2FsZShwLHIpCnJldHVybiBhci5XaW5kVUkuVUlTY2FsZQplbmQKCmZ1bmN0aW9uIGFzLlNldFVJU2NhbGUocCxyKQphci5XaW5kVUkuVUlTY2FsZT1yCmFsKGFyLldpbmRVSS5VSVNjYWxlT2JqLC4yLHtTY2FsZT1yfSxFbnVtLkVhc2luZ1N0",
"eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCnJldHVybiBhcwplbmQKCmZ1bmN0aW9uIGFzLlNldFRvVGhlQ2VudGVyKHApCmFsKGFzLlVJRWxlbWVudHMuTWFpbiwwLjQ1LHtQb3NpdGlvbj1VRGltMi5uZXcoMC41LDAsMC41LDApfSxF",
"bnVtLkVhc2luZ1N0eWxlLlF1aW50LEVudW0uRWFzaW5nRGlyZWN0aW9uLk91dCk6UGxheSgpCnJldHVybiBhcwplbmQKCmZ1bmN0aW9uIGFzLlNldEN1cnJlbnRDb25maWcocCxyKQphcy5DdXJyZW50Q29uZmlnPXIKZW5kCgpkbwpsb2NhbCBwPTQwCmxvY2FsIHI9",
"YWYuVmlld3BvcnRTaXplCmxvY2FsIHU9YXMuVUlFbGVtZW50cy5NYWluLkFic29sdXRlU2l6ZQoKaWYgbm90IGFzLklzRnVsbHNjcmVlbiBhbmQgYXMuQXV0b1NjYWxlIHRoZW4KbG9jYWwgdj1yLlgtKHAqMikKbG9jYWwgeD1yLlktKHAqMikKCmxvY2FsIEI9di91",
"LlgKbG9jYWwgQz14L3UuWQoKbG9jYWwgRj1tYXRoLm1pbihCLEMpCgpsb2NhbCBHPTAuMwpsb2NhbCBIPTEuMAoKbG9jYWwgSj1tYXRoLmNsYW1wKEYsRyxIKQoKbG9jYWwgTD1hczpHZXRVSVNjYWxlKClvciAxCmxvY2FsIE09MC4wNQoKaWYgbWF0aC5hYnMoSi1M",
"KT5NIHRoZW4KYXM6U2V0VUlTY2FsZShKKQplbmQKZW5kCmVuZAoKCmlmIGFzLk9wZW5CdXR0b25NYWluIGFuZCBhcy5PcGVuQnV0dG9uTWFpbi5CdXR0b24gdGhlbgphai5BZGRTaWduYWwoYXMuT3BlbkJ1dHRvbk1haW4uQnV0dG9uLlRleHRCdXR0b24uTW91c2VC",
"dXR0b24xQ2xpY2ssZnVuY3Rpb24oKQoKCmFzOk9wZW4oKQplbmQpCmVuZAoKYWouQWRkU2lnbmFsKGFlLklucHV0QmVnYW4sZnVuY3Rpb24ocCxyKQppZiByIHRoZW4gcmV0dXJuIGVuZAoKaWYgYXMuVG9nZ2xlS2V5IHRoZW4KaWYgcC5LZXlDb2RlPT1hcy5Ub2dn",
"bGVLZXkgdGhlbgphczpUb2dnbGUoKQplbmQKZW5kCmVuZCkKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQoKYXM6T3BlbigpCmVuZCkKCmZ1bmN0aW9uIGFzLkVkaXRPcGVuQnV0dG9uKHAscikKcmV0dXJuIGFzLk9wZW5CdXR0b25NYWluOkVkaXQocikKZW5kCgppZiBh",
"cy5PcGVuQnV0dG9uIGFuZCB0eXBlb2YoYXMuT3BlbkJ1dHRvbik9PSJ0YWJsZSJ0aGVuCmFzOkVkaXRPcGVuQnV0dG9uKGFzLk9wZW5CdXR0b24pCmVuZAoKCmxvY2FsIHA9YS5sb2FkJ1UnCmxvY2FsIHI9YS5sb2FkJ1YnCmxvY2FsIHU9cC5Jbml0KGFzLGFyLldp",
"bmRVSSxhci5XaW5kVUkuVG9vbHRpcEd1aSkKdTpPbkNoYW5nZShmdW5jdGlvbih2KWFzLkN1cnJlbnRUYWI9diBlbmQpCgphcy5UYWJNb2R1bGU9cAoKZnVuY3Rpb24gYXMuVGFiKHYseCkKeC5QYXJlbnQ9YXMuVUlFbGVtZW50cy5TaWRlQmFyLkZyYW1lCnJldHVy",
"biB1Lk5ldyh4LGFyLldpbmRVSS5VSVNjYWxlKQplbmQKCmZ1bmN0aW9uIGFzLlNlbGVjdFRhYih2LHgpCnU6U2VsZWN0VGFiKHgpCmVuZAoKZnVuY3Rpb24gYXMuU2VjdGlvbih2LHgpCnJldHVybiByLk5ldyh4LGFzLlVJRWxlbWVudHMuU2lkZUJhci5GcmFtZSxh",
"cy5Gb2xkZXIsYXIuV2luZFVJLlVJU2NhbGUsYXMpCmVuZAoKZnVuY3Rpb24gYXMuSXNSZXNpemFibGUodix4KQphcy5SZXNpemFibGU9eAphcy5DYW5SZXNpemU9eAplbmQKCmZ1bmN0aW9uIGFzLkRpdmlkZXIodikKbG9jYWwgeD1haygiRnJhbWUiLHsKU2l6ZT1V",
"RGltMi5uZXcoMSwwLDAsMSksClBvc2l0aW9uPVVEaW0yLm5ldygwLjUsMCwwLDApLApBbmNob3JQb2ludD1WZWN0b3IyLm5ldygwLjUsMCksCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9LjksClRoZW1lVGFnPXsKQmFja2dyb3VuZENvbG9yMz0iVGV4dCIKfQp9KQps",
"b2NhbCBCPWFrKCJGcmFtZSIsewpQYXJlbnQ9YXMuVUlFbGVtZW50cy5TaWRlQmFyLkZyYW1lLAoKU2l6ZT1VRGltMi5uZXcoMSwtNywwLDUpLApCYWNrZ3JvdW5kVHJhbnNwYXJlbmN5PTEsCn0sewp4Cn0pCgpyZXR1cm4gQgplbmQKCmxvY2FsIHY9YS5sb2FkJ2wn",
"LkluaXQoYXMsbmlsKQpmdW5jdGlvbiBhcy5EaWFsb2coeCxCKQpsb2NhbCBDPXsKVGl0bGU9Qi5UaXRsZSBvciJEaWFsb2ciLApXaWR0aD1CLldpZHRoIG9yIDMyMCwKQ29udGVudD1CLkNvbnRlbnQsCkJ1dHRvbnM9Qi5CdXR0b25zIG9ye30sCgpUZXh0UGFkZGlu",
"Zz0xMCwKfQpsb2NhbCBGPXYuQ3JlYXRlKGZhbHNlKQoKRi5VSUVsZW1lbnRzLk1haW4uU2l6ZT1VRGltMi5uZXcoMCxDLldpZHRoLDAsMCkKCmxvY2FsIEc9YWsoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDApLApBdXRvbWF0aWNTaXplPSJZIiwKQmFj",
"a2dyb3VuZFRyYW5zcGFyZW5jeT0xLApQYXJlbnQ9Ri5VSUVsZW1lbnRzLk1haW4KfSx7CmFrKCJVSUxpc3RMYXlvdXQiLHsKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsClBhZGRpbmc9VURpbS5uZXcoMCxGLlVJUGFkZGluZyksClZlcnRpY2FsQWxpZ25tZW50",
"PSJDZW50ZXIiCn0pLAphaygiVUlQYWRkaW5nIix7ClBhZGRpbmdUb3A9VURpbS5uZXcoMCxDLlRleHRQYWRkaW5nLzIpLApQYWRkaW5nTGVmdD1VRGltLm5ldygwLEMuVGV4dFBhZGRpbmcvMiksClBhZGRpbmdSaWdodD1VRGltLm5ldygwLEMuVGV4dFBhZGRpbmcv",
"MiksCn0pCn0pCgpsb2NhbCBICmlmIEIuSWNvbiB0aGVuCkg9YWouSW1hZ2UoCkIuSWNvbiwKQy5UaXRsZS4uIjoiLi5CLkljb24sCjAsCmFzLAoiRGlhbG9nIiwKdHJ1ZSwKQi5JY29uVGhlbWVkCikKSC5TaXplPVVEaW0yLm5ldygwLDIyLDAsMjIpCkguUGFyZW50",
"PUcKZW5kCgpGLlVJRWxlbWVudHMuVUlMaXN0TGF5b3V0PWFrKCJVSUxpc3RMYXlvdXQiLHsKUGFkZGluZz1VRGltLm5ldygwLDEyKSwKRmlsbERpcmVjdGlvbj0iVmVydGljYWwiLApIb3Jpem9udGFsQWxpZ25tZW50PSJMZWZ0IiwKUGFyZW50PUYuVUlFbGVtZW50",
"cy5NYWluCn0pCgphaygiVUlTaXplQ29uc3RyYWludCIsewpNaW5TaXplPVZlY3RvcjIubmV3KDE4MCwyMCksCk1heFNpemU9VmVjdG9yMi5uZXcoNDAwLG1hdGguaHVnZSksClBhcmVudD1GLlVJRWxlbWVudHMuTWFpbiwKfSkKCgpGLlVJRWxlbWVudHMuVGl0bGU9",
"YWsoIlRleHRMYWJlbCIsewpUZXh0PUMuVGl0bGUsClRleHRTaXplPTIwLApGb250RmFjZT1Gb250Lm5ldyhhai5Gb250LEVudW0uRm9udFdlaWdodC5TZW1pQm9sZCksClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKVGV4dFdyYXBwZWQ9dHJ1ZSwKUmljaFRleHQ9dHJ1",
"ZSwKU2l6ZT1VRGltMi5uZXcoMSxIIGFuZC0yNi1GLlVJUGFkZGluZyBvciAwLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiCn0sCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUGFyZW50PUcKfSkKaWYgQy5Db250",
"ZW50IHRoZW4KYWsoIlRleHRMYWJlbCIsewpUZXh0PUMuQ29udGVudCwKVGV4dFNpemU9MTgsClRleHRUcmFuc3BhcmVuY3k9LjQsClRleHRXcmFwcGVkPXRydWUsClJpY2hUZXh0PXRydWUsCkZvbnRGYWNlPUZvbnQubmV3KGFqLkZvbnQsRW51bS5Gb250V2VpZ2h0",
"Lk1lZGl1bSksClRleHRYQWxpZ25tZW50PSJMZWZ0IiwKU2l6ZT1VRGltMi5uZXcoMSwwLDAsMCksCkF1dG9tYXRpY1NpemU9IlkiLApMYXlvdXRPcmRlcj0yLApUaGVtZVRhZz17ClRleHRDb2xvcjM9IlRleHQiCn0sCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwK",
"UGFyZW50PUYuVUlFbGVtZW50cy5NYWluCn0sewphaygiVUlQYWRkaW5nIix7ClBhZGRpbmdMZWZ0PVVEaW0ubmV3KDAsQy5UZXh0UGFkZGluZy8yKSwKUGFkZGluZ1JpZ2h0PVVEaW0ubmV3KDAsQy5UZXh0UGFkZGluZy8yKSwKUGFkZGluZ0JvdHRvbT1VRGltLm5l",
"dygwLEMuVGV4dFBhZGRpbmcvMiksCn0pCn0pCmVuZAoKbG9jYWwgSj1haygiVUlMaXN0TGF5b3V0Iix7ClBhZGRpbmc9VURpbS5uZXcoMCw2KSwKRmlsbERpcmVjdGlvbj0iSG9yaXpvbnRhbCIsCkhvcml6b250YWxBbGlnbm1lbnQ9IlJpZ2h0IiwKfSkKCmxvY2Fs",
"IEw9YWsoIkZyYW1lIix7ClNpemU9VURpbTIubmV3KDEsMCwwLDQwKSwKQXV0b21hdGljU2l6ZT0iTm9uZSIsCkJhY2tncm91bmRUcmFuc3BhcmVuY3k9MSwKUGFyZW50PUYuVUlFbGVtZW50cy5NYWluLApMYXlvdXRPcmRlcj00LAp9LHsKSiwKCgoKCgoKfSkKCgps",
"b2NhbCBNPXt9Cgpmb3IgTixPIGluIG5leHQsQy5CdXR0b25zIGRvCmxvY2FsIFA9YW4oTy5UaXRsZSxPLkljb24sTy5DYWxsYmFjayxPLlZhcmlhbnQsTCxGLGZhbHNlKQp0YWJsZS5pbnNlcnQoTSxQKQplbmQKCmxvY2FsIGZ1bmN0aW9uIENoZWNrQnV0dG9uc092",
"ZXJmbG93KCkKSi5GaWxsRGlyZWN0aW9uPUVudW0uRmlsbERpcmVjdGlvbi5Ib3Jpem9udGFsCkouSG9yaXpvbnRhbEFsaWdubWVudD1FbnVtLkhvcml6b250YWxBbGlnbm1lbnQuUmlnaHQKSi5WZXJ0aWNhbEFsaWdubWVudD1FbnVtLlZlcnRpY2FsQWxpZ25tZW50",
"LkNlbnRlcgpMLkF1dG9tYXRpY1NpemU9RW51bS5BdXRvbWF0aWNTaXplLk5vbmUKCmZvciBQLFEgaW4gaXBhaXJzKE0pZG8KUS5TaXplPVVEaW0yLm5ldygwLDAsMSwwKQpRLkF1dG9tYXRpY1NpemU9RW51bS5BdXRvbWF0aWNTaXplLlgKZW5kCgp3YWl0KCkKCmxv",
"Y2FsIFI9Si5BYnNvbHV0ZUNvbnRlbnRTaXplLlgvYXIuV2luZFVJLlVJU2NhbGUKbG9jYWwgUz1MLkFic29sdXRlU2l6ZS5YL2FyLldpbmRVSS5VSVNjYWxlCgppZiBSPlMgdGhlbgpKLkZpbGxEaXJlY3Rpb249RW51bS5GaWxsRGlyZWN0aW9uLlZlcnRpY2FsCkou",
"SG9yaXpvbnRhbEFsaWdubWVudD1FbnVtLkhvcml6b250YWxBbGlnbm1lbnQuUmlnaHQKSi5WZXJ0aWNhbEFsaWdubWVudD1FbnVtLlZlcnRpY2FsQWxpZ25tZW50LkJvdHRvbQpMLkF1dG9tYXRpY1NpemU9RW51bS5BdXRvbWF0aWNTaXplLlkKCmZvciBULFUgaW4g",
"aXBhaXJzKE0pZG8KVS5TaXplPVVEaW0yLm5ldygxLDAsMCw0MCkKVS5BdXRvbWF0aWNTaXplPUVudW0uQXV0b21hdGljU2l6ZS5Ob25lCmVuZAplbHNlCmxvY2FsIFQ9Uy1SCmlmIFQ+MCB0aGVuCmxvY2FsIFUKbG9jYWwgVj1tYXRoLmh1Z2UKCmZvciBXLFggaW4g",
"aXBhaXJzKE0pZG8KbG9jYWwgWT1YLkFic29sdXRlU2l6ZS5YL2FyLldpbmRVSS5VSVNjYWxlCmlmIFk8ViB0aGVuClY9WQpVPVgKZW5kCmVuZAoKaWYgVSB0aGVuClUuU2l6ZT1VRGltMi5uZXcoMCxWK1QsMSwwKQpVLkF1dG9tYXRpY1NpemU9RW51bS5BdXRvbWF0",
"aWNTaXplLk5vbmUKZW5kCmVuZAplbmQKZW5kCgphai5BZGRTaWduYWwoRi5VSUVsZW1lbnRzLk1haW46R2V0UHJvcGVydHlDaGFuZ2VkU2lnbmFsIkFic29sdXRlU2l6ZSIsQ2hlY2tCdXR0b25zT3ZlcmZsb3cpCkNoZWNrQnV0dG9uc092ZXJmbG93KCkKCndhaXQo",
"KQpGOk9wZW4oKQoKcmV0dXJuIEYKZW5kCgoKYXM6Q3JlYXRlVG9wYmFyQnV0dG9uKCJDbG9zZSIsIngiLGZ1bmN0aW9uKCkKaWYgbm90IGFzLklnbm9yZUFsZXJ0cyB0aGVuCmFzOlNldFRvVGhlQ2VudGVyKCkKYXM6RGlhbG9newoKVGl0bGU9IuWFs+mXrXdpbmQi",
"LApDb250ZW50PSLmgqjmmK/lkKbopoHlhbPpl613aW5kP+S9oOWPquiDvemAmui/h+mHjeaWsOWKoOi9veiEmuacrOadpeaJk+W8gCIsCkJ1dHRvbnM9ewp7ClRpdGxlPSLlj5bmtogiLAoKQ2FsbGJhY2s9ZnVuY3Rpb24oKWVuZCwKVmFyaWFudD0iU2Vjb25kYXJ5",
"IiwKfSwKewpUaXRsZT0i5YWz6ZetIiwKCkNhbGxiYWNrPWZ1bmN0aW9uKClhczpEZXN0cm95KCllbmQsClZhcmlhbnQ9IlByaW1hcnkiLAp9Cn0KfQplbHNlCmFzOkRlc3Ryb3koKQplbmQKZW5kLChhcy5Ub3BiYXIuQnV0dG9uc1R5cGU9PSJEZWZhdWx0ImFuZCA5",
"OTkgb3IgOTk3KSxuaWwsQ29sb3IzLmZyb21IZXgiI0Y0Njk1RiIpCgpmdW5jdGlvbiBhcy5UYWcoeCxCKQppZiBhcy5VSUVsZW1lbnRzLk1haW4uTWFpbi5Ub3BiYXIuQ2VudGVyLlZpc2libGU9PWZhbHNlIHRoZW4gYXMuVUlFbGVtZW50cy5NYWluLk1haW4uVG9w",
"YmFyLkNlbnRlci5WaXNpYmxlPXRydWUgZW5kCnJldHVybiBhcDpOZXcoQixhcy5VSUVsZW1lbnRzLk1haW4uTWFpbi5Ub3BiYXIuQ2VudGVyKQplbmQKCgpsb2NhbCBmdW5jdGlvbiBzdGFydFJlc2l6aW5nKHgpCmlmIGFzLkNhblJlc2l6ZSB0aGVuCmlzUmVzaXpp",
"bmc9dHJ1ZQpheC5BY3RpdmU9dHJ1ZQppbml0aWFsU2l6ZT1hcy5VSUVsZW1lbnRzLk1haW4uU2l6ZQppbml0aWFsSW5wdXRQb3NpdGlvbj14LlBvc2l0aW9uCgoKYWwoYXcuSW1hZ2VMYWJlbCwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PS4zNX0pOlBsYXkoKQoKYWou",
"QWRkU2lnbmFsKHguQ2hhbmdlZCxmdW5jdGlvbigpCmlmIHguVXNlcklucHV0U3RhdGU9PUVudW0uVXNlcklucHV0U3RhdGUuRW5kIHRoZW4KaXNSZXNpemluZz1mYWxzZQpheC5BY3RpdmU9ZmFsc2UKCgphbChhdy5JbWFnZUxhYmVsLDAuMTcse0ltYWdlVHJhbnNw",
"YXJlbmN5PS44fSk6UGxheSgpCmVuZAplbmQpCmVuZAplbmQKCmFqLkFkZFNpZ25hbChhdy5JbnB1dEJlZ2FuLGZ1bmN0aW9uKHgpCmlmIHguVXNlcklucHV0VHlwZT09RW51bS5Vc2VySW5wdXRUeXBlLk1vdXNlQnV0dG9uMSBvciB4LlVzZXJJbnB1dFR5cGU9PUVu",
"dW0uVXNlcklucHV0VHlwZS5Ub3VjaCB0aGVuCmlmIGFzLkNhblJlc2l6ZSB0aGVuCnN0YXJ0UmVzaXppbmcoeCkKZW5kCmVuZAplbmQpCgphai5BZGRTaWduYWwoYWUuSW5wdXRDaGFuZ2VkLGZ1bmN0aW9uKHgpCmlmIHguVXNlcklucHV0VHlwZT09RW51bS5Vc2Vy",
"SW5wdXRUeXBlLk1vdXNlTW92ZW1lbnQgb3IgeC5Vc2VySW5wdXRUeXBlPT1FbnVtLlVzZXJJbnB1dFR5cGUuVG91Y2ggdGhlbgppZiBpc1Jlc2l6aW5nIGFuZCBhcy5DYW5SZXNpemUgdGhlbgpsb2NhbCBCPXguUG9zaXRpb24taW5pdGlhbElucHV0UG9zaXRpb24K",
"bG9jYWwgQz1VRGltMi5uZXcoMCxpbml0aWFsU2l6ZS5YLk9mZnNldCtCLlgqMiwwLGluaXRpYWxTaXplLlkuT2Zmc2V0K0IuWSoyKQoKQz1VRGltMi5uZXcoCkMuWC5TY2FsZSwKbWF0aC5jbGFtcChDLlguT2Zmc2V0LGFzLk1pblNpemUuWCxhcy5NYXhTaXplLlgp",
"LApDLlkuU2NhbGUsCm1hdGguY2xhbXAoQy5ZLk9mZnNldCxhcy5NaW5TaXplLlksYXMuTWF4U2l6ZS5ZKQopCgphbChhcy5VSUVsZW1lbnRzLk1haW4sMCx7ClNpemU9Qwp9KTpQbGF5KCkKCmFzLlNpemU9QwplbmQKZW5kCmVuZCkKCgoKCmxvY2FsIHg9MApsb2Nh",
"bCBCPTAuNApsb2NhbCBDCmxvY2FsIEY9MAoKZnVuY3Rpb24gb25Eb3VibGVDbGljaygpCmFzOlNldFRvVGhlQ2VudGVyKCkKZW5kCgpkLkZyYW1lLk1vdXNlQnV0dG9uMVVwOkNvbm5lY3QoZnVuY3Rpb24oKQpsb2NhbCBHPXRpY2soKQpsb2NhbCBIPWFzLlBvc2l0",
"aW9uCgpGPUYrMQoKaWYgRj09MSB0aGVuCng9RwpDPUgKCnRhc2suc3Bhd24oZnVuY3Rpb24oKQp0YXNrLndhaXQoQikKaWYgRj09MSB0aGVuCkY9MApDPW5pbAplbmQKZW5kKQoKZWxzZWlmIEY9PTIgdGhlbgppZiBHLXg8PUIgYW5kIEg9PUMgdGhlbgpvbkRvdWJs",
"ZUNsaWNrKCkKZW5kCgpGPTAKQz1uaWwKeD0wCmVsc2UKRj0xCng9RwpDPUgKZW5kCmVuZCkKCgoKCgppZiBub3QgYXMuSGlkZVNlYXJjaEJhciB0aGVuCmxvY2FsIEc9YS5sb2FkJ1gnCmxvY2FsIEg9ZmFsc2UKCgoKCgoKCgoKCgoKCgoKCgoKCgoKbG9jYWwgSj1h",
"bSgiU2VhcmNoIiwic2VhcmNoIixhcy5VSUVsZW1lbnRzLlNpZGVCYXJDb250YWluZXIsdHJ1ZSkKSi5TaXplPVVEaW0yLm5ldygxLC1hcy5VSVBhZGRpbmcvMiwwLDM5KQpKLlBvc2l0aW9uPVVEaW0yLm5ldygwLGFzLlVJUGFkZGluZy8yLDAsMCkKCmFqLkFkZFNp",
"Z25hbChKLk1vdXNlQnV0dG9uMUNsaWNrLGZ1bmN0aW9uKCkKaWYgSCB0aGVuIHJldHVybiBlbmQKCkcubmV3KGFzLlRhYk1vZHVsZSxhcy5VSUVsZW1lbnRzLk1haW4sZnVuY3Rpb24oKQoKSD1mYWxzZQppZiBhcy5SZXNpemFibGUgdGhlbgphcy5DYW5SZXNpemU9",
"dHJ1ZQplbmQKCmFsKGF5LDAuMSx7SW1hZ2VUcmFuc3BhcmVuY3k9MX0pOlBsYXkoKQpheS5BY3RpdmU9ZmFsc2UKZW5kKQphbChheSwwLjEse0ltYWdlVHJhbnNwYXJlbmN5PS42NX0pOlBsYXkoKQpheS5BY3RpdmU9dHJ1ZQoKSD10cnVlCmFzLkNhblJlc2l6ZT1m",
"YWxzZQplbmQpCmVuZAoKCgoKZnVuY3Rpb24gYXMuRGlzYWJsZVRvcGJhckJ1dHRvbnMoRyxIKQpmb3IgSixMIGluIG5leHQsSCBkbwpmb3IgTSxOIGluIG5leHQsYXMuVG9wQmFyQnV0dG9ucyBkbwppZiBOLk5hbWU9PUwgdGhlbgpOLk9iamVjdC5WaXNpYmxlPWZh",
"bHNlCmVuZAplbmQKZW5kCmVuZAoKcmV0dXJuIGFzCmVuZCBlbmQgZW5kCmxvY2FsIGFhPXsKV2luZG93PW5pbCwKVGhlbWU9bmlsLApDcmVhdG9yPWEubG9hZCdiJywKTG9jYWxpemF0aW9uTW9kdWxlPWEubG9hZCdjJywKTm90aWZpY2F0aW9uTW9kdWxlPWEubG9h",
"ZCdkJywKVGhlbWVzPW5pbCwKVHJhbnNwYXJlbnQ9ZmFsc2UsCgpUcmFuc3BhcmVuY3lWYWx1ZT0uMTUsCgpVSVNjYWxlPTEsCgpDb25maWdNYW5hZ2VyPW5pbCwKVmVyc2lvbj0iMC4wLjAiLAoKU2VydmljZXM9YS5sb2FkJ2gnLAoKT25UaGVtZUNoYW5nZUZ1bmN0",
"aW9uPW5pbCwKCmNsb25lcmVmPW5pbCwKVUlTY2FsZU9iaj1uaWwsCn0KCgpsb2NhbCBhZT0oY2xvbmVyZWYgb3IgY2xvbmVyZWZlcmVuY2Ugb3IgZnVuY3Rpb24oYWUpcmV0dXJuIGFlIGVuZCkKCmFhLmNsb25lcmVmPWFlCgpsb2NhbCBhZj1hZShnYW1lOkdldFNl",
"cnZpY2UiSHR0cFNlcnZpY2UiKQpsb2NhbCBhaD1hZShnYW1lOkdldFNlcnZpY2UiUGxheWVycyIpCmxvY2FsIGFqPWFlKGdhbWU6R2V0U2VydmljZSJDb3JlR3VpIilsb2NhbCBhaz0KCmFoLkxvY2FsUGxheWVyIG9yIG5pbAoKbG9jYWwgYWw9YWY6SlNPTkRlY29k",
"ZShhLmxvYWQnaScpCmlmIGFsIHRoZW4KYWEuVmVyc2lvbj1hbC52ZXJzaW9uCmVuZAoKbG9jYWwgYW09YS5sb2FkJ20nbG9jYWwgYW49CgphYS5TZXJ2aWNlcwoKCmxvY2FsIGFvPWFhLkNyZWF0b3IKCmxvY2FsIGFwPWFvLk5ldyBsb2NhbCBhcT0KYW8uVHdlZW4K",
"Cgpsb2NhbCBhcj1hLmxvYWQncScKCgpsb2NhbCBhcz1wcm90ZWN0Z3VpIG9yKHN5biBhbmQgc3luLnByb3RlY3RfZ3VpKW9yIGZ1bmN0aW9uKCllbmQKCmxvY2FsIGF1PWdldGh1aSBhbmQgZ2V0aHVpKClvcihhaiBvciBnYW1lLlBsYXllcnMuTG9jYWxQbGF5ZXI6",
"V2FpdEZvckNoaWxkIlBsYXllckd1aSIpCgpsb2NhbCBhdj1hcCgiVUlTY2FsZSIsewpTY2FsZT1hYS5TY2FsZSwKfSkKCmFhLlVJU2NhbGVPYmo9YXYKCmFhLlNjcmVlbkd1aT1hcCgiU2NyZWVuR3VpIix7Ck5hbWU9IldpbmRVSSIsClBhcmVudD1hdSwKSWdub3Jl",
"R3VpSW5zZXQ9dHJ1ZSwKU2NyZWVuSW5zZXRzPSJOb25lIiwKfSx7CgphcCgiRm9sZGVyIix7Ck5hbWU9IldpbmRvdyIKfSksCgoKCgoKCmFwKCJGb2xkZXIiLHsKTmFtZT0iS2V5U3lzdGVtIgp9KSwKYXAoIkZvbGRlciIsewpOYW1lPSJQb3B1cHMiCn0pLAphcCgi",
"Rm9sZGVyIix7Ck5hbWU9IlRvb2xUaXBzIgp9KQp9KQoKYWEuTm90aWZpY2F0aW9uR3VpPWFwKCJTY3JlZW5HdWkiLHsKTmFtZT0iV2luZFVJL05vdGlmaWNhdGlvbnMiLApQYXJlbnQ9YXUsCklnbm9yZUd1aUluc2V0PXRydWUsCn0pCmFhLkRyb3Bkb3duR3VpPWFw",
"KCJTY3JlZW5HdWkiLHsKTmFtZT0iV2luZFVJL0Ryb3Bkb3ducyIsClBhcmVudD1hdSwKSWdub3JlR3VpSW5zZXQ9dHJ1ZSwKfSkKYWEuVG9vbHRpcEd1aT1hcCgiU2NyZWVuR3VpIix7Ck5hbWU9IldpbmRVSS9Ub29sdGlwcyIsClBhcmVudD1hdSwKSWdub3JlR3Vp",
"SW5zZXQ9dHJ1ZSwKfSkKYXMoYWEuU2NyZWVuR3VpKQphcyhhYS5Ob3RpZmljYXRpb25HdWkpCmFzKGFhLkRyb3Bkb3duR3VpKQphcyhhYS5Ub29sdGlwR3VpKQoKYW8uSW5pdChhYSkKCgpmdW5jdGlvbiBhYS5TZXRQYXJlbnQoYXcsYXgpCmFhLlNjcmVlbkd1aS5Q",
"YXJlbnQ9YXgKYWEuTm90aWZpY2F0aW9uR3VpLlBhcmVudD1heAphYS5Ecm9wZG93bkd1aS5QYXJlbnQ9YXgKZW5kCm1hdGguY2xhbXAoYWEuVHJhbnNwYXJlbmN5VmFsdWUsMCwxKQoKbG9jYWwgYXc9YWEuTm90aWZpY2F0aW9uTW9kdWxlLkluaXQoYWEuTm90aWZp",
"Y2F0aW9uR3VpKQoKZnVuY3Rpb24gYWEuTm90aWZ5KGF4LGF5KQpheS5Ib2xkZXI9YXcuRnJhbWUKYXkuV2luZG93PWFhLldpbmRvdwoKcmV0dXJuIGFhLk5vdGlmaWNhdGlvbk1vZHVsZS5OZXcoYXkpCmVuZAoKZnVuY3Rpb24gYWEuU2V0Tm90aWZpY2F0aW9uTG93",
"ZXIoYXgsYXkpCmF3LlNldExvd2VyKGF5KQplbmQKCmZ1bmN0aW9uIGFhLlNldEZvbnQoYXgsYXkpCmFvLlVwZGF0ZUZvbnQoYXkpCmVuZAoKZnVuY3Rpb24gYWEuT25UaGVtZUNoYW5nZShheCxheSkKYWEuT25UaGVtZUNoYW5nZUZ1bmN0aW9uPWF5CmVuZAoKZnVu",
"Y3Rpb24gYWEuQWRkVGhlbWUoYXgsYXkpCmFhLlRoZW1lc1theS5OYW1lXT1heQpyZXR1cm4gYXkKZW5kCgpmdW5jdGlvbiBhYS5TZXRUaGVtZShheCxheSkKaWYgYWEuVGhlbWVzW2F5XXRoZW4KYWEuVGhlbWU9YWEuVGhlbWVzW2F5XQphby5TZXRUaGVtZShhYS5U",
"aGVtZXNbYXldKQoKaWYgYWEuT25UaGVtZUNoYW5nZUZ1bmN0aW9uIHRoZW4KYWEuT25UaGVtZUNoYW5nZUZ1bmN0aW9uKGF5KQplbmQKCgpyZXR1cm4gYWEuVGhlbWVzW2F5XQplbmQKcmV0dXJuIG5pbAplbmQKCmZ1bmN0aW9uIGFhLkdldFRoZW1lcyhheCkKcmV0",
"dXJuIGFhLlRoZW1lcwplbmQKZnVuY3Rpb24gYWEuR2V0Q3VycmVudFRoZW1lKGF4KQpyZXR1cm4gYWEuVGhlbWUuTmFtZQplbmQKZnVuY3Rpb24gYWEuR2V0VHJhbnNwYXJlbmN5KGF4KQpyZXR1cm4gYWEuVHJhbnNwYXJlbnQgb3IgZmFsc2UKZW5kCmZ1bmN0aW9u",
"IGFhLkdldFdpbmRvd1NpemUoYXgpCnJldHVybiBXaW5kb3cuVUlFbGVtZW50cy5NYWluLlNpemUKZW5kCmZ1bmN0aW9uIGFhLkxvY2FsaXphdGlvbihheCxheSkKcmV0dXJuIGFhLkxvY2FsaXphdGlvbk1vZHVsZTpOZXcoYXksYW8pCmVuZAoKZnVuY3Rpb24gYWEu",
"U2V0TGFuZ3VhZ2UoYXgsYXkpCmlmIGFvLkxvY2FsaXphdGlvbiB0aGVuCnJldHVybiBhby5TZXRMYW5ndWFnZShheSkKZW5kCnJldHVybiBmYWxzZQplbmQKCmZ1bmN0aW9uIGFhLlRvZ2dsZUFjcnlsaWMoYXgsYXkpCmlmIGFhLldpbmRvdyBhbmQgYWEuV2luZG93",
"LkFjcnlsaWNQYWludCBhbmQgYWEuV2luZG93LkFjcnlsaWNQYWludC5Nb2RlbCB0aGVuCmFhLldpbmRvdy5BY3J5bGljPWF5CmFhLldpbmRvdy5BY3J5bGljUGFpbnQuTW9kZWwuVHJhbnNwYXJlbmN5PWF5IGFuZCAwLjk4IG9yIDEKaWYgYXkgdGhlbgphci5FbmFi",
"bGUoKQplbHNlCmFyLkRpc2FibGUoKQplbmQKZW5kCmVuZAoKCgpmdW5jdGlvbiBhYS5HcmFkaWVudChheCxheSxheikKbG9jYWwgYUE9e30KbG9jYWwgYUI9e30KCmZvciBhQyxhRCBpbiBuZXh0LGF5IGRvCmxvY2FsIGFFPXRvbnVtYmVyKGFDKQppZiBhRSB0aGVu",
"CmFFPW1hdGguY2xhbXAoYUUvMTAwLDAsMSkKdGFibGUuaW5zZXJ0KGFBLENvbG9yU2VxdWVuY2VLZXlwb2ludC5uZXcoYUUsYUQuQ29sb3IpKQp0YWJsZS5pbnNlcnQoYUIsTnVtYmVyU2VxdWVuY2VLZXlwb2ludC5uZXcoYUUsYUQuVHJhbnNwYXJlbmN5IG9yIDAp",
"KQplbmQKZW5kCgp0YWJsZS5zb3J0KGFBLGZ1bmN0aW9uKGFFLGFGKXJldHVybiBhRS5UaW1lPGFGLlRpbWUgZW5kKQp0YWJsZS5zb3J0KGFCLGZ1bmN0aW9uKGFFLGFGKXJldHVybiBhRS5UaW1lPGFGLlRpbWUgZW5kKQoKCmlmI2FBPDIgdGhlbgplcnJvciJDb2xv",
"clNlcXVlbmNlIHJlcXVpcmVzIGF0IGxlYXN0IDIga2V5cG9pbnRzIgplbmQKCgpsb2NhbCBhRT17CkNvbG9yPUNvbG9yU2VxdWVuY2UubmV3KGFBKSwKVHJhbnNwYXJlbmN5PU51bWJlclNlcXVlbmNlLm5ldyhhQiksCn0KCmlmIGF6IHRoZW4KZm9yIGFGLGIgaW4g",
"cGFpcnMoYXopZG8KYUVbYUZdPWIKZW5kCmVuZAoKcmV0dXJuIGFFCmVuZAoKCmZ1bmN0aW9uIGFhLlBvcHVwKGF4LGF5KQpheS5XaW5kVUk9YWEKcmV0dXJuIGEubG9hZCdyJy5uZXcoYXkpCmVuZAoKCmFhLlRoZW1lcz1hLmxvYWQncycoYWEpCgphby5UaGVtZXM9",
"YWEuVGhlbWVzCgoKYWE6U2V0VGhlbWUiRGFyayIKYWE6U2V0TGFuZ3VhZ2UoYW8uTGFuZ3VhZ2UpCgoKZnVuY3Rpb24gYWEuQ3JlYXRlV2luZG93KGF4LGF5KQpsb2NhbCBhej1hLmxvYWQnWScKCmlmIG5vdCBpc2ZvbGRlciJXaW5kVUkidGhlbgptYWtlZm9sZGVy",
"IldpbmRVSSIKZW5kCmlmIGF5LkZvbGRlciB0aGVuCm1ha2Vmb2xkZXIoYXkuRm9sZGVyKQplbHNlCm1ha2Vmb2xkZXIoYXkuVGl0bGUpCmVuZAoKYXkuV2luZFVJPWFhCmF5LlBhcmVudD1hYS5TY3JlZW5HdWkuV2luZG93CgppZiBhYS5XaW5kb3cgdGhlbgp3YXJu",
"IllvdSBjYW5ub3QgY3JlYXRlIG1vcmUgdGhhbiBvbmUgd2luZG93IgpyZXR1cm4KZW5kCgpsb2NhbCBhQT10cnVlCgpsb2NhbCBhQj1hYS5UaGVtZXNbYXkuVGhlbWUgb3IiRGFyayJdCgoKYW8uU2V0VGhlbWUoYUIpCgoKbG9jYWwgYUM9Z2V0aHdpZCBvciBmdW5j",
"dGlvbigpCnJldHVybiBhaC5Mb2NhbFBsYXllci5Vc2VySWQKZW5kCgpsb2NhbCBhRD1hQygpCgppZiBheS5LZXlTeXN0ZW0gdGhlbgphQT1mYWxzZQoKbG9jYWwgZnVuY3Rpb24gbG9hZEtleXN5c3RlbSgpCmFtLm5ldyhheSxhRCxmdW5jdGlvbihhRSlhQT1hRSBl",
"bmQpCmVuZAoKbG9jYWwgYUU9KGF5LkZvbGRlciBvciJUZW1wIikuLiIvIi4uYUQuLiIua2V5IgoKaWYgYXkuS2V5U3lzdGVtLktleVZhbGlkYXRvciB0aGVuCmlmIGF5LktleVN5c3RlbS5TYXZlS2V5IGFuZCBpc2ZpbGUoYUUpdGhlbgpsb2NhbCBhRj1yZWFkZmls",
"ZShhRSkKbG9jYWwgYj1heS5LZXlTeXN0ZW0uS2V5VmFsaWRhdG9yKGFGKQoKaWYgYiB0aGVuCmFBPXRydWUKZWxzZQpsb2FkS2V5c3lzdGVtKCkKZW5kCmVsc2UKbG9hZEtleXN5c3RlbSgpCmVuZAplbHNlaWYgbm90IGF5LktleVN5c3RlbS5BUEkgdGhlbgppZiBh",
"eS5LZXlTeXN0ZW0uU2F2ZUtleSBhbmQgaXNmaWxlKGFFKXRoZW4KbG9jYWwgYUY9cmVhZGZpbGUoYUUpCmxvY2FsIGI9KHR5cGUoYXkuS2V5U3lzdGVtLktleSk9PSJ0YWJsZSIpCmFuZCB0YWJsZS5maW5kKGF5LktleVN5c3RlbS5LZXksYUYpCm9yIHRvc3RyaW5n",
"KGF5LktleVN5c3RlbS5LZXkpPT10b3N0cmluZyhhRikKCmlmIGIgdGhlbgphQT10cnVlCmVsc2UKbG9hZEtleXN5c3RlbSgpCmVuZAplbHNlCmxvYWRLZXlzeXN0ZW0oKQplbmQKZWxzZQppZiBpc2ZpbGUoYUUpdGhlbgpsb2NhbCBhRj1yZWFkZmlsZShhRSkKbG9j",
"YWwgYj1mYWxzZQoKZm9yIGQsZiBpbiBuZXh0LGF5LktleVN5c3RlbS5BUEkgZG8KbG9jYWwgZz1hYS5TZXJ2aWNlc1tmLlR5cGVdCmlmIGcgdGhlbgpsb2NhbCBoPXt9CmZvciBqLGwgaW4gbmV4dCxnLkFyZ3MgZG8KdGFibGUuaW5zZXJ0KGgsZltsXSkKZW5kCgps",
"b2NhbCBtPWcuTmV3KHRhYmxlLnVucGFjayhoKSkKbG9jYWwgcD1tLlZlcmlmeShhRikKaWYgcCB0aGVuCmI9dHJ1ZQpicmVhawplbmQKZW5kCmVuZAoKYUE9YgppZiBub3QgYiB0aGVuIGxvYWRLZXlzeXN0ZW0oKWVuZAplbHNlCmxvYWRLZXlzeXN0ZW0oKQplbmQK",
"ZW5kCgpyZXBlYXQgdGFzay53YWl0KCl1bnRpbCBhQQplbmQKCmxvY2FsIGFFPWF6KGF5KQoKYWEuVHJhbnNwYXJlbnQ9YXkuVHJhbnNwYXJlbnQKYWEuV2luZG93PWFFCgppZiBheS5BY3J5bGljIHRoZW4KYXIuaW5pdCgpCmVuZAoKCgoKCgoKCgoKCgoKcmV0dXJu",
"IGFFCmVuZAoKcmV0dXJuIGFh"
}, "")

function M.b64decode(data)
	local b = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
	local lookup = {}
	for i = 1, #b do lookup[b:sub(i, i)] = i - 1 end
	local out = {}
	local n = 0
	for i = 1, #data, 4 do
		local c1 = lookup[data:sub(i, i)] or 0
		local c2 = lookup[data:sub(i + 1, i + 1)] or 0
		local c3 = lookup[data:sub(i + 2, i + 2)]
		local c4 = lookup[data:sub(i + 3, i + 3)]
		local v = c1 * 262144 + c2 * 4096 + (c3 or 0) * 64 + (c4 or 0)
		n = n + 1; out[n] = string.char(math.floor(v / 65536) % 256)
		if c3 then n = n + 1; out[n] = string.char(math.floor(v / 256) % 256) end
		if c4 then n = n + 1; out[n] = string.char(v % 256) end
	end
	return table.concat(out, "", 1, n)
end

M.BG_GRADS = {
		{ name = "深夜蓝",   a = Color3.fromRGB(18, 24, 38),  b = Color3.fromRGB(40, 58, 92) },
		{ name = "暗紫月色", a = Color3.fromRGB(30, 20, 44),  b = Color3.fromRGB(70, 45, 105) },
		{ name = "樱粉",     a = Color3.fromRGB(48, 24, 34),  b = Color3.fromRGB(120, 60, 82) },
		{ name = "青霜",     a = Color3.fromRGB(14, 32, 38),  b = Color3.fromRGB(46, 96, 104) },
		{ name = "暗金",     a = Color3.fromRGB(34, 28, 14),  b = Color3.fromRGB(96, 78, 34) },
		{ name = "石墨黑",   a = Color3.fromRGB(16, 16, 18),  b = Color3.fromRGB(44, 46, 52) },
	}
        -- 可选字族（Roblox 只支持内置字体，不能加载外部 ttf）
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
        M.State = {
	stamina = false,
	food = false,
	combatBlock = false,
	ghost = false,
	noRagdoll = false,
	noFallDamage = false,
	antiPrisonPull = false,
	autoMoney = false,
	infiniteAmmo = false,
	rapidFire = false,
	farmer = false,
	taxi = false,
	bus = false,
	autoMission = false,
	autoHack = false,
	golf = false,
	autoCuff = false,
}
        M.CharacterModule = nil
        M.CoreModule = nil
        M.InventoryModule = nil
        function M.loadFrameworkModules()
	if M.CharacterModule or M.CoreModule then return end
	local ps = M.LocalPlayer:FindFirstChild("PlayerScripts")
	local framework = ps and ps:FindFirstChild("Framework")
	if not framework then return end
	pcall(function()
		local characterModule = framework:FindFirstChild("Character")
		local coreModule = framework:FindFirstChild("Core")
		if characterModule then M.CharacterModule = require(characterModule) end
		if coreModule then M.CoreModule = require(coreModule) end
		local inv = framework:FindFirstChild("Character") and framework.Character:FindFirstChild("Inventory")
		if inv then M.InventoryModule = require(inv) end
	end)
end
task.defer(M.loadFrameworkModules)
        M.stateLoopStarted = false
        function M.setupMainStateLoops()
	if M.stateLoopStarted then return end
	M.stateLoopStarted = true
	task.spawn(function()
		while true do
			task.wait(0.2)
			if M.CoreModule then
				if M.State.stamina then pcall(function() M.CoreModule.stamina = 100 end) end
				if M.State.food then pcall(function() M.CoreModule.food = 100 end) end
			end
			if M.State.infiniteAmmo then
				local characters = M.Workspace:FindFirstChild("Characters")
				local characterFolder = characters and characters:FindFirstChild(M.LocalPlayer.Name)
				if characterFolder then
					for _, gun in ipairs(characterFolder:GetChildren()) do
						local config = gun:FindFirstChild("Config")
						if config then
							local ammo = config:FindFirstChild("Ammo")
							local total = config:FindFirstChild("TotalAmmo")
							if ammo then ammo.Value = math.huge end
							if total then total.Value = math.huge end
						end
					end
				end
			end
		end
	end)
end
-- 只有需要相关状态功能时才启动循环，避免 HUB 启动时白跑 Heartbeat。
        function M.ModifyWeaponStats()
	if not M.State.rapidFire or not getgc then
		return
	end
	for _, tbl in pairs(getgc(true)) do
		if type(tbl) == "table" then
			if rawget(tbl, "SHOOT_MODE") ~= nil then
				rawset(tbl, "SHOOT_MODE", 2)
			end
			if rawget(tbl, "RPM") ~= nil then
				rawset(tbl, "RPM", math.huge)
			end
		end
	end
end
        M.oldCombatNamecall = nil
        function M.setCombatBlock(enabled)
	M.State.combatBlock = enabled
	if enabled and not M.oldCombatNamecall and hookmetamethod and newcclosure then
		M.oldCombatNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
			local args = {
				...
			}
			local method = getnamecallmethod()
			if M.State.combatBlock and method == "FireServer" and args[1] == "combatMode" then
				return nil
			end
			return M.oldCombatNamecall(self, ...)
		end))
	end
end
        M.ghostConnections = {}
        M.ghostRender = nil
        M.ghostQuickGui = nil
        M.ghostQuickButton = nil
        M.ghostQuickRainbow = nil
        M.ghostQuickLocked = false
        M.ghostQuickShown = false
        M.ghostQuickPos = UDim2.new(0, 100, 0.5, - 25)
        function M.clearGhostConnections()
	for _, conn in ipairs(M.ghostConnections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	M.ghostConnections = {}
end
        function M.setGhostVisuals(character, enabled)
	if not character then
		return
	end
	pcall(function()
		character:SetAttribute("Invisible", enabled or nil)
		for _, obj in ipairs(character:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
				obj.LocalTransparencyModifier = enabled and 0.55 or 0
				obj.Material = enabled and Enum.Material.ForceField or Enum.Material.SmoothPlastic
			elseif obj:IsA("Decal") and obj.Name == "face" then
				obj.Transparency = enabled and 0.55 or 0
			end
		end
	end)
end
        function M.updateGhostButton()
	if not M.ghostQuickButton then
		return
	end
	M.ghostQuickButton.Text = M.State.ghost and "隐身: 开" or "隐身: 关"
	M.ghostQuickButton.TextColor3 = M.State.ghost and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end
        function M.setGhostMode(enabled)
	M.State.ghost = enabled
	local character = M.LocalPlayer.Character
	if not character then
		return
	end
	if enabled then
		pcall(function()
			local stuff = M.ReplicatedStorage:FindFirstChild("Stuff")
			local locations = stuff and stuff:FindFirstChild("Locations")
			local target = locations and locations:GetChildren()[1] or nil
			if M.PlayerFunc then
				M.PlayerFunc:InvokeServer("hideCharacterLocation", target)
			end
		end)
		if M.InventoryModule and M.InventoryModule.canEquipSlot then
			pcall(function()
				M.InventoryModule.canEquipSlot(true)
			end)
		end
		if M.CharacterModule and M.CharacterModule.lockHumanoidState then
			pcall(function()
				M.CharacterModule.lockHumanoidState("ghostMode", nil)
			end)
		end
		pcall(function()
			M.GuiService.TouchControlsEnabled = true
			M.ContextActionService:UnbindAction("LoadingGuiNoResetOnDeath")
			M.ContextActionService:UnbindAction("DisableCameraMovementNoResetOnDeath")
		end)
		M.setGhostVisuals(character, true)
		M.clearGhostConnections()
		if M.ghostRender then
			M.ghostRender:Disconnect()
		end
		M.ghostRender = M.RunService.RenderStepped:Connect(function()
			if M.State.ghost and M.LocalPlayer.Character then
				M.setGhostVisuals(M.LocalPlayer.Character, true)
			end
		end)
	else
		if M.ghostRender then
			M.ghostRender:Disconnect();
			M.ghostRender = nil
		end
		M.clearGhostConnections()
		pcall(function()
			if M.PlayerFunc then
				M.PlayerFunc:InvokeServer("hideCharacterLocation", false)
			end
		end)
		M.setGhostVisuals(character, false)
	end
	M.updateGhostButton()
end
        function M.destroyGhostQuick()
	if M.ghostQuickRainbow then
		M.ghostQuickRainbow:Disconnect();
		M.ghostQuickRainbow = nil
	end
	if M.ghostQuickGui then
		M.ghostQuickGui:Destroy();
		M.ghostQuickGui = nil;
		M.ghostQuickButton = nil
	end
end
        function M.createGhostQuick()
	M.destroyGhostQuick()
	if not M.ghostQuickShown then
		return
	end
	M.ghostQuickGui = Instance.new("ScreenGui")
	M.ghostQuickGui.Name = "GhostQuickSwitch"
	M.ghostQuickGui.ResetOnSpawn = false
	M.ghostQuickGui.Parent = M.UI_PARENT or M.resolveGuiParent()
	M.ghostQuickButton = Instance.new("TextButton")
	M.ghostQuickButton.Size = UDim2.new(0, 80, 0, 35)
	M.ghostQuickButton.Position = M.ghostQuickPos
	M.ghostQuickButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	M.ghostQuickButton.BackgroundTransparency = 0.4
	M.ghostQuickButton.BorderSizePixel = 0
	M.ghostQuickButton.Font = Enum.Font.GothamSemibold
	M.ghostQuickButton.TextSize = 12
	M.ghostQuickButton.Parent = M.ghostQuickGui
	M.ghostQuickButton.Active = not M.ghostQuickLocked
	M.enableSafeDrag(M.ghostQuickButton)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = M.ghostQuickButton
	local stroke = Instance.new("UIStroke")
	stroke.Name = "RainbowStroke"
	stroke.Thickness = 1.5
	stroke.Parent = M.ghostQuickButton
	M.updateGhostButton()
	M.ghostQuickRainbow = M.RunService.RenderStepped:Connect(function()
		if stroke.Parent then
			stroke.Color = M.GetRainbowColor(5)
		end
	end)
	M.ghostQuickButton.MouseButton1Click:Connect(function()
		M.setGhostMode(not M.State.ghost)
	end)
	M.ghostQuickButton:GetPropertyChangedSignal("Position"):Connect(function()
		if not M.ghostQuickLocked then
			M.ghostQuickPos = M.ghostQuickButton.Position
		end
	end)
end
        M.originalRagdollActivate = nil
        M.originalRagdollActivateServer = nil
-- 放到独立线程里加载：某些地图的 Modules.Ragdoll 内部会无限 yield，
-- 放在主线程会把整个脚本卡在启动阶段（界面永远不出来）。
task.spawn(function()
	pcall(function()
		local Ragdoll = require(M.ReplicatedStorage.Modules.Ragdoll)
		M.originalRagdollActivate = Ragdoll.activate
		M.originalRagdollActivateServer = Ragdoll.activateServer
		Ragdoll.activate = function(character, enable, duration, ...)
			if M.State.noRagdoll and enable then
				return
			end
			return M.originalRagdollActivate(character, enable, duration, ...)
		end
		if M.originalRagdollActivateServer then
			Ragdoll.activateServer = function(character, enable, duration, ...)
				if M.State.noRagdoll and enable then
					return
				end
				return M.originalRagdollActivateServer(character, enable, duration, ...)
			end
		end
	end)
end)
        M.oldDamageNamecall = nil
pcall(function()
	local mt = getrawmetatable(game)
	M.oldDamageNamecall = mt.__namecall
	setreadonly(mt, false)
	mt.__namecall = newcclosure(function(self, ...)
		local args = {
			...
		}
		local method = getnamecallmethod()
		if M.State.noFallDamage and method == "FireServer" and tostring(self) == "PlayerEvent" and args[1] == "takeDamage" then
			return nil
		end
		return M.oldDamageNamecall(self, ...)
	end)
	setreadonly(mt, true)
end)
        M.originalCharPivotTo = nil
        M.originalNotify = nil
        function M.setAntiPrisonPull(enabled)
	M.State.antiPrisonPull = enabled
	pcall(function()
		local Algorithms = require(M.ReplicatedStorage.Modules.Algorithms)
		if enabled and not M.originalCharPivotTo then
			M.originalCharPivotTo = Algorithms.charPivotTo
			Algorithms.charPivotTo = function()
				return nil
			end
		elseif not enabled and M.originalCharPivotTo then
			Algorithms.charPivotTo = M.originalCharPivotTo
			M.originalCharPivotTo = nil
		end
	end)
	pcall(function()
		if not M.CoreModule then
			return
		end
		if enabled and not M.originalNotify then
			M.originalNotify = M.CoreModule.notify
			M.CoreModule.notify = function(config)
				if config and config.message and string.find(config.message, "You can't leave prison yet") then
					return nil
				end
				return M.originalNotify(config)
			end
		elseif not enabled and M.originalNotify then
			M.CoreModule.notify = M.originalNotify
			M.originalNotify = nil
		end
	end)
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
	if parent:IsA("Model") then
		local part = parent.PrimaryPart or parent:FindFirstChildWhichIsA("BasePart")
		if part then
			return part.Position
		end
	end
end
        function M.firePrompt(prompt)
	if not prompt then
		return
	end
	pcall(function()
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = math.max(prompt.MaxActivationDistance, 200)
	end)
	pcall(function()
		if type(fireproximityprompt) == "function" then
			fireproximityprompt(prompt)
		end
	end)
	pcall(function()
		prompt:InputHoldBegin()
		task.wait(0.05)
		prompt:InputHoldEnd()
	end)
end
        function M.teleportTo(pos)
	local character, _, root = M.GetCharacter(M.LocalPlayer)
	if not character or not root or not pos then
		return
	end
	local cf = CFrame.new(pos + Vector3.new(0, 3, 0))
	character:PivotTo(cf)
	pcall(function()
		if M.PlayerEvent then
			local id = ((character:GetAttribute("CharPivotToId") or 0) + 1) % 100
			character:SetAttribute("CharPivotToId", id)
			M.PlayerEvent:FireServer("charPivotTo", cf, character, id)
		end
	end)
end
        function M.startAutoMoneyLoop()
	task.spawn(function()
		while true do
			if M.State.autoMoney then
				local _, _, root = M.GetCharacter(M.LocalPlayer)
				if root then
					local bestPrompt, bestDist
					for _, obj in ipairs(M.Workspace:GetDescendants()) do
						if obj:IsA("ProximityPrompt") and (obj.Name == "CashDrop" or obj.Name == "GetItem") then
							local pos = M.getPromptPosition(obj)
							if pos then
								local dist = (root.Position - pos).Magnitude
								if not bestDist or dist < bestDist then
									bestDist = dist
									bestPrompt = obj
								end
							end
						end
					end
					if bestPrompt and bestDist and bestDist < 60 then
						if bestDist > 8 then
							M.teleportTo(M.getPromptPosition(bestPrompt))
							task.wait(0.3)
						end
						M.firePrompt(bestPrompt)
					end
				end
			end
			task.wait(0.3)
		end
	end)
end
M.startAutoMoneyLoop()
        M.MoneyConfig = {
	missionInterval = 2,
	priorityHighReward = false,
	taxiSafe = false,
	taxiDelayMode = "随机时间",
	taxiOrigin = nil,
}
        function M.getTeamJobs()
	if not getgc then
		return
	end
	for _, v in pairs(getgc(true)) do
		if type(v) == "table" and rawget(v, "teamJobs") then
			return v.teamJobs
		end
	end
end
        function M.hasActiveMission()
	if M.LocalPlayer:GetAttribute("Mission") then
		return true
	end
	local jobs = M.getTeamJobs()
	if jobs then
		for _, job in pairs(jobs) do
			if job.joined then
				return true
			end
		end
	end
	return false
end
        function M.getBestMission()
	local jobs = M.getTeamJobs()
	if not jobs then
		return
	end
	local bestId, bestScore = nil, - math.huge
	for id, job in pairs(jobs) do
		if not job.joined then
			if not M.MoneyConfig.priorityHighReward then
				return id
			end
			local score = (job.profitability or 1) * 1000000 + (job.reward or 0)
			if score > bestScore then
				bestScore = score
				bestId = id
			end
		end
	end
	return bestId
end
        function M.startMissionLoop()
	task.spawn(function()
		while true do
			if M.State.autoMission and M.PlayerFunc and not M.hasActiveMission() then
				local id = M.getBestMission()
				if id then
					pcall(function()
						M.PlayerFunc:InvokeServer("talkToMission", tostring(id) .. "join")
					end)
				end
			end
			task.wait(M.MoneyConfig.missionInterval)
		end
	end)
end
M.startMissionLoop()
        function M.getFarmerDropOff()
	local gameplay = M.ReplicatedStorage:FindFirstChild("Gameplay")
	local missions = gameplay and gameplay:FindFirstChild("Missions")
	local active = missions and missions:FindFirstChild("Active")
	if active then
		for _, mission in ipairs(active:GetChildren()) do
			if mission.Name:find("^Farmer") then
				for _, name in ipairs({
					"DropOff",
					"Target",
					"Goal"
				}) do
					local obj = mission:FindFirstChild(name)
					if obj and obj:IsA("BasePart") then
						return obj.Position
					end
					if obj and obj:IsA("ObjectValue") and obj.Value and obj.Value:IsA("BasePart") then
						return obj.Value.Position
					end
				end
			end
		end
	end
end
        function M.startFarmerLoop()
	task.spawn(function()
		while true do
			if M.State.farmer then
				local drop = M.getFarmerDropOff()
				if drop then
					M.teleportTo(drop)
					task.wait(0.4)
				end
				local _, _, root = M.GetCharacter(M.LocalPlayer)
				if root then
					local best, bestDist
					for _, obj in ipairs(M.Workspace:GetDescendants()) do
						if obj:IsA("ProximityPrompt") and obj.ActionText == "Pick Up" then
							local pos = M.getPromptPosition(obj)
							if pos then
								local dist = (root.Position - pos).Magnitude
								if not bestDist or dist < bestDist then
									bestDist, best = dist, obj
								end
							end
						end
					end
					if best then
						M.firePrompt(best)
					end
				end
			end
			task.wait(0.3)
		end
	end)
end
M.startFarmerLoop()
        function M.startTaxiLoop()
	task.spawn(function()
		local lastTargetPos
		while true do
			if M.State.taxi then
				local clientContent = M.Workspace:FindFirstChild("Gameplay")
				clientContent = clientContent and clientContent:FindFirstChild("Entities")
				clientContent = clientContent and clientContent:FindFirstChild("ClientContent")
				if clientContent and clientContent:IsA("Model") then
					local targetPart = clientContent.PrimaryPart or clientContent:FindFirstChildWhichIsA("BasePart")
					local _, _, root = M.GetCharacter(M.LocalPlayer)
					if targetPart and root then
						local currentPos = targetPart.Position
						local changed = lastTargetPos == nil or (currentPos - lastTargetPos).Magnitude > 5
						if changed then
							lastTargetPos = currentPos
							if M.MoneyConfig.taxiSafe and M.MoneyConfig.taxiOrigin then
								root.CFrame = CFrame.new(M.MoneyConfig.taxiOrigin)
								local distance = (M.MoneyConfig.taxiOrigin - currentPos).Magnitude
								local waitTime
								if M.MoneyConfig.taxiDelayMode == "距离测算" then
									local d = math.clamp(distance, 2000, 6000)
									waitTime = math.clamp(15 + (d - 2000) / 4000 * 30 + (math.random() * 2 - 1), 15, 45)
								else
									waitTime = distance > 2000 and math.random(15, 45) or 15
								end
								task.wait(waitTime)
							end
							root.CFrame = CFrame.new(currentPos)
						end
					end
				end
			end
			task.wait(0.5)
		end
	end)
end
M.startTaxiLoop()
        function M.getBusArea()
	local gameplay = M.Workspace:FindFirstChild("Gameplay")
	local entities = gameplay and gameplay:FindFirstChild("Entities")
	local clientContent = entities and entities:FindFirstChild("ClientContent")
	local child = clientContent and clientContent:GetChildren()[1]
	return child and child:FindFirstChild("Area")
end
        function M.startBusLoop()
	task.spawn(function()
		while true do
			if M.State.bus then
				local area = M.getBusArea()
				local _, hum, root = M.GetCharacter(M.LocalPlayer)
				if area and hum and root then
					local seat = hum.SeatPart
					if seat then
						local newCF = ((area.CFrame * CFrame.new(17.5, 3, 6.5)) * CFrame.Angles(0, math.rad(270), 0)) * root.CFrame:ToObjectSpace(seat.CFrame)
						seat.CFrame = newCF
						seat.AssemblyLinearVelocity = Vector3.zero
						seat.AssemblyAngularVelocity = Vector3.zero
						task.wait(0.1)
						hum.Sit = false
					else
						root.CFrame = (area.CFrame * CFrame.new(17.5, 3, 6.5)) * CFrame.Angles(0, math.rad(270), 0)
					end
					task.wait(5)
				end
			end
			task.wait(1)
		end
	end)
end
M.startBusLoop()
        M.autoHackOriginal = {}
        function M.setAutoHack(enabled)
	M.State.autoHack = enabled
	pcall(function()
		local framework = M.LocalPlayer.PlayerScripts:FindFirstChild("Framework")
		local char = framework and require(framework:FindFirstChild("Character"))
		local rules = require(M.ReplicatedStorage.Modules.GameRules)
		if rules then
			rules.disableHacking = enabled
			rules.disableMinigames = enabled
		end
		if char then
			if not M.autoHackOriginal.hackingMinigame then
				M.autoHackOriginal.hackingMinigame = char.hackingMinigame
			end
			if not M.autoHackOriginal.startMinigame then
				M.autoHackOriginal.startMinigame = char.startMinigame
			end
			if enabled then
				char.hackingMinigame = function()
					return true
				end
				char.startMinigame = function()
					return true
				end
			else
				if M.autoHackOriginal.hackingMinigame then
					char.hackingMinigame = M.autoHackOriginal.hackingMinigame
				end
				if M.autoHackOriginal.startMinigame then
					char.startMinigame = M.autoHackOriginal.startMinigame
				end
			end
		end
	end)
end
        function M.startGolfLoop()
	task.spawn(function()
		local function findPath(parts)
			local obj = M.Workspace
			for _, name in ipairs(parts) do
				obj = obj and obj:FindFirstChild(name)
				if not obj then
					return
				end
			end
			return obj
		end
		while true do
			if M.State.golf and M.PlayerFunc then
				pcall(function()
					M.PlayerFunc:InvokeServer("miniGolf", "createLobby")
					task.wait(0.1)
					M.PlayerFunc:InvokeServer("miniGolf", "setLobbyBid", {
						bid = 500
					})
					task.wait(0.1)
					M.PlayerFunc:InvokeServer("miniGolf", "setLobbyReady")
					task.wait(4)
					M.PlayerFunc:InvokeServer("miniGolf", "shot")
					task.wait(0.5)
					local ball = findPath({
						"Gameplay",
						"Entities",
						"Content",
						M.LocalPlayer.Name
					})
					local target = findPath({
						"Gameplay",
						"Entities",
						"Content",
						"_Flag",
						"FlagPole",
						"Part"
					})
					if ball and target and ball:IsA("BasePart") then
						ball.Position = target.Position
					end
				end)
			end
			task.wait(M.State.golf and 5 or 1)
		end
	end)
end
M.startGolfLoop()
        M.CombatConfig = {
	auraEnabled = false,
	auraRange = 50,
	auraDamage = 5,
	auraInterval = 0.05,
	auraOnlyPolice = false,
	auraOnlyCivilian = false,
	auraCombatCheck = false,
	bulletEnabled = false,
	bulletFov = 360,
	bulletDistance = 300,
	bulletPart = "Head",
	bulletShowFov = true,
	bulletColor = "红色",
	bulletCombatCheck = false,
	bulletOnlyPolice = false,
	bulletOnlyCivilian = false,
}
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
        M.auraLast = 0
M.RunService.Heartbeat:Connect(function()
	if not M.CombatConfig.auraEnabled or not M.PlayerEvent then
		return
	end
	local now = tick()
	if now - M.auraLast < M.CombatConfig.auraInterval then
		return
	end
	local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
	if not myRoot then
		return
	end
	local nearest, nearestDist
	for _, player in ipairs(M.Players:GetPlayers()) do
		if M.targetAllowed(player, M.CombatConfig.auraOnlyPolice, M.CombatConfig.auraOnlyCivilian) and M.IsAlive(player) and M.inCombat(player, M.CombatConfig.auraCombatCheck) then
			local _, _, root = M.GetCharacter(player)
			if root then
				local dist = (root.Position - myRoot.Position).Magnitude
				if dist <= M.CombatConfig.auraRange and (not nearestDist or dist < nearestDist) then
					nearestDist = dist
					nearest = player
				end
			end
		end
	end
	if nearest then
		local _, _, root = M.GetCharacter(nearest)
		local myPos = myRoot.Position
		pcall(function()
			M.PlayerEvent:FireServer("damage", {
				bodyParts = {
					{
						"Head",
						1
					}
				},
				shotCode = {
					myPos,
					(root.Position - myPos).Unit
				},
				pos = root.Position,
				target = nearest,
				damageFactor = M.CombatConfig.auraDamage,
				bulletProofTool = false,
			})
		end)
		M.auraLast = now
	end
end)
        M.BulletFOV = M.DrawingSafe.new("Circle")
M.BulletFOV.Filled = false
M.BulletFOV.NumSides = 64
M.BulletFOV.Visible = false
        function M.getBulletTarget()
	local camera = M.Workspace.CurrentCamera
	if not camera then
		return
	end
	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local bestPos, bestFov = nil, M.CombatConfig.bulletFov
	for _, player in ipairs(M.Players:GetPlayers()) do
		if M.targetAllowed(player, M.CombatConfig.bulletOnlyPolice, M.CombatConfig.bulletOnlyCivilian) and M.IsAlive(player) and M.inCombat(player, M.CombatConfig.bulletCombatCheck) then
			local char = player.Character
			local part = char and (char:FindFirstChild(M.CombatConfig.bulletPart) or char:FindFirstChild("HumanoidRootPart"))
			if part then
				local dist = (part.Position - camera.CFrame.Position).Magnitude
				if dist <= M.CombatConfig.bulletDistance then
					local screen, onScreen = camera:WorldToScreenPoint(part.Position)
					if onScreen and screen.Z > 0 then
						local fov = (Vector2.new(screen.X, screen.Y) - center).Magnitude
						if fov < bestFov then
							bestFov = fov
							bestPos = part.Position
						end
					end
				end
			end
		end
	end
	return bestPos
end
pcall(function()
	local oldRaycast = M.Workspace.Raycast
	hookfunction(M.Workspace.Raycast, function(self, origin, direction, params)
		if M.CombatConfig.bulletEnabled and origin and direction then
			local _, _, root = M.GetCharacter(M.LocalPlayer)
			if root and (origin - root.Position).Magnitude < 15 then
				local target = M.getBulletTarget()
				if target then
					direction = (target - origin).Unit * direction.Magnitude
				end
			end
		end
		return oldRaycast(self, origin, direction, params)
	end)
end)
M.RunService.RenderStepped:Connect(function()
	local camera = M.Workspace.CurrentCamera
	if not camera then
		return
	end
	M.BulletFOV.Position = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	M.BulletFOV.Radius = M.CombatConfig.bulletFov
	M.BulletFOV.Thickness = 2
	M.BulletFOV.Color = M.GetColor(M.CombatConfig.bulletColor)
	M.BulletFOV.Visible = M.CombatConfig.bulletEnabled and M.CombatConfig.bulletShowFov
end)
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
}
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
        function M.aimTargetPart(char)
	for _, name in ipairs(M.PartMap[M.AimConfig.targetPart] or {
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
        function M.getBestAimTarget()
	local camera = M.Workspace.CurrentCamera
	if not camera then
		return
	end
	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local best, bestValue
	for _, player in ipairs(M.Players:GetPlayers()) do
		if player ~= M.LocalPlayer and M.IsAlive(player) and M.targetAllowed(player, M.AimConfig.onlyPolice, M.AimConfig.onlyCivilian) and M.inCombat(player, M.AimConfig.combatCheck) then
			if M.AimConfig.teamCheck and M.LocalPlayer.Team and player.Team == M.LocalPlayer.Team then
				continue
			end
			if M.AimConfig.friendCheck then
				local ok, friend = pcall(function()
					return M.LocalPlayer:IsFriendsWith(player.UserId)
				end)
				if ok and friend then
					continue
				end
			end
			local char = player.Character
			local part = char and M.aimTargetPart(char)
			local _, hum, root = M.GetCharacter(player)
			if part and hum and root and M.aimVisible(part) then
					if M.AimConfig.maxDistance and (root.Position - part.Position).Magnitude > M.AimConfig.maxDistance then
						continue
					end
					if M.AimConfig.ignoreDead and hum.Health <= 0 then
						continue
					end
				local screen, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen then
					local fov = (Vector2.new(screen.X, screen.Y) - center).Magnitude
					if fov <= M.AimConfig.fov then
						local score
						if M.AimConfig.targetMode == "距离最近" then
							local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
							score = myRoot and (myRoot.Position - root.Position).Magnitude or math.huge
						elseif M.AimConfig.targetMode == "血量最低" then
							score = hum.Health
						else
							score = fov
						end
						if not bestValue or score < bestValue then
							bestValue = score
							best = {
								player = player,
								part = part,
								screen = screen
							}
						end
					end
				end
			end
		end
	end
	return best
end
M.RunService.RenderStepped:Connect(function(dt)
	local camera = M.Workspace.CurrentCamera
	if not camera then
		return
	end
	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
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
	if M.AimConfig.enabled then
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
				targetPos = targetPos + target.part.AssemblyLinearVelocity * dt * 1.5
			end
			local targetCF = CFrame.new(camera.CFrame.Position, targetPos)
			camera.CFrame = M.AimConfig.smoothness >= 1 and targetCF or camera.CFrame:Lerp(targetCF, M.AimConfig.smoothness)
		end
	end
end)
        M.RageConfig = {
	enabled = false,
	range = 150,
	interval = 0.05,
	bodyPart = "Head",
	jobCheck = false,
	wallCheck = false,
	aliveCheck = false,
	combatCheck = false,
	policeLock = false,
	civilianLock = false,
	beam = false,
}
        M.RageBodyParts = {
	["头部"] = "Head",
	["躯干"] = "Torso",
	["左臂"] = "LeftArm",
	["右臂"] = "RightArm",
	["左腿"] = "LeftLeg",
	["右腿"] = "RightLeg"
}
        function M.createBeam(startPos, endPos)
	local p1 = Instance.new("Part")
	local p2 = Instance.new("Part")
	for _, p in ipairs({
		p1,
		p2
	}) do
		p.Anchored = true;
		p.CanCollide = false;
		p.Transparency = 1;
		p.Size = Vector3.new(0.1, 0.1, 0.1);
		p.Parent = M.Workspace
	end
	p1.Position = startPos;
	p2.Position = endPos
	local a1 = Instance.new("Attachment", p1)
	local a2 = Instance.new("Attachment", p2)
	local beam = Instance.new("Beam", p1)
	beam.Attachment0 = a1;
	beam.Attachment1 = a2;
	beam.Width0 = 0.15;
	beam.Width1 = 0.15
	beam.Color = ColorSequence.new(Color3.fromRGB(180, 200, 255))
	task.delay(0.8, function()
		pcall(function()
			p1:Destroy();
			p2:Destroy()
		end)
	end)
end
task.spawn(function()
	while true do
		if M.RageConfig.enabled and M.PlayerEvent then
			local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
			if myRoot then
				M.EquipWeapon()
				local myPos = myRoot.Position
				local myJob = M.GetPlayerJob(M.LocalPlayer)
				for _, player in ipairs(M.Players:GetPlayers()) do
					if player ~= M.LocalPlayer and M.targetAllowed(player, M.RageConfig.policeLock, M.RageConfig.civilianLock) and M.inCombat(player, M.RageConfig.combatCheck) then
						local char, hum, root = M.GetCharacter(player)
						if char and hum and root and hum.Health > 0 then
							if M.RageConfig.jobCheck and M.GetPlayerJob(player) == myJob then
								continue
							end
							if (root.Position - myPos).Magnitude <= M.RageConfig.range then
								if M.RageConfig.wallCheck then
									local params = RaycastParams.new()
									params.FilterDescendantsInstances = {
										M.LocalPlayer.Character,
										M.Workspace.CurrentCamera
									}
									params.FilterType = Enum.RaycastFilterType.Exclude
									local hit = M.Workspace:Raycast(M.Workspace.CurrentCamera.CFrame.Position, root.Position - M.Workspace.CurrentCamera.CFrame.Position, params)
									if hit and not hit.Instance:IsDescendantOf(char) then
										continue
									end
								end
								pcall(function()
									M.PlayerEvent:FireServer("damage", {
										bodyParts = {
											{
												M.RageConfig.bodyPart,
												1
											}
										},
										shotCode = {
											myPos,
											(root.Position - myPos).Unit
										},
										pos = root.Position,
										target = player,
										damageFactor = 1.5,
										bulletProofTool = false,
									})
									if M.RageConfig.beam then
										M.createBeam(myPos, root.Position)
									end
								end)
							end
						end
					end
				end
			end
		end
		task.wait(M.RageConfig.interval)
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
	-- 记录并放大"所有"肢体：只放大 HumanoidRootPart 对绝大多数游戏无效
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
				p.CanCollide = false          -- 不改碰撞，避免把人卡住
				p.CanTouch = true             -- Touched 事件才吃得到
				p.CanQuery = true             -- 射线检测才吃得到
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
	-- 命中框关着的时候整段跳过：原先每帧对每个玩家做 FindFirstChild/Destroy，是掉帧大户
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
	tracer = false,
	tracerOrigin = "屏幕底部",
	tracerVertical = 0, -- 负数向上，正数向下
	maxDistance = 0,   -- 0 = 全图无限制
	showFugitive = true,
	selectedTeams = {},
	box = true,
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
        function M.isFugitive(player)
	return player.Team and player.Team.Name == "Civilian" and (player:GetAttribute("CombatMode") or player:GetAttribute("Pursuit"))
end
        function M.espAllowed(player)
	if not (M.ESP.enabled and player ~= M.LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then return false end
	-- 扩展包：白名单内玩家不绘制（名字或显示名命中即跳过）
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
	if M.ESP.onlyAlive then
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
	end
	if M.ESP.onlyEnemies and player.Team and M.LocalPlayer.Team and player.Team == M.LocalPlayer.Team then
		return false
	end
	if M.ESP.visibleOnly then
		local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
		local targetRoot = player.Character:FindFirstChild("HumanoidRootPart")
		local camera = M.Workspace.CurrentCamera
		if myRoot and targetRoot and camera then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { M.LocalPlayer.Character }
			params.IgnoreWater = true
			local hit = M.Workspace:Raycast(camera.CFrame.Position, targetRoot.Position - camera.CFrame.Position, params)
			if hit and not hit.Instance:IsDescendantOf(player.Character) then
				return false
			end
		end
	end
	local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	local limit = tonumber(M.ESP.maxDistance) or 0
	if limit > 0 and myRoot and root and (myRoot.Position - root.Position).Magnitude > limit then return false end
	return true
end
        function M.removeESP(player)
	local t = M.ESP.trackers[player]
	if not t then return end
	if t.connections then for _, c in ipairs(t.connections) do pcall(function() c:Disconnect() end) end end
	if t.bill then pcall(function() t.bill:Destroy() end) end
	if t.highlight then pcall(function() t.highlight:Destroy() end) end
	if t.box then pcall(function() t.box:Destroy() end) end
	if t.tracer then pcall(function() t.tracer:Remove() end) end
	M.ESP.trackers[player] = nil
end
        function M.createESP(player)
	M.removeESP(player)
	if not M.espAllowed(player) then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local playerGui = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.LocalPlayer:WaitForChild("PlayerGui", 5)
	if not playerGui then return end

	-- 使用 Roblox 原生 Highlight + BillboardGui，避免旧 Drawing/GuiParent 在部分执行环境中不显示。
	-- 真·人物轮廓：Highlight 沿角色所有部件描边（不是方块碰撞箱）
	local esColor = Color3.fromRGB(255, 70, 70)   -- 敌人默认红
	pcall(function()
		if M.Ext and M.Ext.isFriend and M.Ext.isFriend(player) then
			esColor = Color3.fromRGB(120, 240, 140)   -- 好友默认绿
		end
	end)
	local highlight = Instance.new("Highlight")
	highlight.Name = M.AC.RandomName()
	highlight.Adornee = char
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.FillColor = esColor
	highlight.OutlineColor = esColor
	highlight.OutlineTransparency = M.ESP.outline and 0 or 1
	highlight.FillTransparency = M.ESP.fill and 0.55 or 1
	highlight.Parent = char

	local bill = Instance.new("BillboardGui")
	bill.Name = M.AC.RandomName()
	bill.AlwaysOnTop = true
	bill.MaxDistance = 0   -- 0 = 全图可见
	bill.Size = UDim2.fromOffset(150, 34)
	bill.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
	bill.Adornee = root
	bill.Parent = playerGui

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 16)
	name.Font = Enum.Font.GothamSemibold
	name.TextSize = 11
	name.TextColor3 = Color3.fromRGB(255, 255, 255)
	name.TextStrokeTransparency = 0.15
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

	local box = nil   -- 只用 2D 细线方框

	-- 2D 细边框（截图那种，随距离自动缩放）
	local boxGui, boxFrame
	pcall(function()
		boxGui = Instance.new("BillboardGui")
		boxGui.Name = "AioveEspBox"
		boxGui.AlwaysOnTop = true
		boxGui.MaxDistance = 0
		boxGui.Adornee = root
		boxGui.Size = UDim2.fromOffset(60, 110)
		boxGui.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
		boxGui.Parent = playerGui
		boxFrame = Instance.new("Frame")
		boxFrame.Name = "AioveBoxRoot"
		boxFrame.Size = UDim2.fromScale(1, 1)
		boxFrame.BackgroundTransparency = 1
		boxFrame.BorderSizePixel = 0
		boxFrame.Parent = boxGui
		-- 四条边用细长 Frame 拼，透明背景也能显示
		local function edge(nm, size, pos)
			local e = Instance.new("Frame")
			e.Name = nm
			e.Size = size
			e.Position = pos
			e.BackgroundColor3 = esColor
			e.BackgroundTransparency = 0
			e.BorderSizePixel = 0
			e.Parent = boxFrame
		end
		edge("Top",    UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 0, 0))
		edge("Bottom", UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 1, -1))
		edge("Left",   UDim2.new(0, 1, 1, 0), UDim2.new(0, 0, 0, 0))
		edge("Right",  UDim2.new(0, 1, 1, 0), UDim2.new(1, -1, 0, 0))
	end)

	local connections = {}
	local tracerLine
	pcall(function()
		tracerLine = M.DrawingSafe.new("Line")
		tracerLine.Thickness = 2
		tracerLine.Transparency = 0.8
		tracerLine.Visible = false
	end)
	table.insert(connections, player.CharacterAdded:Connect(function()
		if M.ESP.enabled then
			task.wait(0.15)
			M.createESP(player)
		end
	end))
	M.ESP.trackers[player] = {bill=bill, highlight=highlight, box=box, nameLabel=name, infoLabel=info, tracer=tracerLine, connections=connections, boxGui=boxGui, boxFrame=boxFrame}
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
M.Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		if M.ESP.enabled then task.wait(0.15); M.createESP(player) end
	end)
end)
M.Players.PlayerRemoving:Connect(M.removeESP)
        M.espAccumulator = 0
M.RunService.Heartbeat:Connect(function(dt)
	if not M.ESP.enabled then return end
	M.espAccumulator += dt
	local espInterval = (M.settings and M.settings.perfMode) and 0.6 or 0.35
	if M.espAccumulator < espInterval then return end
	M.espAccumulator = 0
	-- 定时自检：补上漏掉的新玩家（新加入/重生时可能没建上）
	M.__espSweep = (M.__espSweep or 0) + 1
	if M.__espSweep >= 4 then
		M.__espSweep = 0
		pcall(function()
			for _, pl in ipairs(M.Players:GetPlayers()) do
				if pl ~= M.LocalPlayer and M.espAllowed(pl) and not M.ESP.trackers[pl] then
					M.createESP(pl)
				end
			end
		end)
	end
	for player, t in pairs(M.ESP.trackers) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then
			if t.bill then t.bill.Enabled = false end
			if t.highlight then t.highlight.Enabled = false end
			if t.box then t.box.Visible = false end
		else
			local fug = M.ESP.showFugitive and M.isFugitive(player)
			local team = player.Team and player.Team.Name
			local isFriend = false
			pcall(function() isFriend = M.Ext and M.Ext.isFriend and M.Ext.isFriend(player) or false end)
			local color
			if isFriend then
				color = Color3.fromRGB(120, 240, 140)        -- 好友：绿
			else
				color = Color3.fromRGB(255, 70, 70)          -- 敌人：红
			end
			local teamName = fug and "逃犯" or M.TeamNames[team] or (team or "未知")
			local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
			local distance = myRoot and math.floor((myRoot.Position - root.Position).Magnitude) or 0
			if t.bill then
				t.bill.Enabled = M.ESP.name or M.ESP.distance or M.ESP.health
				local n = t.nameLabel
				local inf = t.infoLabel
				if n then n.Text = player.DisplayName; n.TextColor3=color; n.Visible=M.ESP.name end
				if inf then
					local parts={}
					if M.ESP.distance then parts[#parts+1]=distance.."m" end
					if M.ESP.health then parts[#parts+1]=math.floor(hum.Health).." HP" end
					inf.Text=table.concat(parts,"  "); inf.TextColor3=color; inf.Visible=(#parts>0)
				end
			end
			if t.highlight then
				t.highlight.FillColor = color
				t.highlight.OutlineColor = color
				t.highlight.OutlineTransparency = M.ESP.outline and 0 or 1
				t.highlight.FillTransparency = M.ESP.fill and 0.55 or 1
				t.highlight.Enabled = M.ESP.highlight
			end
			if t.box then t.box.Color3 = color; t.box.Visible = false end
			if t.boxGui then
				t.boxGui.Enabled = M.ESP.box and (M.ESP.highlight ~= false)
				if t.boxFrame then
					for _, e in ipairs(t.boxFrame:GetChildren()) do
						if e:IsA("Frame") then e.BackgroundColor3 = color end
					end
					local d = math.max(distance, 5)
					local h = math.clamp(620 / d, 48, 170)
					t.boxGui.Size = UDim2.fromOffset(h * 0.42, h)
				end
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
	end
	M.refreshESP()
end)
        M.PoliceConfig = {
	range = 200,
	delay = 0.5,
	combatCheck = false,
	teleport = false
}
        M.autoCuffThread = nil
        function M.startAutoCuff()
	if M.autoCuffThread then
		return
	end
	M.autoCuffThread = task.spawn(function()
		while M.State.autoCuff do
			local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
			if myRoot and M.PlayerFunc then
				for _, player in ipairs(M.Players:GetPlayers()) do
					if player ~= M.LocalPlayer and M.IsAlive(player) and M.inCombat(player, M.PoliceConfig.combatCheck) then
						local _, _, root = M.GetCharacter(player)
						if root and (root.Position - myRoot.Position).Magnitude <= M.PoliceConfig.range then
							pcall(function()
								M.PlayerFunc:InvokeServer("handcuff", player, false)
							end)
						end
					end
				end
				if M.PoliceConfig.teleport then
					local nearest, nearestDist
					for _, player in ipairs(M.Players:GetPlayers()) do
						if player ~= M.LocalPlayer and player.Team and player.Team.Name == "Civilian" and (player:GetAttribute("WantedLevel") or 0) > 0 then
							local _, _, root = M.GetCharacter(player)
							if root then
								local d = (root.Position - myRoot.Position).Magnitude
								if d <= M.PoliceConfig.range and (not nearestDist or d < nearestDist) then
									nearest, nearestDist = player, d
								end
							end
						end
					end
					if nearest then
						local _, _, targetRoot = M.GetCharacter(nearest)
						if targetRoot then
							myRoot.CFrame = CFrame.new(targetRoot.Position - targetRoot.CFrame.LookVector * 3)
						end
					end
				end
			end
			task.wait(M.PoliceConfig.delay)
		end
		M.autoCuffThread = nil
	end)
end


-- ============================================================
-- 玩家功能
-- ============================================================
        M.PlayerConfig = {
	walkEnabled = false,
	walkSpeed = 200,
	jumpEnabled = false,
	jumpPower = 50,
	jumpMultiplier = 1,
	infiniteJump = false,
	flyEnabled = false,
	flySpeed = 30,
	flyVersion = "飞行 V1",
	flyByCamera = false,
	flySmooth = false,     -- 低速平滑飞行：每帧限位移，降低被拉回概率   -- 自定义控制模块的游戏里，按镜头方向飞
	flyMode = "物理",
	flyAntiEnabled = false,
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
-- ============================================================
-- 兼容层 4/5：PlayerModule 控制模块
-- 原写法 WaitForChild 无超时，在部分地图/执行器里 PlayerScripts 为空，
-- 会永久挂起导致整个脚本卡在启动阶段（界面永远不出现）。
-- ============================================================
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

-- 兜底摇杆：PlayerControls 不可用时，用 Humanoid.MoveDirection 投影到镜头坐标系，
-- 保持和 GetMoveVector 一致的方向约定（X=右、-Z=前）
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
		-- 先让 Humanoid 进入跳跃状态（服务器认可），再补一点位移
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
		local height = M.PlayerConfig.jumpPower * M.PlayerConfig.jumpMultiplier * 0.1
		root.CFrame = root.CFrame + Vector3.new(0, height, 0)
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
	-- 先关闭飞行状态，再清理物理控制，避免结束飞行后 Humanoid 仍保持僵直。
	M.PlayerConfig.flyEnabled = false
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

-- V1：保留悬浮控制面板；摇杆负责前后左右，上/下由面板按钮控制。
        function M.startFlightV1()
	M.clearWarpFly()
	M.clearPhysicalFly()
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then return end

	M.PlayerConfig.flyEnabled = true
	-- 不开 PlatformStand：那会让角色软成一坨躺在地上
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

		local velocity = horizontal * M.Guard.SpeedCap(M.PlayerConfig.flySpeed)
		velocity += Vector3.new(0, M.playerQuickPanelVertical * M.PlayerConfig.flySpeed, 0)
		M.PlayerRuntime.bodyVelocity.Velocity = velocity

		local look = cam.CFrame.LookVector
		local flatLook = Vector3.new(look.X,0,look.Z)
		if flatLook.Magnitude > 0.05 and M.PlayerRuntime.bodyGyro then
			M.PlayerRuntime.bodyGyro.CFrame = CFrame.lookAt(currentRoot.Position, currentRoot.Position + flatLook.Unit, Vector3.yAxis)
		end
	end)
	M.updatePlayerQuick()
end

-- V2：不使用控制面板，直接使用手机摇杆；镜头俯仰决定上升/下降。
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

		-- V2：直接读取手机摇杆输入，并把摄像机俯仰纳入前后方向。
		-- 这样前推摇杆 + 抬头就是上升，前推摇杆 + 低头就是下降。
		local move = M.getMoveVector()
		local direction = Vector3.zero
		if move.Magnitude > 0.01 then
			local look = cam.CFrame.LookVector
			local right = cam.CFrame.RightVector
			direction = right * move.X + look * (-move.Z)
			if direction.Magnitude > 1 then direction = direction.Unit end
		else
			-- PlayerModule 尚未就绪时使用 Humanoid.MoveDirection 作为回退。
			local worldMove = currentHum.MoveDirection
			if worldMove.Magnitude > 0.01 then
				direction = worldMove.Unit
			end
		end

		if direction.Magnitude > 0.01 then
			direction = direction.Unit
			local delta = direction * M.Guard.SpeedCap(M.PlayerConfig.flySpeed) * dt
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

-- ============================================================
-- 兼容层 5/5：角色未加载时的重试（部分地图出生慢，直接开功能会静默失效）
-- ============================================================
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

-- ============================================================
-- 飞行（防回拉）
-- 回拉的三个来源与对策：
--   1. 服务器收回 NetworkOwnership 后覆盖 CFrame  -> 每帧 SetNetworkOwner(LocalPlayer)
--   2. 服务端位置校验判飞 -> 强制传送回原地       -> 检测位置跳变，按原轨迹写回
--   3. 物理/人形状态机把速度清零导致下坠          -> 每帧清速度并锁 Physics 状态
-- ============================================================
        M.AntiFly = {
	active = false,
	conn = nil,          -- Stepped：物理步进前写位
	connPost = nil,      -- Heartbeat：物理计算后补写，压掉本帧被拉回
	expected = nil,      -- 本帧期望位置
	repull = 0,          -- 累计被回拉次数（调试用）
}
        M.ANTIFLY_REPULL_THRESHOLD = 6   -- 偏差超过该值判定为被服务器拉回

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

-- ===== 统一飞行悬浮窗（V1 / V2 / V3 / 防回拉）=====
M.UniPanel = { shown = false, gui = nil, modeIndex = 1 }
M.UNI_MODES = { "飞行 V1", "飞行 V2", "飞行 V3（兼容）", "防回拉" }

function M.destroyUniPanel()
	if M.UniPanel.gui then
		pcall(function() M.UniPanel.gui:Destroy() end)
		M.UniPanel.gui = nil
	end
end

function M.uniIsRunning()
	return (M.PlayerConfig and M.PlayerConfig.flyEnabled) or (M.AntiFly and M.AntiFly.active)
end

function M.uniStart()
	local mode = M.UNI_MODES[M.UniPanel.modeIndex]
	if mode == "防回拉" then
		pcall(M.startAntiFly)
	else
		M.PlayerConfig.flyVersion = mode
		if M.stopAntiFly then pcall(M.stopAntiFly) end
		pcall(M.startPlayerFly)
	end
end

function M.uniStop()
	M.PlayerConfig.flyEnabled = false
	if M.stopAntiFly then pcall(M.stopAntiFly) end
	if M.stopPlayerFly then pcall(M.stopPlayerFly) end
end

function M.createUniPanel()
	M.destroyUniPanel()
	if not M.UniPanel.shown then return end
	local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
	if not parent then return end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AioveUniPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 996
	gui.Parent = parent
	M.UniPanel.gui = gui

	-- 尺寸：加了上升/下降两行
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
	head.Text = "速度 " .. tostring(math.floor(M.PlayerConfig.flySpeed))
	head.Parent = frame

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
		return "防回拉"
	end

	local modeBtn
	modeBtn = btn("模式：" .. shortMode(), 28, function()
		M.UniPanel.modeIndex = (M.UniPanel.modeIndex % #M.UNI_MODES) + 1
		modeBtn.Text = "模式：" .. shortMode()
	end)

	local runBtn
	runBtn = btn("开始", 28, function()
		if M.uniIsRunning() then M.uniStop() else M.uniStart() end
	end)

	-- 上升 / 下降 并排，高度只占一行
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
		M.PlayerConfig.flySpeed = math.clamp(M.PlayerConfig.flySpeed - 50, 10, 10000)
	end)

	btn("加速 +50", 26, function()
		M.PlayerConfig.flySpeed = math.clamp(M.PlayerConfig.flySpeed + 50, 10, 10000)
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
		if n then M.PlayerConfig.flySpeed = math.clamp(n, 10, 10000) end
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
				head.Text = shortMode() .. " · 速度 " .. tostring(math.floor(M.PlayerConfig.flySpeed))
			end)
		end
	end)
end

-- ===== 防回拉飞行 · 悬浮窗 =====
M.AntiFlyPanel = { gui = nil, shown = false, vertical = 0 }
M.AntiFly.vertical = 0

function M.destroyAntiFlyPanel()
	if M.AntiFlyPanel.gui then
		pcall(function() M.AntiFlyPanel.gui:Destroy() end)
		M.AntiFlyPanel.gui = nil
	end
end

function M.createAntiFlyPanel()
	M.destroyAntiFlyPanel()
	if not M.AntiFlyPanel.shown then return end
	local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui") or M.UI_PARENT
	if not parent then return end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AioveAntiFlyPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 997
	gui.Parent = parent
	M.AntiFlyPanel.gui = gui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(96, 230)
	frame.Position = UDim2.new(0, 20, 0.45, -115)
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

	-- 开始 / 停止飞行（一个按钮来回切）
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

	-- 加减速度（每按一次 ±50）
	local speedLabel
	local function refreshSpeed()
		if speedLabel then
			speedLabel.Text = "速度 " .. tostring(math.floor(M.PlayerConfig.flySpeed))
		end
	end
	makeBtn("减速 -50", 60, function()
		M.PlayerConfig.flySpeed = math.clamp(M.PlayerConfig.flySpeed - 50, 10, 10000)
		refreshSpeed()
	end)
	makeBtn("加速 +50", 94, function()
		M.PlayerConfig.flySpeed = math.clamp(M.PlayerConfig.flySpeed + 50, 10, 10000)
		refreshSpeed()
	end)

	speedLabel = Instance.new("TextLabel")
	speedLabel.Size = UDim2.new(1, -12, 0, 20)
	speedLabel.Position = UDim2.fromOffset(6, 128)
	speedLabel.BackgroundTransparency = 1
	speedLabel.Font = Enum.Font.GothamBold
	speedLabel.TextSize = 11
	speedLabel.TextColor3 = Color3.fromRGB(120, 255, 160)
	speedLabel.Text = "速度 " .. tostring(math.floor(M.PlayerConfig.flySpeed))
	speedLabel.Parent = frame

	-- 直接输入速度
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
			M.PlayerConfig.flySpeed = math.clamp(n, 10, 10000)
			refreshSpeed()
		end
		input.Text = ""
	end)

	makeBtn("关闭", 184, function()
		M.AntiFlyPanel.shown = false
		M.destroyAntiFlyPanel()
		M.stopAntiFly()
	end)

	refreshFlyBtn()
end
        function M.antiFlyMove(_, dt)
	if not M.AntiFly.active then return end
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum or hum.Health <= 0 then return end

	-- 1) 抢占网络所有权（回拉的主因）
	pcall(function() root:SetNetworkOwner(M.LocalPlayer) end)
	pcall(function() root:CanSetNetworkOwnership() end)

	-- 2) 摇杆 + 镜头方向（镜头俯仰直接参与，抬头即上升）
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

	-- 悬浮窗给的垂直方向优先
	if M.AntiFly.vertical and M.AntiFly.vertical ~= 0 then
		dir = dir + Vector3.new(0, M.AntiFly.vertical, 0)
	end
	if M.PlayerConfig.flyByCamera and cam then
		dir = cam.CFrame.LookVector
	end
	local step = dir * M.Guard.SpeedCap(M.PlayerConfig.flySpeed) * dt
	-- 以「期望轨迹」为基准推进，而不是当前位置：这样重力/服务器拉回都不会累积成下坠
	local base = M.AntiFly.expected or root.Position
	local target = base + step

	-- 3) 回拉检测：与上一帧期望位置偏差过大，就按原轨迹续算，抵消被拉回
	if M.AntiFly.expected then
		local drift = (root.Position - M.AntiFly.expected).Magnitude
		if drift > M.ANTIFLY_REPULL_THRESHOLD then
			M.AntiFly.repull = M.AntiFly.repull + 1
		end
	end

	local rot = root.CFrame - root.CFrame.Position
	root.CFrame = CFrame.new(target) * rot
	M.AntiFly.expected = target

	-- 4) 清速度 + 锁状态，防人形状态机接管后下坠
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	hum.PlatformStand = false
	hum.Sit = false
	hum.AutoRotate = false
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
end

        function M.antiFlyPostPhysics()
	if not M.AntiFly.active then return end
	local _, hum, root = M.GetCharacter(M.LocalPlayer)
	if not root or not hum then return end
	-- 物理步进结束后如果仍被拉回，补写一次，使复制出去的位置就是期望位置
	if M.AntiFly.expected and (root.Position - M.AntiFly.expected).Magnitude > M.ANTIFLY_REPULL_THRESHOLD then
		root.CFrame = CFrame.new(M.AntiFly.expected) * (root.CFrame - root.CFrame.Position)
	end
	if root.AssemblyLinearVelocity.Magnitude > 1 then
		root.AssemblyLinearVelocity = Vector3.zero
	end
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

-- 飞行 V3（兼容）：不走 CFrame、不用 BodyMover、不 PlatformStand
-- 纯速度驱动，等于"一直给角色一个速度"，服务器看起来更像正常物理，兼容性最好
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
			dir = cam.CFrame.LookVector          -- 完全按镜头方向飞，不依赖摇杆
		else
			local move = M.getMoveVector()
			dir = cam.CFrame.RightVector * move.X + cam.CFrame.LookVector * (-move.Z)
			if dir.Magnitude > 1 then dir = dir.Unit end
		end

		local spd = M.Guard.SpeedCap(M.PlayerConfig.flySpeed)
		if M.PlayerConfig.flySmooth then
			-- 低速 + 每帧限位移：服务器看到的是连续小步移动，不是瞬移
			spd = math.min(spd, 120)
		end
		local target = dir * spd

		-- 只写速度，不写位置：这是和 V1/V2 最大的区别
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
		if panelStroke.Parent then panelStroke.Color=M.GetRainbowColor(5) end
	end)

	M.updatePlayerQuick()

	M.playerQuickButton.MouseButton1Click:Connect(function()
		if M.PlayerConfig.flyEnabled then M.stopPlayerFly() else M.startPlayerFly() end
		if M.playerFlyToggle and type(M.playerFlyToggle.SetState)=="function" then
			pcall(function() M.playerFlyToggle:SetState(M.PlayerConfig.flyEnabled) end)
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
	-- 仅在物理状态可能被游戏脚本改回时低频校正，不再每帧遍历整个角色。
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
		if stroke.Parent then stroke.Color=M.GetRainbowColor(5) end
	end)
	M.updateNoclipQuick()
	noclipQuickButton.MouseButton1Click:Connect(function()
		M.PlayerConfig.noclip=not M.PlayerConfig.noclip
		if M.PlayerConfig.noclip then M.startNoclip() else M.stopNoclip() end
		M.updateNoclipQuick()
		if noclipToggle and type(noclipToggle.SetState)=="function" then pcall(function() noclipToggle:SetState(M.PlayerConfig.noclip) end) end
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
}
        M.vehicleQuickGui = nil
        M.vehicleQuickButton = nil
        M.vehicleQuickShown = false
        M.vehicleQuickLocked = false
        M.vehicleQuickPos = UDim2.new(0, 10, 0.5, -25)
        M.vehicleQuickRainbow = nil

        function M.updateVehicleQuick()
	if M.vehicleQuickButton then
		M.vehicleQuickButton.Text = M.VehicleFly.active and (M.VehicleFly.version .. ": 开") or (M.VehicleFly.version .. ": 关")
		M.vehicleQuickButton.TextColor3 = M.VehicleFly.active and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 120, 120)
	end
end

        function M.getVehicleRoot()
	local _, hum, charRoot = M.GetCharacter(M.LocalPlayer)
	-- 优先使用当前座位所属车辆；不再把“必须坐进车位”作为启动条件。
	if hum and hum.SeatPart and hum.SeatPart:IsA("BasePart") then
		local seat = hum.SeatPart
		local model = seat:FindFirstAncestorOfClass("Model")
		if model then
			if model.PrimaryPart and model.PrimaryPart:IsA("BasePart") then return model.PrimaryPart end
			if seat.AssemblyRootPart then return seat.AssemblyRootPart end
		end
		return seat.AssemblyRootPart or seat
	end
	-- 未坐车时：自动寻找玩家附近最合理的车辆模型。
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
		-- 找不到车辆时退回角色根部，保证按钮不会因座位检测直接失效。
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
	M.VehicleFly.conn=M.RunService.Heartbeat:Connect(function()
		if not M.VehicleFly.active or not M.VehicleFly.bv or not M.VehicleFly.bg then return end
		local currentRoot=M.VehicleFly.root
		if not currentRoot or not currentRoot.Parent then M.stopVehicleFly(); return end
		local cam=M.Workspace.CurrentCamera
		if not cam then return end
		local velocity,rotation
		if M.VehicleFly.version=="飞车 V1" then velocity,rotation=M.vehicleFlyV1Step(currentRoot,cam)
		elseif M.VehicleFly.version=="飞车 V3" then velocity,rotation=M.vehicleFlyV3Step(currentRoot,cam)
		else velocity,rotation=M.vehicleFlyV2Step(currentRoot,cam) end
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
		M.vehicleQuickButton = nil
	end
end

        function M.createVehicleQuick()
	M.destroyVehicleQuick()
	if not M.vehicleQuickShown then return end
	M.vehicleQuickGui = Instance.new("ScreenGui")
	M.vehicleQuickGui.Name = "VehicleFlyQuickSwitch"
	M.vehicleQuickGui.ResetOnSpawn = false
	M.vehicleQuickGui.Parent = M.UI_PARENT or M.resolveGuiParent()

	M.vehicleQuickButton = Instance.new("TextButton")
	M.vehicleQuickButton.Size = UDim2.new(0, 92, 0, 36)
	M.vehicleQuickButton.Position = M.vehicleQuickPos
	M.vehicleQuickButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	M.vehicleQuickButton.BackgroundTransparency = 0.25
	M.vehicleQuickButton.BorderSizePixel = 0
	M.vehicleQuickButton.Font = Enum.Font.GothamSemibold
	M.vehicleQuickButton.TextSize = 12
	M.vehicleQuickButton.Parent = M.vehicleQuickGui
	M.vehicleQuickButton.Active = not M.vehicleQuickLocked
	M.enableSafeDrag(M.vehicleQuickButton)
	local c = Instance.new("UICorner", M.vehicleQuickButton)
	c.CornerRadius = UDim.new(0, 10)
	local stroke = Instance.new("UIStroke", M.vehicleQuickButton)
	stroke.Thickness = 1.5

	M.vehicleQuickRainbow = M.RunService.RenderStepped:Connect(function()
		if stroke.Parent then stroke.Color = M.GetRainbowColor(5) end
	end)
	M.updateVehicleQuick()

	M.vehicleQuickButton.MouseButton1Click:Connect(function()
		if M.VehicleFly.active then M.stopVehicleFly() else M.startVehicleFly() end
	end)
	M.vehicleQuickButton:GetPropertyChangedSignal("Position"):Connect(function()
		if not M.vehicleQuickLocked then M.vehicleQuickPos = M.vehicleQuickButton.Position end
	end)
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

-- ============================================================
-- 通用增强：角色读取 / 原地复活 / 快速交互范围
-- ============================================================
        M.FastInteractConfig = {
	enabled = false,
	distance = 25,
	instant = false,
	original = {},
	connection = nil,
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
		prompt.MaxActivationDistance = M.FastInteractConfig.distance
		if isPrompt and M.FastInteractConfig.instant then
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
        function M.setFastInteract(enabled, distance, instant)
	M.FastInteractConfig.enabled = enabled
	M.FastInteractConfig.distance = math.clamp(tonumber(distance) or 25, 5, 200)
	M.FastInteractConfig.instant = instant == true
	if not enabled then
		M.restorePromptSettings()
		if M.FastInteractConfig.connection then
			M.FastInteractConfig.connection:Disconnect()
			M.FastInteractConfig.connection = nil
		end
		if M.FastInteractConfig.shownConn then
			pcall(function() M.FastInteractConfig.shownConn:Disconnect() end)
			M.FastInteractConfig.shownConn = nil
		end
		return
	end
	for _, obj in ipairs(M.Workspace:GetDescendants()) do
		if obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
			M.applyPromptSettings(obj)
		end
	end
	if not M.FastInteractConfig.connection then
		M.FastInteractConfig.connection = M.Workspace.DescendantAdded:Connect(function(obj)
			if obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
				task.defer(function() M.applyPromptSettings(obj) end)
			end
		end)
	end

	-- 秒交互：提示一出现就立刻按下并松开，跳过长按
	if type(M.ProximityPromptService) == "table" or type(M.ProximityPromptService) == "userdata" then
		if not M.FastInteractConfig.shownConn then
			pcall(function()
				M.FastInteractConfig.shownConn = M.ProximityPromptService.PromptShown:Connect(function(prompt)
					if not (M.FastInteractConfig.enabled and M.FastInteractConfig.instant) then return end
					pcall(function() prompt:InputHoldBegin() end)
					task.defer(function()
						pcall(function() prompt:InputHoldEnd() end)
					end)
				end)
			end)
		end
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
			-- 服务器往往在复活后 1~2 秒再把位置重置到出生点，所以连续补几次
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
-- 传送系统：基于公开 Roblox CFrame/PivotTo 思路，提供单次与循环传送。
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

        function M.teleportNearPlayer(target, mode, distance)
    local char = M.LocalPlayer.Character
    if not char or not char.Parent then return false end
    local cf = M.getTeleportTargetCFrame(target, mode, distance)
    if not cf then return false end
    local ok = pcall(function() char:PivotTo(cf) end)
    return ok
end

-- ===== 影响他人（客户端尝试，能否生效取决于服务器是否放手）=====
M.Grief = { freezeConn = nil, freezeTarget = nil }

function M.Grief.targetPlayer()
	return M.findTeleportTarget(M.TeleportPlayerConfig.targetName)
end

function M.Grief.claim(root)
	local ok = pcall(function() root:SetNetworkOwner(M.LocalPlayer) end)
	pcall(function() root:CanSetNetworkOwnership() end)
	return ok
end

-- 甩飞：抢所有权 + 极端角速度/线速度 + 备用 BodyMover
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

-- 冻结：抢所有权后每帧清零速度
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

-- 拉到身边（只改本地视角里的位置，服务器多数会拒绝）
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

-- 从自己视野里隐藏对方（纯本地）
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

-- ===== 贴身跟随（贴着目标站头顶，逐帧吸附）=====
M.StickConfig = { enabled = false, conn = nil }

function M.stopStickFollow()
	M.StickConfig.enabled = false
	if M.StickConfig.conn then
		pcall(function() M.StickConfig.conn:Disconnect() end)
		M.StickConfig.conn = nil
	end
end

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


-- ============================================================
-- 最小标点传送模块：仅使用基础 Roblox API，优先保证 HUB 启动稳定
-- ============================================================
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
            -- 零间隔：每帧贴回去，等于"黏在标点上"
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
	M.mainWindow = M.WindUI:CreateWindow({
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
		Resizable = true,
		HidePanelBackground = false,
		Topbar = {Height = 44, ButtonsType = "Mac"},
		IgnoreAlerts = true,
		Background = M.getRandomBackground(),
		BackgroundImageTransparency = 0.56,
	})

	-- 包一层：所有 Section/Toggle 的开关都登记到右上角（实例级覆盖，不碰类，不会递归）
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
	-- 记录每个开关的原始回调，供「收藏」页一键调用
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
									-- 其它控件也进搜索索引（滑条 / 下拉 / 按钮 / 输入框 / 段落）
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
		if M.mainWindow and not M.__tabWrapped then
			M.__tabWrapped = true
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
	-- 窗口一关，背景层和 HUD 立刻跟着消失（不然会拖一两秒）
	pcall(function()
		if M.mainWindow and M.mainWindow.OnDestroy then
			-- ===== 左下角账号卡片 + 搜索 =====
	M.TabNames = M.TabNames or {}

	-- 搜索：输入关键词 → 跳到对应页面
	M.SEARCH_MAP = {
		{ k = "飞行", t = "通用" }, { k = "速度", t = "通用" }, { k = "跳跃", t = "通用" },
		{ k = "穿墙", t = "通用" }, { k = "踏空", t = "通用" }, { k = "渐变", t = "UI设置" },
		{ k = "背景", t = "UI设置" }, { k = "缩放", t = "UI设置" }, { k = "字体", t = "UI设置" },
		{ k = "透视", t = "通用" }, { k = "ESP", t = "通用" }, { k = "自瞄", t = "FPS" },
		{ k = "碰撞箱", t = "FPS" }, { k = "锁血", t = "绕过反作弊" }, { k = "防拉回", t = "绕过反作弊" },
		{ k = "防踢", t = "绕过反作弊" }, { k = "NPC", t = "通用" }, { k = "音乐", t = "扩展" },
		{ k = "书签", t = "扩展" }, { k = "准星", t = "扩展" }, { k = "血量", t = "个人信息" },
		{ k = "坐标", t = "个人信息" }, { k = "延迟", t = "个人信息" },
	}
	function M.searchOpen()
		pcall(function()
			if M.SearchGui and M.SearchGui.Parent then M.SearchGui:Destroy() end
			local parent = gethui and gethui() or M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = "AioveSearch"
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
				-- 先搜真实控件索引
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
				-- 再补静态关键词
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

	-- ===== 个人信息（左栏最下面）=====
	pcall(function()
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
				task.wait(0.5)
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
					-- 帧率：自己数帧，不去 Wait 阻塞
					M.__fpsFrames = (M.__fpsFrames or 0) + 1
					set("fps", tostring(M.__fpsValue or "—"))
					set("name", M.LocalPlayer.DisplayName .. " (@" .. M.LocalPlayer.Name .. ")")
					set("uid", M.LocalPlayer.UserId)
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

	-- ===== 收藏（开机可直接用）=====
	pcall(function()
		local FavTab = M.mainWindow:Tab({Title = "收藏", Icon = "star", Locked = false})
		local secMine = FavTab:Section({Title = "我的收藏（开机可直接用）", Icon = "star", Opened = true})
		local secAdd = FavTab:Section({Title = "添加 / 移除收藏", Icon = "plus", Opened = false})

		M.settings.favorites = M.settings.favorites or {}
		M.favButtons = M.favButtons or {}

		function M.favRender()
			pcall(function()
				for _, b in pairs(M.favButtons or {}) do
					pcall(function() if b and b.Destroy then b:Destroy() end end)
				end
				M.favButtons = {}
				local any = false
				for title, on in pairs(M.settings.favorites or {}) do
					if on and M.FavStore and M.FavStore[title] then
						any = true
						local btn = secMine:Button({
							Title = title .. "（点一下开/关）",
							Icon = "star",
							Callback = function()
								local cur = M.FavState[title] and true or false
								local nxt = not cur
								M.FavState[title] = nxt
								pcall(function() M.FavStore[title](nxt) end)
								pcall(function()
									M.WindUI:Notify({Title = "收藏", Content = title .. (nxt and " 已开启" or " 已关闭"), Duration = 2})
								end)
							end
						})
						M.favButtons[title] = btn
					end
				end
				if not any then
					secMine:Paragraph({Title = "还没有收藏", Desc = "展开下面的「添加 / 移除收藏」勾选常用功能"})
				end
			end)
		end

		secAdd:Button({
			Title = "刷新可选功能列表",
			Icon = "refresh-cw",
			Callback = function()
				local n = 0
				for title in pairs(M.FavStore or {}) do
					n = n + 1
					secAdd:Toggle({
						Title = "收藏：" .. title,
						Default = (M.settings.favorites or {})[title] and true or false,
						Callback = function(v)
							M.settings.favorites = M.settings.favorites or {}
							M.settings.favorites[title] = v and true or false
							M.saveProfile()
							M.favRender()
						end
					})
					if n >= 60 then break end
				end
				pcall(function() M.WindUI:Notify({Title="收藏", Content="已加载 " .. n .. " 个可收藏项", Duration=3}) end)
			end
		})

		task.delay(1.5, function() pcall(M.favRender) end)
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
	-- 应用上次保存的背景
	pcall(function()
		if M.settings.bgEnabled == nil then M.settings.bgEnabled = true end
		if M.settings.bgEnabled ~= false and (M.settings.bgAssetId or "") ~= "" and M.applyBgAssetId then
			M.applyBgAssetId(M.settings.bgAssetId)
		elseif M.settings.bgEnabled ~= false and M.applyGrad then
			M.applyGrad(tonumber(M.settings.bgGrad) or tonumber(M.settings.bgIndex) or 1)
		end
	end)
	-- 主窗口出现了，关掉兼容面板（否则它会盖住下面的按钮，而且拖不动）
	pcall(function()
		if M.fallbackGui then
			M.fallbackGui:Destroy()
			M.fallbackGui = nil
		end
	end)
	local Gui = M.mainWindow.Parent
	-- 顶栏标题：斜体 + 彩虹动态（兜底查找，不依赖具体控件名）
	local titleLabel, titleIcon
	local function findTitle()
		if titleLabel and titleLabel.Parent then return true end
		titleLabel, titleIcon = nil, nil
		pcall(function()
			local main = M.mainWindow
			local gui = main and main.Parent
			if not gui then return end
			-- 在整棵树里找文字等于窗口标题的 TextLabel
			for _, d in ipairs(gui:GetDescendants()) do
				if d:IsA("TextLabel") then
					local t = d.Text or ""
					local nm = d.Name or ""
					local full = d:GetFullName()
					-- 排除用户头像里的名字标签（之前误把 LGF_Aiove 当成标题上色了）
					local isUser = full:find("UserIcon", 1, true) or nm == "UserName" or nm == "DisplayName"
					if not isUser then
						if t == "Aiove HUB" or t == "欢迎您的使用" then
							titleLabel = d          -- 精确命中优先
						elseif not titleLabel and (t:find("Aiove HUB", 1, true) or (nm == "Title" and #t > 0)) then
							titleLabel = d
						end
					end
				elseif d:IsA("ImageLabel") and not titleIcon then
					-- 顶栏左侧的闪电图标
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
		local titleMiss = 0        -- 连续找不到标题的次数
		while M.mainWindow do
			task.wait(0.2)
			checks = checks + 1
			-- 窗口已被销毁就退出循环，避免无限空转刷日志
			local guiAlive = false
			pcall(function()
				local gui = M.mainWindow and M.mainWindow.Parent
				guiAlive = gui ~= nil and gui.Parent ~= nil
			end)
			if not guiAlive then break end
			if checks % 5 == 0 then
				local found = findTitle()
				if found then titleMiss = 0 else titleMiss = titleMiss + 1 end
				if titleMiss >= 30 then break end   -- 30 次（约 30 秒）还没找到就放弃
			end
			hue = (hue + 0.03) % 1
			pcall(function()
				if M.__titleRainbowPaused then return end
				if titleLabel and titleLabel.Parent then
					if (titleLabel.Text or "") ~= "<i>Aiove HUB</i>" then
						pcall(function()
							titleLabel.RichText = true
							titleLabel.Text = "<i>Aiove HUB</i>"
						end)
					end
					titleLabel.TextColor3 = Color3.fromHSV(hue, 1, 1)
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
	-- 主窗口名随机（隐身模式）
	if M.settings and (M.settings.stealthStart or M.settings.stealthGethui) then
		pcall(function() Gui.Name = M.AC.RandomName() end)
	end
	-- 顶栏控制：用「—」「×」两个字符替代原来的黄/红圆点
	pcall(function()
		M.mainWindow:DisableTopbarButtons({"Close", "Minimize", "Fullscreen"})
		local topbar = M.mainWindow.UIElements.Main.Main.Topbar
		-- 放到顶栏右侧（当前时间标签左边），不在左上角叠在标签上
		local bar = topbar and (topbar:FindFirstChild("Right") or topbar)
		if not bar then return end

		local function makeGlyph(glyph, order, action)
			local b = Instance.new("TextButton")
			b.Name = "AioveGlyph" .. order
			b.Size = UDim2.fromOffset(34, 34)
			b.LayoutOrder = order
			b.BackgroundTransparency = 1
			b.AutoButtonColor = false
			b.BorderSizePixel = 0
			b.Text = glyph
			b.Font = Enum.Font.GothamBold
			b.TextSize = 28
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

		-- 顺序：减号(最小化) 在前，叉(关闭) 在后
		makeGlyph("-", 1, function() M.mainWindow:Close() end)
		makeGlyph("×", 2, function() M.mainWindow:Destroy() end)
	end)
	-- 精简时间标签：只保留在主窗口标题区域，不再额外覆盖游戏画面。
	local TimeTag = M.mainWindow:Tag({
		Title = "当前时间: 00:00:00",
		Icon = "clock",
		Color = Color3.fromHex("#58E88A"),
		Border = true
	})
	-- 成立纪念标签（皇冠）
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
	clockConnection = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then
			if clockConnection then clockConnection:Disconnect() end
			return
		end
		-- WindUI Tag 支持 SetTitle；每秒按本机实际时间刷新。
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
		-- 用 enableSafeDrag 接管拖拽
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
		-- 圆角主窗口：保留 WindUI 原生结构，只增加圆角和裁剪，避免破坏现有布局。
		pcall(function()
			local corner = mainFrame:FindFirstChild("AioveMainCorner") or Instance.new("UICorner")
			corner.Name = "AioveMainCorner"
			corner.CornerRadius = UDim.new(0, 18)
			corner.Parent = mainFrame
			mainFrame.ClipsDescendants = true
		end)
	end
	-- 顶层 UI 入口：信息、通用、其他服务器脚本。
	-- 所有其他服务器脚本继续保持独立文件
	local InfoTab = M.mainWindow:Tab({
		Title = "信息",
		Icon = "info",
		Locked = false
	})
	-- ===== 信息页公共数据（统计 / 服务器 / 玩家信息共用）=====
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

	-- ===== 统计（放在反作弊上面）=====
	local StatsSection = InfoTab:Section({Title = "统计", Icon = "activity", Opened = true})
	local StatsParagraph = StatsSection:Paragraph({
		Title = "使用统计",
		Desc = "累计启动脚本：" .. tostring(TotalUseCount) .. " 次\n本次使用时长：00:00:00"
	})
	local nextStatsRefresh = 0
	local StatsConn = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then pcall(function() StatsConn:Disconnect() end); return end
		local now = os.clock()
		if now < nextStatsRefresh then return end
		nextStatsRefresh = now + 1
		pcall(function()
			StatsParagraph:SetDesc("累计启动脚本：" .. tostring(TotalUseCount) .. " 次\n本次使用时长：" .. getSessionTimeText())
		end)
	end)

	-- ===== 绕过反作弊（放在公告上面）=====
	local InfoTopSection = InfoTab:Section({Title = "顶栏：右上角 \"-\" 最小化  \"×\" 关闭", Icon = "smile", Opened = true})
	InfoTopSection:Button({
		Title = "搜索功能",
		Desc = "输关键词跳到对应页面（开关/滑条/下拉/按钮都能搜）",
		Icon = "search",
		Callback = function() pcall(M.searchOpen) end
	})
	InfoTopSection:Paragraph({Title = "当前版本", Desc = tostring(M.VERSION) .. "   （每次更新末位 +1）"})
	InfoTopSection:Paragraph({Title = "Aiove HUB公告", Desc = "实时信息中心 · 每秒自动更新"})
	-- 【维护约定】每次更新脚本后，必须在这里追加一条公告：
--   { Time = "MM-DD HH:MM", Title = "2~4字标题", Desc = "一句话概括改了什么", Image = "图标", ImageSize = 24 },
--   最新的放最上面；图标只用已存在的 lucide 名（settings/zap/eye/scan/shield/crosshair/map-pin/user/move/smile/bell/star）。
local announcements = {
    { Time = "12-05 18:52", Title = "透视补建", Desc = "每1.5秒自检一次，新加入/重生的玩家漏掉透视会自动补上", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:51", Title = "救援加FPS", Desc = "救援面板新增：碰撞箱、自瞄、FPS视角切换", Image = "crosshair", ImageSize = 24 },

    { Time = "12-05 18:49", Title = "去掉粗框", Desc = "移除3D方块，只保留1px细线方框，尺寸再收紧", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:46", Title = "框更细更贴身", Desc = "方框线宽1px，尺寸收紧贴合人物", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:44", Title = "透视字号缩小", Desc = "ESP 名字11号、距离9号，整体贴近参考图", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:42", Title = "透视方框", Desc = "方框改成四条细边线（透明背景也能显示），名字去掉[未知]前缀", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:36", Title = "敌人红好友绿", Desc = "透视配色：敌人红、好友绿，2D细边框随距离缩放", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:36", Title = "透视配色", Desc = "敌人默认红色，好友默认绿色", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:34", Title = "透视改为方框", Desc = "ESP 默认带方框描边，名字白色大字、距离小字在下面", Image = "eye", ImageSize = 24 },

    { Time = "12-05 18:28", Title = "救援模式加强", Desc = "救援面板改滚动列表，新增玩家透视/NPC透视/锁血/穿墙", Image = "shield", ImageSize = 24 },

    { Time = "12-05 18:27", Title = "改名救援模式", Desc = "兼容模式统一改叫救援模式，相关按钮文案同步", Image = "shield", ImageSize = 24 },

    { Time = "12-05 18:23", Title = "拯救提示", Desc = "拯救模式提示：旧版请更新，新版内嵌库无需联网", Image = "info", ImageSize = 24 },

    { Time = "12-05 18:21", Title = "内嵌诊断", Desc = "拯救模式会显示内嵌库解码长度与失败原因，方便定位", Image = "alert", ImageSize = 24 },

    { Time = "12-05 18:18", Title = "四功能上线", Desc = "一键全部关闭/检查更新/NPC血条/运行统计", Image = "zap", ImageSize = 24 },

    { Time = "12-05 18:13", Title = "关闭按钮改X", Desc = "引导页右上角关闭按钮显示为 X", Image = "x", ImageSize = 24 },

    { Time = "12-05 18:12", Title = "内嵌UI库", Desc = "WindUI 直接内嵌脚本，不联网也能出完整界面（SSL失败不再进拯救模式）", Image = "package", ImageSize = 24 },

    { Time = "12-05 18:10", Title = "引导次数修正", Desc = "第几次改为按进度算，完成时正好5/5", Image = "clock", ImageSize = 24 },

    { Time = "12-05 18:09", Title = "引导可关闭", Desc = "加载卡片右上角加✕，卡住能手动关掉", Image = "x", ImageSize = 24 },

    { Time = "12-05 12:13", Title = "尺寸还原", Desc = "统一悬浮窗恢复96x230，上升下降并排一行，标题仍显示速度", Image = "move", ImageSize = 24 },

    { Time = "12-05 12:11", Title = "面板加宽", Desc = "统一悬浮窗加宽到108、加高，按钮更清楚", Image = "move", ImageSize = 24 },

    { Time = "12-05 12:10", Title = "面板加上升下降", Desc = "统一悬浮窗加上升/下降按钮，标题显示速度数值", Image = "move", ImageSize = 24 },

    { Time = "12-05 12:08", Title = "飞行速度弹窗", Desc = "拉飞行速度时自动弹出统一悬浮窗，和移动速度一样", Image = "move", ImageSize = 24 },

    { Time = "12-05 11:56", Title = "恢复+补功能", Desc = "从稳定版恢复：12张背景/去复制按钮/本地脚本扫描/数值兜底", Image = "refresh-cw", ImageSize = 24 },

    { Time = "12-05 03:03", Title = "夜脚本置顶", Desc = "执行其它脚本页把夜脚本挪到第一条", Image = "play", ImageSize = 24 },

    { Time = "12-05 03:02", Title = "背景12张", Desc = "新增5张背景图（共12张）；执行其它脚本页去掉复制按钮", Image = "palette", ImageSize = 24 },

    { Time = "12-05 02:09", Title = "去掉统计按钮", Desc = "脚本里不再显示使用人数，改为纯静默上报；数据看网页面板", Image = "trash", ImageSize = 24 },

    { Time = "12-05 02:05", Title = "计数接通", Desc = "之前只写了函数没有调用，启动时没上报；现在启动即上报，另有手动上报按钮", Image = "users", ImageSize = 24 },

    { Time = "12-05 01:52", Title = "今日设备统计", Desc = "统计再加一项：今日设备（当天独立人数）", Image = "users", ImageSize = 24 },

    { Time = "12-05 01:47", Title = "统计三项", Desc = "使用统计：累计启动/使用设备/今日启动", Image = "users", ImageSize = 24 },

    { Time = "12-05 01:45", Title = "使用统计", Desc = "脚本启动时静默计一次数，信息页可查看累计启动", Image = "users", ImageSize = 24 },

    { Time = "12-05 01:43", Title = "快速交互修好", Desc = "触发改成三路：先清零长按再fire再InputHold，另加立即触发按钮", Image = "hand", ImageSize = 24 },

    { Time = "12-05 01:42", Title = "血量可调", Desc = "原地复活页加了设置血量滑条和手动输入", Image = "heart-pulse", ImageSize = 24 },

    { Time = "12-05 01:40", Title = "年份与搜索", Desc = "成立年份改为26.10.4；搜索只索引可调的开关滑条下拉按钮", Image = "crown", ImageSize = 24 },

    { Time = "12-05 01:29", Title = "搜索全量", Desc = "滑条/下拉/按钮/输入框/段落 全部进搜索索引", Image = "search", ImageSize = 24 },

    { Time = "12-05 01:27", Title = "搜索升级", Desc = "搜索改成整屏面板，按真实控件索引，显示标题+描述，点了直接跳页", Image = "search", ImageSize = 24 },

    { Time = "12-05 01:24", Title = "栏位归位", Desc = "中间一组固定为 飞车/原地复活/飞行/移动/FPS，FPS后面加线，投稿反馈在最后", Image = "sliders-horizontal", ImageSize = 24 },

    { Time = "12-05 01:21", Title = "踏空能跳", Desc = "踏空时自己接管跳跃输入，每跳一层抬8格", Image = "move", ImageSize = 24 },

    { Time = "12-05 01:19", Title = "飞行移动拆分", Desc = "飞行/移动分成两页，投稿反馈移到最后", Image = "move", ImageSize = 24 },

    { Time = "12-05 01:12", Title = "复活功能扩展", Desc = "原地复活页加了立即复活/自动复活/延迟/存点/回点/死后回点", Image = "heart-pulse", ImageSize = 24 },

    { Time = "12-05 01:09", Title = "四个独立页", Desc = "飞车/原地复活/FPS/飞行移动 全部独立成页放在通用下面，执行其它脚本前加分隔线", Image = "sliders-horizontal", ImageSize = 24 },

    { Time = "12-05 01:01", Title = "飞行独立页", Desc = "飞行与移动从通用里拆出来，排在UI设置和通用之间", Image = "move", ImageSize = 24 },

    { Time = "12-05 00:59", Title = "收藏功能", Desc = "新增收藏页：常用功能收藏后下次执行直接点一下就开", Image = "star", ImageSize = 24 },

    { Time = "12-05 00:53", Title = "中文不再问号", Desc = "功能名按字节截断把汉字切一半变?，改成按字符截断", Image = "type", ImageSize = 24 },

    { Time = "12-05 00:52", Title = "背景不再消失", Desc = "切换后不再自动退渐变，旧图保留到新图加载完", Image = "image", ImageSize = 24 },

    { Time = "12-05 00:47", Title = "背景容器", Desc = "UIElements.Main可能是包装表，改为逐层取真实Instance并写日志", Image = "image", ImageSize = 24 },

    { Time = "12-05 00:45", Title = "背景ID输入", Desc = "外链图执行器不认，新增 rbxassetid 输入框", Image = "image", ImageSize = 24 },

    { Time = "12-05 00:23", Title = "背景重试", Desc = "覆盖层找容器加兜底，失败先重试1秒再退渐变", Image = "palette", ImageSize = 24 },

    { Time = "12-05 00:19", Title = "移到FPS上", Desc = "右上角AIEH+Aiove HUB 挪到 FPS 上方右侧", Image = "sparkles", ImageSize = 24 },

    { Time = "12-05 00:18", Title = "图标与队伍", Desc = "修掉4个不存在的图标名（显示成问号），队伍读取加了属性和子对象兜底", Image = "circle-alert", ImageSize = 24 },

    { Time = "12-05 00:14", Title = "品牌移位", Desc = "右上角AIEH+Aiove HUB左移到设置图标左边，整体放大", Image = "sparkles", ImageSize = 24 },

    { Time = "12-05 00:10", Title = "头像兜底", Desc = "rbxthumb加format=Png，3秒没加载就换roblox缩略图接口", Image = "user", ImageSize = 24 },

    { Time = "12-05 00:06", Title = "悬浮窗总开关", Desc = "UI设置加关闭/恢复所有悬浮窗，只留主界面", Image = "eye-off", ImageSize = 24 },

    { Time = "12-05 00:04", Title = "账号卡补上", Desc = "accountCard 定义写在窗口里面，调用是空的；已提到顶层", Image = "user", ImageSize = 24 },

    { Time = "12-04 23:35", Title = "账号卡与搜索", Desc = "左下角加头像+名字卡片，信息页加搜索按钮，搜到直接跳页面", Image = "search", ImageSize = 24 },

    { Time = "12-04 23:30", Title = "个人信息页", Desc = "左栏最下面新增个人信息，血量/速度/坐标/延迟等每项一格，实时刷新", Image = "user", ImageSize = 24 },

    { Time = "12-04 23:28", Title = "UI设置扩展", Desc = "缩放/字体/背景/HUD字号/主色/彩虹标题/引导页/通知时长/一键重置 全集中到UI设置", Image = "settings", ImageSize = 24 },

    { Time = "12-04 23:26", Title = "字体可选", Desc = "UI设置加了字体下拉，HUD文字可换8种字族", Image = "type", ImageSize = 24 },

    { Time = "12-04 23:24", Title = "改名AIEH", Desc = "右上角圆标从AH改成AIEH", Image = "sparkles", ImageSize = 24 },

    { Time = "12-04 23:16", Title = "渐变表前置", Desc = "M.BG_GRADS 定义晚于使用，导致建窗口崩在6409行", Image = "circle-alert", ImageSize = 24 },

    { Time = "12-04 23:05", Title = "权限拦截修复", Desc = "UI设置里那段缩放引用了没定义的EX，导致通用页整块没建出来", Image = "shield", ImageSize = 24 },

    { Time = "12-04 23:05", Title = "错误可见", Desc = "建窗口失败会写进启动日志，方便定位", Image = "circle-alert", ImageSize = 24 },

    { Time = "12-04 22:56", Title = "右上角logo", Desc = "最右上角加了AH圆标和彩虹Aiove HUB，一直变色", Image = "sparkles", ImageSize = 24 },

    { Time = "12-04 22:35", Title = "发版脚本", Desc = "以后一条命令就更新版本和公告", Image = "zap", ImageSize = 24 },


    { Time = "12-05 01:55", Title = "引导挂最上层", Desc = "改到 CoreGui/gethui，优先显示，不被界面盖住", Image = "clock", ImageSize = 24 },
    { Time = "12-05 01:45", Title = "先把界面给你", Desc = "信息/UI设置/通用 先建，其余标签后台慢慢补，不用干等十几秒", Image = "zap", ImageSize = 24 },
    { Time = "12-05 01:35", Title = "引导真先出来", Desc = "之前引导函数写在窗口里面，等于没有；现在挪到最前面", Image = "clock", ImageSize = 24 },
    { Time = "12-05 01:25", Title = "关窗干脆了", Desc = "关 UI 时背景层和右上角一起销毁，不再拖一两秒", Image = "circle-x", ImageSize = 24 },
    { Time = "12-05 01:15", Title = "引导真能先出来", Desc = "之前父级拿不到就静默失败，现在多路兜底，并写日志", Image = "clock", ImageSize = 24 },
    { Time = "12-05 01:00", Title = "音乐能响了", Desc = "之前那几个函数被我误删了，补回来了；外链音频先下本地再播", Image = "music", ImageSize = 24 },
    { Time = "12-05 00:50", Title = "扩展合并", Desc = "之前有两个都叫扩展的页，现在合成一个，工具都在里面", Image = "plus", ImageSize = 24 },
    { Time = "12-05 00:40", Title = "界面项归位", Desc = "扩展页不再放UI设置，背景都去左边UI设置那格", Image = "settings", ImageSize = 24 },
    { Time = "12-05 00:30", Title = "界面设置合并", Desc = "扩展页那个界面与恢复删了，缩放到UI设置里，不再两处重复", Image = "settings", ImageSize = 24 },
    { Time = "12-05 00:20", Title = "图片又回来了", Desc = "改成 raw 直链给 ImageLabel，8秒没加载自动转渐变", Image = "palette", ImageSize = 24 },
    { Time = "12-05 00:05", Title = "背景改渐变", Desc = "图片执行器加载不了，改成纯代码渐变，六种颜色点一下立刻变", Image = "palette", ImageSize = 24 },
    { Time = "12-04 23:45", Title = "背景直连", Desc = "不走库的接口了，直接找背景那层 ImageLabel 设图", Image = "palette", ImageSize = 24 },
    { Time = "12-04 23:30", Title = "背景能看见了", Desc = "图片先下到本地再转成资源地址，Roblox 才肯显示；不支持就退回渐变", Image = "palette", ImageSize = 24 },
    { Time = "12-04 23:20", Title = "缩放修好", Desc = "界面缩放改70~115，不会拉满占屏，另加数字输入和还原按钮", Image = "settings", ImageSize = 24 },
    { Time = "12-04 23:10", Title = "引导先出来", Desc = "先看到加载卡片，window 才开始加载", Image = "clock", ImageSize = 24 },
    { Time = "12-04 23:08", Title = "开关全登记", Desc = "不管哪个功能，开了都会在右上角出现", Image = "activity", ImageSize = 24 },
    { Time = "12-04 23:06", Title = "锁血能退", Desc = "关掉锁血血量回100，不再留着 90 亿", Image = "shield", ImageSize = 24 },
    { Time = "12-04 23:00", Title = "都等窗口出来", Desc = "引导页延迟1.2秒才冒，右上角等 WindUI 出来才挂", Image = "clock", ImageSize = 24 },
    { Time = "12-04 22:50", Title = "能放歌了", Desc = "扩展页加了音乐：搜网易云的歌直接播，也能贴直链、调音量", Image = "music", ImageSize = 24 },
    { Time = "12-04 22:40", Title = "右上角晚点出", Desc = "等 WindUI 窗口画完才挂上去，不会先冒一个字", Image = "clock", ImageSize = 24 },
    { Time = "12-04 22:30", Title = "右上角跟开关走", Desc = "只有主界面里关掉功能，右上角那行才会消失，没有叉", Image = "activity", ImageSize = 24 },
    { Time = "12-04 22:20", Title = "右上角再小一号", Desc = "缩到64宽 8号字，就一小撮贴右上角", Image = "activity", ImageSize = 24 },
    { Time = "12-04 22:10", Title = "引导不再挡路", Desc = "最多8秒一定收起，加载失败也收起，用内置面板", Image = "clock", ImageSize = 24 },
    { Time = "12-04 22:00", Title = "修好了", Desc = "上一版有个拦截把界面构建卡住了，去掉了", Image = "zap", ImageSize = 24 },
    { Time = "12-04 21:50", Title = "右上角改小", Desc = "不再一张张弹卡，改成一小块静态列表，开什么显示什么", Image = "activity", ImageSize = 24 },
    { Time = "12-04 21:48", Title = "开脚本不带记忆", Desc = "功能开关每次归零，UI设置和背景照旧保留", Image = "settings", ImageSize = 24 },
    { Time = "12-04 21:40", Title = "启动不卡了", Desc = "去掉了重复加载那段，引导页先画出来再干活，不再白屏卡几秒", Image = "zap", ImageSize = 24 },
    { Time = "12-04 21:30", Title = "加了引导页", Desc = "开脚本先出加载卡片，进度条走完再进界面，启动那下不再看着卡", Image = "clock", ImageSize = 24 },
    { Time = "12-04 21:28", Title = "左上角血量 右上角功能", Desc = "左边血量数字，右边开了什么功能就冒一张小卡，点叉关掉", Image = "activity", ImageSize = 24 },
    { Time = "12-04 21:20", Title = "背景能记住", Desc = "UI设置里点一下秒换，下次执行还是这张", Image = "palette", ImageSize = 24 },
    { Time = "12-04 21:18", Title = "加了NPC透视", Desc = "NPC高亮 名字血量 方框，还有自动攻击和一点互动", Image = "scan", ImageSize = 24 },
    { Time = "12-04 21:10", Title = "启动快了点", Desc = "界面库我改成提前偷偷下了，进游戏不用干等", Image = "zap", ImageSize = 24 },
    { Time = "12-04 21:05", Title = "性能模式", Desc = "信息 UI设置里有，卡的话打开它，能多几帧", Image = "zap", ImageSize = 24 },
    { Time = "12-04 21:00", Title = "换了背景", Desc = "七张图，扩展页里点就行，选完马上变", Image = "palette", ImageSize = 24 },
    { Time = "12-04 20:45", Title = "删了旧背景", Desc = "之前那些网图老是加载不出来，全清了", Image = "trash-2", ImageSize = 24 },
    { Time = "12-04 20:44", Title = "栏位挪了下", Desc = "UI设置单独一页了，扩展扔到最后面去", Image = "settings", ImageSize = 24 },
    { Time = "12-04 13:10", Title = "修了个空转", Desc = "标题找不到会一直刷，现在30秒自己停", Image = "activity", ImageSize = 24 },
    { Time = "12-04 13:10", Title = "能开兼容面板", Desc = "设置里加了按钮，界面挂了也能用", Image = "box", ImageSize = 24 },
    { Time = "11-29 14:45", Title = "悬浮窗修好", Desc = "统一面板改96宽，跟防回拉一样大，速度写标题上", Image = "move", ImageSize = 24 },
    { Time = "11-29 14:30", Title = "四种飞行合一", Desc = "V1 V2 V3 防回拉塞一个面板，点模式切", Image = "move", ImageSize = 24 },
    { Time = "11-29 13:20", Title = "加了点玩意", Desc = "二段跳 爬墙 变大小 自动站立 第一人称，通用页", Image = "plus", ImageSize = 24 },
    { Time = "11-29 13:15", Title = "刀战能用", Desc = "碰撞箱放大，命中距离压回去，刀战图试试", Image = "crosshair", ImageSize = 24 },
    { Time = "11-29 12:58", Title = "数据防护", Desc = "游戏往身上贴的 ac flag 标记，两秒清一次", Image = "shield", ImageSize = 24 },
    { Time = "11-29 12:44", Title = "版本号", Desc = "现在 v.LFG.0.1.xx，每更一次加一", Image = "info", ImageSize = 24 },
    { Time = "11-29 00:29", Title = "界面库换地方", Desc = "原作者仓库被删了，库我放自己仓库了", Image = "settings", ImageSize = 24 },
    { Time = "10-04 04:30", Title = "关于", Desc = "Aiove HUB，25年10月4号开始搞的，一个人做", Image = "megaphone", ImageSize = 24 },
}
	-- 公告：一个大格子，默认只显示最近 8 条，可展开全部
	local ANN_PREVIEW = 8
	local annExpanded = false
	local AnnParagraph
	-- 把 "11-29 12:15" 这种补成 "2026年11月29日 12:15"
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

	-- 实时玩家/账号/服务器信息：每秒刷新；所有内容均来自当前客户端可读的 Roblox 属性。
	local ServerInfoSection = InfoTab:Section({Title = "服务器与账号", Icon = "server", Opened = true})
	local ServerInfoParagraph = ServerInfoSection:Paragraph({Title = "实时信息", Desc = "正在读取..."})
	ServerInfoSection:Button({
		Title = "复制完整信息",
		Icon = "copy",
		Callback = function()
			local text = getAllInfoText()
			if type(setclipboard) == "function" then pcall(setclipboard, text); pcall(function() M.WindUI:Notify({Title="信息", Content="完整信息已复制", Duration=2}) end) end
		end
	})
	local nextServerRefresh = 0
	local ServerLiveConnection = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then pcall(function() ServerLiveConnection:Disconnect() end); return end
		local now = os.clock()
		if now >= nextServerRefresh then
			nextServerRefresh = now + 1
			local elapsed = math.floor(os.clock() - SessionStart)
			local h = math.floor(elapsed / 3600); local m = math.floor((elapsed % 3600) / 60); local sec = elapsed % 60
			local text = table.concat({
				"服务器ID：" .. tostring(game.JobId ~= "" and game.JobId or "未知"),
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

	-- ===== 读取自己（含执行器 / 设备）=====
	local SelfSection = InfoTab:Section({Title = "读取自己", Icon = "user", Opened = true})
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

	-- ===== 读取其他玩家 =====
	local OthersSection = InfoTab:Section({Title = "读取其他玩家", Icon = "users", Opened = true})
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
	local OthersLiveConnection = M.RunService.Heartbeat:Connect(function()
		if not M.mainWindow then pcall(function() OthersLiveConnection:Disconnect() end); return end
		local now = os.clock()
		if now >= nextOthersRefresh then
			nextOthersRefresh = now + 2
			refreshOthersInfo()
		end
	end)

	-- ===== 窗口位置保护：飘出屏幕自动回中 =====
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

	-- UI 设置独立成页（左栏单独一格）
	local SettingsTab = M.mainWindow:Tab({Title = "UI设置", Icon = "settings", Locked = false})
	local SettingsSection = SettingsTab:Section({
		Title = "UI设置",
		Opened = true
	})
	SettingsSection:Button({
		Title = "立即保存配置",
		Desc = "把当前所有开关写到本地，切后台也会自动存",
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
	SettingsSection:Button({
		Title = "打开救援面板",
		Desc = "WindUI 界面之外的内置面板，功能一样能用（救援模式用）",
		Icon = "box",
		Callback = function()
			pcall(function()
				if M.createFallbackUI then M.createFallbackUI() end
			end)
		end
	})
	SettingsSection:Button({
		Title = "关闭救援面板",
		Icon = "circle-x",
		Callback = function()
			pcall(function()
				if M.fallbackGui then M.fallbackGui:Destroy(); M.fallbackGui = nil end
			end)
		end
	})
	SettingsSection:Toggle({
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
	SettingsSection:Toggle({
		Title = "启动时同时显示救援面板",
		Desc = "即使 WindUI 正常，也额外显示内置面板",
		Default = M.settings.alwaysCompat and true or false,
		Callback = function(v)
			M.settings.alwaysCompat = v and true or false
			M.saveProfile()
		end
	})
	SettingsSection:Input({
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
	SettingsSection:Button({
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
	SettingsSection:Button({
		Title = "关闭所有悬浮窗",
		Desc = "血量 / 右上角功能与名称 / 左下角账号卡 全部隐藏，主界面不受影响",
		Icon = "eye-closed",
		Callback = function()
			M.hideAllHud()
			pcall(function() M.WindUI:Notify({Title="界面", Content="悬浮窗已隐藏，点「恢复悬浮窗」再显示", Duration=3}) end)
		end
	})
	SettingsSection:Button({
		Title = "恢复悬浮窗",
		Icon = "eye",
		Callback = function() M.showAllHud() end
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
	SettingsSection:Toggle({
		Title = "启动时显示引导页",
		Desc = "关掉就不出现加载卡片",
		Default = (M.settings.showSplash ~= false),
		Callback = function(v)
			M.settings.showSplash = v and true or false
			M.saveProfile()
		end
	})
	SettingsSection:Slider({
		Title = "通知停留时长（秒）",
		Value = { Min = 2, Max = 10, Default = tonumber(M.settings.notifyDur) or 4 },
		Step = 1,
		Callback = function(v) M.settings.notifyDur = v; M.saveProfile() end
	})
	SettingsSection:Button({
		Title = "一键全部关闭",
		Desc = "飞行/加速/穿墙/ESP/NPC透视/锁血 全部归零",
		Icon = "power",
		Callback = function() M.allOff() end
	})
	SettingsSection:Button({
		Title = "检查版本更新",
		Desc = "和 GitHub 上的 Aiove.version 对比",
		Icon = "download",
		Callback = function() M.checkUpdate() end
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
		Desc = "优先 /sdcard/Aivoe脚本/配置.json，失败才退回执行器目录；每 3 秒自动存一次。"
	})
	SettingsSection:Toggle({
		Title = "极速启动（内置面板）",
		Desc = "跳过 WindUI，0.2 秒出界面；功能一样，只是样式朴素",
		Default = M.settings.skipWindUI and true or false,
		Callback = function(v)
			M.settings.skipWindUI = v and true or false
			M.saveProfile()
		end
	})
		-- 记住原始尺寸，缩放永远相对它算，避免越点越大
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
					M.applyBg(i)
				end
			end
		end
	})
	SettingsSection:Input({
		Title = "背景图 ID（rbxassetid）",
		Desc = "把图片传成 Roblox 贴图后填ID，这个一定显示；外链图片执行器不放行",
		Placeholder = "例如 1234567890",
		Value = tostring(M.settings.bgAssetId or ""),
		Callback = function(t) M.applyBgAssetId(t) end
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
				if g.name == v then M.applyGrad(i) end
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
	SettingsSection:Toggle({
		Title = "极速启动（跳过 WindUI）",
		Desc = "不加载 300KB 的 WindUI 库，直接用内置面板，启动最快",
		Default = M.settings.fastBoot and true or false,
		Callback = function(v)
			M.settings.fastBoot = v and true or false
			M.saveProfile()
			pcall(function()
				M.WindUI:Notify({Title="极速启动", Content="下次启动生效", Duration=3})
			end)
		end
	})
	SettingsSection:Button({
		Title = "重置窗口位置",
		Icon = "refresh-cw",
		Callback = function()
			resetWindowPosition()
			pcall(function() M.WindUI:Notify({Title="窗口", Content="已回到屏幕中央", Duration=2}) end)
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

	-- 启动时恢复上次保存的 UI 状态。使用本地配置文件保存；没有文件 API 时仅保留本次会话。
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

	-- Aiove 游戏脚本列表：每个源码保持独立文件，不拼接源码。
	-- 主仓库：AioveCN/RobloxScriptsAiove
	local GITHUB_RAW_BASE = "https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/"
	local MODULE_DIR = "" -- 本地文件作为备用来源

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

		-- 第一优先：GitHub Raw，不要求 65 个 Lua 文件和 Aiove.lua 在本地同一目录。
		local encodedName = encodePathPart(fileName)
		local url = GITHUB_RAW_BASE .. encodedName
		local okHttp, result = pcall(function()
			return game:HttpGet(url)
		end)
		if okHttp and type(result) == "string" and result ~= "" then
			source = result
			loadedFrom = "GitHub"
		else
			-- GitHub 失败时再尝试本地文件。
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

	-- ============================================================
	-- 通用 / 获取：仅操作本地客户端可见对象，不修改服务器数据
	-- ============================================================
	-- 本地区块选择/删除/恢复：只把对象从当前客户端 Workspace 暂时移出，不删除服务器对象。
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

	local function notifyGeneral(msg)
		pcall(function() M.WindUI:Notify({Title="通用", Content=tostring(msg), Duration=2.2}) end)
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

	local function __buildGeneral()
		local GeneralTab = M.mainWindow:Tab({
			Title = "通用",
			Icon = "sliders-horizontal",
			Locked = false
		})

		local BodySection = GeneralTab:Section({Title = "人物与视角", Icon = "user", Opened = false})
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

		local BoostSection = GeneralTab:Section({Title = "增强", Icon = "zap", Opened = false})

		-- 自动奔跑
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

		-- 短距离冲刺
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

		-- 变大小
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

		-- 无布娃娃 / 自动站起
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

		-- 第一人称
		BoostSection:Toggle({
			Title = "第一人称",
			Default = M.settings.firstPerson and true or false,
			Callback = function(v)
				M.settings.firstPerson = v and true or false
				pcall(function()
					M.LocalPlayer.CameraMode = v and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
				end)
				M.saveProfile()
			end
		})

		-- 视角翻转
		BoostSection:Button({
			Title = "视角翻转 180°",
			Icon = "eye",
			Callback = function()
				pcall(function()
					local cam = workspace.CurrentCamera
					cam.CFrame = cam.CFrame * CFrame.Angles(0, math.pi, 0)
				end)
			end
		})

		-- 自动拾取附近物品
		BoostSection:Toggle({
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
										local part = d.Parent
										local pos = part and part:IsA("BasePart") and part.Position
										if pos and (pos - root.Position).Magnitude <= 25 then
											d.HoldDuration = 0
											fireproximityprompt(d)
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

		-- 二段跳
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

		-- 爬墙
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

		-- 相机穿墙（拉远）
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

		-- 玩家列表增强
		BoostSection:Paragraph({
			Title = "服务器信息",
			Desc = "点下面按钮刷新当前服务器玩家与延迟"
		})
		BoostSection:Button({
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

		-- 延迟提示
		BoostSection:Paragraph({
			Title = "延迟提示",
			Desc = "PING 超过 180ms 时建议降低速度/关闭 ESP，否则容易被服务器判定异常"
		})

		-- 被动白名单
		BoostSection:Toggle({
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

		-- 一键恢复
		BoostSection:Button({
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
				M.settings.selfTransparency = 0
				M.settings.gravityScale = 1
				M.settings.scaleValue = 1
				M.saveProfile()
				pcall(function()
					M.WindUI:Notify({Title = "恢复", Content = "所有改动已还原", Duration = 3})
				end)
			end
		})

	-- ===== NPC 透视 =====
	local NpcSection = GeneralTab:Section({Title = "NPC 透视", Icon = "scan", Opened = false})
	M.NpcESP = { enabled = false, name = true, health = true, glow = true, box = false, conn = nil }
	function M.npcApply(model)
		if not model or not model:FindFirstChildOfClass("Humanoid") then return end
		if M.Players:GetPlayerFromCharacter(model) then return end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
		if not head then return end
		if not M.NpcESP.enabled then
			local hl = model:FindFirstChild("AioveNpcHl"); if hl then hl:Destroy() end
			local bb = head:FindFirstChild("AioveNpcBb"); if bb then bb:Destroy() end
			local bx = head:FindFirstChild("AioveNpcBox"); if bx then bx:Destroy() end
			return
		end
		if M.NpcESP.glow and not model:FindFirstChild("AioveNpcHl") then
			local hl = Instance.new("Highlight")
			hl.Name = "AioveNpcHl"
			hl.FillColor = Color3.fromRGB(255, 90, 90)
			hl.FillTransparency = 0.7
			hl.OutlineColor = Color3.fromRGB(255, 120, 120)
			hl.Parent = model
		end
		if (M.NpcESP.name or M.NpcESP.health) and not head:FindFirstChild("AioveNpcBb") then
			local bb = Instance.new("BillboardGui")
			bb.Name = "AioveNpcBb"
			bb.Size = UDim2.fromOffset(120, 34)
			bb.StudsOffset = Vector3.new(0, 2.2, 0)
			bb.AlwaysOnTop = true
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1)
			tl.BackgroundTransparency = 1
			tl.Font = Enum.Font.GothamBold
			tl.TextSize = 12
			tl.TextColor3 = Color3.fromRGB(255, 140, 140)
			tl.TextStrokeTransparency = 0.4
			tl.Parent = bb
			bb.Parent = head
		end
		-- 血量条
		if not head:FindFirstChild("AioveNpcHp") then
			local barBg = Instance.new("Frame")
			barBg.Name = "AioveNpcHp"
			barBg.Size = UDim2.fromOffset(60, 5)
			barBg.Position = UDim2.new(0.5, -30, 1, 2)
			barBg.BackgroundColor3 = Color3.fromRGB(30, 32, 40)
			barBg.BorderSizePixel = 0
			barBg.Parent = head:FindFirstChild("AioveNpcBb") or head
			local fill = Instance.new("Frame")
			fill.Name = "Fill"
			fill.Size = UDim2.fromScale(1, 1)
			fill.BackgroundColor3 = Color3.fromRGB(255, 90, 90)
			fill.BorderSizePixel = 0
			fill.Parent = barBg
			Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)
			Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
		end
		pcall(function()
			local bb = head:FindFirstChild("AioveNpcBb")
			local bar = bb and bb:FindFirstChild("AioveNpcHp")
			if bar and hum then
				local ratio = (hum.MaxHealth > 0) and (hum.Health / hum.MaxHealth) or 0
				bar.Fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
				bar.Fill.BackgroundColor3 = (ratio > 0.5) and Color3.fromRGB(120, 240, 140)
					or ((ratio > 0.2) and Color3.fromRGB(250, 215, 90) or Color3.fromRGB(250, 90, 90))
			end
		end)
		if M.NpcESP.box and not head:FindFirstChild("AioveNpcBox") then
			local bx = Instance.new("BoxHandleAdornment")
			bx.Name = "AioveNpcBox"
			bx.Size = Vector3.new(4, 5, 4)
			bx.AlwaysOnTop = true
			bx.ZIndex = 5
			bx.Color3 = Color3.fromRGB(255, 90, 90)
			bx.Adornee = head
			bx.Parent = head
		end
	end
	function M.npcRefresh()
		for _, m in ipairs(workspace:GetDescendants()) do
			if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then
				pcall(M.npcApply, m)
			end
		end
	end
	NpcSection:Toggle({
		Title = "NPC 透视总开关",
		Default = false,
		Callback = function(v)
			M.NpcESP.enabled = v and true or false
			if v then
				M.npcRefresh()
				if not M.NpcESP.conn then
					M.NpcESP.conn = task.spawn(function()
						while M.NpcESP.enabled do
							task.wait(1.5)
							pcall(M.npcRefresh)
						end
					end)
				end
			else
				pcall(M.npcRefresh)
				M.NpcESP.conn = nil
			end
		end
	})
	NpcSection:Toggle({Title = "NPC 高亮", Default = true, Callback = function(v) M.NpcESP.glow = v; pcall(M.npcRefresh) end})
	NpcSection:Toggle({Title = "NPC 名字 / 血量", Default = true, Callback = function(v) M.NpcESP.name = v; M.NpcESP.health = v; pcall(M.npcRefresh) end})
	NpcSection:Toggle({Title = "NPC 方框", Default = false, Callback = function(v) M.NpcESP.box = v; pcall(M.npcRefresh) end})

	-- ===== 自动攻击 =====
	local AutoAtk = GeneralTab:Section({Title = "自动攻击", Icon = "crosshair", Opened = false})
	M.AutoAtk = { enabled = false, range = 12 }
	AutoAtk:Toggle({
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
		end
	})
	M.makeNumberRow(AutoAtk, "攻击距离", 4, 40, 12, 1, function(v) M.AutoAtk.range = v end, 40)

	-- ===== 一键互动 =====
	local Interact = GeneralTab:Section({Title = "一键互动", Icon = "hand", Opened = false})
	Interact:Button({
		Title = "触发附近所有交互",
		Icon = "zap",
		Callback = function()
			local _, _, root = M.GetCharacter(M.LocalPlayer)
			if not root then return end
			local n = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled then
					local part = d.Parent
					local pos = part and part:IsA("BasePart") and part.Position
					if pos and (pos - root.Position).Magnitude <= 30 then
						pcall(function() d.HoldDuration = 0 end)
						pcall(function() fireproximityprompt(d) end)
						n = n + 1
					end
				end
			end
			pcall(function() M.WindUI:Notify({Title="互动", Content="触发了 "..n.." 个", Duration=3}) end)
		end
	})

	-- ===== 背景切换（点一下立即生效）=====
	-- Roblox 的 Image 只认 rbxassetid，外链 http 图一律不显示。
	-- 所以先用 HttpGet 下到本地，再交给执行器转成 asset 地址。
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
	-- 直接找到窗口背景的 ImageLabel 自己设图（WindUI 的 SetBackgroundImage 版本不一致，常常是空操作）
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
				-- 再兜一层：整个窗口里第一个大尺寸 ImageLabel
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

	-- 自建覆盖层：不依赖 WindUI 内部结构，保证一定看得见
	-- 渐变背景（纯代码绘制，任何执行器都能显示）
	function M.applyGrad(i)
		i = tonumber(i) or 1
		local g = M.BG_GRADS[i] or M.BG_GRADS[1]
		M.settings.bgGrad = i
		pcall(function()
			local main = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
			if not main then return end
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
		end)
		M.saveProfile()
	end

	function M.bgOverlayShow(uri, transparency)
		pcall(function()
			-- UIElements.Main 有时是包装表而不是 Instance，这里逐层取真实对象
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
			if not main then return false end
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
		return false
	end

	-- 背景调试：把每一步结果直接弹出来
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
		local ok = M.bgOverlayShow(uri, (tonumber(M.settings.windowTransparency) or 15) / 100)
		if ok then
			pcall(function() M.WindUI:Notify({Title = "背景", Content = "已应用 rbxassetid://" .. clean, Duration = 3}) end)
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
		local okShow = M.bgOverlayShow(url, tr)
		-- 不再自动退回渐变：图慢就慢慢等，切换后不会自己消失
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
			-- 窗口可能还没完全建好，等 1 秒再试一次
			for _ = 1, 6 do
				task.wait(0.2)
				applied = M.bgOverlayShow(url, tr)
				if applied then break end
			end
		end
		if not applied then
			-- 切换失败：保留原背景，只提示一次，不再覆盖成渐变
			pcall(function()
				M.WindUI:Notify({Title = "背景", Content = "这次没切成功，原来的还在（再点一次试试）", Duration = 3})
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
			end
		})
		VehicleSection:Slider({
			Title = "飞车速度",
			Value = {Min = 1, Max = 2000, Default = math.clamp(M.VehicleFly.speed, 1, 2000)},
			Step = 1,
			Callback = function(v) M.VehicleFly.speed = math.clamp(v, 1, 2000) end
		})
		VehicleSection:Toggle({
			Title = "显示飞车控制面板",
			Default = M.vehicleQuickShown,
			Callback = function(v)
				M.vehicleQuickShown = v
				M.createVehicleQuick()
			end
		})
		VehicleSection:Paragraph({
			Title = "版本说明",
			Desc = "V1 经典兼容｜V2 相机直控｜V3 加速减速。无需强制检测座位，优先控制当前/附近车辆。"
		})
		local GetSection = GeneralTab:Section({Title = "获取", Icon = "package", Opened = false})
		GetSection:Toggle({
			Title = "踏空行走",
			Default = false,
			Callback = function(v)
				if v then
					if not M.startAirWalk() then notifyGeneral("角色尚未加载") end
				else M.stopAirWalk() end
			end
		})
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


		local WaypointTools = GeneralTab:Section({Title = "标点传送", Icon = "map-pin", Opened = false})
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
				-- 存档清掉的同时，把对应的格子也删掉
				for slot, btn in pairs(waypointButtons) do
					pcall(function() btn:Destroy() end)
					pcall(function() btn:Remove() end)
					waypointButtons[slot] = nil
				end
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
			Default = false,
			Callback = function(v) M.setFastInteract(v, M.FastInteractConfig.distance, M.FastInteractConfig.instant) end
		})
		M.makeNumberRow(Interaction, "交互范围", 5, 200, M.FastInteractConfig.distance, 1, function(v)
			M.FastInteractConfig.distance = v
			if M.FastInteractConfig.enabled then M.setFastInteract(true, v, M.FastInteractConfig.instant) end
		end)
		Interaction:Button({
			Title = "立即触发范围内所有交互",
			Desc = "按上面的交互范围，把附近的按钮/拾取/门全部按一遍",
			Icon = "zap",
			Callback = function()
				local _, _, root = M.GetCharacter(M.LocalPlayer)
				if not root then return end
				local rng = tonumber(M.FastInteractConfig.distance) or 25
				local n = 0
				for _, d in ipairs(M.Workspace:GetDescendants()) do
					if d:IsA("ProximityPrompt") then
						local pos = M.getPromptPosition(d)
						if pos and (pos - root.Position).Magnitude <= rng then
							M.firePrompt(d)
							n = n + 1
						end
					elseif d:IsA("ClickDetector") then
						local pos = d.Parent and d.Parent:IsA("BasePart") and d.Parent.Position
						if pos and (pos - root.Position).Magnitude <= rng then
							pcall(function() fireclickdetector(d) end)
							n = n + 1
						end
					end
				end
				pcall(function()
					M.WindUI:Notify({Title = "交互", Content = "触发了 " .. n .. " 个", Duration = 3})
				end)
			end
		})
		Interaction:Toggle({
			Title = "快速交互（取消等待）",
			Default = false,
			Callback = function(v)
				M.FastInteractConfig.instant = v
				if M.FastInteractConfig.enabled then M.setFastInteract(true, M.FastInteractConfig.distance, v) end
			end
		})

		local TeleportTools = GeneralTab:Section({Title = "传送", Icon = "map-pin", Opened = false})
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
		local PlayerTools = GeneralTab:Section({Title = "玩家功能", Icon = "user", Opened = false})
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
		PlayerTools:Button({
			Title = "立即读取角色",
			Icon = "scan",
			Callback = function()
				local info = M.readRoleInfo()
				pcall(function() M.WindUI:Notify({Title="角色读取", Content=info, Duration=3}) end)
			end
		})
		PlayerTools:Button({
			Title = "传送到自己保存的位置",
			Icon = "map-pin",
			Callback = function()
				if M.RespawnConfig.lastCFrame then
					local char = M.LocalPlayer.Character
					if char then pcall(function() char:PivotTo(M.RespawnConfig.lastCFrame) end) end
				end
			end
		})

		local ServerTools = GeneralTab:Section({Title = "网络 / 服务器", Icon = "server", Opened = true})
		ServerTools:Paragraph({Title = "说明", Desc = "部分功能依赖游戏自身的服务器权限；客户端功能无法保证绕过服务器校验。"})
		ServerTools:Button({Title = "重新加入当前服务器", Icon = "refresh-cw", Callback = function() pcall(function() M.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, M.LocalPlayer) end) end})
		ServerTools:Button({Title = "重新加入游戏", Icon = "rotate-ccw", Callback = function() pcall(function() M.TeleportService:Teleport(game.PlaceId, M.LocalPlayer) end) end})



	end
	local __gok, __gerr = pcall(__buildGeneral)
	if not __gok then
		if M.bootLog then M.bootLog("通用页错误: " .. tostring(__gerr)) end
		warn("[Aiove] 通用页构建失败: " .. tostring(__gerr))
	end

	-- 除信息/UI设置/通用外的标签延后建，先把界面亮出来
	local function __buildRestTabs()
		-- 飞行 / 移动：两个独立页，排在 FPS 之后
		local FlightTab = M.mainWindow:Tab({Title = "飞行", Icon = "zap", Locked = false})
		local antiFlyToggle
		local Flight = FlightTab:Section({Title = "飞行", Icon = "zap", Opened = true})
		local MoveTab = M.mainWindow:Tab({Title = "移动", Icon = "move", Locked = false})
		local Movement = MoveTab:Section({Title = "移动", Icon = "move", Opened = true})
		noclipToggle = Movement:Toggle({
			Title = "穿墙",
			Default = M.PlayerConfig.noclip,
			Callback = function(v)
				M.PlayerConfig.noclip = v
				if v then M.startNoclip() else M.stopNoclip() end
				M.updateNoclipQuick()
			end
		})
		Movement:Toggle({
			Title = "显示穿墙控制面板",
			Default = M.noclipQuickShown,
			Callback = function(v)
				M.noclipQuickShown = v
				M.createNoclipQuick()
			end
		})
		Movement:Paragraph({
			Title = "穿墙",
			Desc = "开关式穿墙；采用角色部件缓存和低频校正，避免每帧遍历整个角色。"
		})
		Movement:Toggle({
			Title = "WalkSpeed启动移速",
			Default = M.PlayerConfig.walkEnabled,
			Callback = function(v) M.PlayerConfig.walkEnabled = v; if v then M.startWalkLoop() else M.stopWalkLoop() end end
		})
		M.makeNumberRow(Movement, "移动速度", 1, 1000, math.min(tonumber(M.PlayerConfig.walkSpeed) or 16, 1000), 1, function(v)
			M.PlayerConfig.walkSpeed = v
			M.Guard.CheckSpeed("walk", v)
		end, 10000)
		Movement:Toggle({
			Title = "无限跳跃",
			Default = M.PlayerConfig.infiniteJump,
			Callback = function(v)
				M.PlayerConfig.infiniteJump = v
				M.PlayerConfig.jumpEnabled = v
				if v then M.startJumpHandler() else M.stopJumpHandler() end
			end
		})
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
				else
					M.PlayerConfig.walkEnabled = false
					M.stopWalkLoop()
				end
			end
		})
		Movement:Slider({
			Title = "重力",
			Value = {Min = 0, Max = 300, Default = math.clamp(tonumber(workspace.Gravity) or 196.2, 0, 300)},
			Step = 1,
			Callback = function(v) workspace.Gravity = math.clamp(tonumber(v) or 196.2, 0, 300) end
		})



		Flight:Toggle({
			Title = "飞行",
			Default = M.PlayerConfig.flyEnabled,
			Callback = function(v)
				M.PlayerConfig.flyEnabled = v
				if v then M.startPlayerFly() else M.stopPlayerFly() end
				if antiFlyToggle and type(antiFlyToggle.SetState) == "function" then
					pcall(function() antiFlyToggle:SetState(M.PlayerConfig.flyAntiEnabled) end)
				end
			end
		})
		Flight:Toggle({
			Title = "低速平滑飞行（防拉回）",
			Desc = "把速度压到 120 以内并做平滑插值，服务器看到的是连续小步移动，不容易被拉回",
			Default = M.PlayerConfig.flySmooth,
			Callback = function(v) M.PlayerConfig.flySmooth = v end
		})
		Flight:Toggle({
			Title = "按镜头方向飞（自定义控制兼容）",
			Desc = "游戏换了控制模块、摇杆读不到时打开，抬头就往前飞",
			Default = M.PlayerConfig.flyByCamera,
			Callback = function(v) M.PlayerConfig.flyByCamera = v end
		})
		Flight:Toggle({
			Title = "统一悬浮窗（V1/V2/V3/防回拉）",
			Desc = "一个面板切换四种模式，含开始停止/加减速/输入速度",
			Default = M.UniPanel.shown,
			Callback = function(v)
				M.UniPanel.shown = v and true or false
				if v then M.createUniPanel() else M.destroyUniPanel() end
			end
		})
		Flight:Toggle({
			Title = "防回拉悬浮窗（旧）",
			Desc = "上升 / 停止 / 下降 / 加减速 / 关闭",
			Default = M.AntiFlyPanel.shown,
			Callback = function(v)
				M.AntiFlyPanel.shown = v
				if v then M.createAntiFlyPanel() else M.destroyAntiFlyPanel() end
			end
		})
		antiFlyToggle = Flight:Toggle({
			Title = "飞行（防回拉）",
			Default = M.PlayerConfig.flyAntiEnabled,
			Callback = function(v)
				if v then
					M.startAntiFly()
				else
					M.stopAntiFly()
				end
			end
		})
		Flight:Slider({
			Title = "飞行速度",
			Value = {Min = 10, Max = 1000, Default = math.clamp(M.PlayerConfig.flySpeed, 10, 1000)},
			Step = 1,
			Callback = function(v)
				M.PlayerConfig.flySpeed = math.clamp(v, 10, 1000)
				M.Guard.CheckSpeed("fly", M.PlayerConfig.flySpeed)
				-- 调飞行速度时自动弹出悬浮窗，和移动速度一致
				pcall(function()
					M.UniPanel.shown = true
					if M.createUniPanel then M.createUniPanel() end
				end)
			end
		})
		Movement:Input({
			Title = "飞行速度 · 手动输入",
			Desc = "输入范围 10 ~ 10000",
			Placeholder = tostring(M.PlayerConfig.flySpeed),
			Value = "",
			Callback = function(text)
				local n = tonumber(text)
				if n then
					M.PlayerConfig.flySpeed = math.clamp(n, 10, 10000)
					M.Guard.CheckSpeed("fly", M.PlayerConfig.flySpeed)
				end
			end
		})
		Flight:Dropdown({
			Title = "飞行版本",
			Values = {"飞行 V1", "飞行 V2", "飞行 V3（兼容）"},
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
		Flight:Toggle({
			Title = "V1 控制面板",
			Default = M.playerQuickShown,
			Callback = function(v)
				M.playerQuickShown = v
				if M.PlayerConfig.flyVersion == "飞行 V1" then M.createPlayerQuick() end
			end
		})
		Flight:Toggle({
			Title = "V2 悬浮窗",
			Default = M.playerV2QuickShown,
			Callback = function(v)
				M.playerV2QuickShown = v
				if M.PlayerConfig.flyVersion == "飞行 V2" then
					if v then M.createPlayerV2Quick() else M.destroyPlayerV2Quick() end
				end
			end
		})
		Movement:Paragraph({
			Title = "飞行版本说明",
			Desc = "V1：摇杆控制方向＋悬浮面板控制上升/下降。\nV2：完全使用手机摇杆，镜头俯仰控制上升/下降；可选飞行 V2 悬浮窗。"
		})

		local FPSTab = M.mainWindow:Tab({
			Title = "FPS",
			Icon = "crosshair",
			Locked = false
		})
		local Visual = FPSTab:Section({Title = "视觉", Icon = "eye", Opened = false})
		Visual:Toggle({
			Title = "ESP 总开关",
			Default = M.ESP.enabled,
			Callback = function(v)
				M.ESP.enabled = v
				if not v then for p in pairs(M.ESP.trackers) do M.removeESP(p) end else M.refreshESP() end
			end
		})
		Visual:Toggle({Title = "ESP 名字", Default = M.ESP.name, Callback = function(v) M.ESP.name = v end})
		Visual:Toggle({Title = "ESP 距离", Default = M.ESP.distance, Callback = function(v) M.ESP.distance = v end})
		Visual:Toggle({Title = "ESP 血量", Default = M.ESP.health, Callback = function(v) M.ESP.health = v end})
		Visual:Toggle({Title = "ESP 高亮", Default = M.ESP.highlight, Callback = function(v) M.ESP.highlight = v end})
		Visual:Toggle({Title = "ESP 追踪线", Default = M.ESP.tracer, Callback = function(v) M.ESP.tracer = v end})
		Visual:Slider({
			Title = "视觉线上下位置",
			Value = {Min = -500, Max = 200, Default = math.clamp(tonumber(M.ESP.tracerVertical) or 0, -500, 200)},
			Step = 10,
			Callback = function(v) M.ESP.tracerVertical = math.clamp(tonumber(v) or 0, -500, 200) end
		})
		Visual:Toggle({Title = "ESP 仅显示存活", Default = M.ESP.onlyAlive, Callback = function(v) M.ESP.onlyAlive = v; M.refreshESP() end})
		Visual:Toggle({Title = "人物轮廓（描边）", Default = M.ESP.outline, Callback = function(v) M.ESP.outline = v; M.refreshESP() end})
		Visual:Toggle({Title = "轮廓填充", Default = M.ESP.fill, Callback = function(v) M.ESP.fill = v; M.refreshESP() end})
		Visual:Toggle({Title = "碰撞箱（方块，默认关）", Default = M.ESP.box, Callback = function(v) M.ESP.box = v; M.refreshESP() end})
		Visual:Dropdown({Title = "轮廓颜色", Values = {"红色", "黄色", "绿色", "蓝色", "紫色", "白色", "黑色", "青色", "橙色"}, Value = M.ESP.color, Callback = function(v) M.ESP.color = v; M.refreshESP() end})
		Visual:Toggle({Title = "只显示可见目标", Default = M.ESP.visibleOnly, Callback = function(v) M.ESP.visibleOnly = v; M.refreshESP() end})
		Visual:Toggle({Title = "只显示敌人（非同队）", Default = M.ESP.onlyEnemies, Callback = function(v) M.ESP.onlyEnemies = v; M.refreshESP() end})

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
			fpsLabel.Text = "FPS --"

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
					-- 网络延迟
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
							pingLabel.Text = "PING --"
						end
					end
					-- 当前坐标
					if posLabel then
						local _, _, root = M.GetCharacter(M.LocalPlayer)
						if root then
							local p = root.Position
							posLabel.Text = string.format("X%d Y%d Z%d", math.floor(p.X), math.floor(p.Y), math.floor(p.Z))
						else
							posLabel.Text = "X-- Y-- Z--"
						end
					end
				end
			end)
		end
		PerfSection:Toggle({Title = "显示 FPS", Default = true, Callback = function(v)
			if v then startFpsMeter() else stopFpsMeter() end
		end})
		pcall(startFpsMeter)
		PerfSection:Paragraph({Title = "说明", Desc = "显示在屏幕右上角，颜色随帧率变化：绿 ≥50 / 黄 ≥30 / 红 <30。"})

		local RangeSection = FPSTab:Section({Title = "范围", Icon = "scan", Opened = true})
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


		local HitBoxSection = FPSTab:Section({Title = "攻击范围（碰撞箱）", Icon = "crosshair", Opened = true})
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

				-- 刀战图里飞行/穿墙最容易触发速度与穿墙检测，先关掉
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

		local CombatQuick = FPSTab:Section({Title = "战斗辅助", Icon = "crosshair", Opened = false})
		CombatQuick:Toggle({Title = "自瞄", Default = M.AimConfig.enabled, Callback = function(v) M.AimConfig.enabled = v end})
		CombatQuick:Toggle({Title = "自瞄 FOV", Default = M.AimConfig.showFov, Callback = function(v) M.AimConfig.showFov = v end})
		CombatQuick:Toggle({Title = "队伍检测", Default = M.AimConfig.teamCheck, Callback = function(v) M.AimConfig.teamCheck = v end})
		CombatQuick:Toggle({Title = "好友检测", Default = M.AimConfig.friendCheck, Callback = function(v) M.AimConfig.friendCheck = v end})
		CombatQuick:Toggle({Title = "墙壁检测", Default = M.AimConfig.wallCheck, Callback = function(v) M.AimConfig.wallCheck = v end})
		CombatQuick:Dropdown({Title = "瞄准部位", Values = {"头","胸","左手","右手","左腿","右腿"}, Value = M.AimConfig.targetPart, Callback = function(v) M.AimConfig.targetPart = v end})
		M.makeNumberRow(CombatQuick, "FOV大小", 1, 500, M.AimConfig.fov, 1, function(v) M.AimConfig.fov = v end)
		CombatQuick:Slider({Title = "平滑度", Value = {Min = 1, Max = 10, Default = math.floor(M.AimConfig.smoothness * 10)}, Step = 1, Callback = function(v) M.AimConfig.smoothness = v / 10 end})
		CombatQuick:Dropdown({Title = "目标模式", Values = {"准心最近", "距离最近", "血量最低"}, Value = M.AimConfig.targetMode, Callback = function(v) M.AimConfig.targetMode = v end})
		M.makeNumberRow(CombatQuick, "锁定距离", 10, 2000, M.AimConfig.maxDistance, 10, function(v) M.AimConfig.maxDistance = v end)
		CombatQuick:Dropdown({Title = "FOV 颜色", Values = {"红色", "黄色", "绿色", "蓝色", "紫色", "白色", "黑色", "青色", "橙色"}, Value = M.AimConfig.color, Callback = function(v) M.AimConfig.color = v end})
		CombatQuick:Slider({Title = "FOV 线宽", Value = {Min = 1, Max = 8, Default = M.AimConfig.fovThickness}, Step = 1, Callback = function(v) M.AimConfig.fovThickness = v end})
		CombatQuick:Toggle({Title = "显示准心", Default = M.AimConfig.showCrosshair, Callback = function(v) M.AimConfig.showCrosshair = v end})
		CombatQuick:Toggle({Title = "显示追踪线", Default = M.AimConfig.showTracer, Callback = function(v) M.AimConfig.showTracer = v end})
		CombatQuick:Toggle({Title = "预判", Default = M.AimConfig.prediction, Callback = function(v) M.AimConfig.prediction = v end})
		CombatQuick:Toggle({Title = "忽略死亡目标", Default = M.AimConfig.ignoreDead, Callback = function(v) M.AimConfig.ignoreDead = v end})


		pcall(function() M.mainWindow:Divider() end)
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


		local ExecuteTab = M.mainWindow:Tab({
			Title = "执行其它脚本",
			Icon = "terminal",
			Locked = false
		})

		-- ===== 绕过反作弊（独立页，放在「执行其它脚本」下面）=====
		local BypassTab = M.mainWindow:Tab({
			Title = "绕过反作弊",
			Icon = "shield",
			Locked = false
		})
		local AcSection = BypassTab:Section({Title = "绕过反作弊", Icon = "shield", Opened = true})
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
		M.makeNumberRow(AcSection, "飞行速度上限", 10, 2500, tonumber(M.settings.guardFly) or 600, 10, function(v)
			M.settings.guardFly = v
			M.Guard.maxFlySpeed = v
			M.saveProfile()
		end)
		AcSection:Toggle({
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
		AcSection:Toggle({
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
		AcSection:Slider({
			Title = "［隐身］延迟秒数",
			Value = {Min = 0, Max = 60, Default = math.clamp(tonumber(M.settings.stealthDelay) or 0, 0, 60)},
			Step = 1,
			Callback = function(v)
				M.settings.stealthDelay = math.clamp(tonumber(v) or 0, 0, 60)
				M.saveProfile()
			end
		})
		AcSection:Toggle({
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
		AcSection:Toggle({
			Title = "［扫描］关停检测脚本",
			Desc = "遍历整个 game，禁用名字含 anticheat/guard/detect/protect 的脚本",
			Default = M.settings.stealthScan and true or false,
			Callback = function(v)
				M.settings.stealthScan = v and true or false
				M.saveProfile()
				if v then pcall(M.AC.DisableLocalChecks) end
			end
		})
		AcSection:Toggle({
			Title = "［总防回拉］速度+传送+所有权",
			Desc = "一键开启三项回拉保护，关掉则全部关闭",
			Default = (M.AC.flags.speedFix and M.AC.flags.teleportFix and M.AC.flags.keepOwner) and true or false,
			Callback = function(v) M.AC.SetMasterRubberband(v) end
		})
		AcSection:Toggle({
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
		AcSection:Paragraph({
			Title = "［终极］统计",
			Desc = "已纠正拉回 " .. tostring(M.Ultra.corrections or 0) .. " 次 · 掉血抢救 " .. tostring(M.Ultra.saves or 0) .. " 次"
		})
		AcSection:Toggle({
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
		AcSection:Paragraph({
			Title = "［刀战］统计",
			Desc = "已拦截踢人调用 " .. tostring(M.KickGuard.blocked or 0) .. " 次 · 清除 data 标记 " .. tostring(M.DataGuard.cleaned or 0) .. " 个"
		})
		AcSection:Toggle({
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
			AcSection:Toggle({
				Title = item.title,
				Desc = item.desc,
				Default = M.AC.flags[item.key] and true or false,
				Callback = function(v) M.AC.SetFlag(item.key, v) end
			})
		end
		AcSection:Button({
			Title = "［全开］额外绕过",
			Icon = "check",
			Callback = function()
				M.AC.SetAllExtra(true)
				pcall(function() M.WindUI:Notify({Title="绕过反作弊", Content="额外项已全部开启", Duration=2}) end)
			end
		})
		AcSection:Button({
			Title = "［全关］额外绕过",
			Icon = "circle-x",
			Callback = function()
				M.AC.SetAllExtra(false)
				pcall(function() M.WindUI:Notify({Title="绕过反作弊", Content="额外项已全部关闭", Duration=2}) end)
			end
		})

		-- ===== 恶魔😈（左栏独立页，排在「绕过反作弊」下面）=====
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
		-- ============================================================
		-- ===== 扩展包 A 档（全部纯客户端，不新增逐帧循环）=====
		-- ============================================================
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

		-- 参数钳制：任何拿来当数字用的值都过这一层，杜绝 NaN / inf / 越界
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

		-- 冷却防抖：同名调用在 ms 毫秒内直接丢弃，防止远程刷太猛被踢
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

		-- 白名单 / 好友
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

		-- 自检报告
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

		-- 异常恢复标记：启动写、正常关闭删，下次启动有残留就提示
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

		-- 配置导出 / 导入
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

		-- 安全模式：把所有高危项拉回默认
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

		-- 预设分组（按 PlaceId）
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

		-- 功能索引（搜索 / 依赖检查共用）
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

		-- 依赖检查：前置没开就提示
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

		-- 使用统计
		function M.Ext.statsText()
			local sec = math.floor(os.clock() - M.Ext.sessionStart)
			local mm = math.floor(sec / 60)
			local ss = sec % 60
			local players = 0
			pcall(function() players = #M.Players:GetPlayers() end)
			return string.format("本次 %02d:%02d ｜ 在线 %d ｜ 日志 %d 条 ｜ 冷却拦截 %d 次",
				mm, ss, players, #M.Ext.logs, M.Ext.coolHits or 0)
		end

		-- 1 秒轻量循环（只做字符串比较和一次 ping 读取）
		task.spawn(function()
			while true do
				task.wait(1)
				M.Ext.tickCount = M.Ext.tickCount + 1
				-- 血量突变告警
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
				-- 延迟自适应（每 5 秒一次）
				if M.Ext.latencyAuto and M.Ext.tickCount % 5 == 0 then
					pcall(function()
						local ping = tonumber(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue())
						if ping and M.ESP then
							if ping > 200 then
								M.ESP.maxDistance = 150
							else
								M.ESP.maxDistance = 1000
							end
						end
					end)
				end
				-- ===== B 档：全部受开关控制，关闭时只做一次布尔判断 =====
				pcall(function()
					-- 玩家轨迹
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
					-- 反挂机微动
					if M.Ext.antiIdle and M.Ext.tickCount % 20 == 0 then
						if M.Ext.coolOk("idle", 15000) then
							local ch = M.LocalPlayer.Character
							local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
							if hrp then
								hrp.CFrame = hrp.CFrame * CFrame.new(math.random(-2, 2) * 0.05, 0, math.random(-2, 2) * 0.05)
							end
						end
					end
					-- 附近物品提示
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
					-- 命中预测（只算提示，不开火）
					if M.Ext.hitPredict and M.Ext.tickCount % 2 == 0 then
						local cam = workspace.CurrentCamera
						local target = M.SelectedPlayer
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

		-- ===== 扩展页 UI =====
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
			sec1:Toggle({
				Title = "延迟自适应（ping > 200 自动降 ESP 范围）",
				Desc = "高延迟时减少绘制，避免掉帧与误判",
				Default = EX.latencyAuto and true or false,
				Callback = function(v)
					EX.latencyAuto = v and true or false
					EX.log("延迟自适应", tostring(EX.latencyAuto))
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
					local t = M.SelectedPlayer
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

			-- 21. 传送点管理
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

			-- 22 / 24 / 26 / 27 / 28 开关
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

			-- 远程监听实现（只追加监听，不替换原逻辑）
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
		-- 打开脚本后默认显示“信息”一级分类。
		pcall(function() M.mainWindow:SelectTab(1) end)

		M.mainWindow:OnClose(function()
			-- 只同步状态；WindUI 原生 Mac 红色按钮负责真正关闭，黄色按钮负责最小化。
			M.isWindowOpen = false
		end)
		-- ===== 扩展（独立页）=====
			-- 合并进同一个「扩展」页：不再新建第二个标签
			local ExtraTab = M.ExtTabRef or M.mainWindow:Tab({Title = "扩展", Icon = "plus", Locked = false})
		-- ===== 云端音乐（函数放前面，UI 里只是调用）=====
		M.Music = { sound = nil, list = {}, url = "" }
		function M.musicEnsure()
			if M.Music.sound and M.Music.sound.Parent then return M.Music.sound end
			local snd = Instance.new("Sound")
			snd.Name = "AioveMusic"
			snd.Volume = 0.5
			snd.Looped = true
			snd.Parent = workspace
			M.Music.sound = snd
			return snd
		end
		function M.musicPlay(url)
			if not url or url == "" then return false, "没有地址" end
			if url:match("^https?://") then
				local fname = "AioveMusicTemp.mp3"
				local okDl, body = pcall(function() return game:HttpGet(url) end)
				if not okDl or type(body) ~= "string" or #body < 5000 then
					return false, "下载失败（网络或被挡）"
				end
				pcall(function() writefile(fname, body) end)
				local uri
				pcall(function() if getcustomasset then uri = getcustomasset(fname) end end)
				if not uri then return false, "执行器不支持本地音频，只能用 rbxassetid" end
				url = uri
			end
			M.Music.url = url
			local snd = M.musicEnsure()
			local ok, err = pcall(function()
				snd.SoundId = url
				snd:Play()
			end)
			if not ok then return false, tostring(err) end
			if not snd.IsPlaying and snd.TimeLength == 0 then
				return false, "音频没法播放（地址无效或被限制）"
			end
			return true
		end
		function M.musicStop()
			if M.Music.sound then pcall(function() M.Music.sound:Stop() end) end
		end
		function M.musicSearch(kw)
			if not kw or kw == "" then return {} end
			local ok, res = pcall(function()
				local u = "https://music.163.com/api/search/get/web?type=1&limit=8&s=" .. M.HttpService:UrlEncode(kw)
				return game:HttpGet(u)
			end)
			if not ok or type(res) ~= "string" then return {} end
			local done, data = pcall(function() return M.HttpService:JSONDecode(res) end)
			if not done or type(data) ~= "table" then return {} end
			local songs = data.result and data.result.songs or {}
			local out = {}
			for _, sg in ipairs(songs) do
				table.insert(out, {
					id = sg.id,
					name = tostring(sg.name),
					artist = (sg.artists and sg.artists[1] and tostring(sg.artists[1].name)) or "",
				})
			end
			M.Music.list = out
			return out
		end

			local ExtraSection = ExtraTab:Section({Title = "工具（FOV / 书签 / 准星 / 音乐）", Icon = "wrench", Opened = true})
			ExtraSection:Slider({
				Title = "视野 FOV",
				Desc = "默认 70，越大看得越广",
				Value = {Min = 40, Max = 120, Default = math.clamp(M.settings.fovValue, 40, 120)},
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
			ExtraSection:Input({
				Title = "搜歌（网易云）",
				Desc = "输入歌名或歌手，点下面按钮搜第一首并播放",
				Placeholder = "例如：周杰伦 晴天",
				Value = "",
				Callback = function(t) M.Music.keyword = tostring(t or "") end
			})
			ExtraSection:Button({
				Title = "搜索并播放第一首",
				Icon = "music",
				Callback = function()
					local list = M.musicSearch(M.Music.keyword or "")
					if #list == 0 then
						pcall(function() M.WindUI:Notify({Title="音乐", Content="没搜到（网络或接口被挡）", Duration=3}) end)
						return
					end
					local song = list[1]
					local url = "https://music.163.com/song/media/outer/url?id=" .. tostring(song.id) .. ".mp3"
					local ok, err = M.musicPlay(url)
					pcall(function()
						M.WindUI:Notify({
							Title = ok and "正在播放" or "播放失败",
							Content = ok and (song.name .. " - " .. song.artist) or tostring(err),
							Duration = 4,
						})
					end)
				end
			})
			ExtraSection:Input({
				Title = "直链播放",
				Desc = "支持 http(s) 音频直链；rbxassetid:// 也行",
				Placeholder = "https://...mp3",
				Value = "",
				Callback = function(t) M.Music.manual = tostring(t or "") end
			})
			ExtraSection:Button({
				Title = "播放这个直链",
				Icon = "play",
				Callback = function()
					local ok, err = M.musicPlay(M.Music.manual or "")
					pcall(function()
						M.WindUI:Notify({Title = ok and "播放中" or "失败", Content = ok and "已开始" or tostring(err), Duration = 3})
					end)
				end
			})
			ExtraSection:Button({
				Title = "音乐自检",
				Icon = "circle-alert",
				Callback = function()
					local lines = {}
					table.insert(lines, "HttpGet: " .. tostring(type(game.HttpGet)))
					table.insert(lines, "writefile: " .. tostring(type(writefile)))
					table.insert(lines, "getcustomasset: " .. tostring(type(getcustomasset)))
					pcall(function()
						M.WindUI:Notify({Title = "音乐自检", Content = table.concat(lines, "\n"), Duration = 8})
					end)
				end
			})
			ExtraSection:Button({
				Title = "停止播放",
				Icon = "square",
				Callback = function() M.musicStop() end
			})
			ExtraSection:Slider({
				Title = "音量",
				Value = {Min = 0, Max = 1, Default = 0.5},
				Step = 0.05,
				Callback = function(v)
					local snd = M.musicEnsure()
					pcall(function() snd.Volume = v end)
				end
			})
			ExtraSection:Button({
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
			ExtraSection:Button({
				Title = "保存当前位置为书签",
				Icon = "map-pin",
				Callback = function()
					local _, _, root = M.GetCharacter(M.LocalPlayer)
					if not root then return end
					M.settings.waypoints = M.settings.waypoints or {}
					local p = root.Position
					table.insert(M.settings.waypoints, {x = p.X, y = p.Y, z = p.Z})
					M.saveProfile()
					pcall(function()
						M.WindUI:Notify({Title = "书签", Content = "已保存第 " .. #M.settings.waypoints .. " 个位置", Duration = 3})
					end)
				end
			})
			ExtraSection:Button({
				Title = "传送到上一个书签",
				Icon = "move",
				Callback = function()
					local list = M.settings.waypoints or {}
					local wp = list[#list]
					if not wp then
						pcall(function() M.WindUI:Notify({Title = "书签", Content = "还没有书签", Duration = 2}) end)
						return
					end
					local _, _, root = M.GetCharacter(M.LocalPlayer)
					if root then
						pcall(function() root.CFrame = CFrame.new(Vector3.new(wp.x, wp.y + 3, wp.z)) end)
					end
				end
			})
			ExtraSection:Button({
				Title = "清空所有书签",
				Icon = "trash",
				Callback = function()
					M.settings.waypoints = {}
					M.saveProfile()
				end
			})
			ExtraSection:Toggle({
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
							g.Name = "AioveCrosshair"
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
	
	end
	task.spawn(function()
		task.wait(0.2)
		local ok, err = pcall(__buildRestTabs)
		if not ok and M.bootLog then M.bootLog("其余标签构建失败: " .. tostring(err)) end
	end)

		-- ===== 投稿反馈 =====
		local FeedbackTab = M.mainWindow:Tab({
			Title = "投稿反馈",
			Icon = "message-circle",
			Locked = false
		})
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
		aioveStopWaypointCycle()
		M.aioveDestroyWaypointTool()
		M.destroyPlayerQuick()
		M.destroyNoclipQuick()
		if clockConnection then pcall(function() clockConnection:Disconnect() end); clockConnection = nil end
		pcall(function() if InfoLiveConnection then InfoLiveConnection:Disconnect() end end)
		pcall(function() if ServerLiveConnection then ServerLiveConnection:Disconnect() end end)
		stopAirWalk()
		M.isWindowOpen = false
		M.mainWindow = nil
	end)
end
-- ============================================================
-- 内置兼容界面（WindUI 拉取失败 / CreateWindow 失败时的兜底）
-- 只依赖 Roblox 原生实例，任何执行器都能跑
-- ============================================================
-- 启动哨兵清理（必须在兼容界面之前定义）
        function M.clearBootSentinel()
	if M.__bootSentinel then
		pcall(function() M.__bootSentinel:Destroy() end)
		M.__bootSentinel = nil
	end
end

        M.fallbackGui = nil
        -- 启动提示：让用户确认"脚本真的跑了"
        function M.showBootToast(text)
	-- 优先放到 gethui / CoreGui：放 PlayerGui 会被部分游戏清空或盖住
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
			g.Name = "AioveBootTip" .. tostring(math.random(1000, 9999))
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

		-- 看门狗：10 秒内被游戏清掉就重建，确保能看见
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
	-- 永远先放 PlayerGui：Delta 的 gethui 可能是不渲染的隐藏容器，
	-- 放进去的表现就是"脚本跑了但屏幕上什么都没有"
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
	-- 父级可能被保护，逐个试，成功才继续
	local attached = false
	for _, cand in ipairs({ parent, M.LocalPlayer:FindFirstChildOfClass("PlayerGui"), game:GetService("CoreGui") }) do
		if cand then
			local ok = pcall(function() gui.Parent = cand end)
			if ok and gui.Parent then attached = true break end
		end
	end
	if not attached then
		warn("[Aiove HUB] 所有 GUI 父级都失败了，改用角色头顶提示")
		-- Aiove 兜底提示：GUI 全挂时至少在角色头顶显示一行字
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

	-- 右上角关闭按钮，避免面板卡住点不到下面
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

	-- 可滚动列表：按钮多了就在里面滑，不用拖整个面板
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
		return tostring(math.floor(M.PlayerConfig.flySpeed))
	end, function()
		return false
	end, function()
		M.PlayerConfig.flySpeed = math.clamp(M.PlayerConfig.flySpeed - 30, 10, 10000)
	end)

	makeButton("飞行速度 +30", function()
		return tostring(math.floor(M.PlayerConfig.flySpeed))
	end, function()
		return false
	end, function()
		M.PlayerConfig.flySpeed = math.clamp(M.PlayerConfig.flySpeed + 30, 10, 10000)
	end)

	makeButton("移动速度 -20", function()
		return tostring(math.floor(M.PlayerConfig.walkSpeed))
	end, function()
		return false
	end, function()
		M.PlayerConfig.walkSpeed = math.clamp(M.PlayerConfig.walkSpeed - 20, 1, 1000)
		if M.PlayerConfig.walkEnabled then M.startWalkLoop() end
	end)

	makeButton("移动速度 +20", function()
		return tostring(math.floor(M.PlayerConfig.walkSpeed))
	end, function()
		return false
	end, function()
		M.PlayerConfig.walkSpeed = math.clamp(M.PlayerConfig.walkSpeed + 20, 1, 1000)
		if M.PlayerConfig.walkEnabled then M.startWalkLoop() end
	end)

	makeButton("移动速度 开关", function()
		return M.PlayerConfig.walkEnabled and "开" or "关"
	end, function()
		return M.PlayerConfig.walkEnabled
	end, function()
		M.PlayerConfig.walkEnabled = not M.PlayerConfig.walkEnabled
		if M.PlayerConfig.walkEnabled then M.startWalkLoop() else M.stopWalkLoop() end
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

	makeButton("隐藏面板", function()
		return ""
	end, function()
		return false
	end, function()
		frame.Visible = false
	end)

	refresh()
	-- 隐藏后留一个 8px 的小抓手，避免彻底找不回来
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
		warn("[Aiove HUB] 主界面创建失败: " .. tostring(err))
		M.createFallbackUI()
	end
end

-- 配置恢复：必须放在所有配置表（ESP / 自瞄 / 移动 / 绕过反作弊）都定义之后
pcall(function()
	M.loadProfile()
	if M.ESP and M.ESP.enabled then M.refreshESP() end
	if M.PlayerConfig and M.PlayerConfig.walkEnabled then M.startWalkLoop() end
	if M.PlayerConfig and M.PlayerConfig.jumpEnabled then M.startJumpHandler() end
	-- 恢复上次的绕过反作弊额外项（改了就一直生效）
	if M.AC and M.AC.extra then M.AC.Refresh() end
	if M.AC and M.settings.demonMode then M.AC.SetDemon(true) end
end)

-- 切到后台 / 失去焦点时立刻存盘，避免直接杀进程丢配置
pcall(function()
	M.UserInputService.WindowFocusReleased:Connect(function()
		pcall(M.saveProfile)
	end)
end)

-- 游戏保护：激进模式（关掉保护）如果上次开了，这里恢复
pcall(function()
	if M.settings and M.settings.aggressive then
		M.GameGuard.enabled = false
	end
end)

-- 防踢 / 防封：默认开启（仅拦客户端能拦的部分）
pcall(function()
	M.KickGuard.enabled = (M.settings.kickGuard ~= false)
	if M.KickGuard.enabled then M.KickGuard.Start() end
end)

-- 防护 data 检查：默认开启
pcall(function()
	M.DataGuard.enabled = (M.settings.dataGuard ~= false)
	if M.DataGuard.enabled then M.DataGuard.Start() end
end)

-- 游戏保护：先把原始数值记下来，关脚本时还原
pcall(function()
	local _, hum = M.GetCharacter(M.LocalPlayer)
	if hum then
		M.GameGuard.Remember("walk", hum.WalkSpeed)
		M.GameGuard.Remember("jump", hum.JumpPower)
	end
	M.GameGuard.Remember("gravity", M.Workspace.Gravity)
end)

-- 反检测：脚本一启动就开，不用手动点
pcall(function() M.AC.Enable(true) end)

-- 锁血：按上次保存的状态恢复
pcall(function()
	M.God.enabled = (M.settings.godMode == true)
	if M.God.enabled then M.God.Start() end
end)

-- 终极防拉回：按上次保存的状态恢复
pcall(function()
	M.Ultra.enabled = (M.settings.ultra == true)
	if M.Ultra.enabled then M.Ultra.Start() end
end)

-- 全局功能保护：默认开启
pcall(function()
	if M.settings.guardOn == nil then M.settings.guardOn = true end
	M.Guard.enabled = M.settings.guardOn and true or false
	M.Guard.maxWalkSpeed = tonumber(M.settings.guardWalk) or 300
	M.Guard.maxFlySpeed = tonumber(M.settings.guardFly) or 600
	M.Guard.Start()
end)

-- 隐身模式：先关掉一波本地检测脚本，再决定是否延迟出界面
if M.settings.stealthScan and not M.AC.IsSafeMode() then
	pcall(M.AC.DisableLocalChecks)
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

-- 隐身模式不建哨兵，避免注入瞬间就多出一个 ScreenGui
pcall(function()
	if not (M.settings.stealthStart or M.settings.stealthGethui) then
		M.createBootSentinel()
	end
end)

	-- ===== 左上角血量（文字样式）=====
	M.HealthHud = { gui = nil, label = nil }
	function M.healthHudStart()
		pcall(function()
			if M.HealthHud.gui then return end
			local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = "AioveHealthHud"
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
					task.wait(0.25)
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

	-- ===== 右上角：功能开启卡片（带 ✕）=====
	M.TopRight = { gui = nil, list = nil, dismissed = {} }
	function M.topRightStart()
		pcall(function()
			if M.TopRight.gui then return end
			local parent = M.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if not parent then return end
			local g = Instance.new("ScreenGui")
			g.Name = "AioveTopRight"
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
			-- 最右上角：logo + 脚本名（彩虹渐变）
			local brand = Instance.new("Frame")
			brand.AnchorPoint = Vector2.new(1, 0)
			brand.Position = UDim2.new(1, -12, 0, 96)
			brand.Size = UDim2.fromOffset(120, 30)
			brand.BackgroundTransparency = 1
			brand.Parent = g
			local logo = Instance.new("Frame")
			logo.Size = UDim2.fromOffset(26, 26)
			logo.Position = UDim2.new(0, 0, 0.5, -13)
			logo.BackgroundColor3 = Color3.fromRGB(120, 255, 160)
			logo.BorderSizePixel = 0
			logo.Parent = brand
			Instance.new("UICorner", logo).CornerRadius = UDim.new(1, 0)
			local lt = Instance.new("TextLabel")
			lt.Size = UDim2.fromScale(1, 1)
			lt.BackgroundTransparency = 1
			lt.Font = Enum.Font.GothamBlack
			lt.TextSize = 9
			lt.TextColor3 = Color3.fromRGB(12, 14, 20)
			lt.Text = "AIEH"
			pcall(M.registerFontTarget, lt)
			lt.Parent = logo
			local name = Instance.new("TextLabel")
			name.Size = UDim2.fromOffset(92, 24)
			name.Position = UDim2.fromOffset(30, 2)
			name.BackgroundTransparency = 1
			name.Font = Enum.Font.GothamBold
			name.TextSize = 15
			name.TextXAlignment = Enum.TextXAlignment.Right
			name.TextColor3 = Color3.fromRGB(120, 255, 160)
			name.TextStrokeTransparency = 0.5
			name.Text = "Aiove HUB"
			pcall(M.registerFontTarget, name)
			name.Parent = brand
			task.spawn(function()
				local hue = 0
				while brand.Parent do
					hue = (hue + 0.012) % 1
					local c = Color3.fromHSV(hue, 0.85, 1)
					pcall(function()
						name.TextColor3 = c
						logo.BackgroundColor3 = c
					end)
					task.wait(0.06)
				end
			end)

			M.TopRight.gui, M.TopRight.list, M.TopRight.label = g, holder, lbl

			task.spawn(function()
				local lastSig = ""
				while M.TopRight.gui and M.TopRight.gui.Parent do
					task.wait(0.7)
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

	-- 记录所有开关状态（右上角统一显示）
	M.ActiveFeatures = {}
	function M.syncFeatures()
		local on = {}
		local function p(n, v) if v then on[n] = true end end
		-- 移动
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
		-- 透视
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
		-- 战斗
		p("自动攻击", M.AutoAtk and M.AutoAtk.enabled)
		p("锁定攻击", M.State and M.State.combatBlock)
		-- 防护
		p("锁血", M.God and M.God.enabled)
		p("防拉回", M.Ultra and M.Ultra.enabled)
		p("通用防回拉", M.GeneralPull and M.GeneralPull.enabled)
		p("绕反作弊", M.AC and M.AC.enabled)
		p("刀战防护", M.SwordGuard and M.SwordGuard.enabled)
		p("防踢", M.KickGuard and M.KickGuard.enabled)
		p("数据防护", M.DataGuard and M.DataGuard.enabled)
		-- 飞行方式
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

	-- 每次执行都把功能开关归零（UI 设置保留）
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
	pcall(M.trackLaunch)   -- 启动计数（静默，失败不影响）


-- 先尝试完整界面；失败才进入救援模式（兼容版 + 错误包）
-- 引导页先出来，用户看到"正在加载"之后，才开始加载 window
if M.settings.showSplash ~= false then pcall(M.splashShow) end
task.wait(0.12)          -- 让引导页真正画一帧
if M.bootLog then M.bootLog("引导页: " .. (M.Splash.gui and "已创建" or "创建失败")) end
pcall(M.splashStep, 12, "正在准备…")

local windOK = false
local skipWind = M.settings and M.settings.skipWindUI
if skipWind then
	pcall(M.splashStep, 90, "极速启动：使用内置面板")
else
pcall(M.splashStep, 30, "正在加载 UI 库…")
task.wait(0.05)                      -- 让进度条先动一格
pcall(function() windOK = M.loadWindUIAsync() end)
end

pcall(M.splashStep, 85, "正在创建界面…")
task.wait(0.05)                      -- 编译完先渲染一帧再建窗口

if windOK then
	local okWin, errWin = pcall(function()
		if M.createMainWindow then M.createMainWindow() end
	end)
	if not okWin and M.bootLog then M.bootLog("建窗口失败: " .. tostring(errWin)) end
	if M.bootLog then M.bootLog("已用 WindUI 建窗口") end
	pcall(M.splashStep, 100, "完成")
	M.splashWatchdog = false
	task.delay(0.4, function()
		pcall(M.splashHide)
		-- 等 WindUI 窗口真正画出来，再挂右上角/血量，避免界面还没出来就先冒字
		task.spawn(function()
			local ok = false
			for _ = 1, 40 do
				pcall(function()
					local mf = M.mainWindow and M.mainWindow.UIElements and M.mainWindow.UIElements.Main
					if mf and mf.Parent and mf.Visible ~= false and M.isWindowOpen then ok = true end
				end)
				if ok then break end
				task.wait(0.15)
			end
			pcall(M.healthHudStart)
			pcall(M.topRightStart)
			pcall(M.accountCard)
			if M.settings.hudHidden then pcall(M.hideAllHud) end
		end)
	end)
else
	-- 救援模式：启用兼容版，并发错误包
	pcall(function() M.rescueReport(M.WINDU_LOAD_ERR or "unknown") end)
	if M.bootLog then M.bootLog("救援模式：发送错误包并启用兼容版") end
end

if windOK then
	-- 完整界面已就绪；只有勾了「启动时同时显示救援面板」才额外显示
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
end

print("[Aiove] 载入完成：如果看到这行但没界面，说明游戏屏蔽了 ScreenGui")
-- 已移除第三方执行上报逻辑：脚本不再向外部服务器发送卡密、账号、JobId 或执行器信息。