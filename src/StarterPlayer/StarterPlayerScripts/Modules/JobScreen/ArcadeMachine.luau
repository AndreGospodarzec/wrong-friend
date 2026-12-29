--!strict
-- Fix the machine: four lights flash in an order, and the player repeats it. First three, then four.

local JobSounds = require(script.Parent.JobSounds)
local ShopLook = require(script.Parent.Parent.ShopScreen.ShopLook)

local C = ShopLook.Colors
local COLORS = { C.Cyan, C.Pink, C.Gold, C.Green }
local NOTES = { 0, 4, 7, 12 }

local ArcadeMachine = {}

function ArcadeMachine.start(play: any)
	local buttons: { TextButton } = {}
	local glows: { UIShadow } = {}
	local ready = false
	local round, done, before = 1, 0, 0 -- "before" is how many answers earlier rounds had

	local function flash(index: number, seconds: number)
		JobSounds.note(NOTES[index])
		buttons[index].BackgroundColor3 = COLORS[index]
		glows[index].Enabled = true
		task.delay(seconds, function()
			glows[index].Enabled = false
			ShopLook.tween(buttons[index], 0.15, { BackgroundColor3 = COLORS[index]:Lerp(C.Panel, 0.72) })
		end)
	end

	local function showRound(wait: number)
		ready = false
		play.Say("Watch", C.Cyan)
		task.wait(wait)
		for index = 1, play.Show.Lengths[round] do
			if not play.IsOpen() then
				return
			end
			flash(play.Answers[before + index], 0.32)
			task.wait(0.5)
		end
		ready = true
		play.Say("Your turn", C.Text)
	end

	local function press(index: number)
		if not ready or not play.IsOpen() then
			return
		end
		flash(index, 0.12)
		if not play.Try(before + done + 1, index) then
			done = 0
			play.SetProgress(before)
			play.Say("Not that one. Watch again.", C.Gold)
			ready = false
			task.wait(0.9)
			showRound(0.2)
			return
		end
		done += 1
		play.SetProgress(before + done)
		if done < play.Show.Lengths[round] then
			return
		end
		ready = false
		if round == #play.Show.Lengths then
			play.Say("Fixed!", C.Green)
			return
		end
		before += done
		round, done = round + 1, 0
		play.Say("Right! Now one more light.", C.Green)
		task.wait(0.9)
		showRound(0.2)
	end

	for index, color in COLORS do
		local button = ShopLook.make("TextButton", {
			Name = `Light{index}`,
			AutoButtonColor = false,
			BackgroundColor3 = color:Lerp(C.Panel, 0.72),
			Position = UDim2.fromOffset(18 + (index - 1) % 2 * 126, 10 + (index - 1) // 2 * 104),
			Size = UDim2.fromOffset(114, 92),
			Text = "",
		}, play.Box)
		ShopLook.round(button, 16)
		ShopLook.outline(button, color, 3)
		glows[index] = ShopLook.glow(button, color, 16)
		glows[index].Enabled = false
		ShopLook.springy(button)
		button.Activated:Connect(function()
			press(index)
		end)
		buttons[index] = button
	end
	task.spawn(showRound, 0.7)
end

return ArcadeMachine
