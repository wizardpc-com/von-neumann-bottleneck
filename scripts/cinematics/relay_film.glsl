#version 330
// World units are metres. Bridge spans the river towards +Z.
uniform vec2 size;
uniform float time;
uniform int samples;
uniform int fps;
out vec4 color;
const float PI=3.14159265;
const vec3 copper=vec3(1.0,.515,.185);
const vec3 ion=vec3(.18,.82,1.);
float T;
int shot;
float sat(float x){return clamp(x,0.,1.);}
float s(float a,float b,float x){float u=sat((x-a)/(b-a));return u*u*(3.-2.*u);}
float sq(float x){return x*x;}
mat2 rot(float a){float c=cos(a),q=sin(a);return mat2(c,q,-q,c);}
float hash(vec2 p){
    vec3 u=fract(p.xyx*vec3(.1031,.1030,.0973));
    u+=dot(u,u.yzx+33.33);
    return fract((u.x+u.y)*u.z);
}
float noise(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float cloud(vec2 p){
    float n=0.,a=.52;
    for(int i=0;i<6;i++){
        n+=noise(p)*a;
        p=mat2(1.6,-1.2,1.2,1.6)*p+vec2(3.1,9.8);a*=.5;
    }
    return n;
}
float box(vec3 p,vec3 h){vec3 d=abs(p)-h;return max(d.x,max(d.y,d.z));}
float cyl(vec2 d,float y,float r,float h){return max(length(d)-r,abs(y)-h);}
float rep(float x,float period){return mod(x+.5*period,period)-.5*period;}
vec2 nearHit(vec2 a,float d,float m){return d<a.x?vec2(d,m):a;}
float pulse(float z){
    float front=-26.+(T-8.75)*11.3;
    return s(8.5,9.,T)*s(-.52,.25,front-z)*s(15.1,14.5,T);
}
float wave(vec3 p){
    float dist=length((p.xz-vec2(0.,36.))*vec2(1.,.76));
    // The relay lights the dome first, then the waterfront, then the skyline.
    return s(0.,.51,T-15.29-.056*dist-.015*p.y);
}
float lightning(){
    return .88*exp(-abs(T-1.58)*17.)+.44*exp(-abs(T-1.72)*42.)+.37*exp(-abs(T-3.54)*23.);
}
vec3 lightDir(){return normalize(vec3(-.46,.39,.82));}
vec3 haze(){return mix(vec3(.084,.155,.247),vec3(.128,.189,.275),s(15.,22.,T))*(1.+lightning()*1.3);}
vec3 sky(vec3 rd){
    vec3 ray=lightDir();
    float sun=sat(dot(rd,ray));
    float height=max(.026,rd.y+.12);
    vec2 uv=rd.xz/height+vec2(.014*T,0.);
    float n=cloud(uv*1.22)+.095*cloud(uv*5.);
    float dawn=.28*s(15.2,22.,T);
    vec3 sky=mix(vec3(.045,.09,.16),vec3(.56,.65,.71),s(.92,.27,n));
    sky*=.28+.42*dawn+lightning()*1.3;
    float opening=s(.66,.29,n);
    sky+=mix(vec3(.39,.47,.59),vec3(1.,.69,.4),dawn)*pow(sun,14.)*(.1+1.18*opening)*(1.+lightning()*2.);
    sky+=copper*pow(sun,118.)*dawn*opening*5.;
    return mix(haze(),sky,s(-.08,.19,rd.y));
}
// Staggered district blocks, a stepped central power station, and a river quay.
vec2 blocks(vec3 p){
    vec2 id=floor((p.xz+vec2(5.,-34.))/10.);
    vec2 rel=p.xz-vec2(id.x*10.,39.+id.y*10.);
    float seed=hash(id+3.84);
    float h=5.5+23.*pow(hash(id+23.52),2.)+id.y*.9;
    h*=id.y<.5?.37:1.;
    h*=mix(.6,1.,s(0.,21.,abs(id.x*10.)));
    vec2 d=abs(rel);
    float u=max(d.x,d.y),v=min(d.x,d.y);
    float width=2.35+1.58*seed;
    float tower=seed<.28?length(rel):max(u,(u+v)*.74);
    float walls=max(tower-width,p.y-h);
    float roof=max(tower-width*.76,p.y-h-1.7);
    float flue=max(tower-width*.43,p.y-h-2.7);
    float spire=max(tower-.13,p.y-h-(seed>.51?4.2+2.*seed:2.65));
    if(seed<.27) flue=min(flue,length(vec3(rel,p.y-h-1.54))-width*.73);
    if(seed>.71) walls=min(walls,max(max(d.x-width*.87,d.y-width-.47),p.y-h*.74));
    vec2 hit=vec2(min(min(walls,roof),min(flue,spire)),2.);
    hit=nearHit(hit,max(max(tower-width-.23,abs(p.y-h+.3)-.19),-p.y),3.);
    hit=nearHit(hit,max(u-4.32,p.y-2.8),3.);
    float podium=max(max(d.x,d.y)-4.02,p.y-4.35-1.1*seed);
    hit=nearHit(hit,podium,2.);
    hit=nearHit(hit,max(u-4.19,abs(p.y-4.25-1.1*seed)-.135),3.);
    if(h>9.){
        float rib=max(tower-width-.095,abs(rep(p.y-1.45,3.57))-.075);
        hit=nearHit(hit,max(rib,p.y-h),3.);
    }
    if(abs(id.x)<.5 && id.y<.5){
        float r=length(rel);
        float crown=min(max(tower-3.38,p.y-16.),max(r-2.7,p.y-18.));
        crown=min(crown,length(vec3(rel,p.y-17.9))-2.66);
        hit=vec2(min(crown,max(r-.42,p.y-23.7)),4.);
        hit=nearHit(hit,max(r-2.92,abs(p.y-17.8)-.25),3.);
        hit=nearHit(hit,max(tower-3.61,abs(p.y-15.8)-.16),3.);
        hit=nearHit(hit,max(r-.52,abs(p.y-22.45)-.8),9.);
        hit=nearHit(hit,max(r-3.89,abs(p.y-7.24)-.28),3.);
        hit=nearHit(hit,max(tower-3.88,p.y-7.04),3.);
        // Tall induction ring at the point where the bypass enters the substation.
        float annulus=length(vec2(rel.x,p.y-6.11));
        hit=nearHit(hit,max(annulus-2.26,abs(rel.y+4.06)-.41),5.);
        hit=nearHit(hit,max(abs(annulus-1.82)-.113,abs(rel.y+4.53)-.057),8.);
        hit=nearHit(hit,max(abs(annulus-1.47)-.051,abs(rel.y+4.5)-.064),8.);
    }
    return hit;
}
vec2 bridge(vec3 p){
    float x=abs(p.x);
    vec3 q=vec3(x,p.y,rep(p.z,12.));
    vec2 hit=vec2(box(q-vec3(0.,4.4,0.),vec3(3.7,.44,6.2)),3.);
    hit=nearHit(hit,box(q-vec3(0.,1.8,0.),vec3(2.8,2.1,.76)),3.);
    hit=nearHit(hit,box(q-vec3(0.,3.6,0.),vec3(3.82,.44,1.05)),5.);
    hit=nearHit(hit,box(q-vec3(3.45,6.35,0.),vec3(.18,2.4,.22)),5.);
    hit=nearHit(hit,box(q-vec3(3.45,8.77,0.),vec3(.26,.16,.32)),9.);
    hit=nearHit(hit,box(q-vec3(3.42,5.03,0.),vec3(.19,.27,6.1)),5.);
    hit=nearHit(hit,box(q-vec3(3.44,5.54,0.),vec3(.068,.056,6.1)),6.);
    hit=nearHit(hit,box(vec3(x-3.43,p.y-5.3,rep(p.z,1.5)),vec3(.053,.5,.052)),5.);
    float brace=(abs(q.z)*.88+p.y-8.36)*.72;
    hit=nearHit(hit,max(abs(x-3.47)-.094,max(abs(brace)-.095,4.08-p.y)),5.);
    hit=nearHit(hit,box(q-vec3(0.,4.95,0.),vec3(.65,.22,6.1)),5.);
    hit=nearHit(hit,length(vec2(x-.32,p.y-5.15))-.152,6.);
    hit=nearHit(hit,box(vec3(x-.32,p.y-5.16,rep(p.z,1.5)),vec3(.251,.184,.084)),5.);
    hit=nearHit(hit,box(q-vec3(1.45,4.87,0.),vec3(.052,.038,6.1)),7.);
    return hit;
}
// An older elevated line ends on either side of the breach. Its warning
// lights stay red even after the lower bypass starts carrying power.
vec2 breach(vec3 p){
    vec3 q=vec3(p.x+16.,p.y-7.6,p.z-6.);
    float k=abs(q.z);
    q.y+=.14*max(0.,10.-k);
    vec2 a=vec2(max(abs(q.x)-2.9,abs(q.y)-.65),5.);
    float x=abs(q.x);
    a=nearHit(a,max(abs(x-2.65)-.19,abs(q.y)-.91),10.);
    a=nearHit(a,max(abs(x-2.65)-.045,abs(q.y-1.48)-.055),3.);
    a=nearHit(a,box(vec3(x-2.65,q.y-1.1,rep(q.z,1.27)),vec3(.059,.41,.077)),5.);
    a=nearHit(a,max(abs(rep(q.x,1.42))-.135,abs(q.y-.86)-.15),5.);
    a=nearHit(a,max(abs(q.x)-3.04,abs(q.y+.52)-.152),3.);
    float tear=6.45+.34*sin(4.2*q.x)+.27*sin(11.*q.x)+.54*q.y;
    a.x=max(a.x,(tear-k)*.17);
    a=nearHit(a,max(max(abs(rep(q.x,.73))-.04,abs(q.y+.48)-.04),5.+.82*sin(3.*q.x)-k),5.);
    vec3 b=vec3(x,q.y,rep(k-10.,13.));
    a=nearHit(a,box(b-vec3(0.,-4.,0.),vec3(1.76,3.6,1.05)),3.);
    a=nearHit(a,box(b-vec3(0.,-1.,0.),vec3(3.15,.68,1.47)),3.);
    a=nearHit(a,box(b-vec3(2.61,.73,0.),vec3(.27,1.57,.25)),5.);
    a=nearHit(a,box(b-vec3(2.61,2.47,0.),vec3(.18,.18,.17)),17.);
    return a;
}
vec2 world(vec3 p){
    vec2 hit=vec2(180.,0.);
    if(p.z>=34.) hit=blocks(p);
    else hit.x=34.54-p.z;
    hit=nearHit(hit,max(30.5-p.z,p.y-2.3),3.);
    float old=max(abs(p.x+16.)-3.35,max(p.z-34.,p.y-10.6));
    if(old<.6){
        vec2 rail=breach(p);
        hit=nearHit(hit,max(rail.x,p.z-33.4),rail.y);
    }else hit.x=min(hit.x,old);
    if(p.z>28.){
        vec3 q=vec3(rep(p.x,5.),p.y,p.z);
        hit=nearHit(hit,box(q-vec3(0.,1.35,30.39),vec3(.34,1.4,.52)),5.);
        hit=nearHit(hit,box(q-vec3(0.,2.39,30.31),vec3(2.53,.12,.31)),3.);
        hit=nearHit(hit,box(q-vec3(0.,2.,29.85),vec3(.19,.073,.058)),9.);
    }else hit.x=min(hit.x,29.68-p.z);
    if(abs(p.x)<5. && p.z<36.) {
        vec2 b=bridge(p);
        hit=nearHit(hit,max(b.x,p.z-35.8),b.y);
    }else hit.x=min(hit.x,max(abs(p.x)-4.3,p.z-35.5));
    return hit;
}
// Machined contactor, viewed along its sliding copper contacts.
float throwGap(){return 1.02-.16*s(5.,7.45,T)-.86*s(7.50,7.75,T)+.05*exp(-15.*max(0.,T-7.75))*sin(56.*max(0.,T-7.75));}
float live(){return s(8.16,8.6,T);}
vec2 machine(vec3 p){
    float r=length(p.yz),x=abs(p.x)-throwGap();
    float a=atan(p.y,p.z);
    vec2 hit=vec2(max(r-.538,-.039-x),10.);
    hit=nearHit(hit,max(r-.585,abs(x-.165)-.129),11.);
    hit=nearHit(hit,max(r-.66,abs(x-.58)-.265),10.);
    hit=nearHit(hit,max(r-.74,abs(x-.40)-.032),12.);
    hit=nearHit(hit,max(r-.726,abs(x-.734)-.054),11.);
    hit=nearHit(hit,max(r-.81,abs(x-1.19)-.435),13.);
    hit=nearHit(hit,max(r-.97,max(abs(rep(x-.92,.14))-.029,abs(x-1.2)-.34)),10.);
    hit=nearHit(hit,max(r-1.19,1.59-x),11.);
    hit=nearHit(hit,max(r-1.25,abs(x-1.78)-.09),10.);
    vec2 bolt=rot(rep(a,PI/8.))*vec2(r,0.)-vec2(1.03,0.);
    hit=nearHit(hit,max(length(bolt)-.062,abs(x-1.56)-.085),14.);
    hit=nearHit(hit,max(r-1.28,abs(x-2.05)-.04),12.);
    hit=nearHit(hit,max(r-1.36,abs(x-2.24)-.08),11.);
    hit=nearHit(hit,max(r-1.39,abs(rep(x,.29))-.04)+max(0.,2.4-x),10.);
    vec3 q=vec3(rep(p.x,.88),rep(p.y,.88),p.z);
    hit=nearHit(hit,box(q-vec3(0.,0.,2.7),vec3(.417,.413,.36)),15.);
    hit=nearHit(hit,box(q-vec3(0.,.23,2.26),vec3(.23,.035,.038)),16.);
    hit=nearHit(hit,box(vec3(rep(p.x,1.76),0.,p.z-1.95),vec3(.063,6.,.14)),11.);
    hit=nearHit(hit,length(vec2(abs(p.y)-1.55,p.z-.76))-.095,11.);
    hit=nearHit(hit,length(vec2(abs(p.y)-1.59,p.z-1.08))-.158,10.);
    hit=nearHit(hit,max(length(vec2(abs(p.y)-1.59,p.z-1.08))-.212,abs(rep(p.x,.78))-.067),11.);
    hit=nearHit(hit,1.93-abs(p.y),15.);
    // Slight catenary in the braided power leads behind the relay.
    for(int i=0;i<4;i++){
        float cable=float(i);
        float height=1.24+.08*cable-.57*cos(p.x*1.1+cable*.43);
        hit=nearHit(hit,length(vec2(abs(p.y)-height,p.z-.57-cable*.084))-.024,15.);
    }
    return hit;
}
vec2 mapScene(vec3 p){if(shot==1)return machine(p);return world(p);}
vec3 normalAt(vec3 p,float eps){
    vec2 e=vec2(1.,-1.)*eps;
    return normalize(e.xyy*mapScene(p+e.xyy).x+e.yyx*mapScene(p+e.yyx).x+
                     e.yxy*mapScene(p+e.yxy).x+e.xxx*mapScene(p+e.xxx).x);
}
vec2 trace(vec3 ro,vec3 rd,float far,float bias){
    float t=.018;
    for(int i=0;i<132;i++){
        vec2 m=mapScene(ro+rd*t);
        if(m.x<max(.0006,bias*t))return vec2(t,m.y);
        // A neighbouring cell can be taller. Step just over its boundary
        // without jumping over its roof, including on rays reflected in water.
        float advance=m.x*.91;
        if(shot!=1 && ro.z+rd.z*t>=34. && advance>.45){
            vec2 cell=mod(ro.xz+rd.xz*t+vec2(5.,-34.),10.);
            vec2 edge=mix(cell,10.-cell,step(vec2(0.),rd.xz))/max(abs(rd.xz),vec2(.00001));
            advance=min(advance,min(edge.x,edge.y)+.46);
        }
        t+=advance;
        if(t>far)break;
    }
    return vec2(far,0.);
}
float ao(vec3 p,vec3 n,float scale){
    float oc=0.,w=.48;
    for(int i=1;i<5;i++){
        float l=scale*float(i*i);
        oc+=w*sat(1.-mapScene(p+n*l).x/l); w*=.71;
    }
    return sat(1.-oc);
}
float visibility(vec3 p,vec3 rd){
    float vis=1.,t=.05;
    for(int i=0;i<24;i++){
        float d=world(p+rd*t).x;
        vis=min(vis,10.*d/t);
        t+=clamp(d,.04,4.);
        if(t>26. || vis<=0.)break;
    }
    return sat(vis);
}
vec3 metalLight(vec3 p,vec3 rd,vec3 n,float m){
    float x=abs(p.x)-throwGap(),r=length(p.yz);
    vec3 ref=reflect(rd,n);
    vec3 base=vec3(.19,.235,.26);
    if(m==10.)base=vec3(.61,.275,.12);
    if(m==13.)base=vec3(.68,.67,.61);
    if(m==11. && x>1.98 && x<2.36 && r>1.34){
        float stripe=s(.43,.48,fract(atan(p.y,p.z)*6.366+(x-2.)*4.));
        base=mix(vec3(.04,.047,.057),vec3(.66,.354,.087),stripe);
    }
    if(m==14.)base=vec3(.34,.37,.39);
    if(m==15.)base*=.23;
    float lines=.5+.5*sin(590.*(x+.08*r));
    float patina=cloud(vec2(x,atan(p.y,p.z))*6.);
    base*=.47+.7*patina+.11*lines;
    if(m==10.||m==11.){
        vec2 uv=vec2(x,atan(p.y,p.z));
        float scrape=noise(uv*vec2(235.,12.));
        float oxide=s(.58,.74,cloud(uv*vec2(8.,3.7))+.18*scrape);
        base=mix(base,m==10.?vec3(.037,.114,.116):vec3(.093,.121,.136),oxide*.85);
        base+=vec3(.22,.198,.17)*s(.86,.96,scrape);
    }
    vec3 lamp=normalize(vec3(-.4,.9,-.55));
    vec3 env=vec3(.119,.237,.319)*(.3+.7*sat(ref.y+.36));
    env+=vec3(1.6,1.7,1.72)*exp(-sq((ref.y-.77)*12.));
    env+=copper*exp(-sq((ref.z+.55)*7.))*sat(ref.x+.5);
    float fres=pow(1.-sat(dot(n,-rd)),3.);
    vec3 sampled=base*(.09+.43*sat(dot(n,lamp)))+env*(base+fres*.4);
    float flash=exp(-abs(T-7.753)*40.);
    sampled+=base*vec3(1.,.93,.78)*pow(sat(dot(ref,lamp)),52.)*4.;
    sampled*=ao(p,n,.045)*(.61+.37*sat(-p.z));
    if(m==15.)sampled*=.42;
    sampled+=copper*.093*exp(-sq((abs(p.y)-1.1)*2.8))*sat(ref.z+.4);
    sampled+=ion*(live()*1.09+flash*5.)*exp(-3.*abs(p.x))*(.17+sat(dot(n,normalize(-p))));
    if(m==12.)sampled+=ion*(.034+live()*2.6);
    if(m==16.)sampled+=copper*(.48+.15*sin(4.*T+p.x))*step(.51,hash(floor(p.xy/.88+.5)));
    return sampled;
}
vec3 cityLight(vec3 p,vec3 n,vec3 rd,float m,float t,bool reflected){
    float w=wave(p);
    vec3 sun=lightDir();
    float diff=sat(dot(n,sun));
    float shade=1.;
    if(!reflected && diff>.0)shade=visibility(p+n*max(.046,t*.0009),sun);
    vec3 metal=vec3(.25,.29,.34);
    if(m==3.)metal=vec3(.38,.387,.402);
    if(m==4.)metal=vec3(.62,.59,.54);
    if(m==5.)metal=vec3(.16,.195,.21);
    if(m==7.)metal=vec3(.54,.33,.13);
    float grain=noise(10.*p.xz+p.y*6.);
    vec3 ref=reflect(rd,n);
    vec3 emission=vec3(0.);
    if((m==2. || m==4.) && n.y<.6){
        float u=abs(n.z)>.8?p.x:p.z;
        if(m==4.)u=abs(n.y)<.2?atan(p.x,p.z-39.)*3.:u;
        vec2 q=vec2(u*1.56,p.y*1.12);
        vec2 f=abs(fract(q)-.5);
        float frame=s(.324,.258,f.x)*s(.339,.29,f.y);
        float seed=hash(floor(q)+floor(p.z*.11)*3.);
        float stripe=s(.11,.05,abs(rep(u,1.28)));
        metal*=1.-.65*frame;
        metal*=.85+.3*stripe;
        vec3 lamp=mix(vec3(1.,.406,.108),vec3(1.,.82,.536),seed);
        if(seed>.91)lamp=vec3(.55,.8,1.);
        float bank=hash(floor(q/vec2(5.,2.))+23.);
        float lights=s(.0,.32,w*1.08-bank);
        float district=.35+.65*hash(floor(p.xz/10.));
        emission+=lamp*frame*(.14+1.02*seed)*(seed>.44?1.:.018)*lights*(m==4.?1.46:district);
        emission+=vec3(.99,.64,.28)*stripe*w*(m==4.?1.3:.17);
        emission+=ion*.27*frame*step(.99,seed);
        if(m==4.)emission+=copper*2.*s(.075,.02,abs(rep(p.y,2.5)))*w;
    }
    if(m==8.){
        float turns=atan(p.x,p.y-6.11);
        float gasket=s(.022,.044,abs(rep(turns,PI/6.)));
        metal=vec3(.24,.322,.353);
        emission+=mix(ion,copper,w)*(.014+1.26*max(pulse(33.5),wave(p)))*gasket;
    }
    if(m==5. && p.z>34. && abs(p.x)<2.2){
        vec2 q=p.xy-vec2(0.,6.11);
        float radial=length(q);
        float sector=abs(rep(atan(q.x,q.y),PI/12.));
        metal*=.64+.32*s(.001,.012,sector);
        emission+=mix(ion,copper,w)*s(.059,.037,sector)*s(1.4,1.2,radial)*
            s(.62,.71,radial)*s(.02,.16,T-14.04-radial*.19)*.68;
        emission+=mix(ion,copper,w)*exp(-sq(radial*2.5))*s(13.93,14.58,T)*2.4;
        metal+=vec3(.24,.141,.08)*s(.071,.024,abs(rep(radial,.34)));
    }
    if(m==17.)emission+=vec3(2.8,.07,.016)*(.1+pow(.5+.5*cos(T*5.),3.));
    if(m==9.){
        float on=p.z<33. && abs(p.x)<4.?max(pulse(p.z),w):w;
        float lens=1.;
        if(p.z<30. && p.y>8. && abs(p.x)<4.){
            float band=abs(p.y-8.77);
            lens=s(.148,.081,band)*s(.021,.042,band);
            metal=vec3(.155,.216,.245);
        }
        emission+=mix(ion,copper,s(14.9,15.4,T))*(.06+on*5.1)*lens;
    }
    float powered=max(pulse(p.z),w);
    if(m==6.)emission+=mix(ion,copper,w)*(.035+powered*3.3);
    float glint=pow(sat(dot(ref,sun)),61.);
    float fres=pow(1.-sat(dot(n,-rd)),4.);
    vec3 ambient=mix(vec3(.11,.143,.19),vec3(.38,.45,.5),sat(.55+.5*n.y));
    float occ=reflected?1.:ao(p,n,.2);
    vec3 surface=metal*(ambient*(.26+w*.34)+diff*shade*mix(vec3(.34,.48,.62),vec3(1.,.748,.45),w));
    surface+=vec3(.32,.43,.55)*fres*.32+(glint*shade)*vec3(1.1,1.,.83);
    if(m==5. || m==3.){
        surface+=ion*.6*powered*exp(-2.25*max(0.,abs(p.x)-.55))*s(3.,5.,p.y);
        surface+=ion*.38*powered*exp(-2.*abs(abs(p.x)-3.43)-abs(p.y-5.46)*3.);
        float line=min(abs(rep(p.z,2.)),abs(rep(p.x,.92)));
        surface*=.96+.07*grain-s(.022,.0,line)*.32;
    }
    surface*=occ*(.84+.24*grain)*(1.+lightning());
    float fog=1.-exp(-pow(t*.0092,1.65)*(1.+s(18.,-1.,p.y)*.44));
    return mix(surface,haze(),fog)+emission*(1.-fog*.94);
}
float ripple(vec2 p){
    return .58*noise(p*vec2(.85,9.)+T*.83)+.29*noise(p*vec2(2.1,24.)-T)+.13*noise(p*vec2(6.,78.)+T*1.6);
}
vec3 city(vec3 ro,vec3 rd,out float depth){
    float maxT=rd.y<-.001?min(156.,-ro.y/rd.y):156.;
    vec2 hit=trace(ro,rd,maxT,.00032);
    depth=hit.x;
    vec3 p=ro+rd*hit.x;
    if(hit.y>0.){
        vec3 n=normalAt(p,max(.008,hit.x*.00044));
        return cityLight(p,n,rd,hit.y,hit.x,false);
    }
    if(p.y>.001)return sky(rd);
    // The reflective river carries the same skyline and slow wind-driven capillary waves.
    vec2 v=p.xz;
    float w=ripple(v);
    vec3 n=normalize(vec3(.31*(ripple(v+vec2(.046,0.))-w),1.,.18*(ripple(v+vec2(0.,.022))-w)));
    vec3 rr=reflect(rd,n);
    vec2 waterHit=trace(p+n*.027,rr,120.,.0014);
    vec3 a=p+rr*waterHit.x;
    vec3 b;
    if(waterHit.y>0.)b=cityLight(a,normalAt(a,.035),rr,waterHit.y,waterHit.x,true);
    else b=sky(rr);
    float f=.19+.68*pow(sat(1.+rd.y),3.);
    b*=f*vec3(.72,.86,.96)*(.57+.78*w);
    if(T>15.){
        float wake=exp(-abs(ro.x*rd.z+(39.-ro.z)*rd.x)*.26);
        b+=copper*wake*pow(w,5.)*2.7*s(15.56,18.24,T);
    }
    b+=vec3(.015,.033,.043)*w;
    return mix(b,haze(),1.-exp(-hit.x*.011));
}
float halo(vec3 ro,vec3 rd,vec3 center,float scale,float clip){
    vec3 v=center-ro;
    float t=dot(v,rd);
    if(t<0. || t>clip+scale*.8)return 0.;
    float r=length(v-rd*t)/scale;
    return .28/(.09+r*r)+.26*exp(-r*1.12);
}
vec3 optics(vec3 ro,vec3 rd,float far){
    vec3 glow=vec3(0.);
    float t=clamp(-26.+(T-8.75)*11.3,-26.,36.);
    glow+=ion*halo(ro,rd,vec3(0.,5.43,t),.71,far)*s(8.5,9.3,T)*s(14.78,14.5,T)*1.07;
    float waveLight=exp(-abs(T-15.54)*4.2);
    glow+=ion*halo(ro,rd,vec3(0.,6.11,34.22),.57,far)*s(14.,14.61,T)*s(15.,14.65,T)*.58;
    glow+=copper*halo(ro,rd,vec3(0.,22.45,39.),3.8,far)*(.28*wave(vec3(0.,0.,36.))+waveLight*5.);
    for(int i=0;i<12;i++){
        vec3 p=vec3(i%2==0?-3.45:3.45,8.78,-24.+float(i/2)*12.);
        float on=max(pulse(p.z),wave(p));
        // Keep the close fly-by legible as the lens passes above the rail.
        float diffusion=mix(.16,1.,s(1.7,5.,length(p-ro)));
        glow+=mix(ion,copper,s(14.8,15.3,T))*halo(ro,rd,p,.72,far)*(.025+on*.71)*diffusion;
    }
    for(int i=0;i<4;i++){
        vec3 p=vec3(i%2==0?-18.61:-13.39,10.07,i<2?-4.:16.);
        glow+=vec3(1.,.054,.014)*halo(ro,rd,p,.35,far)*(.21+pow(.5+.5*cos(T*5.),3.));
    }
    return glow;
}
vec3 contacts(vec3 ro,vec3 rd,vec2 uv){
    vec2 hit=trace(ro,rd,18.,.00029);
    vec3 p=ro+rd*hit.x;
    vec3 n=normalAt(p,.002);
    vec3 result=metalLight(p,rd,n,hit.y);
    float strike=exp(-abs(T-7.751)*44.);
    vec3 target=vec3(0.,0.,-.56);
    float h=halo(ro,rd,target,.55,hit.x);
    result+=h*(vec3(1.83,.92,.39)*strike+ion*.14*live());
    float k=T-7.72;
    if(k>0. && k<1.1){
        for(int i=0;i<72;i++){
            float seed=float(i);
            float angle=6.28*hash(vec2(seed,4.2));
            float dt=k-.082*hash(vec2(9.,seed));
            if(dt<0.)continue;
            vec3 vel=vec3(1.45*cos(angle),sin(angle),-1.)*(.65+2.41*hash(vec2(seed,10.)));
            vec3 point=target+(vel-vec3(0.,4.9*dt,0.))*dt;
            vec3 travel=vel-vec3(0.,9.8*dt,0.);
            vec3 q=point-ro;
            float d=dot(q,rd);
            if(d>hit.x+.01 || d<0.)continue;
            vec3 diff=q-d*rd;
            vec3 tangent=travel-dot(travel,rd)*rd;
            float blur=clamp(dot(diff,tangent)/max(.0001,dot(tangent,tangent)),-.009,.009);
            float distanceToSpark=length(diff-tangent*blur);
            result+=vec3(3.7,1.3,.25)*exp(-distanceToSpark*175.)*exp(-5.*dt);
        }
    }
    return result;
}
float rain(vec2 uv){
    float v=0.;
    for(int i=0;i<3;i++){
        float z=float(i);
        vec2 p=rot(-.13)*uv*vec2(150.+80.*z,5.8+6.5*z);
        p.y+=T*(13.+z*9.)+hash(vec2(floor(p.x),8.))*32.;
        float id=hash(floor(p)+z);
        vec2 f=fract(p)-.5;
        v+=s(.96,1.,id)*exp(-abs(f.x)*11.)*s(.45,0.,abs(f.y))*.32;
    }
    return v;
}
vec3 render(vec2 uv){
    vec3 ro,at;
    float focal;
    if(shot==0){
        ro=vec3(-36.+T*1.18,15.3-T*.68,-9.+T*1.2);
        at=vec3(-9.,6.85,14.+T*1.22);
        focal=1.20;
    }else if(shot==1){
        float x=T-4.5;
        ro=vec3(-1.59+.32*x,.44+.14*sin(x*.9),-3.74+x*.33);
        at=vec3(.18-.052*x,.0,0.);
        focal=1.02;
        float tremor=exp(-abs(T-7.75)*9.);
        at.xy+=.037*tremor*vec2(sin(70.*T),cos(87.*T));
    }else if(shot==2){
        float z=-26.+(T-8.75)*11.3;
        float lock=s(13.21,14.43,T);
        ro=mix(vec3(1.66*cos(T-9.),6.32+.65*s(9.,13.,T),z-4.92),vec3(.04,6.28,31.87),lock);
        at=mix(vec3(-.51*cos(T-9.),5.26+s(11.,14.6,T)*1.24,z+2.),vec3(0.,6.11,34.22),lock);
        // Hold the severed main span and its live diversion in the same frame.
        float chase=s(11.05,13.32,T);
        ro=mix(vec3(-12.5+.71*(T-9.),15.3-.55*(T-9.),z-14.85),ro,chase);
        ro.y+=2.02*exp(-sq((T-12.58)*2.04));
        at=mix(vec3(-6.26,5.28,z+5.25),at,chase);
        focal=mix(.88,.71,chase);
    }else{
        float x=T-15.;
        ro=vec3(12.+x*1.62,6.15+1.41*x,-11.-1.86*x);
        at=vec3(-2.,9.5+x*.39,39.);
        focal=1.20-.021*x;
    }
    vec3 front=normalize(at-ro),right=normalize(cross(vec3(0.,1.,0.),front)),up=cross(front,right);
    vec3 rd=normalize(focal*front+uv.x*right+uv.y*up);
    if(shot==1)return contacts(ro,rd,uv);
    float depth;
    vec3 b=city(ro,rd,depth);
    b+=optics(ro,rd,depth);
    b+=rain(uv)*(.39+lightning())*s(19.,10.,T);
    return b;
}

void main(){
    vec2 p=vec2(gl_FragCoord.x,size.y-gl_FragCoord.y);
    vec2 pos=(p-size*.5)/size.y;
    vec3 value=vec3(0.);
    shot=time<4.5?0:(time<9.?1:(time<15.?2:3));
    for(int i=0;i<samples;i++){
        float f=float(i);
        vec2 jitter=fract((f+.5)*vec2(.75487766,.56984029))-.5;
        if(samples==1)jitter=vec2(0.);
        T=time+((f+.5)/float(samples)-.5)*.64/float(fps);
        value+=render(pos+jitter/size.y);
    }
    value/=float(samples);
    color=vec4(clamp(value,vec3(0.),vec3(32.)),1.);
}
