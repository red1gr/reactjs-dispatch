export function useNuiEvent(eventName, callback) {
	window.addEventListener("message", (event) => {
		if (event.data?.action === eventName) {
			callback(event.data.data);
		}
	});
}

export function fetchNui(name, data = {}) {
  return new Promise((resolve, reject) => {
    function callback(event) {
      if (event.data && event.data.type === `${name}:response`) {
        window.removeEventListener('message', callback);
        resolve(event.data.payload);
      }
    }

    window.addEventListener('message', callback);

    fetch(`https://${GetParentResourceName()}/${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data),
    }).catch((error) => {
      window.removeEventListener('message', callback);
      reject(error);
    });
  });
}