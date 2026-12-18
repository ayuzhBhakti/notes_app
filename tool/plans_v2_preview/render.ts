// SVG drawings of house plans, for the owner to review (make.ts). Draws a plan the way the app
// does: road at the bottom, x to the right, walls, door gaps with their swing, each room's name
// and size, the plot's size, "ROAD" and a north arrow.
//
// Draws both the v2 planner's plans and today's (whose boxed-in rooms are drawn over their room).

export interface DrawRoom {
  type: string;
  x: number;
  y: number;
  w: number;
  h: number;
  inset?: boolean;
}
export interface DrawDoor {
  x: number;
  y: number;
  vertical: boolean;
  entrance: boolean;
}
export interface DrawFloor {
  level: number;
  rooms: DrawRoom[];
  doors: DrawDoor[];
}
export interface DrawPlan {
  plot: { widthFt: number; lengthFt: number };
  floors: DrawFloor[];
}

const COLOURS: Record<string, string> = {
  living: "#F6E6C6",
  lounge: "#F3E0EA",
  dining: "#F8DCC8",
  kitchen: "#FBE7A9",
  bedroom: "#D8E6F5",
  master_bedroom: "#C9DAF1",
  toilet: "#D3EFEC",
  pooja: "#FFDDB0",
  parking: "#DEDEDE",
  store: "#E7DFD5",
  utility: "#E1E8D8",
  balcony: "#DCEFD3",
  study: "#E4DAF3",
  shop: "#F3DCCF",
  stairs: "#E2DDD6",
  passage: "#F4F4F2",
  porch: "#EDE6D6",
  dress: "#E0E6F2",
  open_space: "#EEF6E8",
  garden: "#CFE8C2",
  terrace: "#F2EEE4",
};

const NAMES: Record<string, string> = {
  living: "Living",
  lounge: "Lounge",
  dining: "Dining",
  kitchen: "Kitchen",
  bedroom: "Bedroom",
  master_bedroom: "Master Bed",
  toilet: "Toilet",
  pooja: "Pooja",
  parking: "Parking",
  store: "Store",
  utility: "Utility",
  balcony: "Balcony",
  study: "Study",
  shop: "Shop",
  stairs: "Stairs",
  passage: "Passage",
  porch: "Porch",
  dress: "Dress",
  open_space: "Open space",
  garden: "Garden",
  terrace: "Terrace",
  other: "Other",
};

const DOOR_FT = 3;

function feet(value: number): string {
  const whole = Math.floor(value + 1e-9);
  const inches = Math.round((value - whole) * 12);
  return inches === 0 ? `${whole}'` : `${whole}'${inches}"`;
}

function escape(text: string): string {
  return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

/** The north arrow's direction on the drawing (screen: x right, y down), for a house facing [facing]. */
function northOnScreen(facing: string | null): [number, number] | null {
  // Plot axes: north is +y (S), -y (N), +x (E), -x (W); screen y is the plot's y turned over.
  switch (facing) {
    case "S":
      return [0, -1];
    case "N":
      return [0, 1];
    case "E":
      return [1, 0];
    case "W":
      return [-1, 0];
    default:
      return null;
  }
}

export interface FloorDrawing {
  svg: string;
  width: number;
  height: number;
}

/** One floor, [scale] px a foot, with a margin for measurements and the road. */
export function drawFloor(plan: DrawPlan, floor: DrawFloor, scale: number, facing: string | null, title: string): FloorDrawing {
  const { widthFt, lengthFt } = plan.plot;
  const margin = 34;
  const top = 26;
  const pw = widthFt * scale;
  const ph = lengthFt * scale;
  const width = pw + margin * 2;
  const height = ph + top + margin + 18;
  const X = (x: number) => margin + x * scale;
  const Y = (y: number) => top + (lengthFt - y) * scale;
  const parts: string[] = [];
  parts.push(`<rect x="0" y="0" width="${width}" height="${height}" fill="#fff"/>`);
  parts.push(`<text x="${width / 2}" y="16" font-size="13" font-weight="700" text-anchor="middle" fill="#222">${escape(title)}</text>`);

  const rooms = floor.rooms.filter((room) => !room.inset);
  const insets = floor.rooms.filter((room) => room.inset);
  for (const room of [...rooms, ...insets]) {
    const fill = COLOURS[room.type] ?? "#EAEAEA";
    parts.push(
      `<rect x="${X(room.x)}" y="${Y(room.y + room.h)}" width="${room.w * scale}" height="${room.h * scale}" fill="${fill}" stroke="#333" stroke-width="1.6"/>`,
    );
    if (room.type === "garden" || room.type === "open_space") {
      // Light hatching for open ground.
      const step = 10;
      const x0 = X(room.x);
      const y0 = Y(room.y + room.h);
      const w = room.w * scale;
      const h = room.h * scale;
      const id = `c${Math.round(x0)}_${Math.round(y0)}_${floor.level}`;
      parts.push(`<clipPath id="${id}"><rect x="${x0}" y="${y0}" width="${w}" height="${h}"/></clipPath>`);
      const lines: string[] = [];
      for (let d = -h; d < w; d += step) lines.push(`M${x0 + d},${y0 + h} l${h},${-h}`);
      parts.push(`<path d="${lines.join(" ")}" stroke="#9DC48A" stroke-width="0.6" clip-path="url(#${id})" opacity="0.6"/>`);
    }
    if (room.type === "stairs") {
      const steps = 8;
      const along = room.h >= room.w;
      for (let i = 1; i < steps; i++) {
        if (along) {
          const yy = Y(room.y + (room.h * i) / steps);
          parts.push(`<line x1="${X(room.x)}" y1="${yy}" x2="${X(room.x + room.w)}" y2="${yy}" stroke="#8a8278" stroke-width="0.7"/>`);
        } else {
          const xx = X(room.x + (room.w * i) / steps);
          parts.push(`<line x1="${xx}" y1="${Y(room.y)}" x2="${xx}" y2="${Y(room.y + room.h)}" stroke="#8a8278" stroke-width="0.7"/>`);
        }
      }
    }
  }
  // Doors: a gap in the wall, the leaf standing open and its swing.
  for (const door of floor.doors) {
    const half = DOOR_FT / 2;
    const [hx, hy, lx, ly] = door.vertical
      ? [door.x, door.y - half, door.x, door.y + half]
      : [door.x - half, door.y, door.x + half, door.y];
    parts.push(
      `<line x1="${X(hx)}" y1="${Y(hy)}" x2="${X(lx)}" y2="${Y(ly)}" stroke="#fff" stroke-width="${door.entrance ? 5 : 3.2}"/>`,
    );
    const open = door.vertical
      ? [hx + (door.x + DOOR_FT <= widthFt ? DOOR_FT : -DOOR_FT), hy]
      : [hx, hy + (door.y + DOOR_FT <= lengthFt ? DOOR_FT : -DOOR_FT)];
    parts.push(`<line x1="${X(hx)}" y1="${Y(hy)}" x2="${X(open[0])}" y2="${Y(open[1])}" stroke="#333" stroke-width="1"/>`);
    const r = DOOR_FT * scale;
    const sweep = door.vertical ? (open[0] > hx ? 0 : 1) : (open[1] > hy ? 1 : 0);
    parts.push(
      `<path d="M${X(lx)},${Y(ly)} A${r},${r} 0 0 ${sweep} ${X(open[0])},${Y(open[1])}" fill="none" stroke="#999" stroke-width="0.8"/>`,
    );
    if (door.entrance) {
      parts.push(`<circle cx="${X(door.x)}" cy="${Y(door.y)}" r="2.6" fill="#C0392B"/>`);
    }
  }
  // Labels.
  for (const room of [...rooms, ...insets]) {
    const cx = X(room.x + room.w / 2);
    const cy = Y(room.y + room.h / 2);
    const name = NAMES[room.type] ?? room.type.replace(/_/g, " ");
    const size = `${feet(room.w)}x${feet(room.h)}`;
    const boxW = room.w * scale;
    const boxH = room.h * scale;
    const fs = Math.max(6, Math.min(11, (boxW - 4) / (Math.max(name.length, size.length) * 0.55), boxH / 2.6));
    if (boxW < 14 || boxH < 9) continue;
    const vertical = boxH > boxW * 1.6 && boxW < name.length * fs * 0.6;
    const rotate = vertical ? ` transform="rotate(-90 ${cx} ${cy})"` : "";
    const fsv = vertical ? Math.max(6, Math.min(11, (boxH - 4) / (Math.max(name.length, size.length) * 0.55), boxW / 2.6)) : fs;
    parts.push(
      `<text x="${cx}" y="${cy - 1}" font-size="${fsv}" font-weight="600" text-anchor="middle" fill="#222"${rotate}>${escape(name)}</text>`,
    );
    parts.push(`<text x="${cx}" y="${cy + fsv}" font-size="${fsv * 0.85}" text-anchor="middle" fill="#555"${rotate}>${size}</text>`);
  }
  // Plot outline, measurements, road, north.
  parts.push(`<rect x="${X(0)}" y="${Y(lengthFt)}" width="${pw}" height="${ph}" fill="none" stroke="#111" stroke-width="3"/>`);
  parts.push(`<text x="${X(widthFt / 2)}" y="${top - 3}" font-size="10" text-anchor="middle" fill="#666">${widthFt}'</text>`);
  parts.push(
    `<text x="${margin - 6}" y="${Y(lengthFt / 2)}" font-size="10" text-anchor="middle" fill="#666" transform="rotate(-90 ${margin - 6} ${Y(lengthFt / 2)})">${lengthFt}'</text>`,
  );
  parts.push(`<rect x="${X(0)}" y="${Y(0) + 6}" width="${pw}" height="14" fill="#555"/>`);
  parts.push(`<text x="${X(widthFt / 2)}" y="${Y(0) + 17}" font-size="10" font-weight="700" text-anchor="middle" fill="#fff" letter-spacing="3">ROAD</text>`);
  const north = northOnScreen(facing);
  if (north) {
    const ax = width - 16;
    const ay = top + 18;
    const len = 11;
    const [dx, dy] = north;
    parts.push(
      `<line x1="${ax - dx * len}" y1="${ay - dy * len}" x2="${ax + dx * len}" y2="${ay + dy * len}" stroke="#C0392B" stroke-width="2"/>`,
    );
    parts.push(`<circle cx="${ax + dx * len}" cy="${ay + dy * len}" r="2.5" fill="#C0392B"/>`);
    parts.push(
      `<text x="${ax + dx * (len + 8)}" y="${ay + dy * (len + 8) + 4}" font-size="10" font-weight="700" text-anchor="middle" fill="#C0392B">N</text>`,
    );
  }
  return { svg: parts.join("\n"), width, height };
}

export interface PlanDrawing {
  svg: string;
  width: number;
  height: number;
}

/** Every floor of [plan] side by side, with a caption (lines of text) underneath. */
export function drawPlan(plan: DrawPlan, scale: number, facing: string | null, caption: string[], floorTitle = floorName): PlanDrawing {
  const floors = plan.floors.map((floor) => drawFloor(plan, floor, scale, facing, floorTitle(floor.level)));
  const gap = 10;
  const captionHeight = 16 * caption.length + 8;
  const width = Math.max(floors.reduce((total, floor) => total + floor.width + gap, gap), 360);
  const height = Math.max(...floors.map((floor) => floor.height)) + captionHeight + gap;
  const parts: string[] = [`<rect x="0" y="0" width="${width}" height="${height}" fill="#fff" stroke="#ccc"/>`];
  let x = gap;
  for (const floor of floors) {
    parts.push(`<g transform="translate(${x},${gap / 2})">${floor.svg}</g>`);
    x += floor.width + gap;
  }
  let y = Math.max(...floors.map((floor) => floor.height)) + gap + 12;
  caption.forEach((line, i) => {
    parts.push(
      `<text x="${gap}" y="${y}" font-size="${i === 0 ? 13 : 11}" font-weight="${i === 0 ? 700 : 400}" fill="${i === 0 ? "#111" : "#444"}">${escape(line)}</text>`,
    );
    y += 16;
  });
  return { svg: parts.join("\n"), width, height };
}

export function floorName(level: number): string {
  return level === 0 ? "Ground floor" : `Floor ${level}`;
}

export function svgDocument(body: string, width: number, height: number): string {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" font-family="Helvetica, Arial, sans-serif">\n${body}\n</svg>\n`;
}
