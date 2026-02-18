local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Janitor = require(ReplicatedStorage.Packages.Janitor)
local BasicTemplate = require(script.Parent.BasicTemplate)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)

local UserProfile = {}
UserProfile.__index = UserProfile

local UseMock = false
local StoreName = "PlayerStore1"

type PlayerProfile = typeof(ProfileStore.New(StoreName):StartSessionAsync("", {}))

export type Profile = typeof(setmetatable(
	{} :: {
		Janitor: typeof(Janitor.new()),

		Player: Player,
		UserId: number,

		Profile: PlayerProfile,
		Data: typeof(BasicTemplate),
	},
	UserProfile
))

-- @param template: optional template to use for the profile, if not provided, the BasicTemplate will be used
function UserProfile.new(player: Player, template: typeof(BasicTemplate)?): Profile
	local self = setmetatable({}, UserProfile) :: Profile

	template = template or BasicTemplate

	local PlayerStore = ProfileStore.New(StoreName, template)

	self.Janitor = Janitor.new()

	self.Player = player
	self.UserId = player.UserId

	self.Data = nil
	self.Profile = nil

	-- Start setting up the profile

	if RunService:IsStudio() and UseMock then
		self.Profile = PlayerStore.Mock:StartSessionAsync(self.UserId, {
			Cancel = function()
				return self.Player.Parent ~= Players
			end,

			Release = function()
				self.Profile:EndSession()
			end,
		})
	else
		self.Profile = PlayerStore:StartSessionAsync(self.UserId, {
			Cancel = function()
				return self.Player.Parent ~= Players
			end,

			Release = function()
				self.Profile:EndSession()
			end,
		})
	end

	-- Very basic way to handle profile
	-- With a little customization here, but you can expand on this as needed for your game

	--[[
		CUSTOM FEATURES I ADDED:
			1 ‣ Janitor to handle cleanup of profile session end
			2 ‣ Data replication to the client (very cool, how it works: creates an instance of each data key in the profile, the UnReplicated table inside BasicTemplate (table is optional))
			3 ‣ 
	]]

	if self.Profile then
		self.Profile:Reconcile()
		self.Profile:AddUserId(self.UserId)

		self.Profile.OnSessionEnd:Connect(function()
			self.Janitor:Destroy()
			self.Data = nil
			self.Profile = nil
			self.Player:Kick("Profile Session End - Please Rejoin")
		end)

		self.Data = self.Profile.Data

		self.Janitor:Add(self.Profile, "Release")

		if player:IsDescendantOf(Players) then
			self.Janitor:Add(player.AncestryChanged:Connect(function() end))
		end
	end

	return self
end

return UserProfile
