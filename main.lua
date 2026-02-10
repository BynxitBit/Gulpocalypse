local Camera = require "systems.camera"
local World = require "world"
local Player = require "entities.player"
local Food = require "entities.food"
local Fish = require "entities.fish"

local world
local camera
local player
local foods = {}
local fishes = {}

-- Audio assets
local sfxEat
local sfxDeath
local musicNormal
local musicVoid

local gameState = "play" -- play/pause/gameover

function love.load()
    -- Stop music on game restart
    if musicNormal then musicNormal:stop() end
    if musicVoid then musicVoid:stop() end

    love.graphics.setBackgroundColor(0.53, 0.81, 0.92) -- Default sky color
    
    world = World.new(12000, 3000)
    player = Player.new(0, 200)
    camera = Camera.new()
    
    -- Reset entities
    foods = {}
    fishes = {}
    
    -- Load audio
    sfxEat = love.audio.newSource("audio/effect/eat.wav", "static")
    sfxDeath = love.audio.newSource("audio/effect/death.wav", "static")
    
    musicNormal = love.audio.newSource("audio/music/Rising Tide.mp3", "stream")
    musicVoid = love.audio.newSource("audio/music/Shadowlands 6 - The Pit.mp3", "stream")
    
    musicNormal:setLooping(true)
    musicVoid:setLooping(true)
    
    musicNormal:play()
    musicVoid:play()
    musicVoid:setVolume(0)
    
    -- Spawn initial food
    for i = 1, 1000 do
        local x = math.random(-30000, 30000)
        local y = math.random(0, world.depth)
        table.insert(foods, Food.new(x, y))
    end
    
    -- Spawn Red
    for i = 1, 150 do
        local x = math.random(-30000, 30000)
        local y = math.random(100, world.depth)
        local r = math.random(35, 60) -- Larger size
        table.insert(fishes, Fish.new(x, y, r, true))
    end
    
    -- Spawn Blue
    for i = 1, 190 do
        local x = math.random(-30000, 30000)
        local y = math.random(100, world.depth)
        local r = math.random(10, 30) -- Smaller size
        table.insert(fishes, Fish.new(x, y, r, false))
    end
    
    gameState = "play"
end

function love.update(dt)
    if gameState ~= "play" then return end

    player:update(dt)
    
    -- Music crossfade based on distance
    local dist = math.abs(player.x)
    local mixStart = 20000
    local mixEnd = 30000
    
    if dist < mixStart then
        musicNormal:setVolume(1)
        musicVoid:setVolume(0)
    elseif dist > mixEnd then
        musicNormal:setVolume(0)
        musicVoid:setVolume(1)
    else
        local t = (dist - mixStart) / (mixEnd - mixStart)
        musicNormal:setVolume(1 - t)
        musicVoid:setVolume(t)
    end
    
    -- Update entities and collision checks
    for i = #foods, 1, -1 do
        local f = foods[i]
        f:update(dt)
        
        -- Player vs food
        local dist = math.sqrt((player.x - f.x)^2 + (player.y - f.y)^2)
        if dist < player.radius + f.radius then
            player.radius = player.radius + 0.5
            player:gainEnergy(5)
            sfxEat:stop()
            sfxEat:play()
            table.remove(foods, i)
        end
    end
    
    -- Respawn food
    if #foods < 800 then
        local x = math.random(-30000, 30000)
        local y = math.random(0, world.depth)
        table.insert(foods, Food.new(x, y))
    end
    
    -- Player vs fish
    for i = #fishes, 1, -1 do
        local f = fishes[i]
        f:update(dt, player)
        
        local dist = math.sqrt((player.x - f.x)^2 + (player.y - f.y)^2)
        if dist < player.radius + f.radius then
            if player.radius > f.radius then
                -- Consume fish
                player.radius = player.radius + 2
                player:gainEnergy(20)
                sfxEat:stop()
                sfxEat:play()
                table.remove(fishes, i)
            elseif not player.invincible then
                -- Player death
                sfxDeath:play()
                print("Game Over")
                love.load()
                return
            end
        end
    end
    
    -- Respawn fish
    if #fishes < 300 then
        local x = math.random(-30000, 30000)
        local y = math.random(100, world.depth)
        local isPredator = math.random() < 0.44
        local r
        if isPredator then
            r = math.random(player.radius + 5, player.radius + 30)
        else
            r = math.random(10, math.max(10, player.radius - 5))
        end
        table.insert(fishes, Fish.new(x, y, r, isPredator))
    end
    
    camera:follow(player.x, player.y)
end

function love.draw()
    camera:set()
    
    world:draw(camera)
    
    -- Draw entities
    for _, f in ipairs(foods) do f:draw() end
    for _, f in ipairs(fishes) do f:draw() end
    
    player:draw()
    
    camera:unset()
    
    -- UI layer
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("W/A/D to move", 10, 10)
    love.graphics.print("Space to Boost", 10, 30)
    love.graphics.print("Size: " .. math.floor(player.radius), 10, 50)
    
    player:drawUI()
    
    if gameState == "pause" then
        drawPauseMenu()
    end
end

function love.keypressed(key)
    if key == "escape" then
        if gameState == "play" then
            gameState = "pause"
        elseif gameState == "pause" then
            gameState = "play"
        end
    end
end

function love.mousepressed(x, y, button)
    if gameState == "pause" and button == 1 then
        local w, h = love.graphics.getDimensions()
        local buttonW, buttonH = 200, 50
        local centerX = w / 2
        local startY = h / 2 - 50
        
        -- Check for buttons
        local function checkBtn(index)
            local btnY = startY + (index - 1) * (buttonH + 20)
            return x > centerX - buttonW/2 and x < centerX + buttonW/2 and
                   y > btnY and y < btnY + buttonH
        end
        
        if checkBtn(1) then -- Resume
            gameState = "play"
        elseif checkBtn(2) then -- Restart
            love.load()
        elseif checkBtn(3) then -- Exit
            love.event.quit()
        end
    end
end

function drawPauseMenu()
    local w, h = love.graphics.getDimensions()
    
    -- Overlay
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, w, h)
    
    -- Title
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("PAUSED", 0, h/2 - 150, w/2, "center", 0, 2, 2)
    
    -- Buttons
    local buttonW, buttonH = 200, 50
    local startY = h / 2 - 50
    
    local function drawBtn(index, text)
        local btnX = w/2 - buttonW/2
        local btnY = startY + (index - 1) * (buttonH + 20)
        
        -- Hover state
        local mx, my = love.mouse.getPosition()
        if mx > btnX and mx < btnX + buttonW and my > btnY and my < btnY + buttonH then
            love.graphics.setColor(0.3, 0.7, 0.9)
        else
            love.graphics.setColor(0.2, 0.5, 0.7)
        end
        
        love.graphics.rectangle("fill", btnX, btnY, buttonW, buttonH, 5)
        
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf(text, btnX, btnY + 15, buttonW, "center")
    end
    
    drawBtn(1, "Resume")
    drawBtn(2, "Restart")
    drawBtn(3, "Exit")
    
    -- Credits
    love.graphics.setColor(1, 1, 1, 0.8)
    local creditsY = h - 120
    love.graphics.printf("Engine: LÖVE (Love2D)", 0, creditsY, w, "center")
    love.graphics.printf("Music: \"Rising Tide\" & \"Shadowlands 6 - The Pit\" by Kevin MacLeod (incompetech.com)", 0, creditsY + 20, w, "center")
    love.graphics.printf("Licensed under Creative Commons: By Attribution 4.0", 0, creditsY + 40, w, "center")
    love.graphics.printf("SFX: Generated with bfxr.net", 0, creditsY + 60, w, "center")
end
