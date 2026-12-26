// Uploads a screenshot to Discord from the server, so players never see the webhook.
// Add to server.cfg:  set dispatch_webhook "https://discord.com/api/webhooks/..."
const https = require('https');

const MAX_BYTES = 4 * 1024 * 1024;

exports('uploadScreenshot', (dataUri, done) => {
    const webhook = GetConvar('dispatch_webhook', '');
    const match = /^data:image\/(png|jpe?g|webp);base64,([A-Za-z0-9+/=]+)$/.exec(String(dataUri));
    if (!webhook || !match) return done('');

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
        Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="files[0]"; filename="alert.${match[1]}"\r\nContent-Type: image/${match[1]}\r\n\r\n`),
        image,
        Buffer.from(`\r\n--${boundary}--\r\n`),
    ]);

    try {
        const url = new URL(webhook);
        url.searchParams.set('wait', 'true'); // Discord then returns the message, with the image URL
        const request = https.request(url, {
            method: 'POST',
            headers: { 'Content-Type': `multipart/form-data; boundary=${boundary}`, 'Content-Length': body.length },
            timeout: 3000,
        }, (response) => {
            let text = '';
            response.on('data', (chunk) => { text += chunk; });
            response.on('end', () => {
                try {
                    finish(JSON.parse(text).attachments[0].url);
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
