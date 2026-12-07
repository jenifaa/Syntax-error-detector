/* eslint-disable @typescript-eslint/no-explicit-any */
"use client";

import { useState } from "react";
import type { Report } from "@/lib/parseReport";

const SAMPLES: Record<string, string> = {
  "Valid program": `int age;
float salary;
age = 20;
salary = 1500.5;
print(age);
print(age + 10);`,
  "Error recovery": `int age;
age = 10 + ;
int marks;
marks = 90;
print(marks);`,
  "Semantic errors": `int age;
int age;
marks = 90;
age = 5.5;`,
  "Invalid character": `int age;
age = 20 @ 5;`,
};

const COLORS = {
  lexical: "bg-amber-100 text-amber-800 border-amber-300",
  syntax: "bg-red-100 text-red-800 border-red-300",
  semantic: "bg-violet-100 text-violet-800 border-violet-300",
};

export default function Home() {
  const [code, setCode] = useState(SAMPLES["Error recovery"]);
  const [report, setReport] = useState<Report | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  async function analyze() {
    setLoading(true);
    setError("");
    try {
      const res = await fetch("/api/analyzer", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ code }),
      });
      const text = await res.text();
      let data: any;
      try {
        data = JSON.parse(text);
      } catch {
        throw new Error(
          `Server returned non-JSON (HTTP ${res.status}): ${text.slice(0, 120)}`,
        );
      }
      if (!res.ok) throw new Error(data.error ?? "Request failed");
      setReport(data);
    } catch (e: any) {
      setError(e.message);
    } finally {
      setLoading(false);
    }
  }

  const errorLines = new Set(report?.diagnostics.map((d) => d.line));

  return (
    <main className="mx-auto max-w-6xl p-6 space-y-6">
      <header>
        <h1 className="text-3xl font-bold">Compiler Error Detector</h1>
        <p className="text-slate-500">
          Lexical, syntax and semantic analysis with error recovery (Flex +
          Bison).
        </p>
      </header>

      <div className="flex flex-wrap gap-2">
        {Object.keys(SAMPLES).map((name) => (
          <button
            key={name}
            onClick={() => {
              setCode(SAMPLES[name]);
              setReport(null);
              setError("");
            }}
            className="rounded-full border px-3 py-1 text-sm hover:bg-slate-100"
          >
            {name}
          </button>
        ))}
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        {/* Editor with line numbers */}
        <section className="rounded-xl border bg-slate-950 text-slate-100 overflow-hidden">
          <div className="flex font-mono text-sm leading-6">
            <div className="select-none py-3 text-right text-slate-500 bg-slate-900">
              {code.split("\n").map((_, i) => (
                <div
                  key={i}
                  className={`px-3 ${errorLines.has(i + 1) ? "bg-red-900/60 text-red-300" : ""}`}
                >
                  {i + 1}
                </div>
              ))}
            </div>
            <textarea
              value={code}
              onChange={(e) => setCode(e.target.value)}
              spellCheck={false}
              wrap="off"
              rows={Math.max(12, code.split("\n").length)}
              className="flex-1 resize-none bg-transparent py-3 px-3 outline-none overflow-x-auto"
            />
          </div>
        </section>

        {/* Results */}
        <section className="space-y-4">
          <button
            onClick={analyze}
            disabled={loading}
            className="w-full rounded-lg bg-indigo-600 py-3 font-semibold text-white hover:bg-indigo-500 disabled:opacity-50"
          >
            {loading ? "Analyzing…" : "Analyze"}
          </button>

          {error && (
            <p className="rounded-lg bg-red-50 p-3 text-red-700">{error}</p>
          )}

          {report && (
            <>
              <div className="grid grid-cols-4 gap-2 text-center">
                {(["lexical", "syntax", "semantic", "total"] as const).map(
                  (k) => (
                    <div key={k} className="rounded-lg border p-3">
                      <div className="text-2xl font-bold">
                        {report.counts[k]}
                      </div>
                      <div className="text-xs uppercase text-slate-500">
                        {k}
                      </div>
                    </div>
                  ),
                )}
              </div>

              {report.valid ? (
                <p className="rounded-lg bg-green-50 p-3 text-green-700">
                  Program is valid. No errors found!
                </p>
              ) : (
                <>
                  <ul className="space-y-2">
                    {report.diagnostics.map((d, i) => (
                      <li
                        key={i}
                        className={`rounded-lg border p-3 text-sm ${COLORS[d.kind]}`}
                      >
                        <div className="flex items-center justify-between">
                          <span className="font-semibold uppercase">
                            {d.kind} error
                          </span>
                          <span className="font-mono text-xs">
                            line {d.line}
                          </span>
                        </div>
                        <div className="mt-1">{d.description}</div>
                        {d.token && (
                          <code className="mt-1 inline-block rounded bg-white/60 px-1.5 py-0.5 text-xs">
                            token: {d.token}
                          </code>
                        )}
                      </li>
                    ))}
                  </ul>
                  <p className="text-xs text-slate-500">
                    Note: a syntax error is reported where the parser notices
                    it, which can be the line after the actual mistake (e.g. a
                    missing semicolon).
                  </p>
                </>
              )}

              <details>
                <summary className="cursor-pointer text-sm text-slate-500">
                  Raw report
                </summary>
                <pre className="mt-2 overflow-x-auto rounded-lg bg-slate-100 p-3 text-xs">
                  {report.raw}
                </pre>
              </details>
            </>
          )}
        </section>
      </div>
    </main>
  );
}
