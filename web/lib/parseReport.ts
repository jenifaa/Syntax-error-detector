export type Kind = "lexical" | "syntax" | "semantic";

export interface Diagnostic {
  kind: Kind;
  line: number;
  description: string;
  token: string | null;
  suggestion: string | null;
}

export interface Report {
  counts: { lexical: number; syntax: number; semantic: number; total: number };
  diagnostics: Diagnostic[];
  valid: boolean;
  raw: string;
}

const ERROR_LINE =
  /^\[(LEXICAL|SYNTAX|SEMANTIC) ERROR\] Line (\d+): (.*?) \|\|(?: token: (.*?) \|\|)? fix: (.*?)$/;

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
    const text = line.trim();
    const m = ERROR_LINE.exec(text);
    if (!m) {
      // Backward-compatible parser for older report output.
      const old = /^\[(LEXICAL|SYNTAX|SEMANTIC) ERROR\] Line (\d+): (.*?)(?: \(token: (.*)\))?$/.exec(text);
      if (!old) continue;
      diagnostics.push({
        kind: old[1].toLowerCase() as Kind,
        line: Number(old[2]),
        description: old[3],
        token: old[4] ?? null,
        suggestion: null,
      });
      continue;
    }
    diagnostics.push({
      kind: m[1].toLowerCase() as Kind,
      line: Number(m[2]),
      description: m[3],
      token: m[4]?.trim() || null,
      suggestion: m[5]?.trim() || null,
    });
  }

  return { counts, diagnostics, valid: counts.total === 0, raw };
}