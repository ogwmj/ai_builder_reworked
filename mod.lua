 
function data()

local function bridgeModifier (fileName, data)
	local isIron = fileName == "res/config/bridge/iron.lua"
	local isCement = fileName == "res/config/bridge/cement.lua"
	if isIron or isCement then -- increasing the pillar spacing to avoid collision, it seems that unlike building from the UI, the bridge does not check before dropping a pillar when building through the API
		data.pillarMinDist = 48 -- base is 18, setting equal to "pillarTargetDist" 
		--data.pillarTargetDist = 48
		data.pillarTargetDist = 64 -- base is 48
		if isIron then 
			data.speedLimit = 200.0 / 3.6 -- base is 180km/h, helps with defining a "very high speed" threashold of 200km/h
		end
	end
	if fileName == "res/config/bridge/cable.lua" then
		data.pillarMinDist = 81 -- setting this the same as suspension
		data.pillarMaxDist = 246
		data.pillarTargetDist  = 198
	end
	
	 
	return data
end

local function streetModifier(fileName, data)
	if fileName ==    "res/config/street/standard/country_small_one_way_new.lua" then 
		--debugPrint(data)
		data.materials.junctionBorder = {
			name = "street/country_new_large_border.mtl",		
			--size = { 9.0, 0.56 }
			size = { 24, 0.459 }				
		}
		data.materials.streetBorder = {
			name = "street/country_new_large_border.mtl",
			size = { 24, 0.459 }		
		}
	end
	--print("loaded",fileName)
	return data
end 

 
--local discoveredProduction = {}
--print("insantiating data, thethe discoveredProduction was ", discoveredProduction)
local function constructionModifier(filename, data) 
		
	if data.type=="INDUSTRY" then
		xpcall(function()
			--	print("Inspecting, ",filename,"the game.config was",game.config," the discoveredProduction was",discoveredProduction, "type=",type(data))
			--	debugPrint({industryData=data})
				local params = {} 
				params.seed =0
				--params.seed = nil
				params.state = {}
				params.state.groups ={}
				local result = data.updateFn(params)
				--debugPrint({rule=result.rule, stocks=result.stocks})
				--debugPrint(result.stocks)
				--local industryFileName = string.sub(filename,18, -1) 
			 
				local input = {} 
				for i, stock in pairs(result.stocks) do
					table.insert(input, stock.cargoType) 
				end 
				local output = {}
				local capacity = { }
				for cargoType , num in pairs(result.rule.output) do 
					table.insert(output, cargoType)
					table.insert(capacity, num*result.rule.capacity )
				end 
				table.insert(capacity,result.rule.capacity )
				local sourcesCount = {} 
				if not result.rule.input[1]   or #result.rule.input[1]  ==0 then 
					sourcesCount = { 0 } 
				else 
					for i =1, #result.rule.input do 
						for j =1, #result.rule.input[i] do 
							table.insert(sourcesCount, result.rule.input[i][j])
						end 
					end 
				end 
				--[[if #result.rule.input > 1 then 
					print("Adjusting sourcesCount for",filename)
					for i = 2, #result.rule.input do 
						for j = 1, #result.rule.input[i] do 
							sourcesCount[j]=sourcesCount[j]+result.rule.input[i][j]
						end 
					end 
					for i = 1, #sourcesCount do 
						sourcesCount[i]=sourcesCount[i]/#result.rule.input
					end 	
				end ]]--
				
				--discoveredProduction[industryFileName] = { input = input, output = output }
				--data.discoveredProduction =  { input = input, output = output }
				--debugPrint({ input = input, output = output, sourcesCount = sourcesCount , capacity = capacity})
				
				if #input == 0 then -- ui requires at least one entry (even though its not visible)
					input = {"NONE"}
				end 
				if #output == 0 then 
					output = {"NONE"}
				end 
				local function stringify(tab)
					for i=1, #tab do 
						tab[i]=tostring(tab[i])
					end 
					return tab
				end 
				
				-- hack - we hide the production data inside the params! 
				table.insert(data.params, {
					key = "inputCargoTypeForAiBuilder", -- verbose key to avoid collisions
					name = "inputCargoTypeForAiBuilder",
					values = input,
					yearFrom = 9999,
					yearTo = -1
				})
				table.insert(data.params, {
					key = "outputCargoTypeForAiBuilder",
					name = "outputCargoTypeForAiBuilder",
					values = output,
					yearFrom = 9999,
					yearTo = -1
				})
				table.insert(data.params, {
					key = "sourcesCountForAiBuilder",
					name = "sourcesCountForAiBuilder",
					values = stringify(sourcesCount),
					yearFrom = 9999,
					yearTo = -1
				})
				table.insert(data.params, {
					key = "capacityForAiBuilder",
					name = "capacityForAiBuilder",
					values = stringify(capacity),
					yearFrom = 9999,
					yearTo = -1
				})
				--debugPrint(data.params)
				--print("type data.params was ",type(data.params),"type data.params[1] was ",type(data.params[1]))
				--debugPrint({discoveredProductionInModifier=discoveredProduction})
				
				for i =1,#data.params do 
					assert(#data.params[i].values>0," values missing for "..data.params[i].key)
				end
				end,
				function(x) 
					print("And error was detected trying do discover production data for ",filename)
					print(x) 
					print(debug.traceback)
				end
			)
		end
		return data
	end
return {
		info = {
			minorVersion = 16,
			severityAdd = 'NONE',
			severityRemove = 'NONE',
			name = _('AI Builder'),
			description = _([[ 
AI builder	
The AI builder allows you to quickly build large transport networks in a few clicks. It has over 25,000 lines of code and a fuzzy-logic based route finding algorithm. 
Local bus services
Whenever the AI builder constructs a train station, ship port or airport, it will also construct a bus station with three lines to connect the town's residential, industrial and commercial areas.
Passenger Trains 
You can build inter-city passenger train connections, it will look for existing stations and extend existing lines where possible. 
New terminals are automatically added, and all existing routes are shifted to make way for the new connection. 
Cargo Trains 
Cargo routes share tracks were possible. They will not however, use passenger tracks as these are kept seperate. 
Trucks and roads
The AI builder looks to re-use existing roads where possible, and upgrade them. It will even take the original street network and "smooth" it out, the effect is subtle, but it mostly allows road vehicles to maintain their top speed. 
As of version 1.0 trucks are the only vehicle that will deliver "final" stage cargo to towns.
Highways 
There is an option to build highways between cities. I recommend the "2 lane elevated" option, as building ground level highways often end up conflicting with a lot of other things. If two highways cross then a junction (4 way stack interchange) is built automatically.
Ships 
Options to connect ships with passenger and freight are provided. Bear in mind there is no way to currently validate a connection until it has been built so sometimes these will fail and need to be rolled back, but I esimate they are successful about 90% of the time. 
Air 
Passenger air connections are also possible. As of version 1.0 there is no support for cargo freight.
Special features:
Era-specific parameters: 
The building parameters change through the eras, I have sub-divided them into 6 different eras roughly dividing the original eras. As time goes on the behaviour will change, for example rail-road grade-crossings are allowed in the early game but not in the late game. The early routes will focus on keeping level, later era routes will focus on keeping straight and minimising distance.
Spirals
If a large height difference is needed that would exceed the configured max gradient then spiral(s) will be built to allow height to be gained or lost. These are fully integrated into the terrain. 
Mods 
Currently the AI Builder only uses and understands vanilla assets. Unfortunately I had to hard code the production chains so non-vanilla industries will be ignored. 
If you want to use non-vanilla stations, then it is possible to build stations in advance and the AI builder will connect these stations with a route. I have provided options for building "elevated" and "underground" route building and these work with the modded elevated and underground stations. However, the AI builder is not able to do any upgrades to modded stations, such as adding tracks or electrification, so this will need to be done by hand.
Caution! 
I have seen a lot of crashes to desktop trying to get this to work! Save your games regularly and always make a save before beginning a new AI construction.
Update version 1.1
- added support for delivering cargo to towns with trains 
- added support for mod industries 
- added a new panel to manage transit within towns
Update version 1.2
- added support for trans-shipment of items using cargo ships, trucks will now extend the range of harbours making water transport more useful
Update version 1.3
- added a customisation button to allow some route choices to be made, including restricting traction types and allowing more track sharing
- new feature - grade seperated track junctions. This will be enabled by default in the late-Era-C period (game year 2000 onwards), but can be customised by choosing options in the new menu
Update version 1.4
- added a button on the rail/town panel to choose whether to build a terminus and override the default selection
- new feature - it is now possible to extend passenger rail lines from non-adjacent terminals, it will build a new grade seperated crossover
- new feature - merging two passenger rail lines into one where a connection is build between stations that act as a start/end point for two lines 
Update version 1.5
- new feature - Cargo aircraft! It works a bit differently to the other cargo transport modes as it requires using a pre-existing airport (it will not build airports), instead it will extend the airport at the back with cargo loading facilites on a 2nd taxiway, along with a cargo loading station for trucks. The cargo will be trans-shipped by road to destinations up to 4km away.
Update version 1.6
- new feature - Can now setup a town bus network independently from building a station, this is available in the towns panel 
- new feature - Upgrades panel, allows specific upgrades to be made to individual lines. Currently this is only for adding bus lanes and converting bus to tram and vice versa, but more will be added later
Update version 1.7
- new feature - Now supports the "Elevated Stations" mod by Lollus, if you have the mod installed and select the "elevated" option when building passenger lines then these stations will be used automatically for non-terminus station
- new feature - Route planner for passenger lines, can now build a multi-station line in one go by clicking on the towns. This even allows for quadruple track with express and local services!
Update version 1.8
- new feature - Now supports the "Underground Stations" mod that I created. If you have the mod installed and select the "underground" option when building train lines then these stations will be used automatically for non-terminus station.
- new feature - Route planner for highways - it is now possible to setup highway connections between multiple cities in one go
Update version 1.9 
- new feature - A new "straighten" panel to allow you to straighten out tracks, roads and highways to allow faster speeds 
Update version 1.10
- fix bug to do with global assignment
- fix bug trying to build depot connection 
Update version 1.11
- fix bugs that cause tracks/road to be built through each other
- add feature to directly set the vehicle climate option (auto detect remains the default but not always correctly identifies the vehicle set in use)
- add feature to allow "favourite" vehicles to restrict what the AI builder will buy to a user-defined list
- update to suppress use of "legacy" vehicle models where newer versions are available 
Update version 1.12
- numerous bug fixes 
- improvements to route finding 
- better logic around placement of train stations
- improved support for the multi terminal feature
Update version 1.13
- many bug fixes and optimisations
- add feature to use a "map mode" to choose new connections
Update version 1.14
- a number of quality improvments and several bugs fixed 
- new feature to support 400m platforms
Update version 1.15
- a major focus on fixing bugs
- rework the way water routes are setup to make it more likely to be successful
Update version 1.16
- new feature, with the help of an LLM I have created translations for all of the languages supported by TPF2 
- some other improvements and bug fixes
]]),
			tags = { 'Upgrade', 'Script Mod', 'Street', 'Track', 'AI' },
			authors = {
				{
					name = 'okeating',
					role = 'CREATOR',
				},
			},
			params = {}
		},


		
	

		runFn = function (settings, modParams)
			
	
			addModifier( "loadBridge", bridgeModifier )
			--addModifier("loadModel",modelModifier)
			addModifier("loadStreet", streetModifier)
			addModifier("loadConstruction",constructionModifier)
			if game then 
				if not game.aiBuilderSettings then 
					game.aiBuilderSettings = {}
				end 
				game.aiBuilderSettings.vehicles = settings.vehicles 
				if game.config then 
					game.config.vehicles = settings.vehicles 
				end
			end 
			modParams.vehicles = settings.vehicles 
		end,
		postRunFn = function(settings, params)
			--print("postRunFn the game config was",game.config, " discoveredProduction was ",discoveredProduction)
			if game and game.config then 
				game.config.vehicles = settings.vehicles 
			end
		end
	}
end