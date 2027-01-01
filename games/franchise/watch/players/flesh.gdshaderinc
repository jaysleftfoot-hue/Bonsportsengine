// What skin looks like close up and from afar, shared by the shaders of the limbs and the face.

// A patch of skin 32 mm wide: its lines and pores as a tilt (rg) and how high it is (b).
uniform sampler2D pores : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;

// Light goes a little way into skin and comes out red: the edge of a shadow is warm, never grey.
const vec3 BLOOD = vec3(0.070, 0.028, 0.019);
