local httpService = game:GetService('HttpService')
local ThemeManager = {} do
	ThemeManager.Folder = 'LinoriaLibSettings'

	ThemeManager.Library = nil
	ThemeManager.BuiltInThemes = {
		['Default'] 		= { 1, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"1c1c1c","AccentColor":"ffcbcb","BackgroundColor":"141414","OutlineColor":"323232"}') },
		['BBot'] 			= { 2, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"1e1e1e","AccentColor":"7e48a3","BackgroundColor":"232323","OutlineColor":"141414"}') },
		['Fatality']		= { 3, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"1e1842","AccentColor":"c50754","BackgroundColor":"191335","OutlineColor":"3c355d"}') },
		['Jester'] 			= { 4, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"242424","AccentColor":"db4467","BackgroundColor":"1c1c1c","OutlineColor":"373737"}') },
		['Mint'] 			= { 5, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"242424","AccentColor":"3db488","BackgroundColor":"1c1c1c","OutlineColor":"373737"}') },
		['Tokyo Night'] 	= { 6, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"191925","AccentColor":"6759b3","BackgroundColor":"16161f","OutlineColor":"323232"}') },
		['Ubuntu'] 			= { 7, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"3e3e3e","AccentColor":"e2581e","BackgroundColor":"323232","OutlineColor":"191919"}') },
		['Quartz'] 			= { 8, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"232330","AccentColor":"426e87","BackgroundColor":"1d1b26","OutlineColor":"27232f"}') },
	}

	local Slots = {
		{ Id = 'OutlineColor',     Name = 'Outline' },
		{ Id = 'BlackColor',       Name = 'Border',          Lib = 'Black' },
		{ Id = 'WindowColor',      Name = 'Window',          Alpha = true },
		{ Id = 'BackgroundColor',  Name = 'Page background', Alpha = true },
		{ Id = 'PanelColor',       Name = 'Tab panel',       Alpha = true },
		{ Id = 'GroupboxColor',    Name = 'Groupbox',        Alpha = true },
		{ Id = 'MainColor',        Name = 'Background',      Alpha = true },
		{ Id = 'TextStrokeColor',  Name = 'Text stroke',     Alpha = true },
		{ Id = 'PlaceholderColor', Name = 'Placeholder text' },
		{ Id = 'FontColor',        Name = 'Text',            Alpha = true },
		{ Id = 'InlineColor',      Name = 'Inline' },
		{ Id = 'HoverColor',       Name = 'Hovered element' },
		{ Id = 'GradientColor',    Name = 'Gradient',        Alpha = true },
		{ Id = 'ElementColor',     Name = 'Element',         Alpha = true },
		{ Id = 'AccentColor',      Name = 'Accent',          Alpha = true },
	}

	-- indexes the save manager should not store in configs (themes own them)
	ThemeManager.IgnoreIndexes = {
		'ThemeManager_ThemeList', 'ThemeManager_CustomThemeList', 'ThemeManager_CustomThemeName',
		'ThemeManager_AlphaPreset', 'ThemeManager_BgImage', 'ThemeManager_BgImageAlpha', 'ThemeManager_BgImageTint',
	}
	for _, slot in ipairs(Slots) do table.insert(ThemeManager.IgnoreIndexes, slot.Id) end

	-- colours a theme does not define are derived from the ones it does, so old themes keep their look
	local function Derive(lib, colors, id)
		if id == 'InlineColor' then return colors.OutlineColor end
		if id == 'WindowColor' or id == 'PanelColor' then return colors.MainColor end
		if id == 'GroupboxColor' then return colors.BackgroundColor end
		if id == 'ElementColor' then return colors.MainColor end
		if id == 'HoverColor' then return colors.AccentColor end
		if id == 'GradientColor' then return lib:GetDarkerColor(colors.MainColor) end
		if id == 'TextStrokeColor' or id == 'BlackColor' then return Color3.new(0, 0, 0) end
		if id == 'PlaceholderColor' then return Color3.fromRGB(190, 190, 190) end
	end

	-- every layer of the window has its own transparency, so stacked layers do not add up to a solid wall
	local Presets = {
		['Custom']     = nil,
		['Solid']      = { WindowColor = 0, BackgroundColor = 0, PanelColor = 0, GroupboxColor = 0, MainColor = 0, ElementColor = 0, GradientColor = 0, TextStrokeColor = 0, FontColor = 0, AccentColor = 0 },
		['Soft glass'] = { WindowColor = 0.1, BackgroundColor = 0.15, PanelColor = 0.15, GroupboxColor = 0.15, MainColor = 0.1, ElementColor = 0.1, GradientColor = 0, TextStrokeColor = 0, FontColor = 0, AccentColor = 0 },
		['Glass']      = { WindowColor = 0.3, BackgroundColor = 0.35, PanelColor = 0.4, GroupboxColor = 0.4, MainColor = 0.3, ElementColor = 0.3, GradientColor = 0.2, TextStrokeColor = 0.2, FontColor = 0, AccentColor = 0 },
		['Ghost']      = { WindowColor = 0.6, BackgroundColor = 0.7, PanelColor = 0.8, GroupboxColor = 0.7, MainColor = 0.6, ElementColor = 0.55, GradientColor = 0.5, TextStrokeColor = 0.3, FontColor = 0, AccentColor = 0.1 },
		['Picture']    = { WindowColor = 0.85, BackgroundColor = 0.9, PanelColor = 0.92, GroupboxColor = 0.85, MainColor = 0.6, ElementColor = 0.6, GradientColor = 0.5, TextStrokeColor = 0, FontColor = 0, AccentColor = 0 },
	}

	function ThemeManager:ApplyTheme(theme)
		local customThemeData = self:GetCustomTheme(theme)
		local data = customThemeData or (self.BuiltInThemes[theme] and self.BuiltInThemes[theme][2])

		if not data then return end

		-- pass 1: colours stored in the theme, pass 2: derive the rest from them
		local colors = {}
		for _, slot in next, Slots do
			if type(data[slot.Id]) == 'string' then
				colors[slot.Id] = Color3.fromHex(data[slot.Id])
			end
		end
		for _, slot in next, Slots do
			if not colors[slot.Id] then
				colors[slot.Id] = Derive(self.Library, colors, slot.Id) or (Options[slot.Id] and Options[slot.Id].Value) or Color3.new(1, 1, 1)
			end
		end

		self.Applying = true
		for _, slot in next, Slots do
			if Options[slot.Id] then
				local t = nil
				if slot.Alpha then
					t = tonumber(data[slot.Id .. 'Transparency'])
					if t == nil then t = Options[slot.Id].Transparency end
				end
				Options[slot.Id]:SetValueRGB(colors[slot.Id], t)
			end
		end

		-- background picture stored with custom themes
		if Options.ThemeManager_BgImage and type(data.BackgroundImage) == 'string' then
			Options.ThemeManager_BgImage:SetValue(data.BackgroundImage)
		end
		if Options.ThemeManager_BgImageAlpha and tonumber(data.BackgroundImageTransparency) then
			Options.ThemeManager_BgImageAlpha:SetValue(tonumber(data.BackgroundImageTransparency))
		end
		self.Applying = false

		self:ThemeUpdate()
		self:UpdateBackgroundImage()
	end

	function ThemeManager:ThemeUpdate()
		-- This allows us to force apply themes without loading the themes tab :)
		for _, slot in next, Slots do
			local option = Options and Options[slot.Id]
			if option then
				self.Library[slot.Lib or slot.Id] = option.Value
				if slot.Alpha then
					self.Library.ColorTransparency[slot.Id] = option.Transparency or 0
				end
			end
		end

		self.Library.AccentColorDark = self.Library:GetDarkerColor(self.Library.AccentColor)
		self.Library:UpdateColorsUsingRegistry()
	end

	function ThemeManager:UpdateBackgroundImage()
		if not (Options and Options.ThemeManager_BgImage and self.Library.SetBackgroundImage) then return end
		local tint = Options.ThemeManager_BgImageTint and Options.ThemeManager_BgImageTint.Value or Color3.new(1, 1, 1)
		self.Library:SetBackgroundImage(Options.ThemeManager_BgImage.Value, Options.ThemeManager_BgImageAlpha.Value, tint)
	end

	function ThemeManager:LoadDefault()
		local theme = 'Default'
		local content = isfile(self.Folder .. '/themes/default.txt') and readfile(self.Folder .. '/themes/default.txt')

		local isDefault = true
		if content then
			if self.BuiltInThemes[content] then
				theme = content
			elseif self:GetCustomTheme(content) then
				theme = content
				isDefault = false;
			end
		elseif self.BuiltInThemes[self.DefaultTheme] then
			theme = self.DefaultTheme
		end

		if isDefault then
			Options.ThemeManager_ThemeList:SetValue(theme)
		else
			self:ApplyTheme(theme)
		end
	end

	function ThemeManager:SaveDefault(theme)
		writefile(self.Folder .. '/themes/default.txt', theme)
	end

	-- groupbox holds the theme list and saving, custom (optional) holds the colour slots
	function ThemeManager:CreateThemeManager(groupbox, custom)
		custom = custom or groupbox

		-- every slot: a label with a picker on the right, and a transparency bar where it makes sense
		for _, slot in ipairs(Slots) do
			local picker = custom:AddLabel(slot.Name):AddColorPicker(slot.Id, {
				Default = self.Library[slot.Lib or slot.Id] or Color3.new(1, 1, 1),
				Transparency = slot.Alpha and 0 or nil,
				Title = slot.Name,
			})
		end

		custom:AddDivider()
		custom:AddDropdown('ThemeManager_AlphaPreset', {
			Text = 'Transparency preset',
			Values = { 'Custom', 'Solid', 'Soft glass', 'Glass', 'Ghost', 'Picture' },
			Default = 1,
			Tooltip = 'Sets the transparency of the backgrounds, elements, text and accent in one go',
		})

		custom:AddDivider()
		custom:AddInput('ThemeManager_BgImage', {
			Text = 'Background image',
			Default = '',
			Placeholder = 'asset id, link or file',
			Tooltip = 'Shows behind the menu. Make Page background / Background transparent to see it',
		})
		custom:AddSlider('ThemeManager_BgImageAlpha', {
			Text = 'image transparency', Default = 0.5, Min = 0, Max = 1, Rounding = 2, Compact = true,
		})
		custom:AddLabel('Image tint'):AddColorPicker('ThemeManager_BgImageTint', { Default = Color3.new(1, 1, 1), Title = 'Image tint' })

		local ThemesArray = {}
		for Name, Theme in next, self.BuiltInThemes do
			table.insert(ThemesArray, Name)
		end

		table.sort(ThemesArray, function(a, b) return self.BuiltInThemes[a][1] < self.BuiltInThemes[b][1] end)

		groupbox:AddDropdown('ThemeManager_ThemeList', { Text = 'Theme list', Values = ThemesArray, Default = 1 })

		groupbox:AddButton('Set as default', function()
			self:SaveDefault(Options.ThemeManager_ThemeList.Value)
			self.Library:Notify(string.format('Set default theme to %q', Options.ThemeManager_ThemeList.Value))
		end)

		Options.ThemeManager_ThemeList:OnChanged(function()
			self:ApplyTheme(Options.ThemeManager_ThemeList.Value)
		end)

		groupbox:AddDivider()
		groupbox:AddInput('ThemeManager_CustomThemeName', { Text = 'Custom theme name' })
		groupbox:AddDropdown('ThemeManager_CustomThemeList', { Text = 'Custom themes', Values = self:ReloadCustomThemes(), AllowNull = true, Default = 1 })
		groupbox:AddDivider()

		-- save / load share a row, refresh / default share a row
		groupbox:AddButton('Save theme', function()
			self:SaveCustomTheme(Options.ThemeManager_CustomThemeName.Value)

			Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			Options.ThemeManager_CustomThemeList:SetValue(nil)
		end):AddButton('Load theme', function()
			self:ApplyTheme(Options.ThemeManager_CustomThemeList.Value)
		end)

		groupbox:AddButton('Refresh list', function()
			Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			Options.ThemeManager_CustomThemeList:SetValue(nil)
		end):AddButton('Set as default', function()
			if Options.ThemeManager_CustomThemeList.Value ~= nil and Options.ThemeManager_CustomThemeList.Value ~= '' then
				self:SaveDefault(Options.ThemeManager_CustomThemeList.Value)
				self.Library:Notify(string.format('Set default theme to %q', Options.ThemeManager_CustomThemeList.Value))
			end
		end)

		groupbox:AddButton('Reset colours to theme', function()
			local list = Options.ThemeManager_CustomThemeList.Value
			if list ~= nil and list ~= '' and self:GetCustomTheme(list) then
				self:ApplyTheme(list)
			else
				self:ApplyTheme(Options.ThemeManager_ThemeList.Value)
			end
		end)

		local function UpdateTheme()
			if self.Applying then return end
			self:ThemeUpdate()
		end

		for _, slot in ipairs(Slots) do
			Options[slot.Id]:OnChanged(UpdateTheme)
		end

		Options.ThemeManager_AlphaPreset:OnChanged(function()
			local preset = Presets[Options.ThemeManager_AlphaPreset.Value]
			if not preset then return end

			self.Applying = true
			for id, t in next, preset do
				Options[id]:SetValueRGB(Options[id].Value, t)
			end
			self.Applying = false
			self:ThemeUpdate()
		end)

		local pending = 0
		local function UpdateImage()
			if self.Applying then return end
			-- wait until typing / pasting stops so a link is not downloaded letter by letter
			pending += 1
			local mine = pending
			task.delay(0.6, function()
				if mine ~= pending then return end

				-- the picture sits behind the menu: let every layer that is still solid show it through
				if Options.ThemeManager_BgImage.Value ~= '' then
					self.Applying = true
					for id, t in next, Presets['Picture'] do
						local picker = Options[id]
						if picker and (picker.Transparency or 0) == 0 and t > 0 then
							picker:SetValueRGB(picker.Value, t)
						end
					end
					self.Applying = false
					self:ThemeUpdate()
				end

				self:UpdateBackgroundImage()
			end)
		end

		Options.ThemeManager_BgImage:OnChanged(UpdateImage)
		Options.ThemeManager_BgImageAlpha:OnChanged(UpdateImage)
		Options.ThemeManager_BgImageTint:OnChanged(UpdateImage)

		ThemeManager:LoadDefault()

		-- configs should not overwrite what the theme owns
		pcall(function()
			if self.Library.SaveManager and self.Library.SaveManager.SetIgnoreIndexes then
				self.Library.SaveManager:SetIgnoreIndexes(self.IgnoreIndexes)
			end
		end)
	end

	function ThemeManager:GetCustomTheme(file)
		if type(file) ~= 'string' or file == '' then
			return nil
		end

		local path = self.Folder .. '/themes/' .. file
		if not isfile(path) then
			return nil
		end

		local data = readfile(path)
		local success, decoded = pcall(httpService.JSONDecode, httpService, data)

		if not success then
			return nil
		end

		return decoded
	end

	function ThemeManager:SaveCustomTheme(file)
		if file:gsub(' ', '') == '' then
			return self.Library:Notify('Invalid file name for theme (empty)', 3)
		end

		local theme = {}

		for _, slot in next, Slots do
			theme[slot.Id] = Options[slot.Id].Value:ToHex()
			if slot.Alpha then
				theme[slot.Id .. 'Transparency'] = Options[slot.Id].Transparency or 0
			end
		end

		theme.BackgroundImage = Options.ThemeManager_BgImage.Value
		theme.BackgroundImageTransparency = Options.ThemeManager_BgImageAlpha.Value

		writefile(self.Folder .. '/themes/' .. file .. '.json', httpService:JSONEncode(theme))
	end

	function ThemeManager:ReloadCustomThemes()
		local list = listfiles(self.Folder .. '/themes')

		local out = {}
		for i = 1, #list do
			local file = list[i]
			if file:sub(-5) == '.json' then
				-- i hate this but it has to be done ...

				local pos = file:find('.json', 1, true)
				local char = file:sub(pos, pos)

				while char ~= '/' and char ~= '\\' and char ~= '' do
					pos = pos - 1
					char = file:sub(pos, pos)
				end

				if char == '/' or char == '\\' then
					table.insert(out, file:sub(pos + 1))
				end
			end
		end

		return out
	end

	function ThemeManager:SetLibrary(lib)
		self.Library = lib
	end

	function ThemeManager:BuildFolderTree()
		local paths = {}

		-- build the entire tree if a path is like some-hub/phantom-forces
		-- makefolder builds the entire tree on Synapse X but not other exploits

		local parts = self.Folder:split('/')
		for idx = 1, #parts do
			paths[#paths + 1] = table.concat(parts, '/', 1, idx)
		end

		table.insert(paths, self.Folder .. '/themes')
		table.insert(paths, self.Folder .. '/settings')

		for i = 1, #paths do
			local str = paths[i]
			if not isfolder(str) then
				makefolder(str)
			end
		end
	end

	function ThemeManager:SetFolder(folder)
		self.Folder = folder
		self:BuildFolderTree()
	end

	function ThemeManager:CreateGroupBox(tab)
		assert(self.Library, 'Must set ThemeManager.Library first!')
		return tab:AddLeftGroupbox('Themes')
	end

	function ThemeManager:ApplyToTab(tab)
		assert(self.Library, 'Must set ThemeManager.Library first!')
		local groupbox = self:CreateGroupBox(tab)
		self:CreateThemeManager(groupbox)
	end

	-- everything goes in the groupbox you pass (a second one is optional for the colour slots)
	function ThemeManager:ApplyToGroupbox(groupbox, custom)
		assert(self.Library, 'Must set ThemeManager.Library first!')
		self:CreateThemeManager(groupbox, custom)
	end

	ThemeManager:BuildFolderTree()
end

return ThemeManager
