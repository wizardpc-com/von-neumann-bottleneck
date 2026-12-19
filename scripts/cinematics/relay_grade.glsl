#version 330
// Lens diffusion operates on linear light, before the exposure curve.
uniform sampler2D negative;
uniform vec2 size;
uniform float time;
out vec4 color;
float grain(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z)-.5;
}
vec3 film(vec3 c){
    c=max(vec3(0.),c-.008);
    return clamp((c*(2.51*c+.03))/(c*(2.43*c+.59)+.14),0.,1.);
}
void main(){
    vec2 uv=gl_FragCoord.xy/size;
    vec2 lens=(uv-.5)*vec2(size.x/size.y,1.);
    float L=log2(size.y/540.);
    vec3 original=textureLod(negative,uv,0.).rgb;
    vec3 soft=textureLod(negative,uv,L+1.).rgb;
    vec3 bloom=vec3(0.);
    for(int i=0;i<5;i++){
        float lod=1.7+float(i)*1.07;
        vec3 c=textureLod(negative,uv,L+lod).rgb;
        bloom+=max(vec3(0.),c-.17)*(.102-.012*float(i));
    }
    // Horizontal flare from the two short, high-energy switching transients.
    float strike=exp(-abs(time-7.75)*13.)+exp(-abs(time-15.54)*6.);
    if(strike>.002){
        for(int i=-12;i<=12;i++){
            float x=float(i)/12.;
            vec3 c=textureLod(negative,uv+vec2(x*.27,0.),2.+L).rgb;
            bloom+=strike*.027*max(vec3(0.),c-1.)*(1.-abs(x));
        }
    }
    vec3 rgb=mix(original,soft,.092)+bloom;
    float dawn=smoothstep(15.52,21.9,time);
    rgb*=mix(vec3(.818,.851,.86),vec3(1.,.944,.88),dawn)*(1.-.42*dot(lens,lens));
    rgb=pow(film(rgb),vec3(.493));
    rgb+=grain(gl_FragCoord.xy+fract(time*1423.1)*133.3)*.021;
    float blackout=smoothstep(14.51,14.74,time)*(1.-smoothstep(15.,15.59,time));
    float fade=smoothstep(0.,.85,time)*(1.-smoothstep(22.5,24.,time))*(1.-blackout);
    color=vec4(rgb*fade,1.);
}
