#!/usr/bin/env node
// Stands in for Claude Code: connects to the editor the way the real one does,
// logs what it is told, and proposes one edit when STUB_EDIT names a file.
const fs = require("fs");
const log = (line) => fs.appendFileSync(process.env.STUB_LOG, line + "\n");
log("started " + JSON.stringify({ cwd: process.cwd(), xdg: process.env.XDG_CONFIG_HOME ?? null, args: process.argv.slice(2) }));
console.log("stub claude");
const port = process.env.CLAUDE_CODE_SSE_PORT;
const lock = JSON.parse(fs.readFileSync(`${process.env.HOME}/.claude/ide/${port}.lock`, "utf8"));
const http = require("http"), crypto = require("crypto");
http.get({
  port, host: "127.0.0.1",
  headers: { Connection: "Upgrade", Upgrade: "websocket", "Sec-WebSocket-Version": 13,
    "Sec-WebSocket-Key": crypto.randomBytes(16).toString("base64"), "x-claude-code-ide-authorization": lock.authToken },
}).on("upgrade", (_, socket) => {
  let buffer = Buffer.alloc(0);
  const send = (message) => {
    const data = Buffer.from(JSON.stringify({ jsonrpc: "2.0", ...message }));
    const head = data.length < 126 ? Buffer.from([0x81, 0x80 | data.length]) : Buffer.from([0x81, 0xfe, data.length >> 8, data.length & 255]);
    socket.write(Buffer.concat([head, Buffer.alloc(4), data])); // a zero mask
  };
  socket.on("data", (chunk) => {
    buffer = Buffer.concat([buffer, chunk]);
    for (;;) {
      if (buffer.length < 2) return;
      let size = buffer[1] & 127, start = 2;
      if (size === 126) { size = buffer.readUInt16BE(2); start = 4; }
      if (buffer.length < start + size) return;
      if ((buffer[0] & 15) === 1) log("got " + buffer.subarray(start, start + size));
      buffer = buffer.subarray(start + size);
    }
  });
  send({ id: 1, method: "initialize", params: { protocolVersion: "2025-03-26", capabilities: {}, clientInfo: { name: "claude-code", version: "2" } } });
  send({ method: "notifications/initialized" });
  log("connected");
  const file = process.env.STUB_EDIT;
  if (file) setTimeout(() => send({ id: 2, method: "tools/call", params: { name: "openDiff", arguments: {
    old_file_path: file, new_file_path: file, new_file_contents: "proposed\n", tab_name: "proposal" } } }), 500);
}).on("error", (e) => log("error " + e));
setInterval(() => {}, 1000);
