// Turns gym3d pieces (MIT, https://github.com/devteamdrew/gym3d) into plain meshes Blender can load.
//
//   node export-gym3d.mjs <gym3d checkout> <folder with node_modules: three, esbuild> <out folder> [piece …]
//
// Each piece becomes <name>.json (parts) + <name>.bin (floats and indices). A machine is swept through its
// own control and the parts that move are stored once per step, so cables and weight stacks travel as built.
import { createRequire } from 'node:module';
import { mkdir, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const [ checkout, tools, out, ...only ] = process.argv.slice( 2 ).map( ( a, i ) => i < 3 ? resolve( a ) : a );
const STEPS = 24;

/** name: [ asset, build options, live settings before the sweep, the control that is swept ] */
const PIECES = {
	'barbell': [ 'olympic-barbell', { variant: 'mens20' } ],
	'plate-20': [ 'bumper-plates', { weight: 20 } ],
	'plate-10': [ 'bumper-plates', { weight: 10 } ],
	'dumbbell-10': [ 'dumbbells', { weight: 10, units: 'kg' } ],
	'dumbbell-20': [ 'dumbbells', { weight: 20, units: 'kg' } ],
	'kettlebell': [ 'kettlebells', { weight: 24 } ],
	'flat-bench': [ 'olympic-flat-bench', {} ],
	'incline-bench': [ 'olympic-incline-bench', {} ],
	'bench': [ 'adjustable-bench', {}, { setAdjust: { backAngle: 0, seatAngle: 0 } } ],
	'power-rack': [ 'power-rack', {} ],
	'lat-pulldown': [ 'lat-pulldown', { units: 'kg' }, { setSelectedPlate: 8 }, 'setPull' ],
	'cable-high': [ 'cable-column', {}, { setCarriageHeight: 15, setPullPitch: - 75 }, 'setPull' ],
	'cable-low': [ 'cable-column', {}, { setCarriageHeight: 5, setPullPitch: 0 }, 'setPull' ],
	'leg-extension': [ 'leg-extension', { units: 'kg' }, {}, 'setExtension' ],
	'lying-leg-curl': [ 'lying-leg-curl', { units: 'kg' }, {}, 'setCurl' ],
	'leg-press': [ 'leg-press-45', {}, { setHandles: 'released' }, 'setSledTravel' ],
};

const require = createRequire( join( tools, 'package.json' ) );
const esbuild = require( 'esbuild' );
const names = only.length ? only : Object.keys( PIECES );
await mkdir( out, { recursive: true } );

const bundle = join( out, 'pieces.mjs' );
await esbuild.build( {
	stdin: {
		contents: `export * as THREE from 'three';\n` + [ ...new Set( names.map( ( n ) => PIECES[ n ][ 0 ] ) ) ]
			.map( ( id, i ) => `import { build as b${i} } from './src/assets/${id}/index.js';` ).join( '\n' )
			+ `\nexport const build = {${[ ...new Set( names.map( ( n ) => PIECES[ n ][ 0 ] ) ) ].map( ( id, i ) => `'${id}': b${i}` ).join()}};`,
		resolveDir: checkout,
	},
	bundle: true, format: 'esm', platform: 'neutral', mainFields: [ 'module', 'main' ], outfile: bundle, logLevel: 'error',
	nodePaths: [ join( tools, 'node_modules' ) ], loader: { '.glsl': 'text' },
} );
const { THREE, build } = await import( pathToFileURL( bundle ) );

function world( root ) {

	const parts = [];
	const m = new THREE.Matrix4(), v = new THREE.Vector3();
	root.updateMatrixWorld( true );
	root.traverseVisible( ( o ) => {

		if ( ! o.isMesh || ! o.geometry?.attributes.position ) return;
		const p = o.geometry.attributes.position;
		const n = o.isInstancedMesh ? o.count : 1;
		const xyz = new Float32Array( p.count * n * 3 );
		for ( let k = 0; k < n; k ++ ) {

			if ( o.isInstancedMesh ) { o.getMatrixAt( k, m ); m.premultiply( o.matrixWorld ); } else m.copy( o.matrixWorld );
			for ( let i = 0; i < p.count; i ++ ) v.fromBufferAttribute( p, i ).applyMatrix4( m ).toArray( xyz, ( k * p.count + i ) * 3 );

		}
		const range = o.geometry.drawRange, all = o.geometry.index ? Array.from( o.geometry.index.array ) : Array.from( { length: p.count }, ( _, i ) => i );
		const one = all.slice( range.start, Number.isFinite( range.count ) ? range.start + range.count : undefined );
		const index = new Uint32Array( one.length * n );
		for ( let k = 0; k < n; k ++ ) one.forEach( ( i, j ) => { index[ k * one.length + j ] = i + k * p.count; } );
		parts.push( { id: o.uuid, name: o.name || o.parent?.name || 'part', slot: o.userData.finishSlot ?? o.material?.name ?? '', xyz, index } );

	} );
	return parts;

}

for ( const name of names ) {

	const [ asset, options, settings = {}, sweep ] = PIECES[ name ];
	const root = await build[ asset ]( options );
	for ( const [ setter, value ] of Object.entries( settings ) ) root.userData[ setter ]( value, { instant: true, immediate: true } );
	const frames = [];
	for ( let s = 0; s < ( sweep ? STEPS : 1 ); s ++ ) {

		if ( sweep ) root.userData[ sweep ]( s / ( STEPS - 1 ), { instant: true, immediate: true } );
		frames.push( new Map( world( root ).map( ( p ) => [ p.id, p ] ) ) );

	}
	const chunks = [], parts = [];
	let at = 0;
	const put = ( a ) => { chunks.push( Buffer.from( a.buffer, a.byteOffset, a.byteLength ) ); const o = at; at += a.byteLength; return o; };
	let moving = 0;
	for ( const [ id, p ] of frames[ 0 ] ) {

		const moves = frames.some( ( f ) => { const q = f.get( id ); return ! q || q.xyz.length !== p.xyz.length || q.xyz.some( ( x, i ) => Math.abs( x - p.xyz[ i ] ) > 1e-5 ); } );
		moving += moves;
		const steps = ( moves ? frames : [ frames[ 0 ] ] ).map( ( f ) => f.get( id ) ?? p );
		const same = steps.every( ( q ) => q.xyz.length === p.xyz.length && q.index.length === p.index.length );
		parts.push( { name: p.name, slot: p.slot, vertices: p.xyz.length / 3, triangles: p.index.length / 3, index: put( p.index ),
			steps: ( same ? steps : [ p ] ).map( ( q ) => put( q.xyz ) ), rebuilt: ! same || undefined } );

	}
	await writeFile( join( out, `${name}.bin` ), Buffer.concat( chunks ) );
	await writeFile( join( out, `${name}.json` ), JSON.stringify( { asset, options, sweep, parts } ) );
	const box = new THREE.Box3().setFromObject( root );
	console.log( name.padEnd( 15 ), `${parts.length} parts, ${moving} moving, ${( at / 1e6 ).toFixed( 1 )} MB`, 'min', box.min.toArray().map( ( x ) => x.toFixed( 2 ) ).join(), 'max', box.max.toArray().map( ( x ) => x.toFixed( 2 ) ).join(),
		parts.some( ( p ) => p.rebuilt ) ? 'REBUILT PARTS' : '' );

}
