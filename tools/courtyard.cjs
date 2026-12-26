// Local demo environment. The camera is outside this module.
// Framing: (0, 6.8, 19) looking at (0, 4.4, 0), vertical FOV 54 degrees.
const parts = [];
const n = value => +value.toFixed(7);
const vector = ([x,y,z]) => '<X>'+n(x)+'</X><Y>'+n(y)+'</Y><Z>'+n(z)+'</Z>';
const prop = (t,k,v) => '<'+t+' name="'+k+'">'+v+'</'+t+'>';
const item = (t,id,props,children='') => '<Item class="'+t+'" referent="RBXCourtyard'+id+'"><Properties>'+props+'</Properties>'+children+'</Item>\n';
const rgb = (k,r,g,b) => prop('Color3',k,'<R>'+n(r/255)+'</R><G>'+n(g/255)+'</G><B>'+n(b/255)+'</B>');
const identity = [1,0,0, 0,1,0, 0,0,1];
const upright = [0,-1,0, 1,0,0, 0,0,1];
function part(name, shape, color, pos, size, basis=identity, {solid=true,shadow=true,spawn=false}={}) {
  const rot = basis.map((v,i) => {
    const t='R'+Math.floor(i/3)+i%3;
    return '<'+t+'>'+n(v)+'</'+t+'>';
  }).join('');
  const props=prop('string','Name',name)+prop('bool','Anchored',true)+
    prop('bool','CanCollide',solid)+prop('bool','CanTouch',solid)+prop('bool','CanQuery',solid)+
    prop('bool','CastShadow',shadow)+prop('CoordinateFrame','CFrame',vector(pos)+rot)+
    prop('Vector3','size',vector(size))+prop('token','shape',shape)+
    prop('Color3uint8','Color3uint8',0xff000000+color)+prop('token','Material',272)+
    prop('token','TopSurface',0)+prop('token','BottomSurface',0)+
    (spawn?prop('float','Transparency',1)+prop('bool','Enabled',true)+
      prop('bool','Neutral',true)+prop('int','Duration',0):'');
  parts.push(item(spawn?'SpawnLocation':'Part',parts.length+1,props));
}
const quiet={solid:false,shadow:false};
const ball=(name,color,center,r,opts)=>part(name,0,color,center,[2*r,2*r,2*r],identity,opts);

// One continuous walking surface. Inset lines have no collision, so the
// character and camera can move freely over the entire plaza.
part('Plaza',1,0xafbfcd,[0,-1,0],[512,2,512]);
part('Arrival',1,0xffffff,[0,0.5,19],[4,0.15,4],identity,{...quiet,spawn:true});
const step=2.5, grout=0x879bad;
for(let i=-21;i<=21;i++){
  part('Joint',1,grout,[(i+0.5)*step,0,-17],[0.038,0.022,110],identity,quiet);
}
for(let i=-28;i<=14;i++){
  part('Joint',1,grout,[0,-0.003,i*step],[108,0.022,0.038],identity,quiet);
}

// Low, overlapping island silhouettes disappear into the mist between them.
for(const [x,y,z,r,col] of [
  [-44,-16,-54,24,0x6e8da9],[-26,-11,-49,16,0x7797b3],
  [-55,-18,-31,23,0x789bb6],[33,-10,-51,17,0x7593ad],
  [57,-16,-59,27,0x6f8fae],[40,-15,-31,19.5,0x7799b6],
  [0,-22,-71,25,0x9db3c2]
]) ball('Island',col,[x,y,z],r,quiet);

// Open circular sculpture on a low porcelain plinth. The tube is turned
// slightly in depth to keep both sides distinct as the camera moves.
const cx=0.95,cy=3.64, radius=2.86,tube=0.245;
const blue=0x2656dd, yaw=0.43, c=Math.cos(yaw),s=Math.sin(yaw);
const drum=(name,col,base,h,d)=>part(name,2,col,[cx,base+h/2,0],[h,d,d],upright);
drum('Foot',0x6e839f,0,0.10,4.15);
drum('Porcelain',0xe7ebe9,0.10,0.30,4.65);
drum('Cap',0xd8e1eb,0.40,0.18,3.82);
const rad=a=>a*Math.PI/180;
const point=a=>[cx+radius*c*Math.cos(a),cy+radius*Math.sin(a),-radius*s*Math.cos(a)];
const segments=36;
for(let i=0;i<=segments;i++){
  const a=rad(67+308*i/segments), b=rad(67+308*(i+1)/segments);
  ball('Orbit',blue,point(a),tube);
  if(i===segments) break;
  const u=(a+b)/2, sin=Math.sin(u), cos=Math.cos(u);
  const basis=[-c*sin,-c*cos,s, cos,-sin,0, s*sin,s*cos,c];
  const mid=point(a).map((v,j)=>(v+point(b)[j])/2);
  part('Orbit',2,blue,mid,[2*radius*Math.sin((b-a)/2),2*tube,2*tube],basis);
}
ball('Satellite',0xf96a50,point(rad(41)),0.56);
ball('Sun',0xffb12e,[cx-0.12,4.21,0.23],0.98);

if(parts.length>180) throw new Error('Courtyard part budget exceeded');
const light=prop('string','Name','Lighting')+prop('token','Technology',3)+
  prop('bool','GlobalShadows',true)+prop('string','TimeOfDay','14:20:00')+
  prop('float','GeographicLatitude',22)+prop('float','Brightness',1.65)+
  prop('float','ShadowSoftness',0.65)+prop('float','ExposureCompensation',-0.13)+
  rgb('Ambient',109,120,141)+rgb('OutdoorAmbient',146,157,172)+
  rgb('FogColor',187,214,234)+prop('float','FogStart',17)+prop('float','FogEnd',93)+
  prop('float','EnvironmentDiffuseScale',0.4)+prop('float','EnvironmentSpecularScale',0.48);
module.exports=item('Workspace','World',prop('string','Name','Workspace'),parts.join(''))+
  item('Lighting','Light',light);
