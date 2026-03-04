local Player = {}
Player.__index = Player

function Player.new(x, y)
    local self = setmetatable({}, Player)
    self.x = x or 0
    self.y = y or 0
    self.vx = 0
    self.vy = 0
    self.radius = 15

    -- Physics
    self.thrust = 1500
    self.maxSpeed = 800
    self.turnSpeed = 4
    self.friction = 0.5
    self.drag = 1.5

    self.color = {1, 0.8, 0.2}
    self.angle = 0

    -- Energy
    self.energy = 0
    self.maxEnergy = 100
    self.invincible = false

    -- Particles
    self.bubbles = {}
    self.splashes = {}
    self.prevY = y or 0
    self.bubbleTimer = 0

    return self
end

function Player:gainEnergy(amount)
    self.energy = math.min(self.energy + amount * 0.5, self.maxEnergy)
end

function Player:update(dt)
    -- Input handling
    if love.keyboard.isDown("left") or love.keyboard.isDown("a") then
        self.angle = self.angle - self.turnSpeed * dt
    end
    if love.keyboard.isDown("right") or love.keyboard.isDown("d") then
        self.angle = self.angle + self.turnSpeed * dt
    end

    local thrusting = false
    if love.keyboard.isDown("up") or love.keyboard.isDown("w") then
        thrusting = true
    end

    -- Energy regeneration
    if not love.keyboard.isDown("space") then
        self.energy = self.energy + 0.5 * dt
    end
    self.energy = math.max(0, math.min(self.energy, self.maxEnergy))

    -- Invincibility check
    self.invincible = (self.energy >= 90)

    -- World boundaries
    local safeWidth = 30000
    local fallThreshold = safeWidth + (safeWidth * 0.1)
    local depth = 3000

    -- Floor collision
    if math.abs(self.x) < fallThreshold then
        if self.y > depth - self.radius then
            self.y = depth - self.radius
            self.vy = math.min(0, self.vy)
        end
    end

    -- Physics state calculation
    local isUnderwater = (self.y > 0) and (math.abs(self.x) < fallThreshold)
    local gravity = 500

    local ax, ay = 0, 0

    if isUnderwater then
        -- Underwater physics
        if thrusting then
            local speedMult = 1

            -- Boost
            if love.keyboard.isDown("space") and self.energy > 0 then
                speedMult = 2.0
                self.energy = self.energy - 20 * dt
            end

            ax = math.cos(self.angle) * self.thrust * speedMult
            ay = math.sin(self.angle) * self.thrust * speedMult
        end

        -- Friction
        self.vx = self.vx * (1 - math.min(dt * self.friction, 1))
        self.vy = self.vy * (1 - math.min(dt * self.friction, 1))

        -- Cap max speed
        local speedSq = self.vx * self.vx + self.vy * self.vy
        local speed = math.sqrt(speedSq)
        if speed > 0 then
             self.vx = self.vx * (1 - math.min(dt * (speed / self.maxSpeed), 0.5))
             self.vy = self.vy * (1 - math.min(dt * self.friction, 1))
        end

    else
        -- Air/Void physics
        ay = gravity

        -- Reduced air control
        if thrusting then
             local airControl = 0.3
             ax = math.cos(self.angle) * self.thrust * airControl
             ay = ay + math.sin(self.angle) * self.thrust * airControl
        end
    end

    -- Apply acceleration
    self.vx = self.vx + ax * dt
    self.vy = self.vy + ay * dt

    -- Position update
    self.x = self.x + self.vx * dt
    self.y = self.y + self.vy * dt

    -- Surface splash detection (crossing y=0)
    if self.prevY < 0 and self.y >= 0 then
        self:emitSplash()
    elseif self.prevY >= 0 and self.y < 0 then
        self:emitSplash()
    end
    self.prevY = self.y

    -- Bubble emission while underwater and moving
    if isUnderwater then
        local speed = math.sqrt(self.vx * self.vx + self.vy * self.vy)
        if speed > 50 then
            self.bubbleTimer = self.bubbleTimer + dt
            local rate = 0.04 + (love.keyboard.isDown("space") and 0.02 or 0)
            while self.bubbleTimer >= rate do
                self.bubbleTimer = self.bubbleTimer - rate
                self:emitBubble()
            end
        end
    end

    -- Update bubbles
    for i = #self.bubbles, 1, -1 do
        local b = self.bubbles[i]
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        b.life = b.life - dt
        if b.life <= 0 then
            table.remove(self.bubbles, i)
        end
    end

    -- Update splashes
    for i = #self.splashes, 1, -1 do
        local s = self.splashes[i]
        s.x = s.x + s.vx * dt
        s.y = s.y + s.vy * dt
        s.vy = s.vy + 300 * dt -- gravity pulls splashes back down
        s.life = s.life - dt
        if s.life <= 0 then
            table.remove(self.splashes, i)
        end
    end
end

function Player:emitBubble()
    -- Emit from behind the player
    local tailX = self.x - math.cos(self.angle) * self.radius * 1.5
    local tailY = self.y - math.sin(self.angle) * self.radius * 1.5
    table.insert(self.bubbles, {
        x = tailX + math.random(-5, 5),
        y = tailY + math.random(-5, 5),
        vx = math.random(-20, 20),
        vy = math.random(-60, -20), -- drift upward
        life = math.random() * 0.8 + 0.4,
        maxLife = 1.2,
        r = math.random(2, 5),
    })
end

function Player:emitSplash()
    local count = math.floor(self.radius * 0.8 + 6)
    for i = 1, count do
        local angle = math.random() * math.pi -- upward half-circle
        local speed = math.random(80, 220)
        table.insert(self.splashes, {
            x = self.x + math.random(-self.radius, self.radius),
            y = 0,
            vx = math.cos(angle) * speed * (math.random() < 0.5 and 1 or -1),
            vy = -math.sin(angle) * speed,
            life = math.random() * 0.4 + 0.2,
            r = math.random(2, 6),
        })
    end
end

function Player:draw()
    -- Draw bubbles
    for _, b in ipairs(self.bubbles) do
        local alpha = (b.life / b.maxLife) * 0.5
        love.graphics.setColor(0.8, 0.95, 1, alpha)
        love.graphics.circle("line", b.x, b.y, b.r)
    end

    -- Draw splashes
    for _, s in ipairs(self.splashes) do
        local alpha = s.life * 2
        love.graphics.setColor(0.8, 0.95, 1, math.min(alpha, 0.8))
        love.graphics.circle("fill", s.x, s.y, s.r)
    end

    love.graphics.push()
    love.graphics.translate(self.x, self.y)
    love.graphics.rotate(self.angle)

    if self.invincible then
        love.graphics.setColor(1, 0, 1, 1) -- Purple for invincible
    else
        love.graphics.setColor(self.color)
    end

    -- Body
    love.graphics.ellipse("fill", 0, 0, self.radius * 1.5, self.radius)

    -- Tail
    local tailX = -self.radius * 1.5
    love.graphics.polygon("fill", tailX, 0, tailX - 10, -10, tailX - 10, 10)

    -- Eye
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("fill", self.radius * 0.8, -self.radius * 0.3, self.radius * 0.25)
    love.graphics.setColor(0, 0, 0)
    love.graphics.circle("fill", self.radius * 0.9, -self.radius * 0.3, self.radius * 0.1)

    love.graphics.pop()
end

function Player:drawUI()
    local barWidth = 400
    local barHeight = 20
    local x = (love.graphics.getWidth() - barWidth) / 2
    local y = love.graphics.getHeight() - 40

    -- Label
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.print("ENERGY", x, y - 18)

    -- Invincibility hint
    if self.energy > 70 then
        local hint = self.invincible and "SHIELD ACTIVE" or "Full energy = Shield"
        local hintAlpha = math.min((self.energy - 70) / 20, 1)
        if self.invincible then
            love.graphics.setColor(1, 0.4, 1, hintAlpha)
        else
            love.graphics.setColor(1, 1, 0.4, hintAlpha)
        end
        love.graphics.print(hint, x + barWidth - love.graphics.getFont():getWidth(hint), y - 18)
    end

    -- Background
    love.graphics.setColor(0.2, 0.2, 0.2, 0.8)
    love.graphics.rectangle("fill", x, y, barWidth, barHeight)

    -- Fill
    local fillWidth = (self.energy / self.maxEnergy) * barWidth
    local r, g, b = 0.2, 1, 0.2 -- Green (default)

    if self.invincible then
        r, g, b = 0.8, 0.4, 1 -- Purple
    elseif self.energy > 80 then
        r, g, b = 1, 0.2, 0.2 -- Red
    elseif self.energy > 50 then
        r, g, b = 1, 1, 0.2 -- Yellow
    end

    love.graphics.setColor(r, g, b)
    love.graphics.rectangle("fill", x, y, fillWidth, barHeight)

    -- Outline
    love.graphics.setColor(1, 1, 1)
    love.graphics.rectangle("line", x, y, barWidth, barHeight)
end

return Player
