# 나의 숲 장식

내장 이미지 생성 도구(image_gen)로 제작한 투명 PNG 아틀라스는 [assets/woodland.png](../assets/woodland.png)에 있습니다. 3열 3행으로 나뉘며 왼쪽 위부터 오른쪽으로 순서대로 아이템 ID 4~12에 대응합니다. 원본 알파 채널은 보존하고 Flutter에서 반투명 배경을 걸러 냅니다.

## 생성 프롬프트

```text
Produce ONE square 3x3 transparent sprite atlas for an original isometric woodland campsite decorating game. Precisely aligned nine individual separated game props on TRANSPARENT backgrounds. Each sprite centered in one equal square cell with 12 percent clear margin on every side. No crop. Use the same orthographic isometric camera, slightly elevated 30 degrees, high quality stylized 3D game assets with crisp faceted forms and rich sunny painted surfaces like a detailed miniature cozy low-poly game. Strong silhouettes at small size. Jewel-like saturated colors. No people or animals. No lettering. No tile bases, backdrops, no border, no separators or UI. Soft contact at bottom. All nine props isolated.
Top row left to right: A single tree with a round full pink cherry blossom canopy and brown trunk with roots; a single bright orange red autumn maple tree with trunk; a lush compact cluster of large multicolored daisies in foliage.
Middle row left to right: Single rustic log park bench with backrest; a tiny round turquoise lily pond edged with smooth gray pebbles and a pink water lily; a cluster of red capped white spotted mushrooms in moss.
Bottom row left to right: Vintage dark wrought iron streetlamp on a sturdy post with luminous golden yellow glass; two wooden poles joined by a draping string of five glowing yellow festoon light bulbs; a large glowing warm amber camping lantern with teal green metal frame and handle.
Entire canvas is a single texture atlas PNG with transparent alpha, exactly 3 columns x 3 rows evenly spaced, same size cells, all objects fully visible. Align centers x=16.67%,50%,83.33% and y=16.67%,50%,83.33%.
```
