import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { StdioClientTransport } from "@modelcontextprotocol/sdk/client/stdio.js";
import { mkdirSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { expect, test } from "vitest";

test.skipIf(process.platform === "win32")("MCP agents share a folder only with distinct names", async () => {
  const home = mkdtempSync(join(tmpdir(), "pi-mcp-"));
  const clients: Client[] = [];
  const server = fileURLToPath(new URL("./mesh_server.ts", import.meta.url));
  mkdirSync(join(home, ".pi/remote/sessions/local"), { recursive: true });

  async function connect(name: string) {
    const client = new Client({ name: "test", version: "1" });
    clients.push(client);
    await client.connect(new StdioClientTransport({
      command: process.execPath,
      args: ["--import", "tsx", server, "--cwd", home, "--name", name, "--no-bridge"],
      env: { HOME: home, REMOTE_PI_HOME: home },
    }));
    return async () => {
      const result = await client.callTool({ name: "list_peers", arguments: {} });
      if (!Array.isArray(result.content)) throw new Error("Missing tool result");
      const item = result.content[0];
      if (item?.type !== "text") throw new Error("Expected a peer list");
      return item.text;
    };
  }

  try {
    const first = await connect("alice");
    await expect.poll(first, { timeout: 5000 }).toBe("(no peers)");
    const second = await connect("bob");
    await expect.poll(second, { timeout: 5000 }).toContain("@alice");
    await expect.poll(first, { timeout: 5000 }).toContain("@bob");
    const duplicate = await connect("alice");
    await expect.poll(duplicate, { timeout: 3000 }).toContain("folder busy");
  } finally {
    await Promise.allSettled(clients.map(client => client.close()));
    rmSync(home, { recursive: true, force: true });
  }
}, 30000);
