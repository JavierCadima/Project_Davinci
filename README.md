<p align="center">
  <img src="Banner.png" alt="Project Davinci banner" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Lua-5.4-blue.svg" alt="Lua 5.4">
  <img src="https://img.shields.io/badge/Status-In%20Development-orange.svg" alt="Development status">
</p>

<p align="center">
  <a href="#portugues">Português</a> •
  <a href="#english">English</a> •
  <a href="#espanol">Español</a>
</p>

---

# Project Davinci

Biblioteca de gráficos para Lua, inspirada na API `matplotlib.pyplot`, com suporte a gráficos 2D, 3D e atualização em tempo real.

---

<a id="portugues"></a>

## Português

O **Project Davinci** permite criar e exportar gráficos usando Lua, sem precisar de uma biblioteca gráfica externa para os formatos principais.

### Recursos

- Gráficos 2D: linhas, dispersão, barras, histogramas, títulos, eixos, grade e legendas.
- Gráficos 3D: linhas, pontos e superfícies.
- Visualizador interativo no navegador: zoom com a roda do mouse; arraste para mover gráficos 2D ou girar gráficos 3D.
- Modo em tempo real com `plt.ion()`, `plt.pause()` e `plt.ioff()`.
- Texto com subscritos, sobrescritos e símbolos gregos/matemáticos.
- Exportação para SVG, PDF, PNG e PPM em Lua; JPEG depende de Pillow ou ImageMagick.
- Usa o [Astros](https://github.com/JavierCadima/Project-Astros) incluído em `deps/Project-Astros` para `linspace`. O caminho da dependência é configurado pela biblioteca.

### Requisitos

- Lua 5.4 ou posterior.
- Um navegador padrão para abrir o visualizador interativo.
- Pillow ou ImageMagick (opcional, apenas para JPEG).

### Início rápido

```lua
local plt = require("davinci")

local x = plt.linspace(0, 2 * math.pi, 100)
local y = {}
for i, value in ipairs(x) do
    y[i] = math.sin(value)
end

plt.plot(x, y, { color = "#1f77b4", linewidth = 2, label = "sin(x)" })
plt.title("Função seno")
plt.xlabel("x (rad)")
plt.ylabel("y")
plt.legend()
plt.savefig("seno.svg")
plt.show()
```

`plt.show()` abre o visualizador interativo no navegador. A roda do mouse controla o zoom; arrastar move o gráfico 2D. Use **Redefinir vista** para restaurar a visualização.

### Gráficos 3D e tempo real

O exemplo [demo_3d_surf.lua](./examples/demo_3d_surf.lua) exporta uma superfície 3D e abre o visualizador, onde é possível girá-la arrastando o mouse e aproximar/afastar com a roda.

Para acompanhar alterações enquanto o script roda:

```lua
plt.ion()

for frame = 1, 30 do
    plt.cla()
    plt.plot({1, 2, 3}, {frame, frame + 1, frame})
    plt.title(string.format("Quadro %d", frame))
    plt.pause(0.05)
end

plt.ioff()
```

`plt.ioff()` interrompe as atualizações e mantém o último quadro aberto.

### Testes e exemplos

Execute os comandos na raiz do projeto:

```powershell
lua tests/test_davinci.lua
lua examples/demo_2d.lua
lua examples/demo_3d_surf.lua
lua examples/demo_realtime.lua
```

Os exemplos e testes também podem ser iniciados pelo nome dentro das respectivas pastas. Veja os arquivos em [examples](./examples/) e [tests](./tests/).

---

<a id="english"></a>

## English

**Project Davinci** is a Lua plotting library inspired by the `matplotlib.pyplot` API. It supports 2D, 3D, and real-time plots.

### Features

- 2D plots: lines, scatter, bars, histograms, titles, axes, grids, and legends.
- 3D plots: lines, points, and surfaces.
- Interactive browser viewer: use the mouse wheel to zoom; drag to pan 2D plots or rotate 3D plots.
- Real-time mode with `plt.ion()`, `plt.pause()`, and `plt.ioff()`.
- Rich text with subscripts, superscripts, and Greek/math symbols.
- SVG, PDF, PNG, and PPM export in Lua; JPEG requires Pillow or ImageMagick.
- Uses the bundled [Astros library](./deps/Project-Astros/README.md) from `deps/Project-Astros` for `linspace`. Davinci configures the dependency path automatically.

### Requirements

- Lua 5.4 or later.
- A default browser to open the interactive viewer.
- Pillow or ImageMagick (optional, for JPEG output only).

### Quick start

```lua
local plt = require("davinci")

local x = plt.linspace(0, 2 * math.pi, 100)
local y = {}
for i, value in ipairs(x) do
    y[i] = math.sin(value)
end

plt.plot(x, y, { color = "#1f77b4", linewidth = 2, label = "sin(x)" })
plt.title("Sine function")
plt.xlabel("x (rad)")
plt.ylabel("y")
plt.legend()
plt.savefig("sine.svg")
plt.show()
```

`plt.show()` opens the interactive browser viewer. Use the mouse wheel to zoom and drag to pan a 2D plot. Click **Redefinir vista** (the button label in the Portuguese UI) to restore the view.

### 3D and real-time plots

[demo_3d_surf.lua](./examples/demo_3d_surf.lua) exports a 3D surface and opens the viewer. Drag to rotate it and use the mouse wheel to zoom.

To display updates while a script is running:

```lua
plt.ion()

for frame = 1, 30 do
    plt.cla()
    plt.plot({1, 2, 3}, {frame, frame + 1, frame})
    plt.title(string.format("Frame %d", frame))
    plt.pause(0.05)
end

plt.ioff()
```

`plt.ioff()` stops updates and leaves the final frame open.

### Tests and examples

Run these commands from the project root:

```powershell
lua tests/test_davinci.lua
lua examples/demo_2d.lua
lua examples/demo_3d_surf.lua
lua examples/demo_realtime.lua
```

The examples and tests can also be started by filename from their own folders. Browse [examples](./examples/) and [tests](./tests/).

---

<a id="espanol"></a>

## Español

**Project Davinci** es una biblioteca gráfica para Lua inspirada en la API `matplotlib.pyplot`. Admite gráficos 2D, 3D y en tiempo real.

### Características

- Gráficos 2D: líneas, dispersión, barras, histogramas, títulos, ejes, cuadrícula y leyendas.
- Gráficos 3D: líneas, puntos y superficies.
- Visor interactivo en el navegador: usa la rueda del ratón para ampliar; arrastra para mover gráficos 2D o girar gráficos 3D.
- Modo en tiempo real con `plt.ion()`, `plt.pause()` y `plt.ioff()`.
- Texto enriquecido con subíndices, superíndices y símbolos griegos/matemáticos.
- Exportación a SVG, PDF, PNG y PPM en Lua; JPEG requiere Pillow o ImageMagick.
- Usa la biblioteca [Astros](./deps/Project-Astros/README.md), incluida en `deps/Project-Astros`, para `linspace`. Davinci configura la ruta de la dependencia automáticamente.

### Requisitos

- Lua 5.4 o posterior.
- Un navegador predeterminado para abrir el visor interactivo.
- Pillow o ImageMagick (opcional, solo para exportar JPEG).

### Inicio rápido

```lua
local plt = require("davinci")

local x = plt.linspace(0, 2 * math.pi, 100)
local y = {}
for i, value in ipairs(x) do
    y[i] = math.sin(value)
end

plt.plot(x, y, { color = "#1f77b4", linewidth = 2, label = "sin(x)" })
plt.title("Función seno")
plt.xlabel("x (rad)")
plt.ylabel("y")
plt.legend()
plt.savefig("seno.svg")
plt.show()
```

`plt.show()` abre el visor interactivo en el navegador. Usa la rueda del ratón para ampliar y arrastra para mover el gráfico 2D. Pulsa **Redefinir vista** para restaurar la vista.

### Gráficos 3D y en tiempo real

[demo_3d_surf.lua](./examples/demo_3d_surf.lua) exporta una superficie 3D y abre el visor. Arrastra para girarla y usa la rueda del ratón para cambiar el zoom.

Para mostrar actualizaciones mientras se ejecuta el script:

```lua
plt.ion()

for frame = 1, 30 do
    plt.cla()
    plt.plot({1, 2, 3}, {frame, frame + 1, frame})
    plt.title(string.format("Cuadro %d", frame))
    plt.pause(0.05)
end

plt.ioff()
```

`plt.ioff()` detiene las actualizaciones y mantiene abierto el último cuadro.

### Pruebas y ejemplos

Ejecuta estos comandos desde la raíz del proyecto:

```powershell
lua tests/test_davinci.lua
lua examples/demo_2d.lua
lua examples/demo_3d_surf.lua
lua examples/demo_realtime.lua
```

También puedes iniciar los ejemplos y las pruebas por nombre desde sus propias carpetas. Consulta [examples](./examples/) y [tests](./tests/).
