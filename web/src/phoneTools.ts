import type { ToolDefinition, ToolSource } from '@tensorpass/aiconnect';

type Request = { op: 'list' } | { op: 'call'; name: string; args: Record<string, unknown> };

declare global {
  interface Window {
    webkit?: { messageHandlers?: { daybook?: { postMessage(request: Request): Promise<string> } } };
  }
}

const bridge = () => window.webkit?.messageHandlers?.daybook;

export const insideApp = () => bridge() !== undefined;

/** The tools live in the iPhone app. This class only passes calls to Swift, so no tool server is needed. */
export class PhoneToolSource implements ToolSource {
  async listTools(): Promise<ToolDefinition[]> {
    return insideApp() ? (JSON.parse(await this.post({ op: 'list' })) as ToolDefinition[]) : [];
  }

  callTool(name: string, args: Record<string, unknown>): Promise<string> {
    return this.post({ op: 'call', name, args });
  }

  private post(request: Request): Promise<string> {
    const phone = bridge();
    return phone ? phone.postMessage(request) : Promise.reject(new Error('Open this page in the Daybook app.'));
  }
}
