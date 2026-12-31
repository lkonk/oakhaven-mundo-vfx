// dissolve.gdshaderinc: desfazer por ruído com borda em brasa. Usado em dissolve, toon_dark_fantasy, bichos e contorno.
group_uniforms dissolucao;
uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float noise_scale = 1.6;
uniform float edge_width : hint_range(0.0, 0.4) = 0.09;
uniform float edge_energy : hint_range(0.0, 12.0) = 3.4; // acima de 1 apanha o brilho (glow)
group_uniforms;

/** Devolve quanto falta para este ponto se desfazer: negativo = já não existe. `quanto_ja` de 0 a 1. `subida` faz subir dos pés à cabeça. */
float dissolve_resta(vec2 onde, float subida, float quanto_ja) {
	float n = texture(noise_texture, onde * noise_scale).r;
	return n * 0.72 + clamp(subida, 0.0, 1.0) * 0.28 - quanto_ja * (1.0 + edge_width) + edge_width * step(quanto_ja, 0.0);
}

/** A borda a arder: 1 no corte, 0 para lá da largura. */
float dissolve_borda(float falta) {
	float k = clamp(1.0 - falta / max(edge_width, 0.001), 0.0, 1.0);
	return k * k;
}
