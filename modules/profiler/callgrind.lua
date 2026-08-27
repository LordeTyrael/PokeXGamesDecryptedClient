-- chunkname: @/assets/modules/profiler/callgrind.klua

e_callgrind = {}

function e_callgrind.export(filename)
	local file = io.open(filename, "w+")

	file:write("events: Cycles\n")

	local functions = g_profiler.getFunctions()

	for _, pf in pairs(functions) do
		file:write("fl=" .. pf:getInfoShortSource() .. "\n")
		file:write("fn=" .. pf:getName() .. "\n")
		file:write(pf:getInfoLineDefined() .. " " .. pf:getSelfCycles() .. "\n")

		for f, lines in pairs(pf:getCalls()) do
			local cpf = g_profiler.getProfilerFunction(f)

			for line, data in pairs(lines) do
				file:write("cfl=" .. cpf:getInfoShortSource() .. "\n")
				file:write("cfn=" .. cpf:getName() .. "\n")
				file:write("calls=" .. data.count .. " " .. pf:getInfoLineDefined() .. "\n")
				file:write(line .. " " .. data.inclusiveCycles .. "\n")
			end
		end

		file:write("\n")
	end

	file:close()
end
