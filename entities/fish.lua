local Fish = {}
Fish.__index = Fish

function Fish.new(x, y, r, predator)
    local self = setmetatable({}, Fish)
    self.x = x
    self.y = y
    self.radius = r
    self.predator = predator or false
    
    -- Movement
    self.vx = math.random(-100, 100)
    self.vy = math.random(-50, 50)
    self.speed = math.random(50, 200)
    
    if self.predator then
        self.color = {0.8, 0.2, 0.2} -- Red
        self.speed = self.speed * 1.5
    else
        self.color = {0.2, 0.6, 0.8} -- Blue
    end
    
    return self
end

function Fish:update(dt, player)
    -- Basic movement
    self.x = self.x + self.vx * dt
    self.y = self.y + self.vy * dt

    -- Random movement
    if math.random() < 0.01 then
        self.vx = math.random(-100, 100)
        self.vy = math.random(-50, 50)
    end
    
    -- Chase player if predator close, flee if prey and player is larger
    if player then
        local dist = math.sqrt((self.x - player.x) ^ 2 + (self.y - player.y) ^ 2)
        if self.predator then
            if dist < 500 and player.radius < self.radius then
                local angle = math.atan2(player.y - self.y, player.x - self.x)
                self.vx = math.cos(angle) * self.speed
                self.vy = math.sin(angle) * self.speed
            end
        else
            if dist < 400 and player.radius > self.radius then
                -- Flee
                local angle = math.atan2(self.y - player.y, self.x - player.x)
                self.vx = math.cos(angle) * self.speed * 1.3
                self.vy = math.sin(angle) * self.speed * 1.3
            end
        end
    end
end

function Fish:draw()
    love.graphics.setColor(self.color)
    
    -- Body
    love.graphics.circle("fill", self.x, self.y, self.radius)
    
    -- Tail
    local angle = math.atan2(self.vy, self.vx)
    local tailX = self.x - math.cos(angle) * self.radius * 1.5
    local tailY = self.y - math.sin(angle) * self.radius * 1.5
    
    love.graphics.polygon("fill", 
        tailX, tailY, 
        tailX - math.cos(angle + 0.5)*10, tailY - math.sin(angle + 0.5)*10,
        tailX - math.cos(angle - 0.5)*10, tailY - math.sin(angle - 0.5)*10
    )
    
    -- Eye
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("fill", self.x + math.cos(angle)*self.radius*0.5, self.y + math.sin(angle)*self.radius*0.5, self.radius * 0.3)
    love.graphics.setColor(0, 0, 0)
    love.graphics.circle("fill", self.x + math.cos(angle)*self.radius*0.6, self.y + math.sin(angle)*self.radius*0.6, self.radius * 0.1)
end

return Fish
