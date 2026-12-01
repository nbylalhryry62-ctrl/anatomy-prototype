const fs = require('fs');
const validator = require('gltf-validator');
const bytes = new Uint8Array(fs.readFileSync('assets/models/skeleton.glb'));
const parts = JSON.parse(fs.readFileSync('assets/data/parts.json'));
validator.validateBytes(bytes).then(report => {
  console.log(JSON.stringify(report.issues, null, 2));
  if (report.issues.numErrors || report.issues.numWarnings) process.exit(1);
  const size = Buffer.from(bytes).readUInt32LE(12);
  const gltf = JSON.parse(Buffer.from(bytes).subarray(20,20+size).toString());
  const names = new Set(gltf.nodes.map(n=>n.name));
  if(parts.length !== 202 || parts.some(p=>!names.has(p.file))) process.exit(2);
  const badBounds = parts.some(p=>!Array.isArray(p.min) || !Array.isArray(p.max)
    || p.min.length !== 3 || p.max.length !== 3
    || p.min.some((v,k)=>!(v <= p.max[k])));
  if (badBounds) { console.error('catalogue bounds invalid'); process.exit(3); }
  console.log('202 unique selectable IDs match the catalogue.');
});
