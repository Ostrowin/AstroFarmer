// Drzewa ze wstęgami (łąka): land_flora.gdshader z kurtyną i nocnym kolorem. Wstęgi między kamerą a farmerem unoszą się,
// więc nie zasłaniają widoku. COLOR.b to zwis wstęgi: 1 = 16 m (HANG w tools/meadow_models/trees.gd).
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#define LAND_CURTAIN
#include "res://art/materials/land_flora.gdshaderinc"
