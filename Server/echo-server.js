const { WebSocketServer } = require('ws');

const port = Number(process.env.PORT) || 8080;
const dropEveryMs = Number(process.env.DROP_EVERY_MS) || 0;

const server = new WebSocketServer({ port });

server.on('connection', (socket, request) => {
  console.log(`connected: ${request.socket.remoteAddress} (${server.clients.size} open)`);

  socket.on('message', (data, isBinary) => {
    socket.send(data, { binary: isBinary });
  });

  socket.on('close', () => {
    console.log(`disconnected (${server.clients.size} open)`);
  });
});

// Simulates a flaky network so the app's reconnect and outbox can be seen working.
if (dropEveryMs > 0) {
  setInterval(() => {
    console.log(`dropping ${server.clients.size} connection(s)`);
    server.clients.forEach((socket) => socket.terminate());
  }, dropEveryMs);
}

console.log(`echo server on ws://localhost:${port}${dropEveryMs ? `, dropping every ${dropEveryMs} ms` : ''}`);
