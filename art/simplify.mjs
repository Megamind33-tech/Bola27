// node simplify.mjs <meshoptimizer folder> in.bin out.bin target: welded positions + triangles in, fewer triangles out
import fs from 'fs';import {pathToFileURL} from 'url';
const [,,dir,a,b,n]=process.argv;const {MeshoptSimplifier:S}=await import(pathToFileURL(dir+'/index.js').href);await S.ready;
const f=fs.readFileSync(a),u=new Uint32Array(f.buffer.slice(f.byteOffset,f.byteOffset+f.length)),nv=u[0],ni=u[1],P=new Float32Array(u.buffer.slice(8,8+nv*12)),I=new Uint32Array(u.buffer.slice(8+nv*12,8+nv*12+ni*4));
const [r,e]=S.simplify(I,P,3,(+n)*3,0.05,[]);console.log(ni/3,'->',r.length/3,'error',e.toFixed(4));fs.writeFileSync(b,Buffer.from(new Uint32Array(r).buffer));
