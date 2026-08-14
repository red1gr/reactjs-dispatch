
function SendReactMessage(action, data)
  SendNUIMessage({action = action, data = data})
end

RegisterNUICallback("closeBox", function(_, cb)
	print('closeBox called.')
  toggleNuiFrame(false)
  cb({})
end)

