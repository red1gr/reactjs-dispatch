import { useEffect, useRef } from 'react';

// Subscribes once and always calls the latest callback.
export function useNuiEvent(eventName, callback) {
	const saved = useRef(callback);
	saved.current = callback;

	useEffect(() => {
		const listener = (event) => {
			if (event.data?.action === eventName) saved.current(event.data.data);
		};
		window.addEventListener('message', listener);
		return () => window.removeEventListener('message', listener);
	}, [eventName]);
}

export function fetchNui(name, data = {}) {
	return fetch(`https://${GetParentResourceName()}/${name}`, {
		method: 'POST',
		headers: { 'Content-Type': 'application/json; charset=UTF-8' },
		body: JSON.stringify(data),
	}).then((response) => response.json());
}
