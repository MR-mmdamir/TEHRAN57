# Tehran 57 — historical mapping evidence register

## Target date and confidence policy

Target scene date: 1978–1979 (1357 SH).
Do not describe generated geometry as a verified 1357 reconstruction unless its geometry has been digitized from a dated source and independently checked against another source. Existing procedural Bazaar layout is explicitly a provisional gameplay blockout, not a historical street survey.

## Primary cartographic source

### Tehran city map, Azar 1354 (Nov–Dec 1975)
- Publisher/creator listed by the catalog: Jahan Geographic & Cartographic Company.
- Scale: 1:25,000.
- Map type: city map.
- Cataloged bounds: 35.5931846–35.8347125 N, 51.3067442–51.5146503 E.
- Wikimedia Commons file page: https://commons.wikimedia.org/wiki/File:Tehran_map,_Azar_1354_(Nov-Dec_1975).jpg
- Georeferenced map record: https://warper.wmflabs.org/maps/7018
- Warper record reports six control points. It offers a KML export and WMS/tiles endpoints.
- Use: primary basis for street centerlines, block outlines, street names and broad urban fabric after the Bazaar/Arg crop has been georeferenced and checked.
- Limit: the record's georeferencing has only six control points and should be treated as approximate until local control points around the target district are checked.

## Supporting sources

### Sahab map of Tehran city & suburbs (circa 1970)
- Catalog: David Rumsey Historical Map Collection.
- Publisher: Sahab Geographic & Drafting Institute.
- Scale: 1:50,000; catalog notes date estimated.
- Record: https://www.davidrumsey.com/luna/servlet/detail/RUMSEY~8~1~354506~90121490
- Use: regional context and cross-check only; scale/date make it unsuitable as the sole source for narrow bazaar alleys.

### Tehran map, 1961 (Sahab)
- Catalog record: Wikimedia Commons / Sahab city plan.
- Record: https://commons.wikimedia.org/wiki/File:1961_Sahab_City_Plan_or_Map_of_Tehran,_Iran.jpg
- Use: temporal cross-check for street and block continuity; do not assume unchanged conditions in 1357.

### Golestan Palace World Heritage nomination (ICHHTO, submitted 2012)
- Official nomination PDF: https://whc.unesco.org/uploads/nominations/1422.pdf
- Relevant documented facts:
  - Tehran's historic quarters included Udlajan, Sangelaj, Chaleh Meydan, Bazaar and Arg.
  - Arg was the governmental quarter.
  - The Golestan complex contains distinct historic structures, including Shams-ol-Emareh, Takht-e Marmar, Kakh-e Abyaz and later Pahlavi-era additions.
  - The nomination describes the historic Bazaar and traditional religious centres in the surrounding urban fabric.
- Use: architectural identity and landmark inventory; not a substitute for a 1354 parcel map.

### Tehran town plan, 1952
- American Geographical Society Library, University of Wisconsin–Milwaukee.
- Scale 1:10,000; date of information stated as 1948.
- Record: https://collections.lib.uwm.edu/digital/collection/agdm/id/2117/
- Use: detailed older street/building cross-check where the 1975 map is unclear; not a direct 1357 truth source.

## Digitization workflow required before claiming historical accuracy

1. Obtain the 1975 map image and georeferenced raster/tiles. Preserve the source file and its license/attribution metadata.
2. Re-georeference the Bazaar/Arg crop using identifiable street intersections and stable monuments. Do not rely solely on the existing six-point city-wide warp.
3. Trace street centerlines and block/parcel polygons as vector GeoJSON. Store source ID, map date, digitizer, confidence and estimated width for every feature.
4. Compare the trace with the circa-1970 Sahab map and the 1952 1:10,000 town plan. Record conflicts rather than silently guessing.
5. For landmarks, use the UNESCO nomination and dated photographs/plans. Separate structures confirmed to exist by 1357 from later additions or present-day restorations.
6. Generate road surfaces, sidewalks, curbs and building masses from the vector data. Keep collision geometry tied to the same polygons.
7. Add automated checks for connected road graph, dead-end/access rules, overlapping parcels, road widths, missing collision and vehicle clearance.
8. Capture overhead and street-level Godot screenshots, then compare them against the historic map crop. CI success alone does not establish historical fidelity or real-device playability.

## Landmark inventory — documented, but geometry still needs source-backed tracing

Initial candidate set inside/adjacent to Arg:
- Golestan Palace complex (compound footprint; do not reduce to a single generic building).
- Shams-ol-Emareh.
- Takht-e Marmar.
- Kakh-e Abyaz.
- Takiyeh Dowlat (historical site; confirm exact 1357 state and footprint from period sources).
- Dar al-Fonun (verify the period footprint against 1975 map/photos before placement).

Each landmark must have an individual scene/model, a source citation, a 1357 existence/status note, and a confidence grade. No coordinates or dimensions are invented in this register.

## Current implementation status

- `scripts/historic_bazaar_layout.gd` is a deterministic procedural blockout with invented grid/plot parameters. It is useful for testing streaming and collision, but it is NOT digitized from historical evidence.
- The current OSM fallback and procedural blockout must not be presented as a verified historical reconstruction.
- No precise 1357 road centerline dataset or individually verified landmark coordinates have yet been committed.
