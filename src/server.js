/**
 * Minimal HTTP server for Railway.
 * Keeps the container alive and responds to health checks.
 * Webhook endpoint can be added later for triggering agents.
 */
const http = require('http');

const PORT = process.env.PORT || 3000;

const server = http.createServer((req, res) => {
  if (req.url === '/health' || req.url === '/') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ status: 'ok', service: 'immersio-opencode-agents' }));
  } else {
    res.writeHead(404);
    res.end();
  }
});

server.listen(PORT, () => {
  console.log(`Agent server listening on port ${PORT}`);
});
