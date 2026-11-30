export type Kind = "lexical" | "syntax" | "semantic";

export interface Diagnostic {
  kind: Kind;
  line: number;
  description: string;
  token: string | null;
}

export interface Report {
  counts: { lexical: number; syntax: number; semantic: number; total: number };
  diagnostics: Diagnostic[];
  valid: boolean;
  raw: string;
}

// Matches: [SYNTAX ERROR] Line 2: some description (token: ;)
const ERROR_LINE = /^\[(LEXICAL|SYNTAX|SEMANTIC) ERROR\] Line (\d+): (.*?)(?: \(token: (.*)\))?$/;

export function parseReport(raw: string): Report {
  const num = (label: string) =>
    Number(new RegExp(`${label}\\s*:\\s*(\\d+)`).exec(raw)?.[1] ?? 0);

  const counts = {
    lexical: num("LEXICAL ERRORS"),
    syntax: num("SYNTAX ERRORS"),
    semantic: num("SEMANTIC ERRORS"),
    total: num("TOTAL ERRORS"),
  };

  const diagnostics: Diagnostic[] = [];
  for (const line of raw.split(/\r?\n/)) {
    const m = ERROR_LINE.exec(line.trim());
    if (!m) continue;
    diagnostics.push({
      kind: m[1].toLowerCase() as Kind,
      line: Number(m[2]),
      description: m[3],
      token: m[4] ?? null,
    });
  }

  return { counts, diagnostics, valid: counts.total === 0, raw };
}