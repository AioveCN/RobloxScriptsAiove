-- ============================================================
-- Aiove 诊断版：不依赖控制台，全部结果直接显示在屏幕上
-- 用法：在卡住的地图里执行，然后把这块面板截图发我
-- ============================================================
local Players = game:GetService("Players")
local lp = Players.LocalPlayer

local lines = {}
local function log(name, ok, extra)
	table.insert(lines, string.format("%s %s %s", ok and "✅" or "❌", name, extra and tostring(extra) or ""))
end

-- 先建面板（这一步失败就说明连 GUI 都建不出来）
local gui = Instance.new("ScreenGui")
gui.Name = "AioveDiag" .. tostring(math.random(1000, 9999))
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local parentUsed = "无"
local parent = lp:FindFirstChildOfClass("PlayerGui")
if parent then parentUsed = "PlayerGui"
else
	local ok, cg = pcall(function() return game:GetService("CoreGui") end)
	if ok and cg then parent = cg; parentUsed = "CoreGui" end
end
if not parent then
	pcall(function()
		if type(gethui) == "function" then parent = gethui(); parentUsed = "gethui" end
	end)
end
if parent then pcall(function() gui.Parent = parent end) end

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(300, 420)
frame.Position = UDim2.fromOffset(16, 60)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
frame.BackgroundTransparency = 0.05
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = frame

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -16, 1, -16)
label.Position = UDim2.fromOffset(8, 8)
label.BackgroundTransparency = 1
label.Font = Enum.Font.Code
label.TextSize = 11
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.TextColor3 = Color3.fromRGB(230, 230, 235)
label.Text = "检测中…"
label.Parent = frame

local function refresh()
	label.Text = table.concat(lines, "\n")
end

-- ===== 开始检测 =====
log("玩家", lp ~= nil, lp and lp.Name)
log("GUI父级", parent ~= nil, parentUsed)
log("GUI已挂载", gui.Parent ~= nil)

pcall(function()
	local n = "未知"
	if type(identifyexecutor) == "function" then
		local ok, v = pcall(identifyexecutor)
		if ok and type(v) == "string" then n = v end
	elseif type(getexecutorname) == "function" then
		local ok, v = pcall(getexecutorname)
		if ok and type(v) == "string" then n = v end
	end
	log("执行器", n ~= "未知", n)
end)

log("loadstring", type(loadstring) == "function")
log("readfile", type(readfile) == "function")
log("writefile", type(writefile) == "function")
log("getgenv", type(getgenv) == "function")
log("gethui", type(gethui) == "function")
log("hookfunction", type(hookfunction) == "function")
log("getrawmetatable", type(getrawmetatable) == "function")

-- 角色
local char = lp.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
log("角色", char ~= nil, char and char.Name)
log("Humanoid", hum ~= nil)
if hum then
	log("血量", true, string.format("%.0f/%.0f", hum.Health, hum.MaxHealth))
	log("WalkSpeed", true, string.format("%.0f", hum.WalkSpeed))
end

-- PlayerModule
pcall(function()
	local ps = lp:FindFirstChild("PlayerScripts")
	log("PlayerScripts", ps ~= nil)
	local pm = ps and (ps:FindFirstChild("PlayerModule") or ps:WaitForChild("PlayerModule", 3))
	log("PlayerModule", pm ~= nil)
	if pm then
		local controls = require(pm):GetControls()
		log("GetControls", controls ~= nil)
	end
end)

-- 配置读写
pcall(function()
	local path = "/sdcard/Aivoe脚本/配置.json"
	local ok = pcall(function() writefile(path, "{\"test\":1}") end)
	log("写/sdcard", ok, path)
	local back = nil
	pcall(function() back = readfile(path) end)
	log("读/sdcard", type(back) == "string" and #back > 0)
end)

-- 相机
pcall(function()
	local cam = workspace.CurrentCamera
	log("相机", cam ~= nil, cam and cam.Name)
end)

-- 遍历性能测试
pcall(function()
	local t0 = os.clock()
	local n = #workspace:GetDescendants()
	log("地图实例数", true, string.format("%d 个 / %.0f ms", n, (os.clock() - t0) * 1000))
end)

log("结论", true, "以上都✅说明执行器正常，问题在脚本内容")

refresh()

-- 每秒刷新一次，方便截图
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		refresh()
	end
end)
