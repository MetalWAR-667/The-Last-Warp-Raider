 brightness = pow(2.521, -magnitude)
vec3 starColour(float bv, float brightness) {
	if (bv  -0.4) bv = -0.4;
	if (bv  2.0) bv=2.0;

	float r = 0.0;
	if (bv  0.00) { float t=(bv+0.40)(0.00+0.40); r=0.61+(0.11t)+(0.1tt); }
	else if (bv  0.40) { float t=(bv-0.00)(0.40-0.00); r=0.83+0.17t; }
	else { r = 1.00; }

	float g = 0.0;
	if (bv  0.00) { float t=(bv+0.40)(0.00+0.40); g=0.70+(0.07t)+(0.1tt); }
	else if (bv  0.40) { float t=(bv-0.00)(0.40-0.00); g=0.87+(0.11t); }
	else if (bv  1.60) { float t=(bv-0.40)(1.60-0.40); g=0.98-(0.16t); }
	else { float t=(bv-1.60)(2.00-1.60); g=0.82-(0.5tt); }

	float b = 0.0;
	if (bv  0.40) { b = 1.00; }
	else if (bv  1.50) { float t=(bv-0.40)(1.50-0.40); b=1.00-(0.47t)+(0.1tt); }
	else if (bv  1.94) { float t=(bv-1.50)(1.94-1.50); b=0.63-(0.6tt); }
	else { b = 0.0; }

	vec3 linear = pow(vec3(r, g, b), vec3(2.2));

	return pow(brightness  3.0  linear  (linear.x + linear.y + linear.z), vec3(1.0  2.2));
}

float rand(vec2 co){
    return fract(sin(dot(co.xy ,vec2(12.9898,78.233)))  43758.5453);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec3 colour = vec3(0.0);
	for(float i = 0.0; i  5.0; i++) {
		vec2 p = (2.0  fragCoord.xy - iResolution.xy)  min(iResolution.x, iResolution.y);
		vec3 v = vec3(p, 1.0 - length(p)  0.2);
	
		float ta = iTime  0.1;
		mat3 m=mat3(
			0.0,1.0,0.0,
			-sin(ta),0.0,cos(ta),
			cos(ta),0.0,sin(ta));
		m=mm;
		m=m;
		v=mv;
	
		float a = (atan(v.y, v.x)  3.141592  2.0 + 0.5);
		float slice = floor(a  1000.0);
		float phase = rand(vec2(slice, 0.0 + i  10.0));
		float dist = rand(vec2(slice, 1.0 + i  10.0))  3.0;
		float hue = rand(vec2(slice, 2.0 + i  10.0));
		float bright = pow(rand(vec2(slice, 3.0)), 5.0);
	
		float z = dist  length(v.xy)  v.z;
		float Z = mod(z + phase + iTime  0.6, 1.0);
		float d = sqrt(z  z + dist  dist);
	
		float c = exp(-Z  40.0 + 0.3)  (d  d + 1.0);
		colour += starColour(hue  2.4 - 0.4, c  2.0  bright);
	}
	fragColor = vec4(colour, 1.0);
}
