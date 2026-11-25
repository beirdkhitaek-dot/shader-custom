#version 120

varying vec4 glcolor;
varying vec3 viewDir;

void main() {
    glcolor = gl_Color;
    viewDir = (gl_ModelViewMatrix * gl_Vertex).xyz;
    gl_Position = ftransform();
}
