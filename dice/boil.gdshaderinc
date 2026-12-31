// The pen and fill sample the same local coordinates before projection. Shared
// corners remain closed while the silhouette cycles through its three passes.
vec3 ink_shape(vec3 position, float cel) {
	float phase = cel * 2.094395;
	float edge = sin(dot(position,vec3(10.0,6.0,11.0))+phase)*0.009
		+ sin(dot(position,vec3(31.0,29.0,21.0))-phase)*0.006;
	return position * (1.0 + edge);
}
