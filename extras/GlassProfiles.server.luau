-- Optional Script in ServerScriptService. Studio always uses session-only memory.
-- Treat these as private UI preferences only, never as authoritative player state.
local players=game:GetService("Players")
local storage=game:GetService("ReplicatedStorage")
local http=game:GetService("HttpService")
local studio=game:GetService("RunService"):IsStudio()
local store=if studio then nil else game:GetService("DataStoreService"):GetDataStore("LiquidGlass_UI_v1")
local remoteName="LiquidGlassProfiles"
if storage:FindFirstChild(remoteName) then return end

local function text(value,bytes)
    return type(value)=="string" and #value<=bytes and utf8.len(value)~=nil
end
local function validName(value)
    return text(value,96) and #value>0 and not value:find("^%s") and not value:find("%s$")
        and not value:find("%c") and utf8.len(value)<=24
end
local function unit(v)
    return type(v)=="number" and v>=0 and v<=1
end
local function hex(v)
    return type(v)=="string" and #v==6 and v:match("^%x+$")~=nil
end
local function dictionary(t,maxCount,accept)
    if type(t)~="table" then return false end
    local count=0
    for k,v in t do
        count+=1
        if count>maxCount or not text(k,128) or #k==0 or not accept(v,k) then return false end
    end
    return true
end
local function value(v)
    if type(v)=="boolean" then return true end
    if type(v)=="number" then return math.abs(v)<math.huge end
    if type(v)=="string" then return text(v,2048) end
    if type(v)~="table" then return false end
    if v.Color~=nil then
        return hex(v.Color) and unit(v.Transparency) and dictionary(v,2,function() return true end)
    end
    if #v>128 then return false end
    for i,s in v do
        if type(i)~="number" or i<1 or i>#v or not text(s,256) then return false end
    end
    return true
end
local keys={}
for _,item in Enum.KeyCode:GetEnumItems() do
    if item~=Enum.KeyCode.Unknown then keys[item.Name]=true end
end
local function theme(t,name)
    return validName(name) and dictionary(t,6,function(v,k)
        if k=="Color" or k=="Accent" or k=="SliderColor" then return hex(v) end
        return (k=="Tint" or k=="Blur" or k=="Power") and unit(v)
    end)
end
local function profile(t,name)
    return validName(name) and type(t)=="table" and t.Version==1 and validName(t.Theme)
        and dictionary(t,6,function() return true end)
        and dictionary(t.Values,512,value)
        and dictionary(t.Themes,24,theme)
        and dictionary(t.Favorites,512,function(v) return type(v)=="boolean" end)
        and dictionary(t.Keys,512,function(v) return v==false or keys[v]==true end)
end
local function validBook(blob)
    if not text(blob,128*1024) then return false end
    local ok,book=pcall(http.JSONDecode,http,blob)
    return ok and type(book)=="table" and validName(book.Active) and type(book.AutoSave)=="boolean"
        and dictionary(book,3,function() return true end) and dictionary(book.Profiles,12,profile)
        and book.Profiles[book.Active]~=nil
end

local sessions={}
players.PlayerRemoving:Connect(function(player) sessions[player]=nil end)
local function serve(player,session,action,namespace,version,blob)
    -- The server fixes the key to the invoking player. A namespace never selects another key.
    local key="u_"..player.UserId
    if action=="Read" then
        local all=if studio then session.data else store:GetAsync(key)
        local entry=all and all[namespace]
        return true,if entry then entry.rev else 0,entry and entry.blob,if studio then "Studio" else "DataStore"
    end
    if action~="Write" or type(version)~="number" or not validBook(blob) then return false,"invalid" end
    local problem
    local function update(all)
        all=all or {}
        local entry=all[namespace]
        if (if entry then entry.rev else 0)~=version then problem="stale" return nil end
        if not entry then
            local count=0
            for _ in all do count+=1 end
            if count>=6 then problem="full" return nil end
        end
        all[namespace]={rev=version+1,blob=blob}
        return all
    end
    if studio then
        local updated=update(session.data)
        if updated then session.data=updated end
    else
        store:UpdateAsync(key,update)
    end
    if problem then return false,problem end
    return true,version+1
end

local remote=Instance.new("RemoteFunction")
remote.Name=remoteName
remote.OnServerInvoke=function(player,action,namespace,version,blob)
    if player.Parent~=players or not validName(namespace) then return false,"invalid" end
    local now=os.clock()
    local burst=if studio then 50 else 8
    local session=sessions[player] or {tokens=burst,time=now,data={}}
    sessions[player]=session
    session.tokens=math.min(burst,session.tokens+(now-session.time)*(if studio then 8 else 0.5))
    session.time=now
    if session.busy or session.tokens<1 then return false,"busy" end
    session.tokens-=1
    session.busy=true
    local ok,success,result,data,mode=pcall(serve,player,session,action,namespace,version,blob)
    session.busy=false
    if not ok then return false,"unavailable" end
    return success,result,data,mode
end
remote.Parent=storage
