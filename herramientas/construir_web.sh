#!/bin/zsh
# Arma build/web_src: copia del juego con los modelos livianos, lista para exportar a navegador.
# Antes: blender -b --factory-startup -P herramientas/modelos_web.py -- models build/web_models
set -e
cd "${0:h}/.."
rsync -a --delete --exclude .git --exclude .godot --exclude build --exclude models --exclude reel --exclude capturas --exclude herramientas ./ build/web_src/
mkdir -p build/web_src/models
rsync -a --exclude custodios_piramide_doble.glb build/web_models/ build/web_src/models/
cd build/web_src
godot --headless --path . --import >/dev/null 2>&1 || true
# texturas con pérdida (webp) en vez de formatos de tarjeta de video; mallas sin LOD ni copia de sombra
sed -i '' -E 's#^compress/mode=.*#compress/mode=1#; s#^compress/lossy_quality=.*#compress/lossy_quality=0.8#; s#^detect_3d/compress_to=.*#detect_3d/compress_to=0#; s#^mipmaps/generate=.*#mipmaps/generate=true#' models/*.jpg.import arte/**/*.jpg.import
sed -i '' -E 's#^meshes/generate_lods=.*#meshes/generate_lods=false#; s#^meshes/create_shadow_meshes=.*#meshes/create_shadow_meshes=false#' models/*.glb.import
rm -rf .godot/imported
godot --headless --path . --import 2>&1 | grep -E 'SCRIPT ERROR|SHADER ERROR|Failed' || true
du -sh .godot/imported
# exportar (hacen falta las plantillas web de Godot de la misma versión)
mkdir -p web_pagina ../web
cp ../../web_pagina/pagina.html web_pagina/
rm -rf ../web/*(N)
godot --headless --path . --export-release Web "$PWD/../web/index.html" 2>&1 | grep -E 'ERROR|error' || true
cp ../../web_pagina/{logo.svg,portada.jpg,vercel.json} ../web/
# el paquete lleva su huella en el nombre: el navegador lo guarda, y cada versión nueva se baja sola
H=$(shasum ../web/index.pck | cut -c1-10)
mv ../web/index.pck ../web/fighters-$H.pck
sed -i '' "s/\"index\.pck\":/\"fighters-$H.pck\":/; s/const CONFIG = {/const CONFIG = {\"mainPack\":\"fighters-$H.pck\",/" ../web/index.html
ls -la ../web; du -sh ../web
