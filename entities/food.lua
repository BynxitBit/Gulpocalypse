local Food = {}
Food.__index = Food

function Food.new(x, y)
    local self = setmetatable({}, Food)
    self.x = x
    self.y = y
    self.radius = 5
    self.color = {0.2, 1, 0.2} -- Green
    
    -- Animation offset
    self.offset = math.random() * math.pi * 2
    return self
end

function Food:update(dt)
    -- Idle animation
    self.offset = self.offset + dt * 2
end

function Food:draw()
    love.graphics.setColor(self.color)
    
    -- Draw
    local r = self.radius + math.sin(self.offset) * 1
    love.graphics.circle("fill", self.x, self.y, r)
end

return Food
