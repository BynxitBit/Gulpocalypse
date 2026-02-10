local World = {}
World.__index = World

function World.new(width, depth)
    local self = setmetatable({}, World)
    self.width = width
    self.depth = depth
    return self
end

function World:draw(camera)
    -- Visible area
    local camX, camY = camera.x, camera.y
    local width = love.graphics.getWidth()
    local height = love.graphics.getHeight()
    
    -- Water
    love.graphics.setColor(0.1, 0.4, 0.6, 1)
    love.graphics.rectangle("fill", camX - width, 0, width * 3, self.depth + 10000)
    
    -- Void - darker overlays at the edges
    local safeWidth = 30000
    local fadeWidth = 20000
    
    -- Gradient mesh generation
    -- Left gradient
    local leftEdge = -safeWidth
    local leftStart = -safeWidth + fadeWidth
    
    if camX - width/2 < leftStart then
        local mesh = love.graphics.newMesh({
            {leftEdge, 0, 0, 0, 0, 0, 0, 1}, -- Black, full alpha
            {leftStart, 0, 0, 0, 0, 0, 0, 0}, -- Transparent
            {leftStart, self.depth + 500, 0, 0, 0, 0, 0, 0},
            {leftEdge, self.depth + 500, 0, 0, 0, 0, 0, 1}
        }, "fan", "static")
        love.graphics.draw(mesh)
        
        -- Solid void beyond edge
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", leftEdge - 10000, 0, 10000, self.depth + 500)
    end

    -- Right gradient
    local rightEdge = safeWidth
    local rightStart = safeWidth - fadeWidth
    
    if camX + width/2 > rightStart then
        local mesh = love.graphics.newMesh({
            {rightStart, 0, 0, 0, 0, 0, 0, 0},
            {rightEdge, 0, 0, 0, 0, 0, 0, 1},
            {rightEdge, self.depth + 500, 0, 0, 0, 0, 0, 1},
            {rightStart, self.depth + 500, 0, 0, 0, 0, 0, 0}
        }, "fan", "static")
        love.graphics.draw(mesh)
        
        -- Solid void beyond edge
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", rightEdge, 0, 10000, self.depth + 500)
    end

    -- Sky
    love.graphics.setColor(0.6, 0.8, 0.9, 1)
    love.graphics.rectangle("fill", camX - width, -5000, width * 3, 5000)

    -- Surface
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.line(camX - width, 0, camX + width * 2, 0)
    
    -- Floor
    love.graphics.setColor(0.1, 0.1, 0.2)
    love.graphics.rectangle("fill", camX - width, self.depth, width * 3, 1000)
    
    -- Eyes
    self:drawVoidEyes(camera, safeWidth)
    
    -- Warning
    local warningThreshold = safeWidth
    
    if math.abs(camera.x) > warningThreshold then
         love.graphics.setColor(1, 0, 0, 0.8)
         local font = love.graphics.getFont()
         local text = "TURN BACK"
         local scale = 3
         local textW = font:getWidth(text) * scale
         
         love.graphics.print(text, camera.x - textW/2, camera.y - 100, 0, scale, scale)
    end
end

function World:drawVoidEyes(camera, safeWidth)
    local camX = camera.x
    local camY = camera.y
    
    -- Draw if near edge
    if math.abs(camX) > safeWidth - 500 then
        
        local time = love.timer.getTime()
        
        for i = 1, 50 do
            -- Deterministic random based on index
            local seed = i * 1337
            
            -- Blink logic
            local blinkSpeed = 2 + (i % 3)
            local blink = math.sin(time * blinkSpeed + i)
            
            if blink < 0.98 then -- Blink
                local eyex, eyey
                
                -- Determine side
                local side = (camX > 0) and 1 or -1
                
                -- Calculate position
                local xBase = side * (safeWidth + 200)
                
                -- Vertical spread relative to camera
                eyey = camY + ( (i - 25) * 80 ) + math.sin(i)*100
                
                -- Horizontal jitter
                eyex = xBase + math.sin(i * 123) * 500
                
                -- Dynamic size
                local size = 15 + math.sin(i)*5
                
                -- Draw eye pair
                for pair = 0, 1 do
                    local ex = eyex + pair * (size * 2.5)
                    local ey = eyey
                    
                    -- Angle pupil towards player
                    local angle = math.atan2(camY - ey, camX - ex)
                    
                    -- Sclera
                    love.graphics.setColor(1, 0.2, 0.2, 0.8)
                    love.graphics.circle("fill", ex, ey, size)
                    
                    -- Pupil
                    love.graphics.setColor(0, 0, 0, 1)
                    local pupilOffset = size * 0.4
                    love.graphics.circle("fill", ex + math.cos(angle)*pupilOffset, ey + math.sin(angle)*pupilOffset, size * 0.3)
                end
            end
        end
    end
end

return World
