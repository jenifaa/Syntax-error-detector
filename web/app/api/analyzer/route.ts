/* eslint-disable @typescript-eslint/no-explicit-any */
import { NextResponse } from "next/server";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { parseReport } from "@/lib/parseReport";

export const runtime = "nodejs"; // child_process needs the Node runtime

const run = promisify(execFile);
const ROOT = path.resolve(process.cwd(), ".."); // project root
const EXE =
  process.env.COMPILER_PATH ??
  path.join(ROOT, "build", process.platform === "win32" ? "compiler.exe" : "compiler");

export async function POST(req: Request) {
  const { code } = await req.json().catch(() => ({}));
  if (typeof code !== "string" || code.length > 20_000) {
    return NextResponse.json({ error: "Invalid input" }, { status: 400 });
  }

  const dir = await mkdtemp(path.join(tmpdir(), "cmp-"));
  const file = path.join(dir, "input.txt");

  try {
    await writeFile(file, code, "utf8");

    let output = "";
    try {
      const r = await run(EXE, [file], { cwd: ROOT, timeout: 5000, windowsHide: true });
      output = r.stdout + r.stderr;
    } catch (e: any) {
      // a non-zero exit code (errors found) still carries the report
      if (e.stdout || e.stderr) output = (e.stdout ?? "") + (e.stderr ?? "");
      else throw e;
    }

    return NextResponse.json(parseReport(output));
  } catch {
    return NextResponse.json(
      { error: "Could not run the compiler. Is build/compiler.exe built?" },
      { status: 500 }
    );
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}