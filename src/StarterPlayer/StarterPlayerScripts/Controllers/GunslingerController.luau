--!nonstrict
-- GunslingerController: khi Tay Súng Cao Bồi đang ở chế độ ngắm F (server đặt attribute GsJudgeMode),
-- liên tục gửi hướng tâm ngắm lên server để khóa mục tiêu, và xoay người theo tâm ngắm.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CameraController = require(script.Parent:WaitForChild("CameraController"))

local GunslingerController = {}

local SEND_INTERVAL = 0.07
local sendAction = nil
local acc = 0

function GunslingerController.Init(send)
	sendAction = send
	RunService.Heartbeat:Connect(function(dt)
		local char = Players.LocalPlayer.Character
		if not char or char:GetAttribute("GsJudgeMode") ~= true then
			acc = 0
			return
		end
		local aim = CameraController.GetAimDirection()
		if typeof(aim) ~= "Vector3" or aim.Magnitude < 0.05 then
			return
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			local flat = Vector3.new(aim.X, 0, aim.Z)
			if flat.Magnitude > 0.05 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
			end
		end
		acc += dt
		if acc >= SEND_INTERVAL and sendAction then
			acc = 0
			sendAction({ Action = "JudgeAim", AimDir = aim })
		end
	end)
end

return GunslingerController
