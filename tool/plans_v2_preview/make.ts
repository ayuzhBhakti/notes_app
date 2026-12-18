// Review pictures of the v2 house planner (supabase/functions/_shared/house_plan_v2.ts):
// every test plot's plan, each floor, one contact sheet per width band, one overview, and today's
// planner beside v2 for five plots ("before / after"); that sheet went with the old planner (2026-12-17).
//
//   /opt/homebrew/bin/deno run --allow-read --allow-write --allow-run tool/plans_v2_preview/make.ts [outDir]
//
// SVGs are drawn here and turned into PNGs by headless Google Chrome (as tool/app_icon/make_icons.sh
// does). Override the browser with CHROME=/path. Nothing here touches the backend.

import { planV2 } from "../../supabase/functions/_shared/house_plan_v2.ts";
import { TEST_PLOTS, type TestPlot, WIDTH_BANDS } from "../../supabase/functions/_shared/house_plan_v2_fixtures.ts";
import type { HouseInputs } from "../../supabase/functions/_shared/house_types.ts";
import { type DrawPlan, drawPlan, type PlanDrawing, svgDocument } from "./render.ts";

const OUT = Deno.args[0] ?? "/private/tmp/claude-501/s/917112288694/scratchpad/plans_v2";
const CHROME = Deno.env.get("CHROME") ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
/** Pixels a foot: plans of any plot come out about the same size. */
function scaleFor(plot: TestPlot): number {
  return Math.max(3, Math.min(9, 330 / Math.max(plot.widthFt, plot.lengthFt)));
}

function inputsOf(plot: TestPlot): HouseInputs {
  return {
    pincode: "560058",
    widthFt: plot.widthFt,
    lengthFt: plot.lengthFt,
    upperFloors: plot.upperFloors,
    quality: "standard",
    scope: "full",
    notes: "",
  };
}

function describe(plot: TestPlot, resolved: Record<string, unknown>): string {
  const floors = plot.upperFloors === 0 ? "G" : `G+${plot.upperFloors}`;
  const r = resolved as {
    bedrooms: number;
    toilets: string;
    parking: string;
    facing: string;
    vastu: boolean;
    pooja: boolean;
    shop: boolean;
    study: boolean;
    balcony: boolean;
  };
  const extras = [r.pooja ? "pooja" : "", r.study ? "study" : "", r.shop ? "shop" : "", r.balcony ? "balcony" : ""].filter(Boolean);
  return `${plot.widthFt} x ${plot.lengthFt} ft, ${floors}: ${r.bedrooms} bedrooms, toilets ${r.toilets.replace("_", " ")}, parking ${r.parking}, ${r.facing}-facing, Vastu ${r.vastu ? "on" : "off"}${extras.length ? ", " + extras.join(", ") : ""}`;
}

async function toPng(svgPath: string, pngPath: string, width: number, height: number): Promise<void> {
  const command = new Deno.Command(CHROME, {
    args: [
      "--headless",
      "--disable-gpu",
      "--hide-scrollbars",
      "--force-device-scale-factor=1",
      `--window-size=${Math.ceil(width)},${Math.ceil(height)}`,
      `--screenshot=${pngPath}`,
      `file://${svgPath}`,
    ],
    stdout: "null",
    stderr: "null",
  });
  const { code } = await command.output();
  if (code !== 0) throw new Error(`Chrome failed on ${svgPath}`);
}

async function write(name: string, drawing: { svg: string; width: number; height: number }): Promise<void> {
  const svgPath = `${OUT}/svg/${name}.svg`;
  await Deno.writeTextFile(svgPath, svgDocument(drawing.svg, drawing.width, drawing.height));
  await toPng(svgPath, `${OUT}/${name}.png`, drawing.width, drawing.height);
}

/** [drawings] in a grid, [columns] wide, under a title. */
function sheet(title: string, drawings: PlanDrawing[], columns: number): PlanDrawing {
  const gap = 14;
  const head = 40;
  const rows: PlanDrawing[][] = [];
  for (let i = 0; i < drawings.length; i += columns) rows.push(drawings.slice(i, i + columns));
  const width = Math.max(...rows.map((row) => row.reduce((total, d) => total + d.width + gap, gap)));
  let y = head;
  const parts: string[] = [
    `<rect width="100%" height="100%" fill="#f4f4f4"/>`,
    `<text x="${gap}" y="27" font-size="22" font-weight="700" fill="#111">${title}</text>`,
  ];
  for (const row of rows) {
    let x = gap;
    for (const drawing of row) {
      parts.push(`<g transform="translate(${x},${y})">${drawing.svg}</g>`);
      x += drawing.width + gap;
    }
    y += Math.max(...row.map((d) => d.height)) + gap;
  }
  return { svg: parts.join("\n"), width, height: y };
}

function slug(plot: TestPlot): string {
  return `${plot.widthFt}x${plot.lengthFt}_g${plot.upperFloors}`;
}

async function main(): Promise<void> {
  await Deno.mkdir(`${OUT}/svg`, { recursive: true });
  const all: Array<{ plot: TestPlot; drawing: PlanDrawing }> = [];
  for (const plot of TEST_PLOTS) {
    const plan = planV2(inputsOf(plot), plot.choices);
    const caption = [
      describe(plot, plan.choices),
      `v2 template ${plan.template}  |  design ${plan.variant + 1} of ${plan.variants}  |  built-up ${plan.builtUpSqft} sq ft`,
      ...(plan.notes.length ? plan.notes.map((note) => `Note: ${note.text}`) : ["Notes: none"]),
    ];
    const drawing = drawPlan(plan.naksha as DrawPlan, scaleFor(plot), plan.choices.facing, caption);
    all.push({ plot, drawing });
    await write(`plot_${slug(plot)}`, drawing);
  }

  for (const band of WIDTH_BANDS) {
    const drawings = all.filter(({ plot }) => plot.widthFt >= band.from && plot.widthFt < band.to).map((e) => e.drawing);
    if (drawings.length === 0) continue;
    await write(`sheet_${band.name.replace(/[^0-9a-z]+/gi, "_")}`, sheet(`v2 plans, plots ${band.name} wide`, drawings, 2));
  }
  await write("overview", sheet("v2 plans: every test plot", all.map((e) => e.drawing), 4));

  console.log(`Wrote ${all.length} plots, ${WIDTH_BANDS.length} sheets, and the overview to ${OUT}`);
}

await main();
