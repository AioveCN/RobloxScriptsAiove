-- ============================================================
--  Aiove HUB 多线路加载器 v1（加速器 / 镜像环境兼容）
--  直接粘贴到执行器控制台运行；自动挑一条能通的线路
-- ============================================================
local RAW = "https://raw.githubusercontent.com/AioveCN/RobloxScriptsAiove/main/Aiove.lua"
local SOURCES = {
	"https://gh-proxy.com/" .. RAW,
	"https://ghproxy.net/" .. RAW,
	"https://ghfast.top/" .. RAW,
	"https://github.moeyy.xyz/" .. RAW,
	"https://gh.llkk.cc/" .. RAW,
	"https://gh-proxy.org/" .. RAW,
	"https://mirror.ghproxy.com/" .. RAW,
	"https://testingcf.jsdelivr.net/gh/AioveCN/RobloxScriptsAiove@main/Aiove.lua",
	"https://gcore.jsdelivr.net/gh/AioveCN/RobloxScriptsAiove@main/Aiove.lua",
	"https://cdn.jsdelivr.net/gh/AioveCN/RobloxScriptsAiove@main/Aiove.lua",
	"https://fastly.jsdelivr.net/gh/AioveCN/RobloxScriptsAiove@main/Aiove.lua",
	"https://raw.gitmirror.com/AioveCN/RobloxScriptsAiove/main/Aiove.lua",
	"https://cdn.statically.io/gh/AioveCN/RobloxScriptsAiove/main/Aiove.lua",
	RAW .. "?t=" .. tostring(os.time()),
	RAW,
}

local function httpAny(u)
	local ok, body = pcall(function() return game:HttpGet(u) end)
	if ok and type(body) == "string" and #body > 0 then return body end
	local reqs = {}
	if type(syn) == "table" and type(syn.request) == "function" then table.insert(reqs, syn.request) end
	if type(http) == "table" and type(http.request) == "function" then table.insert(reqs, http.request) end
	if type(http_request) == "function" then table.insert(reqs, http_request) end
	if type(request) == "function" then table.insert(reqs, request) end
	for _, fn in ipairs(reqs) do
		local ok2, r = pcall(fn, { Url = u, Method = "GET" })
		if ok2 and type(r) == "table" then
			local b = r.Body or r.body
			if type(b) == "string" and #b > 0 then return b end
		end
	end
	return nil
end

local function say(t)
	pcall(function() warn("[AioveLoader] " .. tostring(t)) end)
end

local body, used, lastLen
for _, u in ipairs(SOURCES) do
	local b = httpAny(u)
	if type(b) == "string" then
		lastLen = #b
		if #b > 100000 and b:find("Aiove", 1, true) then
			local fn = loadstring(b, "=AioveHUB")
			if type(fn) == "function" then
				body = b
				used = u
				break
			end
		end
	end
end

if not body then
	say("所有线路都不可用（最后返回长度：" .. tostring(lastLen) .. "）")
	pcall(function()
		game.StarterGui:SetCore("SendNotification", {
			Title = "Aiove HUB",
			Text = "加载失败：加速器/网络把线路都拦了，换个加速器节点再试",
			Duration = 6,
		})
	end)
	return
end

say("已选线路：" .. used .. "（" .. #body .. " 字节）")
local fn, err = loadstring(body, "=AioveHUB")
if type(fn) ~= "function" then
	say("编译失败：" .. tostring(err))
	return
end
local ok, runErr = pcall(fn)
if not ok then say("执行出错：" .. tostring(runErr)) end
