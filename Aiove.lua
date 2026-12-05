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
M.VERSION = "v.LFG.0.1.131"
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
			closeBtn.TextSize = 14
			closeBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
			closeBtn.Text = "✕"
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
	-- 1) 先试本地缓存（命中后秒开，弱网/被墙也能用）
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
		return nil, "无法获取 UI 库源码（网络受限 / 无 HttpGet）"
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
	local esColor = M.GetColor(M.ESP.color or "绿色")
	pcall(function()
		if M.Ext and M.Ext.isFriend and M.Ext.isFriend(player) then
			esColor = Color3.fromRGB(255, 170, 200)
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
	bill.Size = UDim2.fromOffset(220, 58)
	bill.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
	bill.Adornee = root
	bill.Parent = playerGui

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 26)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 14
	name.TextStrokeTransparency = 0.15
	name.Parent = bill
	local info = Instance.new("TextLabel")
	info.BackgroundTransparency = 1
	info.Position = UDim2.fromOffset(0, 25)
	info.Size = UDim2.new(1, 0, 0, 25)
	info.Font = Enum.Font.Gotham
	info.TextSize = 12
	info.TextStrokeTransparency = 0.15
	info.Parent = bill

	local box
	if M.ESP.box then
		box = Instance.new("BoxHandleAdornment")
		box.Name = M.AC.RandomName()
		box.Adornee = root
		box.AlwaysOnTop = true
		box.ZIndex = 5
		box.Transparency = 0.82
		box.Size = Vector3.new(4, 6, 2)
		box.Parent = root
	end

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
	M.ESP.trackers[player] = {bill=bill, highlight=highlight, box=box, nameLabel=name, infoLabel=info, tracer=tracerLine, connections=connections}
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
			local color = fug and Color3.fromRGB(255, 60, 60) or M.TeamColors[team] or Color3.fromRGB(0, 255, 120)
			local teamName = fug and "逃犯" or M.TeamNames[team] or (team or "未知")
			local _, _, myRoot = M.GetCharacter(M.LocalPlayer)
			local distance = myRoot and math.floor((myRoot.Position - root.Position).Magnitude) or 0
			if t.bill then
				t.bill.Enabled = M.ESP.name or M.ESP.distance or M.ESP.health
				local n = t.nameLabel
				local inf = t.infoLabel
				if n then n.Text = "["..teamName.."] "..player.DisplayName; n.TextColor3=color; n.Visible=M.ESP.name end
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
			if t.box then t.box.Color3 = color; t.box.Visible = M.ESP.highlight and M.ESP.box end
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
		Title = "打开兼容面板",
		Desc = "WindUI 界面之外的内置面板，功能一样能用（救援模式用）",
		Icon = "box",
		Callback = function()
			pcall(function()
				if M.createFallbackUI then M.createFallbackUI() end
			end)
		end
	})
	SettingsSection:Button({
		Title = "关闭兼容面板",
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
		Title = "启动时同时显示兼容面板",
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
	title.Text = "Aiove HUB · 兼容模式"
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
	hint.Text = "WindUI 未加载：" .. tostring(M.WINDU_LOAD_ERR or "原因未知") .. "（功能全可用）"
	hint.Parent = frame

	local layoutY = 70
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
		b.Position = UDim2.fromOffset(10, layoutY)
		b.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamSemibold
		b.TextSize = 12
		b.TextColor3 = Color3.fromRGB(230, 230, 235)
		b.Text = label .. "：" .. state()
		b.Parent = frame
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
	-- 完整界面已就绪；只有勾了「启动时同时显示兼容面板」才额外显示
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