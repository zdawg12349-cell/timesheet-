platform.apiLevel = '2.4'
local W = platform.window
local fl = math.floor
local function S(x) return (fl(x/100)*60 + x%100)*60 end

local P = {{"Homeroom",800,805},{"Period 1",808,852},{"Period 2",855,939},{"Period 3",942,1026},
 {"Period 4",1029,1113},{"Period 5",1116,1142},{"Period 6",1145,1229},{"Period 7",1232,1316},
 {"Period 8",1319,1403},{"Period 9",1406,1450}}
for _,p in ipairs(P) do p[2]=S(p[2]) p[3]=S(p[3]) end
local START, STOP = P[1][2], P[#P][3]

local function all(s) return {s,s,s,s,s} end
local C = {
 all("Homeroom 230"),
 {"Algebra 235","Computers 234","Algebra 235","Algebra 235","Algebra 235"},
 {"US History 101","Algebra 235","US History 101","US History 101","US History 101"},
 all("Earth Sci 230"), all("English 233"), all("NT Survey 230"), all("Lunch - Cafeteria"),
 {"Computers 234","Chapel","Computers 234","Computers 234","Computers 234"},
 {"PE - Gym","US History 101","Study Hall 234","PE - Gym","Art 232"},
 {"Spanish 102A","Study Hall 233","Study Hall 233","Study Hall 230","Spanish 102A"}}
local DN = {"Mon","Tue","Wed","Thu","Fri","Sat","Sun"}

local tab, useOS, base, t0, day = 1, false, nil, 0, 1
local setting, sIn, sDay = false, "", 1
local tVal, tRun, tLast, down, done, tIn = 0, false, 0, false, false, ""

local function ms() return timer.getMilliSecCounter() end

local function now()
 if useOS then
  local t = os.date("*t")
  return t.hour*3600+t.min*60+t.sec, (t.wday+5)%7+1
 end
 if not base then return nil end
 local s = base + fl((ms()-t0)/1000)
 return s%86400, (day-1+fl(s/86400))%7+1
end

local function f2(s) s=fl(s) return string.format("%d:%02d", fl(s/60), s%60) end
local function f3(s) s=fl(s) return string.format("%d:%02d:%02d", fl(s/3600), fl(s%3600/60), s%60) end
local function fp(s) if s >= 3600 then return f3(s) end return f2(s) end
local function clk(s)
 local h, m = fl(s/3600), fl(s%3600/60)
 local ap = h >= 12 and "PM" or "AM"
 h = h%12 if h == 0 then h = 12 end
 return string.format("%d:%02d:%02d %s", h, m, fl(s%60), ap)
end

function on.construction()
 if os and os.date then
  local ok, t = pcall(os.date, "*t")
  if ok and type(t)=="table" and t.year and t.year >= 2024 then useOS = true end
 end
 if not useOS and not base then setting = true end
 timer.start(0.2)
end
function on.activate() timer.start(0.2) end
function on.save() if base then return {base=base, t0=t0, day=day} end end
function on.restore(d)
 if type(d)=="table" and d.t0 and ms() >= d.t0 then
  base, t0, day, setting = d.base, d.t0, d.day, false
 end
end

function on.timer()
 if tRun then
  local m = ms(); local d = m - tLast; tLast = m
  if down then
   tVal = tVal - d
   if tVal <= 0 then tVal, tRun, done = 0, false, true end
  else tVal = tVal + d end
 end
 W:invalidate()
end

local function tabTo(i) tab = (i-1)%3+1 setting = false W:invalidate() end
function on.tabKey() tabTo(tab+1) end
function on.backtabKey() tabTo(tab-1) end
function on.arrowRight() if setting then sDay = sDay%5+1 else tabTo(tab+1) end W:invalidate() end
function on.arrowLeft() if setting then sDay = (sDay-2)%5+1 else tabTo(tab-1) end W:invalidate() end

function on.charIn(ch)
 if setting then
  if ch:match("^%d$") then sIn = (sIn..ch):sub(-6) end
 elseif ch == "s" or ch == "S" then
  setting, sIn = true, ""
 elseif tab == 3 and ch:match("^%d$") and not tRun then
  tIn = (tIn..ch):sub(-4)
  local n = tonumber(tIn)
  tVal = (fl(n/100)*60 + n%100)*1000
  down, done = tVal > 0, false
 end
 W:invalidate()
end

function on.enterKey()
 if setting then
  local n = tonumber(sIn)
  if n then
   local sc = 0
   if #sIn > 4 then sc = n%100 n = fl(n/100) end
   local h, m = fl(n/100), n%100
   if h < 24 and m < 60 and sc < 60 then
    base, t0, day, useOS, setting = h*3600+m*60+sc, ms(), sDay, false, false
   end
  elseif base or useOS then setting = false end
 elseif tab == 3 then
  if tRun then tRun = false
  else
   if tVal <= 0 then down, tVal = false, 0 end
   tRun, tLast, done, tIn = true, ms(), false, ""
  end
 end
 W:invalidate()
end

function on.backspaceKey()
 if setting then sIn = sIn:sub(1,-2)
 elseif tab == 3 and not tRun then tVal, tIn, down, done = 0, "", false, false end
 W:invalidate()
end
function on.escapeKey() setting = false W:invalidate() end
on.returnKey = on.enterKey
function on.mouseDown(x, y)
 if y < 26 then tabTo(fl(x/(W:width()/3))+1) else on.enterKey() end
end

local gw
local function ctr(gc, s, y, sz, st, r, g, b)
 gc:setFont("sansserif", st or "r", sz)
 gc:setColorRGB(r or 0, g or 0, b or 0)
 gc:drawString(s, (gw - gc:getStringWidth(s))/2, y, "top")
end

local function bar(gc, y, frac)
 frac = math.max(0, math.min(1, frac))
 gc:setColorRGB(200,200,200) gc:fillRect(20, y, gw-40, 10)
 gc:setColorRGB(0,120,50) gc:fillRect(20, y, (gw-40)*frac, 10)
end

function on.paint(gc)
 gw = W:width()
 local h = W:height()
 gc:setColorRGB(0,90,40) gc:fillRect(0,0,gw,24)
 local names = {"School","Period","Timer"}
 gc:setFont("sansserif","b",10)
 for i=1,3 do
  local x = (i-1)*gw/3
  if i == tab and not setting then
   gc:setColorRGB(255,255,255) gc:fillRect(x+3,3,gw/3-6,19) gc:setColorRGB(0,90,40)
  else gc:setColorRGB(255,255,255) end
  gc:drawString(names[i], x+(gw/3-gc:getStringWidth(names[i]))/2, 5, "top")
 end

 if setting then
  ctr(gc, "Set time HHMM or HHMMSS (24h)", 35, 11, "b")
  ctr(gc, (sIn == "" and "______" or sIn), 60, 24, "b", 0,90,40)
  ctr(gc, "< "..DN[sDay].." >  (arrows)", 105, 12, "b")
  ctr(gc, "Enter = OK   Tab/Esc = skip", 140, 9)
  return
 end

 local s, d = now()
 if tab < 3 and not s then
  ctr(gc, "Time not set", 60, 16, "b")
  ctr(gc, "Press S to set the time", 95, 11)
  return
 end
 if tab == 3 then
  local secs = down and math.ceil(tVal/1000) or fl(tVal/1000)
  if done then ctr(gc, "TIME'S UP!", 40, 16, "b", 200,0,0) end
  ctr(gc, fp(secs), 70, 24, "b", done and 200 or 0, 0, 0)
  ctr(gc, tRun and (down and "Counting down" or "Stopwatch") or "Paused", 115, 11, "b", 0,90,40)
  ctr(gc, "Type MMSS  Enter=start/pause", 145, 9)
  ctr(gc, "Del=reset  (Enter at 0 = stopwatch)", 162, 9)
  return
 end

 if d > 5 then
  ctr(gc, "Weekend - no school", 70, 16, "b")
 elseif s < START then
  ctr(gc, tab == 1 and "School starts in" or "Before school - Homeroom in", 40, 11, "b")
  ctr(gc, tab == 1 and f3(START-s) or fp(START-s), 65, 24, "b", 0,90,40)
 elseif s >= STOP then
  ctr(gc, "School's out!", 70, 16, "b", 0,90,40)
 elseif tab == 1 then
  ctr(gc, "School ends in", 35, 11, "b")
  ctr(gc, f3(STOP-s), 58, 24, "b", 0,90,40)
  local r = STOP - s
  ctr(gc, fl(r/3600).."h  "..fl(r%3600/60).."m  "..(r%60).."s", 100, 11)
  bar(gc, 125, (s-START)/(STOP-START))
  ctr(gc, "Out at 2:50 PM", 142, 9)
 else
  for i, p in ipairs(P) do
   if s < p[2] then
    ctr(gc, "Passing time - next:", 32, 11, "b")
    ctr(gc, p[1]..": "..C[i][d], 50, 11)
    ctr(gc, fp(p[2]-s), 75, 24, "b", 0,90,40)
    break
   elseif s < p[3] then
    ctr(gc, p[1], 30, 16, "b")
    ctr(gc, C[i][d], 55, 11)
    ctr(gc, fp(p[3]-s), 75, 24, "b", 0,90,40)
    ctr(gc, "left", 112, 10)
    bar(gc, 130, (s-p[2])/(p[3]-p[2]))
    if P[i+1] then ctr(gc, "Next: "..P[i+1][1].." - "..C[i+1][d], 146, 9) end
    break
   end
  end
 end
 gc:setFont("sansserif","r",9) gc:setColorRGB(90,90,90)
 local t = DN[d].." "..clk(s)
 gc:drawString(t, gw-gc:getStringWidth(t)-4, h-16, "top")
 gc:drawString(useOS and "auto clock" or "S=set time", 4, h-16, "top")
end
