"use client";

import { ChangeEvent, useRef, useState } from "react";
import type { Diagnostic, Report } from "@/lib/parseReport";

const SAMPLES: Record<string, string> = {
  "Valid main": `int main() {
    int a = 10;
    int b = 20;
    int sum = a + b;
    return 0;
}`,
  "Lexical": `int main() {
    int a = 10;
    @
    return 0;
}`,
  "Syntax": `int main() {
    int a = 10
    return 0;
}`,
  "Semantic": `int main() {
    int a = 10;
    b = a + 5;
    return 0;
}`,
  "Multiple": `int main() {
    int a = 10
    b = 20;
    float c = "hello";
    @
    return 0;
}`,
};

const EMPTY_REPORT: Report = {
  counts: { lexical: 0, syntax: 0, semantic: 0, total: 0 },
  diagnostics: [],
  valid: true,
  raw: "",
};

function Icon({ name }: { name: "code" | "upload" | "trash" | "play" | "check" | "alert" }) {
  const paths = {
    code: <><path d="M8 9l-4 3 4 3M16 9l4 3-4 3M14 5l-4 14" /></>,
    upload: <><path d="M12 16V4M7 9l5-5 5 5M5 20h14" /></>,
    trash: <><path d="M4 7h16M9 7V4h6v3M7 7l1 13h8l1-13M10 11v5M14 11v5" /></>,
    play: <path d="M8 5v14l11-7z" />,
    check: <path d="M5 12l4 4L19 6" />,
    alert: <><path d="M12 3l10 18H2L12 3zM12 9v5M12 17v.01" /></>,
  };
  return (
    <svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
      {paths[name]}
    </svg>
  );
}

export default function Home() {
  const [code, setCode] = useState(SAMPLES["Valid main"]);
  const [report, setReport] = useState<Report | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const fileInput = useRef<HTMLInputElement>(null);

  async function analyze() {
    setLoading(true);
    setError("");
    try {
      const response = await fetch("/api/analyzer", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ code }),
      });
      const data = await response.json();
      if (!response.ok) throw new Error(data.error ?? "Analysis request failed");
      setReport(data);
    } catch (caught) {
      setError(caught instanceof Error ? caught.message : "Analysis failed");
    } finally {
      setLoading(false);
    }
  }

  async function uploadFile(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0];
    if (!file) return;
    if (file.size > 200_000) {
      setError("The selected file is too large. Maximum size: 200 KB.");
      return;
    }
    setCode(await file.text());
    setReport(null);
    setError("");
  }

  function clearCode() {
    setCode("");
    setReport(null);
    setError("");
  }

  const diagnostics = report?.diagnostics ?? EMPTY_REPORT.diagnostics;
  const counts = report?.counts ?? EMPTY_REPORT.counts;
  const errorLines = new Set(diagnostics.map((item) => item.line));

  function categoryCard(kind: "lexical" | "syntax" | "semantic", label: string, count: number) {
    return (
      <article className={`stat-card ${kind}`}>
        <div className="stat-icon"><Icon name="alert" /></div>
        <div>
          <span>{label}</span>
          <strong>{count}</strong>
        </div>
      </article>
    );
  }

  return (
    <main className="app-shell">
      <nav className="topbar">
        <div className="brand">
          <div className="brand-mark"><Icon name="code" /></div>
          <div>
            <strong>Syntax<span>Lab</span></strong>
            <small>Error Detector</small>
          </div>
        </div>
        <div className="nav-status"><i /> Compiler ready</div>
      </nav>

      <div className="page-content">
        <header className="hero">
          <div>
            <span className="eyebrow">C++ · Flex · Bison</span>
            <h1>Compiler Analysis <span>Workspace</span></h1>
            <p>Detect lexical, syntax, and semantic errors with precise line diagnostics.</p>
          </div>
          <div className="sample-controls" aria-label="Code samples">
            {Object.keys(SAMPLES).map((name) => (
              <button key={name} onClick={() => { setCode(SAMPLES[name]); setReport(null); setError(""); }}>
                {name}
              </button>
            ))}
          </div>
        </header>

        <section className="workspace">
          <article className="editor-card">
            <div className="panel-header">
              <div className="file-tab"><span className="cpp-dot">C++</span> main.cpp</div>
              <div className="editor-actions">
                <input ref={fileInput} type="file" accept=".cpp,.c,.txt,.l,.y" onChange={uploadFile} hidden />
                <button onClick={() => fileInput.current?.click()}><Icon name="upload" /> Upload</button>
                <button onClick={clearCode}><Icon name="trash" /> Clear</button>
              </div>
            </div>
            <div className="editor-wrap">
              <div className="line-numbers" aria-hidden="true">
                {code.split("\n").map((_, index) => (
                  <span key={index} className={errorLines.has(index + 1) ? "has-error" : ""}>{index + 1}</span>
                ))}
              </div>
              <textarea
                value={code}
                onChange={(event) => setCode(event.target.value)}
                onScroll={(event) => {
                  const gutter = event.currentTarget.parentElement?.querySelector(".line-numbers");
                  if (gutter) gutter.scrollTop = event.currentTarget.scrollTop;
                }}
                spellCheck={false}
                aria-label="C++ source code"
                placeholder="// Enter C++-style code here..."
              />
            </div>
            <div className="editor-footer">
              <span>UTF-8</span><span>C++</span><span>{code.split("\n").length} lines</span>
              <button className="analyze-button" onClick={analyze} disabled={loading}>
                {loading ? <span className="spinner" /> : <Icon name="play" />}
                {loading ? "Analyzing..." : "Analyze code"}
              </button>
            </div>
          </article>

          <aside className="results-column">
            <div className="stats-grid">
              {categoryCard("lexical", "Lexical", counts.lexical)}
              {categoryCard("syntax", "Syntax", counts.syntax)}
              {categoryCard("semantic", "Semantic", counts.semantic)}
            </div>

            <article className="summary-card">
              <div className="summary-head">
                <div>
                  <span>Analysis status</span>
                  <strong>{report ? (report.valid ? "Passed" : "Issues found") : "Ready"}</strong>
                </div>
                <div className={`status-ring ${report ? (report.valid ? "passed" : "failed") : ""}`}>
                  {report ? (report.valid ? <Icon name="check" /> : counts.total) : "—"}
                </div>
              </div>
              {error && <div className="request-error"><Icon name="alert" /> {error}</div>}
              {!error && report?.valid && (
                <div className="success-state">
                  <div><Icon name="check" /></div>
                  <strong>No errors found</strong>
                  <p>The source code passed lexical, syntax, and semantic analysis.</p>
                </div>
              )}
              {!error && report && !report.valid && (
                <div className="diagnostics">
                  {diagnostics.map((item: Diagnostic, index) => (
                    <article key={`${item.kind}-${item.line}-${index}`} className={`diagnostic ${item.kind}`}>
                      <div className="diagnostic-top">
                        <span>{item.kind} error</span>
                        <b>Line {item.line}</b>
                      </div>
                      <p>{item.description}</p>
                      {item.token && <code>Token: {item.token}</code>}
                      {item.suggestion && <small><strong>Fix:</strong> {item.suggestion}</small>}
                    </article>
                  ))}
                </div>
              )}
              {!error && !report && (
                <div className="empty-result">
                  <div className="empty-icon"><Icon name="code" /></div>
                  <strong>Ready for analysis</strong>
                  <p>Run the detector to review your source code.</p>
                </div>
              )}
            </article>
          </aside>
        </section>

        {report && report.diagnostics.length > 0 && (
          <section className="error-table-card">
            <div className="panel-header table-title">
              <div><strong>Error report</strong><span>{counts.total} total</span></div>
            </div>
            <div className="table-wrap">
              <table>
                <thead><tr><th>Line</th><th>Category</th><th>Description</th><th>Suggestion</th></tr></thead>
                <tbody>
                  {diagnostics.map((item, index) => (
                    <tr key={`row-${index}`}>
                      <td><span className="line-badge">{item.line}</span></td>
                      <td><span className={`category-badge ${item.kind}`}>{item.kind}</span></td>
                      <td>{item.description}{item.token ? <code>{item.token}</code> : null}</td>
                      <td>{item.suggestion ?? "Review the source code near this line."}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        )}
      </div>
    </main>
  );
}
