-- davinci/backends/live.lua
-- Real-time / on-time interactive HTML5 + SVG viewer

local svg = require("davinci.backends.svg")

local M = {}

local LIVE_HTML_PATH = ".davinci_live.html"
local LIVE_SVG_PATH  = ".davinci_live.svg"
local LIVE_JS_PATH   = ".davinci_live.js"
local browser_opened = false

local function open_in_browser(path)
    local sep = package.config:sub(1, 1)
    if sep == "\\" then
        os.execute('start "" "' .. path .. '"')
    elseif os.getenv("OSTYPE") and os.getenv("OSTYPE"):match("darwin") then
        os.execute('open "' .. path .. '"')
    else
        os.execute('xdg-open "' .. path .. '" >/dev/null 2>&1 &')
    end
end

local function js_string(str)
    str = str:gsub("\\", "\\\\")
        :gsub('"', '\\"')
        :gsub("\r", "\\r")
        :gsub("\n", "\\n")
        :gsub("\t", "\\t")
    return '"' .. str .. '"'
end

local function write_live_script(script)
    local f, err = io.open(LIVE_JS_PATH, "wb")
    if not f then error("Cannot open live update file for writing: " .. tostring(err)) end
    f:write(script)
    f:close()
end

local function write_live_update(fig)
    write_live_script("window.davinciUpdate(" .. js_string(svg.render(fig)) .. ");")
end

local function write_live_command(command)
    write_live_script(command)
end

function M.save_html(fig, path, opts)
    opts = opts or {}
    local svg_content = svg.render(fig)
    local interval_ms = math.floor((opts.interval or 0.15) * 1000)

    local html = string.format([[<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>Davinci — Gráfico Interativo</title>
<style>
  body { margin: 0; background: #0f172a; color: #e2e8f0; font: 14px sans-serif; min-height: 100vh; display: flex; flex-direction: column; align-items: center; }
  #toolbar { width: min(96vw, 1100px); box-sizing: border-box; padding: 10px 2px; display: flex; align-items: center; gap: 12px; }
  #toolbar button { border: 0; border-radius: 5px; padding: 7px 12px; background: #334155; color: white; cursor: pointer; }
  #toolbar button:hover { background: #475569; }
  #hint { color: #cbd5e1; font-size: 12px; }
  #plot { width: min(96vw, 1100px); overflow: hidden; background: #fff; border-radius: 8px; box-shadow: 0 10px 30px rgba(0,0,0,0.4); cursor: grab; touch-action: none; user-select: none; }
  #plot:active { cursor: grabbing; }
  #plot svg { width: 100%%; height: auto; display: block; }
</style>
</head>
<body>
<div id="toolbar">
  <button id="reset-view" type="button">Redefinir vista</button>
  <span id="hint">Roda do mouse: zoom · Arraste: mover 2D / girar 3D</span>
</div>
<div id="plot">%s</div>
<script>
(() => {
  const plot = document.getElementById('plot');
  let baseViewBox = null;
  let viewBox = null;
  let drag = null;
  let liveTimer = null;

  function currentSvg() {
    return plot.querySelector('svg');
  }

  function groups(root) {
    return Array.from(root.querySelectorAll('[data-davinci-3d="true"]'));
  }

  function cameraState(group) {
    return {
      elev: Number(group.dataset.elev),
      azim: Number(group.dataset.azim),
      scale: Number(group.dataset.scale)
    };
  }

  function applyViewBox(root) {
    if (viewBox) {
      root.setAttribute('viewBox', [viewBox.x, viewBox.y, viewBox.width, viewBox.height].join(' '));
    }
  }

  function parsePoint(text) {
    return text.split(',').map(Number);
  }

  function project(group, point) {
    const xmin = Number(group.dataset.xmin);
    const xmax = Number(group.dataset.xmax);
    const ymin = Number(group.dataset.ymin);
    const ymax = Number(group.dataset.ymax);
    const zmin = Number(group.dataset.zmin);
    const zmax = Number(group.dataset.zmax);
    const nx = ((point[0] - xmin) / (xmax - xmin)) * 2 - 1;
    const ny = ((point[1] - ymin) / (ymax - ymin)) * 2 - 1;
    const nz = ((point[2] - zmin) / (zmax - zmin)) * 2 - 1;
    const azim = Number(group.dataset.azim) * Math.PI / 180;
    const elev = Number(group.dataset.elev) * Math.PI / 180;
    const ca = Math.cos(azim), sa = Math.sin(azim);
    const ce = Math.cos(elev), se = Math.sin(elev);
    const x1 = nx * ca - ny * sa;
    const y1 = nx * sa + ny * ca;
    const y2 = y1 * se + nz * ce;
    const depth = y1 * ce - nz * se;
    const scale = Number(group.dataset.scale);
    return [Number(group.dataset.cx) + x1 * scale, Number(group.dataset.cy) - y2 * scale, depth];
  }

  function modelPoints(text) {
    return text.split(';').map(parsePoint);
  }

  function redraw3d(group) {
    group.querySelectorAll('[data-kind="bbox"]').forEach(line => {
      const a = project(group, parsePoint(line.dataset.a));
      const b = project(group, parsePoint(line.dataset.b));
      line.setAttribute('x1', a[0]);
      line.setAttribute('y1', a[1]);
      line.setAttribute('x2', b[0]);
      line.setAttribute('y2', b[1]);
    });
    group.querySelectorAll('[data-kind="line3d"]').forEach(line => {
      line.setAttribute('points', modelPoints(line.dataset.points)
        .map(point => {
          const p = project(group, point);
          return p[0] + ',' + p[1];
        }).join(' '));
    });
    group.querySelectorAll('[data-kind="scatter3d"]').forEach(point => {
      const p = project(group, parsePoint(point.dataset.point));
      point.setAttribute('cx', p[0]);
      point.setAttribute('cy', p[1]);
    });
    const surfaces = group.querySelector('[data-davinci-surfaces="true"]');
    if (surfaces) {
      const polygons = Array.from(surfaces.children);
      polygons.forEach(polygon => {
        const projected = modelPoints(polygon.dataset.points).map(point => project(group, point));
        polygon.dataset.depth = projected.reduce((sum, point) => sum + point[2], 0) / projected.length;
        polygon.setAttribute('points', projected.map(point => point[0] + ',' + point[1]).join(' '));
      });
      polygons.sort((a, b) => Number(a.dataset.depth) - Number(b.dataset.depth));
      polygons.forEach(polygon => surfaces.appendChild(polygon));
    }
  }

  window.davinciUpdate = function(svgText) {
    const rootBefore = currentSvg();
    const previousCameras = rootBefore ? groups(rootBefore).map(cameraState) : [];
    plot.innerHTML = svgText;
    const root = currentSvg();
    if (!root) return;
    const box = root.viewBox.baseVal;
    if (!baseViewBox) {
      baseViewBox = { x: box.x, y: box.y, width: box.width, height: box.height };
      viewBox = { ...baseViewBox };
    }
    applyViewBox(root);
    groups(root).forEach((group, index) => {
      if (previousCameras[index]) {
        group.dataset.elev = previousCameras[index].elev;
        group.dataset.azim = previousCameras[index].azim;
        group.dataset.scale = previousCameras[index].scale;
      }
      redraw3d(group);
    });
  };

  function svgPoint(event, root) {
    const point = root.createSVGPoint();
    point.x = event.clientX;
    point.y = event.clientY;
    return point.matrixTransform(root.getScreenCTM().inverse());
  }

  plot.addEventListener('pointerdown', event => {
    const root = currentSvg();
    if (!root) return;
    const target = event.target.closest ? event.target.closest('[data-davinci-3d="true"]') : null;
    const index = target ? groups(root).indexOf(target) : -1;
    if (index >= 0) {
      const camera = cameraState(target);
      drag = { mode: 'rotate', index, x: event.clientX, y: event.clientY, elev: camera.elev, azim: camera.azim };
    } else {
      drag = { mode: 'pan', x: event.clientX, y: event.clientY, box: { ...viewBox } };
    }
    plot.setPointerCapture(event.pointerId);
  });

  plot.addEventListener('pointermove', event => {
    if (!drag) return;
    const root = currentSvg();
    if (!root) return;
    const dx = event.clientX - drag.x;
    const dy = event.clientY - drag.y;
    if (drag.mode === 'rotate') {
      const group = groups(root)[drag.index];
      if (!group) return;
      group.dataset.azim = drag.azim + dx * 0.6;
      group.dataset.elev = Math.max(-89, Math.min(89, drag.elev + dy * 0.6));
      redraw3d(group);
    } else {
      const rect = root.getBoundingClientRect();
      viewBox = {
        x: drag.box.x - dx * drag.box.width / rect.width,
        y: drag.box.y - dy * drag.box.height / rect.height,
        width: drag.box.width,
        height: drag.box.height
      };
      applyViewBox(root);
    }
  });

  function endDrag(event) {
    drag = null;
    if (plot.hasPointerCapture(event.pointerId)) plot.releasePointerCapture(event.pointerId);
  }
  plot.addEventListener('pointerup', endDrag);
  plot.addEventListener('pointercancel', endDrag);

  plot.addEventListener('wheel', event => {
    const root = currentSvg();
    if (!root) return;
    event.preventDefault();
    const target = event.target.closest ? event.target.closest('[data-davinci-3d="true"]') : null;
    if (target) {
      const initial = Number(target.dataset.initialScale);
      const factor = Math.exp(-event.deltaY * 0.001);
      target.dataset.scale = Math.max(initial * 0.1, Math.min(initial * 10, Number(target.dataset.scale) * factor));
      redraw3d(target);
      return;
    }
    const pointer = svgPoint(event, root);
    const factor = Math.exp(event.deltaY * 0.001);
    const width = Math.max(baseViewBox.width * 0.02, Math.min(baseViewBox.width * 50, viewBox.width * factor));
    const height = width * baseViewBox.height / baseViewBox.width;
    const ratio = width / viewBox.width;
    viewBox = {
      x: pointer.x - (pointer.x - viewBox.x) * ratio,
      y: pointer.y - (pointer.y - viewBox.y) * ratio,
      width,
      height
    };
    applyViewBox(root);
  }, { passive: false });

  document.getElementById('reset-view').addEventListener('click', () => {
    if (!baseViewBox) return;
    viewBox = { ...baseViewBox };
    const root = currentSvg();
    if (!root) return;
    applyViewBox(root);
    groups(root).forEach(group => {
      group.dataset.elev = group.dataset.initialElev;
      group.dataset.azim = group.dataset.initialAzim;
      group.dataset.scale = group.dataset.initialScale;
      redraw3d(group);
    });
  });

  window.davinciUpdate(plot.innerHTML);
  window.davinciStartLive = function() {
    if (liveTimer) return;
    liveTimer = setInterval(() => {
      const update = document.createElement('script');
      update.src = '%s';
      update.onload = () => update.remove();
      update.onerror = () => update.remove();
      document.body.appendChild(update);
    }, %d);
  };
  window.davinciStopLive = function() {
    if (liveTimer) clearInterval(liveTimer);
    liveTimer = null;
  };
  %s
})();
</script>
</body>
</html>]], svg_content, LIVE_JS_PATH, math.floor((opts.interval or 0.15) * 1000), opts.live and "window.davinciStartLive();" or "")

    local f = assert(io.open(path, "wb"))
    f:write(html)
    f:close()
    return true
end

function M.update(fig)
    svg.save(fig, LIVE_SVG_PATH)
    write_live_update(fig)
    if not browser_opened then
        M.save_html(fig, LIVE_HTML_PATH, { live = true, interval = 0.15 })
        open_in_browser(LIVE_HTML_PATH)
        browser_opened = true
    end
end

function M.start_live()
    if browser_opened then
        write_live_command("window.davinciStartLive();")
    end
end

function M.stop_live(fig)
    if browser_opened then
        local final_update = fig and ("window.davinciUpdate(" .. js_string(svg.render(fig)) .. ");") or ""
        write_live_command(final_update .. "window.davinciStopLive();")
    end
end

function M.show(fig, opts)
    opts = opts or {}
    local path = opts.path or LIVE_HTML_PATH
    M.save_html(fig, path, { live = opts.live })
    if opts.open ~= false then
        open_in_browser(path)
    end
    return true
end

function M.sleep(dt)
    dt = dt or 0.05
    local t0 = os.clock()
    while os.clock() - t0 < dt do end
end

return M
