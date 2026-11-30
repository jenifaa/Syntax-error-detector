/* eslint-disable @typescript-eslint/no-explicit-any */
// web/app/api/analyze/route.ts
import { NextResponse } from "next/server";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { existsSync } from "node:fs";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { parseReport } from "@/lib/parseReport";


export const runtime = "nodejs";

const run = promisify(execFile);
const ROOT = path.resolve(process.cwd(), ".."); // project root (web/..)
const EXE =
  process.env.COMPILER_PATH ??
  path.join(ROOT, "build", process.platform === "win32" ? "compiler.exe" : "compiler");

export async function POST(req: Request) {
  let dir: string | null = null;
  try {
    const { code } = await req.json();
    if (typeof code !== "string" || code.length > 20_000) {
      return NextResponse.json({ error: "Invalid input" }, { status: 400 });
    }

    if (!existsSync(EXE)) {
      return NextResponse.json(
        { error: `Compiler not found at: ${EXE}. Run make in the project root.` },
        { status: 500 }
      );
    }

    dir = await mkdtemp(path.join(tmpdir(), "cmp-"));
    const file = path.join(dir, "input.txt");
    await writeFile(file, code, "utf8");

    let output = "";
    try {
      const r = await run(EXE, [file], { cwd: ROOT, timeout: 5000, windowsHide: true });
      output = r.stdout + r.stderr;
    } catch (e: any) {
      // non-zero exit code (errors found) still carries the report
      if (e.stdout || e.stderr) output = (e.stdout ?? "") + (e.stderr ?? "");
      else throw e;
    }

    return NextResponse.json(parseReport(output));
  } catch (e: any) {
    console.error("analyze failed:", e);
    return NextResponse.json({ error: e?.message ?? "Analyzer failed" }, { status: 500 });
  } finally {
    if (dir) await rm(dir, { recursive: true, force: true });
  }
}