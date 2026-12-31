// Drzewa, skały i flora w nowym wyglądzie (LandFlora). Siatka zna tylko części i odcień, a kolory podaje materiał,
// więc ten sam kształt może mieć paletę innej krainy.
// UV.x numer części, COLOR.r odcień od low do high, COLOR.g mech (część 5), COLOR.a cień, UV.y kołysanie w metrach,
// UV2.x świecenie nocą, UV2.y prześwit.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://art/materials/land_flora.gdshaderinc"
