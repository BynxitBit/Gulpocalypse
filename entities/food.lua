local Food = {}
Food.__index = Food

function Food.new(x, y)
    local self = setmetatable({}, Food)
    self.x = x
    self.y = y

    -- 1% chance of golden food
    self.golden = math.random() < 0.01

    if self.golden then
        self.radius = 8
        self.color = {1, 0.85, 0.1}
        self.growthBonus = 2.5
        self.energyBonus = 25
    else
        self.radius = 5
        self.color = {0.2, 1, 0.2}
        self.growthBonus = 0.5
        self.energyBonus = 5
    end

    -- Animation offset
    self.offset = math.random() * math.pi * 2
    return self
end

function Food:update(dt)
    self.offset = self.offset + dt * 2
end

function Food:draw()
    local r = self.radius + math.sin(self.offset) * 1

    if self.golden then
        -- Outer glow
        love.graphics.setColor(1, 0.9, 0.2, 0.25)
        love.graphics.circle("fill", self.x, self.y, r * 2.2)
        -- Core
        love.graphics.setColor(self.color)
        love.graphics.circle("fill", self.x, self.y, r)
        -- Sparkle lines
        local sparkleAlpha = (math.sin(self.offset * 3) + 1) / 2
        love.graphics.setColor(1, 1, 0.8, sparkleAlpha * 0.8)
        for i = 0, 3 do
            local a = self.offset + i * math.pi / 2
            love.graphics.line(
                self.x + math.cos(a) * (r + 2),
                self.y + math.sin(a) * (r + 2),
                self.x + math.cos(a) * (r + 6),
                self.y + math.sin(a) * (r + 6)
            )
        end
    else
        love.graphics.setColor(self.color)
        love.graphics.circle("fill", self.x, self.y, r)
    end
end

return Food
