export type Detection={kind:string;label:string;protocols:string[];count:number|null};
export function identifyConfiguration(value:string,depth?:number):Detection;
export function manualDocument(fields:Record<string,string>):Record<string,unknown>;
