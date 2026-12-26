// Uploads a screenshot to Fivemanage (now Arkser) from the server, so players never see the API key.
// Add to server.cfg:  set dispatch_api_key "YOUR_API_KEY"
const https = require('https');

const API_URL = 'https://api.arkser.com/api/v3/file';

const MAX_BYTES = 4 * 1024 * 1024;

exports('uploadScreenshot', (dataUri, done) => {
    const apiKey = GetConvar('dispatch_api_key', '');
    const match = /^data:image\/(png|jpe?g|webp);base64,([A-Za-z0-9+/=]+)$/.exec(String(dataUri));
    if (!apiKey || !match) return done('');

    const image = Buffer.from(match[2], 'base64');
    if (image.length > MAX_BYTES) return done('');

    let finished = false;
    const finish = (url) => {
        if (finished) return;
        finished = true;
        done(url);
    };

    const boundary = `dispatch${Date.now()}`;
    const body = Buffer.concat([
        Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="file"; filename="alert.${match[1]}"\r\nContent-Type: image/${match[1]}\r\n\r\n`),
        image,
        Buffer.from(`\r\n--${boundary}--\r\n`),
    ]);

    try {
        const request = https.request(API_URL, {
            method: 'POST',
            headers: { Authorization: apiKey, 'Content-Type': `multipart/form-data; boundary=${boundary}`, 'Content-Length': body.length },
            timeout: 8000,
        }, (response) => {
            let text = '';
            response.on('data', (chunk) => { text += chunk; });
            response.on('end', () => {
                try {
                    finish(JSON.parse(text).data.url || '');
                } catch {
                    finish('');
                }
            });
        });
        request.on('timeout', () => request.destroy());
        request.on('error', () => finish(''));
        request.end(body);
    } catch {
        finish('');
    }
});
