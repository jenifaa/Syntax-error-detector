export type Kind = "lexical" | "syntax" | "semantic";

export interface Diagnostic {
  kind: Kind;
  line: number;
  message: string;
}

export interface Report {
  counts: { lexical: number; syntax: number; semantic: number; total: number };
  diagnostics: Diagnostic[];
  valid: boolean;
  raw: string;
}

export function parseReport(raw: string): Report {
  const num = (label: string) =>
    Number(new RegExp(`${label}\\s*:\\s*(\\d+)`, "i").exec(raw)?.[1] ?? 0);

  const counts = {
    lexical: num("LEXICAL ERRORS"),
    syntax: num("SYNTAX ERRORS"),
    semantic: num("SEMANTIC ERRORS"),
    total: num("TOTAL ERRORS"),
  };

  const diagnostics: Diagnostic[] = [];
  for (const l of raw.split(/\r?\n/)) {
    const t = l.trim();
    if (!t || /^[=\-]+$/.test(t) || /ERRORS\s*:/i.test(t)) continue;
    const kind = /lexical/i.test(t)
      ? "lexical"
      : /syntax/i.test(t)
      ? "syntax"
      : /semantic/i.test(t)
      ? "semantic"
      : null;
    const line = /line\s*(\d+)/i.exec(t);
    if (kind && line) diagnostics.push({ kind, line: Number(line[1]), message: t });
  }

  return { counts, diagnostics, valid: counts.total === 0, raw };
}