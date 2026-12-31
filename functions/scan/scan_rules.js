(function dartProgram(){function copyProperties(a,b){var s=Object.keys(a)
for(var r=0;r<s.length;r++){var q=s[r]
b[q]=a[q]}}function mixinPropertiesHard(a,b){var s=Object.keys(a)
for(var r=0;r<s.length;r++){var q=s[r]
if(!b.hasOwnProperty(q)){b[q]=a[q]}}}function mixinPropertiesEasy(a,b){Object.assign(b,a)}var z=function(){var s=function(){}
s.prototype={p:{}}
var r=new s()
if(!(Object.getPrototypeOf(r)&&Object.getPrototypeOf(r).p===s.prototype.p))return false
try{if(typeof navigator!="undefined"&&typeof navigator.userAgent=="string"&&navigator.userAgent.indexOf("Chrome/")>=0)return true
if(typeof version=="function"&&version.length==0){var q=version()
if(/^\d+\.\d+\.\d+\.\d+$/.test(q))return true}}catch(p){}return false}()
function inherit(a,b){a.prototype.constructor=a
a.prototype["$i"+a.name]=a
if(b!=null){if(z){Object.setPrototypeOf(a.prototype,b.prototype)
return}var s=Object.create(b.prototype)
copyProperties(a.prototype,s)
a.prototype=s}}function inheritMany(a,b){for(var s=0;s<b.length;s++){inherit(b[s],a)}}function mixinEasy(a,b){mixinPropertiesEasy(b.prototype,a.prototype)
a.prototype.constructor=a}function mixinHard(a,b){mixinPropertiesHard(b.prototype,a.prototype)
a.prototype.constructor=a}function lazy(a,b,c,d){var s=a
a[b]=s
a[c]=function(){if(a[b]===s){a[b]=d()}a[c]=function(){return this[b]}
return a[b]}}function lazyFinal(a,b,c,d){var s=a
a[b]=s
a[c]=function(){if(a[b]===s){var r=d()
if(a[b]!==s){A.vw(b)}a[b]=r}var q=a[b]
a[c]=function(){return q}
return q}}function makeConstList(a,b){if(b!=null)A.d(a,b)
a.$flags=7
return a}function convertToFastObject(a){function t(){}t.prototype=a
new t()
return a}function convertAllToFastObject(a){for(var s=0;s<a.length;++s){convertToFastObject(a[s])}}var y=0
function instanceTearOffGetter(a,b){var s=null
return a?function(c){if(s===null)s=A.n5(b)
return new s(c,this)}:function(){if(s===null)s=A.n5(b)
return new s(this,null)}}function staticTearOffGetter(a){var s=null
return function(){if(s===null)s=A.n5(a).prototype
return s}}var x=0
function tearOffParameters(a,b,c,d,e,f,g,h,i,j){if(typeof h=="number"){h+=x}return{co:a,iS:b,iI:c,rC:d,dV:e,cs:f,fs:g,fT:h,aI:i||0,nDA:j}}function installStaticTearOff(a,b,c,d,e,f,g,h){var s=tearOffParameters(a,true,false,c,d,e,f,g,h,false)
var r=staticTearOffGetter(s)
a[b]=r}function installInstanceTearOff(a,b,c,d,e,f,g,h,i,j){c=!!c
var s=tearOffParameters(a,false,c,d,e,f,g,h,i,!!j)
var r=instanceTearOffGetter(c,s)
a[b]=r}function setOrUpdateInterceptorsByTag(a){var s=v.interceptorsByTag
if(!s){v.interceptorsByTag=a
return}copyProperties(a,s)}function setOrUpdateLeafTags(a){var s=v.leafTags
if(!s){v.leafTags=a
return}copyProperties(a,s)}function updateTypes(a){var s=v.types
var r=s.length
s.push.apply(s,a)
return r}function updateHolder(a,b){copyProperties(b,a)
return a}var hunkHelpers=function(){var s=function(a,b,c,d,e){return function(f,g,h,i){return installInstanceTearOff(f,g,a,b,c,d,[h],i,e,false)}},r=function(a,b,c,d){return function(e,f,g,h){return installStaticTearOff(e,f,a,b,c,[g],h,d)}}
return{inherit:inherit,inheritMany:inheritMany,mixin:mixinEasy,mixinHard:mixinHard,installStaticTearOff:installStaticTearOff,installInstanceTearOff:installInstanceTearOff,_instance_0u:s(0,0,null,["$0"],0),_instance_1u:s(0,1,null,["$1"],0),_instance_2u:s(0,2,null,["$2"],0),_instance_0i:s(1,0,null,["$0"],0),_instance_1i:s(1,1,null,["$1"],0),_instance_2i:s(1,2,null,["$2"],0),_static_0:r(0,null,["$0"],0),_static_1:r(1,null,["$1"],0),_static_2:r(2,null,["$2"],0),makeConstList:makeConstList,lazy:lazy,lazyFinal:lazyFinal,updateHolder:updateHolder,convertToFastObject:convertToFastObject,updateTypes:updateTypes,setOrUpdateInterceptorsByTag:setOrUpdateInterceptorsByTag,setOrUpdateLeafTags:setOrUpdateLeafTags}}()
function initializeDeferredHunk(a){x=v.types.length
a(hunkHelpers,v,w,$)}var J={
nb(a,b,c,d){return{i:a,p:b,e:c,x:d}},
n7(a){var s,r,q,p,o,n=a[v.dispatchPropertyName]
if(n==null)if($.n9==null){A.uT()
n=a[v.dispatchPropertyName]}if(n!=null){s=n.p
if(!1===s)return n.i
if(!0===s)return a
r=Object.getPrototypeOf(a)
if(s===r)return n.i
if(n.e===r)throw A.k(A.op("Return interceptor for "+A.j(s(a,n))))}q=a.constructor
if(q==null)p=null
else{o=$.l8
if(o==null)o=$.l8=v.getIsolateTag("_$dart_js")
p=q[o]}if(p!=null)return p
p=A.v_(a)
if(p!=null)return p
if(typeof a=="function")return B.a7
s=Object.getPrototypeOf(a)
if(s==null)return B.Q
if(s===Object.prototype)return B.Q
if(typeof q=="function"){o=$.l8
if(o==null)o=$.l8=v.getIsolateTag("_$dart_js")
Object.defineProperty(q,o,{value:B.J,enumerable:false,writable:true,configurable:true})
return B.J}return B.J},
qC(a,b){if(a<0||a>4294967295)throw A.k(A.an(a,0,4294967295,"length",null))
return J.qD(new Array(a),b)},
nN(a,b){if(a<0)throw A.k(A.bP("Length must be a non-negative integer: "+a,null))
return A.d(new Array(a),b.i("G<0>"))},
nM(a,b){if(a<0)throw A.k(A.bP("Length must be a non-negative integer: "+a,null))
return A.d(new Array(a),b.i("G<0>"))},
qD(a,b){var s=A.d(a,b.i("G<0>"))
s.$flags=1
return s},
qE(a,b){var s=t.gc
return J.pP(s.a(a),s.a(b))},
nO(a){if(a<256)switch(a){case 9:case 10:case 11:case 12:case 13:case 32:case 133:case 160:return!0
default:return!1}switch(a){case 5760:case 8192:case 8193:case 8194:case 8195:case 8196:case 8197:case 8198:case 8199:case 8200:case 8201:case 8202:case 8232:case 8233:case 8239:case 8287:case 12288:case 65279:return!0
default:return!1}},
qF(a,b){var s,r
for(s=a.length;b<s;){r=a.charCodeAt(b)
if(r!==32&&r!==13&&!J.nO(r))break;++b}return b},
qG(a,b){var s,r,q
for(s=a.length;b>0;b=r){r=b-1
if(!(r<s))return A.b(a,r)
q=a.charCodeAt(r)
if(q!==32&&q!==13&&!J.nO(q))break}return b},
cb(a){if(typeof a=="number"){if(Math.floor(a)==a)return J.cP.prototype
return J.e2.prototype}if(typeof a=="string")return J.bo.prototype
if(a==null)return J.cQ.prototype
if(typeof a=="boolean")return J.e1.prototype
if(Array.isArray(a))return J.G.prototype
if(typeof a!="object"){if(typeof a=="function")return J.ax.prototype
if(typeof a=="symbol")return J.cS.prototype
if(typeof a=="bigint")return J.cR.prototype
return a}if(a instanceof A.l)return a
return J.n7(a)},
Z(a){if(typeof a=="string")return J.bo.prototype
if(a==null)return a
if(Array.isArray(a))return J.G.prototype
if(typeof a!="object"){if(typeof a=="function")return J.ax.prototype
if(typeof a=="symbol")return J.cS.prototype
if(typeof a=="bigint")return J.cR.prototype
return a}if(a instanceof A.l)return a
return J.n7(a)},
a5(a){if(a==null)return a
if(Array.isArray(a))return J.G.prototype
if(typeof a!="object"){if(typeof a=="function")return J.ax.prototype
if(typeof a=="symbol")return J.cS.prototype
if(typeof a=="bigint")return J.cR.prototype
return a}if(a instanceof A.l)return a
return J.n7(a)},
uN(a){if(typeof a=="number")return J.cm.prototype
if(typeof a=="string")return J.bo.prototype
if(a==null)return a
if(!(a instanceof A.l))return J.c4.prototype
return a},
cH(a){if(typeof a=="string")return J.bo.prototype
if(a==null)return a
if(!(a instanceof A.l))return J.c4.prototype
return a},
I(a,b){if(a==null)return b==null
if(typeof a!="object")return b!=null&&a===b
return J.cb(a).ac(a,b)},
ac(a,b){if(typeof b==="number")if(Array.isArray(a)||typeof a=="string"||A.uX(a,a[v.dispatchPropertyName]))if(b>>>0===b&&b<a.length)return a[b]
return J.Z(a).j(a,b)},
ce(a,b,c){return J.a5(a).m(a,b,c)},
dL(a,b){return J.a5(a).n(a,b)},
pO(a,b){return J.a5(a).C(a,b)},
mg(a,b){return J.cH(a).ad(a,b)},
bA(a,b){return J.a5(a).u(a,b)},
pP(a,b){return J.uN(a).P(a,b)},
nh(a,b){return J.Z(a).h(a,b)},
ni(a,b){return J.a5(a).a0(a,b)},
pQ(a,b){return J.cH(a).a8(a,b)},
pR(a,b){return J.a5(a).cI(a,b)},
pS(a,b,c,d){return J.a5(a).U(a,b,c,d)},
aQ(a){return J.cb(a).gR(a)},
bB(a){return J.Z(a).gI(a)},
a9(a){return J.Z(a).gS(a)},
C(a){return J.a5(a).gv(a)},
W(a){return J.Z(a).gq(a)},
pT(a){return J.cb(a).gV(a)},
pU(a,b){return J.Z(a).bD(a,b)},
pV(a,b){return J.Z(a).b9(a,b)},
aa(a,b,c){return J.a5(a).ah(a,b,c)},
nj(a,b){return J.cH(a).a6(a,b)},
nk(a,b){return J.cH(a).E(a,b)},
nl(a,b){return J.cH(a).J(a,b)},
mh(a,b,c){return J.cH(a).K(a,b,c)},
nm(a,b){return J.a5(a).cQ(a,b)},
pW(a){return J.a5(a).cT(a)},
q(a){return J.cb(a).t(a)},
pX(a){return J.cH(a).k(a)},
cf(a,b){return J.a5(a).Y(a,b)},
pY(a,b){return J.a5(a).cV(a,b)},
e_:function e_(){},
e1:function e1(){},
cQ:function cQ(){},
a4:function a4(){},
bC:function bC(){},
ef:function ef(){},
c4:function c4(){},
ax:function ax(){},
cR:function cR(){},
cS:function cS(){},
G:function G(a){this.$ti=a},
e0:function e0(){},
fT:function fT(a){this.$ti=a},
bQ:function bQ(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
cm:function cm(){},
cP:function cP(){},
e2:function e2(){},
bo:function bo(){}},A={mv:function mv(){},
nQ(a){return new A.cU("Field '"+a+"' has been assigned during initialization.")},
nH(a){return new A.bT(a)},
bF(a,b){a=a+b&536870911
a=a+((a&524287)<<10)&536870911
return a^a>>>6},
mR(a){a=a+((a&67108863)<<3)&536870911
a^=a>>>11
return a+((a&16383)<<15)&536870911},
by(a,b,c){return a},
na(a){var s,r
for(s=$.b_.length,r=0;r<s;++r)if(a===$.b_[r])return!0
return!1},
ev(a,b,c,d){A.d7(b,"start")
if(c!=null){A.d7(c,"end")
if(b>c)A.bd(A.an(b,0,c,"start",null))}return new A.c3(a,b,c,d.i("c3<0>"))},
mB(a,b,c,d){if(t.gw.b(a))return new A.bm(a,b,c.i("@<0>").B(d).i("bm<1,2>"))
return new A.aU(a,b,c.i("@<0>").B(d).i("aU<1,2>"))},
cO(){return new A.ct("No element")},
qA(){return new A.ct("Too many elements")},
cU:function cU(a){this.a=a},
bT:function bT(a){this.a=a},
kF:function kF(){},
y:function y(){},
u:function u(){},
c3:function c3(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
a7:function a7(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
aU:function aU(a,b,c){this.a=a
this.b=b
this.$ti=c},
bm:function bm(a,b,c){this.a=a
this.b=b
this.$ti=c},
cX:function cX(a,b,c){var _=this
_.a=null
_.b=a
_.c=b
_.$ti=c},
D:function D(a,b,c){this.a=a
this.b=b
this.$ti=c},
v:function v(a,b,c){this.a=a
this.b=b
this.$ti=c},
c5:function c5(a,b,c){this.a=a
this.b=b
this.$ti=c},
kM:function kM(a,b,c){this.a=a
this.b=b
this.$ti=c},
dc:function dc(a,b,c){this.a=a
this.b=b
this.$ti=c},
kG:function kG(a,b,c){this.a=a
this.b=b
this.$ti=c},
da:function da(a,b,c){this.a=a
this.b=b
this.$ti=c},
c6:function c6(a,b){this.a=a
this.$ti=b},
df:function df(a,b){this.a=a
this.$ti=b},
a3:function a3(){},
bG:function bG(){},
cu:function cu(){},
eL:function eL(a){this.a=a},
cW:function cW(a,b){this.a=a
this.$ti=b},
nI(){throw A.k(A.b2("Cannot modify constant Set"))},
ph(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
uX(a,b){var s
if(b!=null){s=b.x
if(s!=null)return s}return t.aU.b(a)},
j(a){var s
if(typeof a=="string")return a
if(typeof a=="number"){if(a!==0)return""+a}else if(!0===a)return"true"
else if(!1===a)return"false"
else if(a==null)return"null"
s=J.q(a)
return s},
d2(a){var s,r=$.nV
if(r==null)r=$.nV=Symbol("identityHashCode")
s=a[r]
if(s==null){s=Math.random()*0x3fffffff|0
a[r]=s}return s},
h6(a,b){var s,r=/^\s*[+-]?((0x[a-f0-9]+)|(\d+)|([a-z0-9]+))\s*$/i.exec(a)
if(r==null)return null
if(3>=r.length)return A.b(r,3)
s=r[3]
if(s!=null)return parseInt(a,10)
if(r[2]!=null)return parseInt(a,16)
return null},
mD(a){var s,r
if(!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(a))return null
s=parseFloat(a)
if(isNaN(s)){r=B.a.k(a)
if(r==="NaN"||r==="+NaN"||r==="-NaN")return s
return null}return s},
eg(a){var s,r,q,p
if(a instanceof A.l)return A.aI(A.aA(a),null)
s=J.cb(a)
if(s===B.a6||s===B.a8||t.ak.b(a)){r=B.K(a)
if(r!=="Object"&&r!=="")return r
q=a.constructor
if(typeof q=="function"){p=q.name
if(typeof p=="string"&&p!=="Object"&&p!=="")return p}}return A.aI(A.aA(a),null)},
nW(a){var s,r,q
if(a==null||typeof a=="number"||A.lt(a))return J.q(a)
if(typeof a=="string")return JSON.stringify(a)
if(a instanceof A.aD)return a.t(0)
if(a instanceof A.aN)return a.co(!0)
s=$.pI()
for(r=0;r<1;++r){q=s[r].el(a)
if(q!=null)return q}return"Instance of '"+A.eg(a)+"'"},
qK(){return Date.now()},
qR(){var s,r
if($.h7!==0)return
$.h7=1000
if(typeof window=="undefined")return
s=window
if(s==null)return
if(!!s.dartUseDateNowForTicks)return
r=s.performance
if(r==null)return
if(typeof r.now!="function")return
$.h7=1e6
$.cq=new A.h5(r)},
nU(a){var s,r,q,p,o=a.length
if(o<=500)return String.fromCharCode.apply(null,a)
for(s="",r=0;r<o;r=q){q=r+500
p=q<o?q:o
s+=String.fromCharCode.apply(null,a.slice(r,p))}return s},
qT(a){var s,r,q,p=A.d([],t.h)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=a[r]
if(!A.eU(q))throw A.k(A.dG(q))
if(q<=65535)B.b.n(p,q)
else if(q<=1114111){B.b.n(p,55296+(B.d.bv(q-65536,10)&1023))
B.b.n(p,56320+(q&1023))}else throw A.k(A.dG(q))}return A.nU(p)},
qS(a){var s,r,q
for(s=a.length,r=0;r<s;++r){q=a[r]
if(!A.eU(q))throw A.k(A.dG(q))
if(q<0)throw A.k(A.dG(q))
if(q>65535)return A.qT(a)}return A.nU(a)},
af(a){var s
if(0<=a){if(a<=65535)return String.fromCharCode(a)
if(a<=1114111){s=a-65536
return String.fromCharCode((B.d.bv(s,10)|55296)>>>0,s&1023|56320)}}throw A.k(A.an(a,0,1114111,null,null))},
nX(a,b,c,d,e,f,g,h,i){var s,r,q,p=b-1
if(0<=a&&a<100){a+=400
p-=4800}s=B.d.ao(h,1000)
g+=B.d.a2(h-s,1000)
r=i?Date.UTC(a,p,c,d,e,f,g):new Date(a,p,c,d,e,f,g).valueOf()
q=!0
if(!isNaN(r))if(!(r<-864e13))if(!(r>864e13))q=r===864e13&&s!==0
if(q)return null
return r},
aF(a){if(a.date===void 0)a.date=new Date(a.a)
return a.date},
ak(a){return a.c?A.aF(a).getUTCFullYear()+0:A.aF(a).getFullYear()+0},
aX(a){return a.c?A.aF(a).getUTCMonth()+1:A.aF(a).getMonth()+1},
aW(a){return a.c?A.aF(a).getUTCDate()+0:A.aF(a).getDate()+0},
qM(a){return a.c?A.aF(a).getUTCHours()+0:A.aF(a).getHours()+0},
qO(a){return a.c?A.aF(a).getUTCMinutes()+0:A.aF(a).getMinutes()+0},
qP(a){return a.c?A.aF(a).getUTCSeconds()+0:A.aF(a).getSeconds()+0},
qN(a){return a.c?A.aF(a).getUTCMilliseconds()+0:A.aF(a).getMilliseconds()+0},
qQ(a){return B.d.ao((a.c?A.aF(a).getUTCDay()+0:A.aF(a).getDay()+0)+6,7)+1},
qL(a){var s=a.$thrownJsError
if(s==null)return null
return A.bL(s)},
mE(a,b){var s
if(a.$thrownJsError==null){s=new Error()
A.ab(a,s)
a.$thrownJsError=s
s.stack=b.t(0)}},
uR(a){throw A.k(A.dG(a))},
b(a,b){if(a==null)J.W(a)
throw A.k(A.eV(a,b))},
eV(a,b){var s,r="index"
if(!A.eU(b))return new A.bf(!0,b,r,null)
s=J.W(a)
if(b<0||b>=s)return A.fS(b,s,a,null,r)
return A.en(b,r)},
dG(a){return new A.bf(!0,a,null,null)},
k(a){return A.ab(a,new Error())},
ab(a,b){var s
if(a==null)a=new A.br()
b.dartException=a
s=A.vx
if("defineProperty" in Object){Object.defineProperty(b,"message",{get:s})
b.name=""}else b.toString=s
return b},
vx(){return J.q(this.dartException)},
bd(a,b){throw A.ab(a,b==null?new Error():b)},
bO(a,b,c){var s
if(b==null)b=0
if(c==null)c=0
s=Error()
A.bd(A.tz(a,b,c),s)},
tz(a,b,c){var s,r,q,p,o,n,m,l,k
if(typeof b=="string")s=b
else{r="[]=;add;removeWhere;retainWhere;removeRange;setRange;setInt8;setInt16;setInt32;setUint8;setUint16;setUint32;setFloat32;setFloat64".split(";")
q=r.length
p=b
if(p>q){c=p/q|0
p%=q}s=r[p]}o=typeof c=="string"?c:"modify;remove from;add to".split(";")[c]
n=t.j.b(a)?"list":"ByteData"
m=a.$flags|0
l="a "
if((m&4)!==0)k="constant "
else if((m&2)!==0){k="unmodifiable "
l="an "}else k=(m&1)!==0?"fixed-length ":""
return new A.de("'"+s+"': Cannot "+o+" "+l+k+n)},
r(a){throw A.k(A.ad(a))},
bs(a){var s,r,q,p,o,n
a=A.dK(a.replace(String({}),"$receiver$"))
s=a.match(/\\\$[a-zA-Z]+\\\$/g)
if(s==null)s=A.d([],t.s)
r=s.indexOf("\\$arguments\\$")
q=s.indexOf("\\$argumentsExpr\\$")
p=s.indexOf("\\$expr\\$")
o=s.indexOf("\\$method\\$")
n=s.indexOf("\\$receiver\\$")
return new A.kN(a.replace(new RegExp("\\\\\\$arguments\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$argumentsExpr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$expr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$method\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$receiver\\\\\\$","g"),"((?:x|[^x])*)"),r,q,p,o,n)},
kO(a){return function($expr$){var $argumentsExpr$="$arguments$"
try{$expr$.$method$($argumentsExpr$)}catch(s){return s.message}}(a)},
oo(a){return function($expr$){try{$expr$.$method$}catch(s){return s.message}}(a)},
mw(a,b){var s=b==null,r=s?null:b.method
return new A.e3(a,r,s?null:b.receiver)},
b0(a){var s
if(a==null)return new A.h2(a)
if(a instanceof A.cM){s=a.a
return A.bN(a,s==null?A.bc(s):s)}if(typeof a!=="object")return a
if("dartException" in a)return A.bN(a,a.dartException)
return A.ug(a)},
bN(a,b){if(t.C.b(b))if(b.$thrownJsError==null)b.$thrownJsError=a
return b},
ug(a){var s,r,q,p,o,n,m,l,k,j,i,h,g
if(!("message" in a))return a
s=a.message
if("number" in a&&typeof a.number=="number"){r=a.number
q=r&65535
if((B.d.bv(r,16)&8191)===10)switch(q){case 438:return A.bN(a,A.mw(A.j(s)+" (Error "+q+")",null))
case 445:case 5007:A.j(s)
return A.bN(a,new A.d1())}}if(a instanceof TypeError){p=$.pu()
o=$.pv()
n=$.pw()
m=$.px()
l=$.pA()
k=$.pB()
j=$.pz()
$.py()
i=$.pD()
h=$.pC()
g=p.ab(s)
if(g!=null)return A.bN(a,A.mw(A.h(s),g))
else{g=o.ab(s)
if(g!=null){g.method="call"
return A.bN(a,A.mw(A.h(s),g))}else if(n.ab(s)!=null||m.ab(s)!=null||l.ab(s)!=null||k.ab(s)!=null||j.ab(s)!=null||m.ab(s)!=null||i.ab(s)!=null||h.ab(s)!=null){A.h(s)
return A.bN(a,new A.d1())}}return A.bN(a,new A.ey(typeof s=="string"?s:""))}if(a instanceof RangeError){if(typeof s=="string"&&s.indexOf("call stack")!==-1)return new A.db()
s=function(b){try{return String(b)}catch(f){}return null}(a)
return A.bN(a,new A.bf(!1,null,null,typeof s=="string"?s.replace(/^RangeError:\s*/,""):s))}if(typeof InternalError=="function"&&a instanceof InternalError)if(typeof s=="string"&&s==="too much recursion")return new A.db()
return a},
bL(a){var s
if(a instanceof A.cM)return a.b
if(a==null)return new A.dt(a)
s=a.$cachedTrace
if(s!=null)return s
s=new A.dt(a)
if(typeof a==="object")a.$cachedTrace=s
return s},
nc(a){if(a==null)return J.aQ(a)
if(typeof a=="object")return A.d2(a)
return J.aQ(a)},
uE(a){if(typeof a=="number")return B.c.gR(a)
if(a instanceof A.eR)return A.d2(a)
if(a instanceof A.aN)return a.gR(a)
return A.nc(a)},
p3(a,b){var s,r,q,p=a.length
for(s=0;s<p;s=q){r=s+1
q=r+1
b.m(0,a[s],a[r])}return b},
uM(a,b){var s,r=a.length
for(s=0;s<r;++s)b.n(0,a[s])
return b},
tK(a,b,c,d,e,f){t.Z.a(a)
switch(A.aq(b)){case 0:return a.$0()
case 1:return a.$1(c)
case 2:return a.$2(c,d)
case 3:return a.$3(c,d,e)
case 4:return a.$4(c,d,e,f)}throw A.k(new A.kX("Unsupported number of arguments for wrapped closure"))},
ca(a,b){var s=a.$identity
if(!!s)return s
s=A.uF(a,b)
a.$identity=s
return s},
uF(a,b){var s
switch(b){case 0:s=a.$0
break
case 1:s=a.$1
break
case 2:s=a.$2
break
case 3:s=a.$3
break
case 4:s=a.$4
break
default:s=null}if(s!=null)return s.bind(a)
return function(c,d,e){return function(f,g,h,i){return e(c,d,f,g,h,i)}}(a,b,A.tK)},
qo(a2){var s,r,q,p,o,n,m,l,k,j,i=a2.co,h=a2.iS,g=a2.iI,f=a2.nDA,e=a2.aI,d=a2.fs,c=a2.cs,b=d[0],a=c[0],a0=i[b],a1=a2.fT
a1.toString
s=h?Object.create(new A.et().constructor.prototype):Object.create(new A.cg(null,null).constructor.prototype)
s.$initialize=s.constructor
r=h?function static_tear_off(){this.$initialize()}:function tear_off(a3,a4){this.$initialize(a3,a4)}
s.constructor=r
r.prototype=s
s.$_name=b
s.$_target=a0
q=!h
if(q)p=A.nG(b,a0,g,f)
else{s.$static_name=b
p=a0}s.$S=A.qk(a1,h,g)
s[a]=p
for(o=p,n=1;n<d.length;++n){m=d[n]
if(typeof m=="string"){l=i[m]
k=m
m=l}else k=""
j=c[n]
if(j!=null){if(q)m=A.nG(k,m,g,f)
s[j]=m}if(n===e)o=m}s.$C=o
s.$R=a2.rC
s.$D=a2.dV
return r},
qk(a,b,c){if(typeof a=="number")return a
if(typeof a=="string"){if(b)throw A.k("Cannot compute signature for static tearoff.")
return function(d,e){return function(){return e(this,d)}}(a,A.q_)}throw A.k("Error in functionType of tearoff")},
ql(a,b,c,d){var s=A.nt
switch(b?-1:a){case 0:return function(e,f){return function(){return f(this)[e]()}}(c,s)
case 1:return function(e,f){return function(g){return f(this)[e](g)}}(c,s)
case 2:return function(e,f){return function(g,h){return f(this)[e](g,h)}}(c,s)
case 3:return function(e,f){return function(g,h,i){return f(this)[e](g,h,i)}}(c,s)
case 4:return function(e,f){return function(g,h,i,j){return f(this)[e](g,h,i,j)}}(c,s)
case 5:return function(e,f){return function(g,h,i,j,k){return f(this)[e](g,h,i,j,k)}}(c,s)
default:return function(e,f){return function(){return e.apply(f(this),arguments)}}(d,s)}},
nG(a,b,c,d){if(c)return A.qn(a,b,d)
return A.ql(b.length,d,a,b)},
qm(a,b,c,d){var s=A.nt,r=A.q0
switch(b?-1:a){case 0:throw A.k(new A.er("Intercepted function with no arguments."))
case 1:return function(e,f,g){return function(){return f(this)[e](g(this))}}(c,r,s)
case 2:return function(e,f,g){return function(h){return f(this)[e](g(this),h)}}(c,r,s)
case 3:return function(e,f,g){return function(h,i){return f(this)[e](g(this),h,i)}}(c,r,s)
case 4:return function(e,f,g){return function(h,i,j){return f(this)[e](g(this),h,i,j)}}(c,r,s)
case 5:return function(e,f,g){return function(h,i,j,k){return f(this)[e](g(this),h,i,j,k)}}(c,r,s)
case 6:return function(e,f,g){return function(h,i,j,k,l){return f(this)[e](g(this),h,i,j,k,l)}}(c,r,s)
default:return function(e,f,g){return function(){var q=[g(this)]
Array.prototype.push.apply(q,arguments)
return e.apply(f(this),q)}}(d,r,s)}},
qn(a,b,c){var s,r
if($.nr==null)$.nr=A.nq("interceptor")
if($.ns==null)$.ns=A.nq("receiver")
s=b.length
r=A.qm(s,c,a,b)
return r},
n5(a){return A.qo(a)},
q_(a,b){return A.dy(v.typeUniverse,A.aA(a.a),b)},
nt(a){return a.a},
q0(a){return a.b},
nq(a){var s,r,q,p=new A.cg("receiver","interceptor"),o=Object.getOwnPropertyNames(p)
o.$flags=1
s=o
for(o=s.length,r=0;r<o;++r){q=s[r]
if(p[q]===a)return q}throw A.k(A.bP("Field name "+a+" not found.",null))},
p4(a){return v.getIsolateTag(a)},
v_(a){var s,r,q,p,o,n=A.h($.p5.$1(a)),m=$.lJ[n]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.lO[n]
if(s!=null)return s
r=v.interceptorsByTag[n]
if(r==null){q=A.mY($.p_.$2(a,n))
if(q!=null){m=$.lJ[q]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.lO[q]
if(s!=null)return s
r=v.interceptorsByTag[q]
n=q}}if(r==null)return null
s=r.prototype
p=n[0]
if(p==="!"){m=A.lS(s)
$.lJ[n]=m
Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}if(p==="~"){$.lO[n]=s
return s}if(p==="-"){o=A.lS(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}if(p==="+")return A.pa(a,s)
if(p==="*")throw A.k(A.op(n))
if(v.leafTags[n]===true){o=A.lS(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}else return A.pa(a,s)},
pa(a,b){var s=Object.getPrototypeOf(a)
Object.defineProperty(s,v.dispatchPropertyName,{value:J.nb(b,s,null,null),enumerable:false,writable:true,configurable:true})
return b},
lS(a){return J.nb(a,!1,null,!!a.$iaS)},
v3(a,b,c){var s=b.prototype
if(v.leafTags[a]===true)return A.lS(s)
else return J.nb(s,c,null,null)},
uT(){if(!0===$.n9)return
$.n9=!0
A.uU()},
uU(){var s,r,q,p,o,n,m,l
$.lJ=Object.create(null)
$.lO=Object.create(null)
A.uS()
s=v.interceptorsByTag
r=Object.getOwnPropertyNames(s)
if(typeof window!="undefined"){window
q=function(){}
for(p=0;p<r.length;++p){o=r[p]
n=$.pd.$1(o)
if(n!=null){m=A.v3(o,s[o],n)
if(m!=null){Object.defineProperty(n,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
q.prototype=n}}}}for(p=0;p<r.length;++p){o=r[p]
if(/^[A-Za-z_]/.test(o)){l=s[o]
s["!"+o]=l
s["~"+o]=l
s["-"+o]=l
s["+"+o]=l
s["*"+o]=l}}},
uS(){var s,r,q,p,o,n,m=B.Y()
m=A.cG(B.Z,A.cG(B.a_,A.cG(B.L,A.cG(B.L,A.cG(B.a0,A.cG(B.a1,A.cG(B.a2(B.K),m)))))))
if(typeof dartNativeDispatchHooksTransformer!="undefined"){s=dartNativeDispatchHooksTransformer
if(typeof s=="function")s=[s]
if(Array.isArray(s))for(r=0;r<s.length;++r){q=s[r]
if(typeof q=="function")m=q(m)||m}}p=m.getTag
o=m.getUnknownTag
n=m.prototypeForTag
$.p5=new A.lL(p)
$.p_=new A.lM(o)
$.pd=new A.lN(n)},
cG(a,b){return a(b)||b},
uH(a,b){var s=b.length,r=v.rttc[""+s+";"+a]
if(r==null)return null
if(s===0)return r
if(s===r.length)return r.apply(null,b)
return r(b)},
mu(a,b,c,d,e,f){var s=b?"m":"",r=c?"":"i",q=d?"u":"",p=e?"s":"",o=function(g,h){try{return new RegExp(g,h)}catch(n){return n}}(a,s+r+q+p+f)
if(o instanceof RegExp)return o
throw A.k(A.fN("Illegal RegExp pattern ("+String(o)+")",a))},
T(a,b,c){var s
if(typeof b=="string")return a.indexOf(b,c)>=0
else if(b instanceof A.bU){s=B.a.J(a,c)
return b.b.test(s)}else return!J.mg(b,B.a.J(a,c)).gI(0)},
p2(a){if(a.indexOf("$",0)>=0)return a.replace(/\$/g,"$$$$")
return a},
dK(a){if(/[[\]{}()*+?.\\^$|]/.test(a))return a.replace(/[[\]{}()*+?.\\^$|]/g,"\\$&")
return a},
n(a,b,c){var s
if(typeof b=="string")return A.vu(a,b,c)
if(b instanceof A.bU){s=b.gc8()
s.lastIndex=0
return a.replace(s,A.p2(c))}return A.vt(a,b,c)},
vt(a,b,c){var s,r,q,p
for(s=J.mg(b,a),s=s.gv(s),r=0,q="";s.l();){p=s.gp()
q=q+a.substring(r,p.gbi())+c
r=p.gaT()}s=q+a.substring(r)
return s.charCodeAt(0)==0?s:s},
vu(a,b,c){var s,r,q
if(b===""){if(a==="")return c
s=a.length
for(r=c,q=0;q<s;++q)r=r+a[q]+c
return r.charCodeAt(0)==0?r:r}if(a.indexOf(b,0)<0)return a
if(a.length<500||c.indexOf("$",0)>=0)return a.split(b).join(c)
return a.replace(new RegExp(A.dK(b),"g"),A.p2(c))},
oY(a){return a},
aP(a,b,c,d){var s,r,q,p,o,n,m
for(s=b.ad(0,a),s=new A.cw(s.a,s.b,s.c),r=t.v,q=0,p="";s.l();){o=s.d
if(o==null)o=r.a(o)
n=o.b
m=n.index
p=p+A.j(A.oY(B.a.K(a,q,m)))+A.j(c.$1(o))
q=m+n[0].length}s=p+A.j(A.oY(B.a.J(a,q)))
return s.charCodeAt(0)==0?s:s},
vv(a,b,c,d){var s,r,q=b.b4(0,a,d),p=new A.cw(q.a,q.b,q.c)
if(!p.l())return a
s=p.d
if(s==null)s=t.v.a(s)
r=A.j(c.$1(s))
return B.a.eh(a,s.b.index,s.gaT(),r)},
b4:function b4(a,b){this.a=a
this.b=b},
dp:function dp(a,b){this.a=a
this.b=b},
az:function az(a,b){this.a=a
this.b=b},
cz:function cz(a,b){this.a=a
this.b=b},
dq:function dq(a,b){this.a=a
this.b=b},
dr:function dr(a,b){this.a=a
this.b=b},
bw:function bw(a,b){this.a=a
this.b=b},
cj:function cj(){},
L:function L(a,b,c){this.a=a
this.b=b
this.$ti=c},
c7:function c7(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
cN:function cN(a,b){this.a=a
this.$ti=b},
ck:function ck(){},
aE:function aE(a,b,c){this.a=a
this.b=b
this.$ti=c},
b7:function b7(a,b){this.a=a
this.$ti=b},
dZ:function dZ(){},
cl:function cl(a,b){this.a=a
this.$ti=b},
h5:function h5(a){this.a=a},
d8:function d8(){},
kN:function kN(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
d1:function d1(){},
e3:function e3(a,b,c){this.a=a
this.b=b
this.c=c},
ey:function ey(a){this.a=a},
h2:function h2(a){this.a=a},
cM:function cM(a,b){this.a=a
this.b=b},
dt:function dt(a){this.a=a
this.b=null},
aD:function aD(){},
dQ:function dQ(){},
dR:function dR(){},
ew:function ew(){},
et:function et(){},
cg:function cg(a,b){this.a=a
this.b=b},
er:function er(a){this.a=a},
b8:function b8(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
fU:function fU(a){this.a=a},
fY:function fY(a,b){var _=this
_.a=a
_.b=b
_.d=_.c=null},
aT:function aT(a,b){this.a=a
this.$ti=b},
bq:function bq(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
ai:function ai(a,b){this.a=a
this.$ti=b},
aL:function aL(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
ae:function ae(a,b){this.a=a
this.$ti=b},
bp:function bp(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
bV:function bV(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
lL:function lL(a){this.a=a},
lM:function lM(a){this.a=a},
lN:function lN(a){this.a=a},
aN:function aN(){},
b3:function b3(){},
bU:function bU(a,b){var _=this
_.a=a
_.b=b
_.e=_.d=_.c=null},
cy:function cy(a){this.b=a},
eA:function eA(a,b,c){this.a=a
this.b=b
this.c=c},
cw:function cw(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
eu:function eu(a,b){this.a=a
this.c=b},
eO:function eO(a,b,c){this.a=a
this.b=b
this.c=c},
eP:function eP(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
vw(a){throw A.ab(A.nQ(a),new Error())},
mc(){throw A.ab(A.nQ(""),new Error())},
t4(a){var s=new A.l7(a)
return s.b=s},
l7:function l7(a){this.b=null
this.c=a},
bx(a,b,c){if(a>>>0!==a||a>=c)throw A.k(A.eV(b,a))},
cn:function cn(){},
d_:function d_(){},
e5:function e5(){},
co:function co(){},
cY:function cY(){},
cZ:function cZ(){},
e6:function e6(){},
e7:function e7(){},
e8:function e8(){},
e9:function e9(){},
ea:function ea(){},
eb:function eb(){},
ec:function ec(){},
d0:function d0(){},
ed:function ed(){},
dk:function dk(){},
dl:function dl(){},
dm:function dm(){},
dn:function dn(){},
mP(a,b){var s=b.c
return s==null?b.c=A.dw(a,"Q",[b.x]):s},
od(a){var s=a.w
if(s===6||s===7)return A.od(a.x)
return s===11||s===12},
rD(a){return a.as},
a8(a){return A.lj(v.typeUniverse,a,!1)},
uW(a,b){var s,r,q,p,o
if(a==null)return null
s=b.y
r=a.Q
if(r==null)r=a.Q=new Map()
q=b.as
p=r.get(q)
if(p!=null)return p
o=A.bK(v.typeUniverse,a.x,s,0)
r.set(q,o)
return o},
bK(a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=a2.w
switch(a0){case 5:case 1:case 2:case 3:case 4:return a2
case 6:s=a2.x
r=A.bK(a1,s,a3,a4)
if(r===s)return a2
return A.oA(a1,r,!0)
case 7:s=a2.x
r=A.bK(a1,s,a3,a4)
if(r===s)return a2
return A.oz(a1,r,!0)
case 8:q=a2.y
p=A.cF(a1,q,a3,a4)
if(p===q)return a2
return A.dw(a1,a2.x,p)
case 9:o=a2.x
n=A.bK(a1,o,a3,a4)
m=a2.y
l=A.cF(a1,m,a3,a4)
if(n===o&&l===m)return a2
return A.mW(a1,n,l)
case 10:k=a2.x
j=a2.y
i=A.cF(a1,j,a3,a4)
if(i===j)return a2
return A.oB(a1,k,i)
case 11:h=a2.x
g=A.bK(a1,h,a3,a4)
f=a2.y
e=A.ud(a1,f,a3,a4)
if(g===h&&e===f)return a2
return A.oy(a1,g,e)
case 12:d=a2.y
a4+=d.length
c=A.cF(a1,d,a3,a4)
o=a2.x
n=A.bK(a1,o,a3,a4)
if(c===d&&n===o)return a2
return A.mX(a1,n,c,!0)
case 13:b=a2.x
if(b<a4)return a2
a=a3[b-a4]
if(a==null)return a2
return a
default:throw A.k(A.dN("Attempted to substitute unexpected RTI kind "+a0))}},
cF(a,b,c,d){var s,r,q,p,o=b.length,n=A.lk(o)
for(s=!1,r=0;r<o;++r){q=b[r]
p=A.bK(a,q,c,d)
if(p!==q)s=!0
n[r]=p}return s?n:b},
ue(a,b,c,d){var s,r,q,p,o,n,m=b.length,l=A.lk(m)
for(s=!1,r=0;r<m;r+=3){q=b[r]
p=b[r+1]
o=b[r+2]
n=A.bK(a,o,c,d)
if(n!==o)s=!0
l.splice(r,3,q,p,n)}return s?l:b},
ud(a,b,c,d){var s,r=b.a,q=A.cF(a,r,c,d),p=b.b,o=A.cF(a,p,c,d),n=b.c,m=A.ue(a,n,c,d)
if(q===r&&o===p&&m===n)return b
s=new A.eH()
s.a=q
s.b=o
s.c=m
return s},
d(a,b){a[v.arrayRti]=b
return a},
lI(a){var s=a.$S
if(s!=null){if(typeof s=="number")return A.uP(s)
return a.$S()}return null},
uV(a,b){var s
if(A.od(b))if(a instanceof A.aD){s=A.lI(a)
if(s!=null)return s}return A.aA(a)},
aA(a){if(a instanceof A.l)return A.w(a)
if(Array.isArray(a))return A.x(a)
return A.n_(J.cb(a))},
x(a){var s=a[v.arrayRti],r=t.D
if(s==null)return r
if(s.constructor!==r.constructor)return r
return s},
w(a){var s=a.$ti
return s!=null?s:A.n_(a)},
n_(a){var s=a.constructor,r=s.$ccache
if(r!=null)return r
return A.tG(a,s)},
tG(a,b){var s=a instanceof A.aD?Object.getPrototypeOf(Object.getPrototypeOf(a)).constructor:b,r=A.tn(v.typeUniverse,s.name)
b.$ccache=r
return r},
uP(a){var s,r=v.types,q=r[a]
if(typeof q=="string"){s=A.lj(v.typeUniverse,q,!1)
r[a]=s
return s}return q},
uO(a){return A.bz(A.w(a))},
n8(a){var s=A.lI(a)
return A.bz(s==null?A.aA(a):s)},
n3(a){var s
if(a instanceof A.aN)return A.uL(a.$r,a.c6())
s=a instanceof A.aD?A.lI(a):null
if(s!=null)return s
if(t.dm.b(a))return J.pT(a).a
if(Array.isArray(a))return A.x(a)
return A.aA(a)},
bz(a){var s=a.r
return s==null?a.r=new A.eR(a):s},
uL(a,b){var s,r,q=b,p=q.length
if(p===0)return t.bQ
if(0>=p)return A.b(q,0)
s=A.dy(v.typeUniverse,A.n3(q[0]),"@<0>")
for(r=1;r<p;++r){if(!(r<q.length))return A.b(q,r)
s=A.oC(v.typeUniverse,s,A.n3(q[r]))}return A.dy(v.typeUniverse,s,a)},
be(a){return A.bz(A.lj(v.typeUniverse,a,!1))},
tF(a){var s=this
s.b=A.ub(s)
return s.b(a)},
ub(a){var s,r,q,p,o
if(a===t.K)return A.tQ
if(A.cc(a))return A.tU
s=a.w
if(s===6)return A.tD
if(s===1)return A.oO
if(s===7)return A.tL
r=A.ua(a)
if(r!=null)return r
if(s===8){q=a.x
if(a.y.every(A.cc)){a.f="$i"+q
if(q==="m")return A.tO
if(a===t.m)return A.tN
return A.tT}}else if(s===10){p=A.uH(a.x,a.y)
o=p==null?A.oO:p
return o==null?A.bc(o):o}return A.tB},
ua(a){if(a.w===8){if(a===t.S)return A.eU
if(a===t.i||a===t.o)return A.tP
if(a===t.N)return A.tS
if(a===t.y)return A.lt}return null},
tE(a){var s=this,r=A.tA
if(A.cc(s))r=A.tt
else if(s===t.K)r=A.bc
else if(A.cI(s)){r=A.tC
if(s===t.h6)r=A.tr
else if(s===t.dk)r=A.mY
else if(s===t.fQ)r=A.tp
else if(s===t.e6)r=A.E
else if(s===t.cD)r=A.tq
else if(s===t.an)r=A.ts}else if(s===t.S)r=A.aq
else if(s===t.N)r=A.h
else if(s===t.y)r=A.cD
else if(s===t.o)r=A.dB
else if(s===t.i)r=A.aO
else if(s===t.m)r=A.ll
s.a=r
return s.a(a)},
tB(a){var s=this
if(a==null)return A.cI(s)
return A.p7(v.typeUniverse,A.uV(a,s),s)},
tD(a){if(a==null)return!0
return this.x.b(a)},
tT(a){var s,r=this
if(a==null)return A.cI(r)
s=r.f
if(a instanceof A.l)return!!a[s]
return!!J.cb(a)[s]},
tO(a){var s,r=this
if(a==null)return A.cI(r)
if(typeof a!="object")return!1
if(Array.isArray(a))return!0
s=r.f
if(a instanceof A.l)return!!a[s]
return!!J.cb(a)[s]},
tN(a){var s=this
if(a==null)return!1
if(typeof a=="object"){if(a instanceof A.l)return!!a[s.f]
return!0}if(typeof a=="function")return!0
return!1},
oN(a){if(typeof a=="object"){if(a instanceof A.l)return t.m.b(a)
return!0}if(typeof a=="function")return!0
return!1},
tA(a){var s=this
if(a==null){if(A.cI(s))return a}else if(s.b(a))return a
throw A.ab(A.oI(a,s),new Error())},
tC(a){var s=this
if(a==null||s.b(a))return a
throw A.ab(A.oI(a,s),new Error())},
oI(a,b){return new A.cA("TypeError: "+A.oq(a,A.aI(b,null)))},
uB(a,b,c,d){if(A.p7(v.typeUniverse,a,b))return a
throw A.ab(A.tf("The type argument '"+A.aI(a,null)+"' is not a subtype of the type variable bound '"+A.aI(b,null)+"' of type variable '"+c+"' in '"+d+"'."),new Error())},
oq(a,b){return A.dX(a)+": type '"+A.aI(A.n3(a),null)+"' is not a subtype of type '"+b+"'"},
tf(a){return new A.cA("TypeError: "+a)},
b5(a,b){return new A.cA("TypeError: "+A.oq(a,b))},
tL(a){var s=this
return s.x.b(a)||A.mP(v.typeUniverse,s).b(a)},
tQ(a){return a!=null},
bc(a){if(a!=null)return a
throw A.ab(A.b5(a,"Object"),new Error())},
tU(a){return!0},
tt(a){return a},
oO(a){return!1},
lt(a){return!0===a||!1===a},
cD(a){if(!0===a)return!0
if(!1===a)return!1
throw A.ab(A.b5(a,"bool"),new Error())},
tp(a){if(!0===a)return!0
if(!1===a)return!1
if(a==null)return a
throw A.ab(A.b5(a,"bool?"),new Error())},
aO(a){if(typeof a=="number")return a
throw A.ab(A.b5(a,"double"),new Error())},
tq(a){if(typeof a=="number")return a
if(a==null)return a
throw A.ab(A.b5(a,"double?"),new Error())},
eU(a){return typeof a=="number"&&Math.floor(a)===a},
aq(a){if(typeof a=="number"&&Math.floor(a)===a)return a
throw A.ab(A.b5(a,"int"),new Error())},
tr(a){if(typeof a=="number"&&Math.floor(a)===a)return a
if(a==null)return a
throw A.ab(A.b5(a,"int?"),new Error())},
tP(a){return typeof a=="number"},
dB(a){if(typeof a=="number")return a
throw A.ab(A.b5(a,"num"),new Error())},
E(a){if(typeof a=="number")return a
if(a==null)return a
throw A.ab(A.b5(a,"num?"),new Error())},
tS(a){return typeof a=="string"},
h(a){if(typeof a=="string")return a
throw A.ab(A.b5(a,"String"),new Error())},
mY(a){if(typeof a=="string")return a
if(a==null)return a
throw A.ab(A.b5(a,"String?"),new Error())},
ll(a){if(A.oN(a))return a
throw A.ab(A.b5(a,"JSObject"),new Error())},
ts(a){if(a==null)return a
if(A.oN(a))return a
throw A.ab(A.b5(a,"JSObject?"),new Error())},
oW(a,b){var s,r,q
for(s="",r="",q=0;q<a.length;++q,r=", ")s+=r+A.aI(a[q],b)
return s},
u_(a,b){var s,r,q,p,o,n,m=a.x,l=a.y
if(""===m)return"("+A.oW(l,b)+")"
s=l.length
r=m.split(",")
q=r.length-s
for(p="(",o="",n=0;n<s;++n,o=", "){p+=o
if(q===0)p+="{"
p+=A.aI(l[n],b)
if(q>=0)p+=" "+r[q];++q}return p+"})"},
oJ(a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1=", ",a2=null
if(a5!=null){s=a5.length
if(a4==null)a4=A.d([],t.s)
else a2=a4.length
r=a4.length
for(q=s;q>0;--q)B.b.n(a4,"T"+(r+q))
for(p=t.X,o="<",n="",q=0;q<s;++q,n=a1){m=a4.length
l=m-1-q
if(!(l>=0))return A.b(a4,l)
o=o+n+a4[l]
k=a5[q]
j=k.w
if(!(j===2||j===3||j===4||j===5||k===p))o+=" extends "+A.aI(k,a4)}o+=">"}else o=""
p=a3.x
i=a3.y
h=i.a
g=h.length
f=i.b
e=f.length
d=i.c
c=d.length
b=A.aI(p,a4)
for(a="",a0="",q=0;q<g;++q,a0=a1)a+=a0+A.aI(h[q],a4)
if(e>0){a+=a0+"["
for(a0="",q=0;q<e;++q,a0=a1)a+=a0+A.aI(f[q],a4)
a+="]"}if(c>0){a+=a0+"{"
for(a0="",q=0;q<c;q+=3,a0=a1){a+=a0
if(d[q+1])a+="required "
a+=A.aI(d[q+2],a4)+" "+d[q]}a+="}"}if(a2!=null){a4.toString
a4.length=a2}return o+"("+a+") => "+b},
aI(a,b){var s,r,q,p,o,n,m,l=a.w
if(l===5)return"erased"
if(l===2)return"dynamic"
if(l===3)return"void"
if(l===1)return"Never"
if(l===4)return"any"
if(l===6){s=a.x
r=A.aI(s,b)
q=s.w
return(q===11||q===12?"("+r+")":r)+"?"}if(l===7)return"FutureOr<"+A.aI(a.x,b)+">"
if(l===8){p=A.uf(a.x)
o=a.y
return o.length>0?p+("<"+A.oW(o,b)+">"):p}if(l===10)return A.u_(a,b)
if(l===11)return A.oJ(a,b,null)
if(l===12)return A.oJ(a.x,b,a.y)
if(l===13){n=a.x
m=b.length
n=m-1-n
if(!(n>=0&&n<m))return A.b(b,n)
return b[n]}return"?"},
uf(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
to(a,b){var s=a.tR[b]
while(typeof s=="string")s=a.tR[s]
return s},
tn(a,b){var s,r,q,p,o,n=a.eT,m=n[b]
if(m==null)return A.lj(a,b,!1)
else if(typeof m=="number"){s=m
r=A.dx(a,5,"#")
q=A.lk(s)
for(p=0;p<s;++p)q[p]=r
o=A.dw(a,b,q)
n[b]=o
return o}else return m},
tm(a,b){return A.oE(a.tR,b)},
tl(a,b){return A.oE(a.eT,b)},
lj(a,b,c){var s,r=a.eC,q=r.get(b)
if(q!=null)return q
s=A.ov(A.ot(a,null,b,!1))
r.set(b,s)
return s},
dy(a,b,c){var s,r,q=b.z
if(q==null)q=b.z=new Map()
s=q.get(c)
if(s!=null)return s
r=A.ov(A.ot(a,b,c,!0))
q.set(c,r)
return r},
oC(a,b,c){var s,r,q,p=b.Q
if(p==null)p=b.Q=new Map()
s=c.as
r=p.get(s)
if(r!=null)return r
q=A.mW(a,b,c.w===9?c.y:[c])
p.set(s,q)
return q},
bJ(a,b){b.a=A.tE
b.b=A.tF
return b},
dx(a,b,c){var s,r,q=a.eC.get(c)
if(q!=null)return q
s=new A.b9(null,null)
s.w=b
s.as=c
r=A.bJ(a,s)
a.eC.set(c,r)
return r},
oA(a,b,c){var s,r=b.as+"?",q=a.eC.get(r)
if(q!=null)return q
s=A.tj(a,b,r,c)
a.eC.set(r,s)
return s},
tj(a,b,c,d){var s,r,q
if(d){s=b.w
r=!0
if(!A.cc(b))if(!(b===t.e||b===t.T))if(s!==6)r=s===7&&A.cI(b.x)
if(r)return b
else if(s===1)return t.e}q=new A.b9(null,null)
q.w=6
q.x=b
q.as=c
return A.bJ(a,q)},
oz(a,b,c){var s,r=b.as+"/",q=a.eC.get(r)
if(q!=null)return q
s=A.th(a,b,r,c)
a.eC.set(r,s)
return s},
th(a,b,c,d){var s,r
if(d){s=b.w
if(A.cc(b)||b===t.K)return b
else if(s===1)return A.dw(a,"Q",[b])
else if(b===t.e||b===t.T)return t.eH}r=new A.b9(null,null)
r.w=7
r.x=b
r.as=c
return A.bJ(a,r)},
tk(a,b){var s,r,q=""+b+"^",p=a.eC.get(q)
if(p!=null)return p
s=new A.b9(null,null)
s.w=13
s.x=b
s.as=q
r=A.bJ(a,s)
a.eC.set(q,r)
return r},
dv(a){var s,r,q,p=a.length
for(s="",r="",q=0;q<p;++q,r=",")s+=r+a[q].as
return s},
tg(a){var s,r,q,p,o,n=a.length
for(s="",r="",q=0;q<n;q+=3,r=","){p=a[q]
o=a[q+1]?"!":":"
s+=r+p+o+a[q+2].as}return s},
dw(a,b,c){var s,r,q,p=b
if(c.length>0)p+="<"+A.dv(c)+">"
s=a.eC.get(p)
if(s!=null)return s
r=new A.b9(null,null)
r.w=8
r.x=b
r.y=c
if(c.length>0)r.c=c[0]
r.as=p
q=A.bJ(a,r)
a.eC.set(p,q)
return q},
mW(a,b,c){var s,r,q,p,o,n
if(b.w===9){s=b.x
r=b.y.concat(c)}else{r=c
s=b}q=s.as+(";<"+A.dv(r)+">")
p=a.eC.get(q)
if(p!=null)return p
o=new A.b9(null,null)
o.w=9
o.x=s
o.y=r
o.as=q
n=A.bJ(a,o)
a.eC.set(q,n)
return n},
oB(a,b,c){var s,r,q="+"+(b+"("+A.dv(c)+")"),p=a.eC.get(q)
if(p!=null)return p
s=new A.b9(null,null)
s.w=10
s.x=b
s.y=c
s.as=q
r=A.bJ(a,s)
a.eC.set(q,r)
return r},
oy(a,b,c){var s,r,q,p,o,n=b.as,m=c.a,l=m.length,k=c.b,j=k.length,i=c.c,h=i.length,g="("+A.dv(m)
if(j>0){s=l>0?",":""
g+=s+"["+A.dv(k)+"]"}if(h>0){s=l>0?",":""
g+=s+"{"+A.tg(i)+"}"}r=n+(g+")")
q=a.eC.get(r)
if(q!=null)return q
p=new A.b9(null,null)
p.w=11
p.x=b
p.y=c
p.as=r
o=A.bJ(a,p)
a.eC.set(r,o)
return o},
mX(a,b,c,d){var s,r=b.as+("<"+A.dv(c)+">"),q=a.eC.get(r)
if(q!=null)return q
s=A.ti(a,b,c,r,d)
a.eC.set(r,s)
return s},
ti(a,b,c,d,e){var s,r,q,p,o,n,m,l
if(e){s=c.length
r=A.lk(s)
for(q=0,p=0;p<s;++p){o=c[p]
if(o.w===1){r[p]=o;++q}}if(q>0){n=A.bK(a,b,r,0)
m=A.cF(a,c,r,0)
return A.mX(a,n,m,c!==m)}}l=new A.b9(null,null)
l.w=12
l.x=b
l.y=c
l.as=d
return A.bJ(a,l)},
ot(a,b,c,d){return{u:a,e:b,r:c,s:[],p:0,n:d}},
ov(a){var s,r,q,p,o,n,m,l=a.r,k=a.s
for(s=l.length,r=0;r<s;){q=l.charCodeAt(r)
if(q>=48&&q<=57)r=A.t8(r+1,q,l,k)
else if((((q|32)>>>0)-97&65535)<26||q===95||q===36||q===124)r=A.ou(a,r,l,k,!1)
else if(q===46)r=A.ou(a,r,l,k,!0)
else{++r
switch(q){case 44:break
case 58:k.push(!1)
break
case 33:k.push(!0)
break
case 59:k.push(A.c8(a.u,a.e,k.pop()))
break
case 94:k.push(A.tk(a.u,k.pop()))
break
case 35:k.push(A.dx(a.u,5,"#"))
break
case 64:k.push(A.dx(a.u,2,"@"))
break
case 126:k.push(A.dx(a.u,3,"~"))
break
case 60:k.push(a.p)
a.p=k.length
break
case 62:A.ta(a,k)
break
case 38:A.t9(a,k)
break
case 63:p=a.u
k.push(A.oA(p,A.c8(p,a.e,k.pop()),a.n))
break
case 47:p=a.u
k.push(A.oz(p,A.c8(p,a.e,k.pop()),a.n))
break
case 40:k.push(-3)
k.push(a.p)
a.p=k.length
break
case 41:A.t7(a,k)
break
case 91:k.push(a.p)
a.p=k.length
break
case 93:o=k.splice(a.p)
A.ow(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-1)
break
case 123:k.push(a.p)
a.p=k.length
break
case 125:o=k.splice(a.p)
A.tc(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-2)
break
case 43:n=l.indexOf("(",r)
k.push(l.substring(r,n))
k.push(-4)
k.push(a.p)
a.p=k.length
r=n+1
break
default:throw"Bad character "+q}}}m=k.pop()
return A.c8(a.u,a.e,m)},
t8(a,b,c,d){var s,r,q=b-48
for(s=c.length;a<s;++a){r=c.charCodeAt(a)
if(!(r>=48&&r<=57))break
q=q*10+(r-48)}d.push(q)
return a},
ou(a,b,c,d,e){var s,r,q,p,o,n,m=b+1
for(s=c.length;m<s;++m){r=c.charCodeAt(m)
if(r===46){if(e)break
e=!0}else{if(!((((r|32)>>>0)-97&65535)<26||r===95||r===36||r===124))q=r>=48&&r<=57
else q=!0
if(!q)break}}p=c.substring(b,m)
if(e){s=a.u
o=a.e
if(o.w===9)o=o.x
n=A.to(s,o.x)[p]
if(n==null)A.bd('No "'+p+'" in "'+A.rD(o)+'"')
d.push(A.dy(s,o,n))}else d.push(p)
return m},
ta(a,b){var s,r=a.u,q=A.os(a,b),p=b.pop()
if(typeof p=="string")b.push(A.dw(r,p,q))
else{s=A.c8(r,a.e,p)
switch(s.w){case 11:b.push(A.mX(r,s,q,a.n))
break
default:b.push(A.mW(r,s,q))
break}}},
t7(a,b){var s,r,q,p=a.u,o=b.pop(),n=null,m=null
if(typeof o=="number")switch(o){case-1:n=b.pop()
break
case-2:m=b.pop()
break
default:b.push(o)
break}else b.push(o)
s=A.os(a,b)
o=b.pop()
switch(o){case-3:o=b.pop()
if(n==null)n=p.sEA
if(m==null)m=p.sEA
r=A.c8(p,a.e,o)
q=new A.eH()
q.a=s
q.b=n
q.c=m
b.push(A.oy(p,r,q))
return
case-4:b.push(A.oB(p,b.pop(),s))
return
default:throw A.k(A.dN("Unexpected state under `()`: "+A.j(o)))}},
t9(a,b){var s=b.pop()
if(0===s){b.push(A.dx(a.u,1,"0&"))
return}if(1===s){b.push(A.dx(a.u,4,"1&"))
return}throw A.k(A.dN("Unexpected extended operation "+A.j(s)))},
os(a,b){var s=b.splice(a.p)
A.ow(a.u,a.e,s)
a.p=b.pop()
return s},
c8(a,b,c){if(typeof c=="string")return A.dw(a,c,a.sEA)
else if(typeof c=="number"){b.toString
return A.tb(a,b,c)}else return c},
ow(a,b,c){var s,r=c.length
for(s=0;s<r;++s)c[s]=A.c8(a,b,c[s])},
tc(a,b,c){var s,r=c.length
for(s=2;s<r;s+=3)c[s]=A.c8(a,b,c[s])},
tb(a,b,c){var s,r,q=b.w
if(q===9){if(c===0)return b.x
s=b.y
r=s.length
if(c<=r)return s[c-1]
c-=r
b=b.x
q=b.w}else if(c===0)return b
if(q!==8)throw A.k(A.dN("Indexed base must be an interface type"))
s=b.y
if(c<=s.length)return s[c-1]
throw A.k(A.dN("Bad index "+c+" for "+b.t(0)))},
p7(a,b,c){var s,r=b.d
if(r==null)r=b.d=new Map()
s=r.get(c)
if(s==null){s=A.ah(a,b,null,c,null)
r.set(c,s)}return s},
ah(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j,i
if(b===d)return!0
if(A.cc(d))return!0
s=b.w
if(s===4)return!0
if(A.cc(b))return!1
if(b.w===1)return!0
r=s===13
if(r)if(A.ah(a,c[b.x],c,d,e))return!0
q=d.w
p=t.e
if(b===p||b===t.T){if(q===7)return A.ah(a,b,c,d.x,e)
return d===p||d===t.T||q===6}if(d===t.K){if(s===7)return A.ah(a,b.x,c,d,e)
return s!==6}if(s===7){if(!A.ah(a,b.x,c,d,e))return!1
return A.ah(a,A.mP(a,b),c,d,e)}if(s===6)return A.ah(a,p,c,d,e)&&A.ah(a,b.x,c,d,e)
if(q===7){if(A.ah(a,b,c,d.x,e))return!0
return A.ah(a,b,c,A.mP(a,d),e)}if(q===6)return A.ah(a,b,c,p,e)||A.ah(a,b,c,d.x,e)
if(r)return!1
p=s!==11
if((!p||s===12)&&d===t.Z)return!0
o=s===10
if(o&&d===t.gT)return!0
if(q===12){if(b===t.R)return!0
if(s!==12)return!1
n=b.y
m=d.y
l=n.length
if(l!==m.length)return!1
c=c==null?n:n.concat(c)
e=e==null?m:m.concat(e)
for(k=0;k<l;++k){j=n[k]
i=m[k]
if(!A.ah(a,j,c,i,e)||!A.ah(a,i,e,j,c))return!1}return A.oM(a,b.x,c,d.x,e)}if(q===11){if(b===t.R)return!0
if(p)return!1
return A.oM(a,b,c,d,e)}if(s===8){if(q!==8)return!1
return A.tM(a,b,c,d,e)}if(o&&q===10)return A.tR(a,b,c,d,e)
return!1},
oM(a3,a4,a5,a6,a7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2
if(!A.ah(a3,a4.x,a5,a6.x,a7))return!1
s=a4.y
r=a6.y
q=s.a
p=r.a
o=q.length
n=p.length
if(o>n)return!1
m=n-o
l=s.b
k=r.b
j=l.length
i=k.length
if(o+j<n+i)return!1
for(h=0;h<o;++h){g=q[h]
if(!A.ah(a3,p[h],a7,g,a5))return!1}for(h=0;h<m;++h){g=l[h]
if(!A.ah(a3,p[o+h],a7,g,a5))return!1}for(h=0;h<i;++h){g=l[m+h]
if(!A.ah(a3,k[h],a7,g,a5))return!1}f=s.c
e=r.c
d=f.length
c=e.length
for(b=0,a=0;a<c;a+=3){a0=e[a]
for(;;){if(b>=d)return!1
a1=f[b]
b+=3
if(a0<a1)return!1
a2=f[b-2]
if(a1<a0){if(a2)return!1
continue}g=e[a+1]
if(a2&&!g)return!1
g=f[b-1]
if(!A.ah(a3,e[a+2],a7,g,a5))return!1
break}}while(b<d){if(f[b+1])return!1
b+=3}return!0},
tM(a,b,c,d,e){var s,r,q,p,o,n=b.x,m=d.x
while(n!==m){s=a.tR[n]
if(s==null)return!1
if(typeof s=="string"){n=s
continue}r=s[m]
if(r==null)return!1
q=r.length
p=q>0?new Array(q):v.typeUniverse.sEA
for(o=0;o<q;++o)p[o]=A.dy(a,b,r[o])
return A.oF(a,p,null,c,d.y,e)}return A.oF(a,b.y,null,c,d.y,e)},
oF(a,b,c,d,e,f){var s,r=b.length
for(s=0;s<r;++s)if(!A.ah(a,b[s],d,e[s],f))return!1
return!0},
tR(a,b,c,d,e){var s,r=b.y,q=d.y,p=r.length
if(p!==q.length)return!1
if(b.x!==d.x)return!1
for(s=0;s<p;++s)if(!A.ah(a,r[s],c,q[s],e))return!1
return!0},
cI(a){var s=a.w,r=!0
if(!(a===t.e||a===t.T))if(!A.cc(a))if(s!==6)r=s===7&&A.cI(a.x)
return r},
cc(a){var s=a.w
return s===2||s===3||s===4||s===5||a===t.X},
oE(a,b){var s,r,q=Object.keys(b),p=q.length
for(s=0;s<p;++s){r=q[s]
a[r]=b[r]}},
lk(a){return a>0?new Array(a):v.typeUniverse.sEA},
b9:function b9(a,b){var _=this
_.a=a
_.b=b
_.r=_.f=_.d=_.c=null
_.w=0
_.as=_.Q=_.z=_.y=_.x=null},
eH:function eH(){this.c=this.b=this.a=null},
eR:function eR(a){this.a=a},
eG:function eG(){},
cA:function cA(a){this.a=a},
t0(){var s,r,q
if(self.scheduleImmediate!=null)return A.uh()
if(self.MutationObserver!=null&&self.document!=null){s={}
r=self.document.createElement("div")
q=self.document.createElement("span")
s.a=null
new self.MutationObserver(A.ca(new A.kQ(s),1)).observe(r,{childList:true})
return new A.kP(s,r,q)}else if(self.setImmediate!=null)return A.ui()
return A.uj()},
t1(a){self.scheduleImmediate(A.ca(new A.kR(t.M.a(a)),0))},
t2(a){self.setImmediate(A.ca(new A.kS(t.M.a(a)),0))},
t3(a){A.on(B.a5,t.M.a(a))},
on(a,b){var s=B.d.a2(a.a,1000)
return A.td(s<0?0:s,b)},
td(a,b){var s=new A.du()
s.d8(a,b)
return s},
te(a,b){var s=new A.du()
s.d9(a,b)
return s},
au(a){return new A.eB(new A.ag($.S,a.i("ag<0>")),a.i("eB<0>"))},
at(a,b){a.$2(0,null)
b.b=!0
return b.a},
Y(a,b){A.tu(a,b)},
as(a,b){b.by(a)},
ar(a,b){b.bz(A.b0(a),A.bL(a))},
tu(a,b){var s,r,q=new A.lo(b),p=new A.lp(b)
if(a instanceof A.ag)a.cn(q,p,t.z)
else{s=t.z
if(a instanceof A.ag)a.bf(q,p,s)
else{r=new A.ag($.S,t._)
r.a=8
r.c=a
r.cn(q,p,s)}}},
av(a){var s=function(b,c){return function(d,e){while(true){try{b(d,e)
break}catch(r){e=r
d=c}}}}(a,1)
return $.S.bJ(new A.lD(s),t.H,t.S,t.z)},
ox(a,b,c){return 0},
mj(a){var s
if(t.C.b(a)){s=a.gaQ()
if(s!=null)return s}return B.r},
tH(a,b){var s,r,q,p=$.S
if(p===B.f)return null
s=p.cG(a,b)
if(s==null)return null
r=s.a
q=s.b
if(t.C.b(r))A.mE(r,q)
return s},
tI(a,b){var s
if($.S!==B.f){s=A.tH(a,b)
if(s!=null)return s}if(b==null)if(t.C.b(a)){b=a.gaQ()
if(b==null){A.mE(a,B.r)
b=B.r}}else b=B.r
else if(t.C.b(a))A.mE(a,b)
return new A.aC(a,b)},
mS(a,b,c){var s,r,q,p,o={},n=o.a=a
for(s=t._;r=n.a,(r&4)!==0;n=a){a=s.a(n.c)
o.a=a}if(n===b){s=A.rQ()
b.bk(new A.aC(new A.bf(!0,n,null,"Cannot complete a future with itself"),s))
return}q=b.a&1
s=n.a=r|q
if((s&24)===0){p=t.F.a(b.c)
b.a=b.a&1|4
b.c=n
n.ca(p)
return}if(!c)if(b.c==null)n=(s&16)===0||q!==0
else n=!1
else n=!0
if(n){p=b.b2()
b.b0(o.a)
A.cx(b,p)
return}b.a^=2
b.b.aA(new A.l0(o,b))},
cx(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=d.a=a
for(s=t.t,r=t.F;;){q={}
p=c.a
o=(p&16)===0
n=!o
if(b==null){if(n&&(p&1)===0){m=s.a(c.c)
c.b.bC(m.a,m.b)}return}q.a=b
l=b.a
for(c=b;l!=null;c=l,l=k){c.a=null
A.cx(d.a,c)
q.a=l
k=l.a}p=d.a
j=p.c
q.b=n
q.c=j
if(o){i=c.c
i=(i&1)!==0||(i&15)===8}else i=!0
if(i){h=c.b.b
if(n){c=p.b
c=!(c===h||c.gau()===h.gau())}else c=!1
if(c){c=d.a
m=s.a(c.c)
c.b.bC(m.a,m.b)
return}g=$.S
if(g!==h)$.S=h
else g=null
c=q.a.c
if((c&15)===8)new A.l4(q,d,n).$0()
else if(o){if((c&1)!==0)new A.l3(q,j).$0()}else if((c&2)!==0)new A.l2(d,q).$0()
if(g!=null)$.S=g
c=q.c
if(c instanceof A.ag){p=q.a.$ti
p=p.i("Q<2>").b(c)||!p.y[1].b(c)}else p=!1
if(p){f=q.a.b
if((c.a&24)!==0){e=r.a(f.c)
f.c=null
b=f.b3(e)
f.a=c.a&30|f.a&1
f.c=c.c
d.a=c
continue}else A.mS(c,f,!0)
return}}f=q.a.b
e=r.a(f.c)
f.c=null
b=f.b3(e)
c=q.b
p=q.c
if(!c){f.$ti.c.a(p)
f.a=8
f.c=p}else{s.a(p)
f.a=f.a&1|16
f.c=p}d.a=f
c=f}},
u0(a,b){if(t.ag.b(a))return b.bJ(a,t.z,t.K,t.l)
if(t.bI.b(a))return b.bd(a,t.z,t.K)
throw A.k(A.mi(a,"onError",u.c))},
tY(){var s,r
for(s=$.cE;s!=null;s=$.cE){$.dE=null
r=s.b
$.cE=r
if(r==null)$.dD=null
s.a.$0()}},
uc(){$.n0=!0
try{A.tY()}finally{$.dE=null
$.n0=!1
if($.cE!=null)$.ng().$1(A.p0())}},
oX(a){var s=new A.eC(a),r=$.dD
if(r==null){$.cE=$.dD=s
if(!$.n0)$.ng().$1(A.p0())}else $.dD=r.b=s},
u8(a){var s,r,q,p=$.cE
if(p==null){A.oX(a)
$.dE=$.dD
return}s=new A.eC(a)
r=$.dE
if(r==null){s.b=p
$.cE=$.dE=s}else{q=r.b
s.b=q
$.dE=r.b=s
if(q==null)$.dD=s}},
vU(a,b){A.by(a,"stream",t.K)
return new A.eN(b.i("eN<0>"))},
vk(a,b,c){return A.u6(a,b,null,c)},
u6(a,b,c,d){return $.S.cK(c,b).aN(a,d)},
u4(a,b,c,d,e){A.lv(A.bc(d),t.l.a(e))},
lv(a,b){A.u8(new A.lw(a,b))},
lx(a,b,c,d,e){var s,r
t.ea.a(a)
t.di.a(b)
t.ay.a(c)
e.i("0()").a(d)
r=$.S
if(r===c)return d.$0()
$.S=c
s=r
try{r=d.$0()
return r}finally{$.S=s}},
n1(a,b,c,d,e,f,g){var s,r
t.ea.a(a)
t.di.a(b)
t.ay.a(c)
f.i("@<0>").B(g).i("1(2)").a(d)
g.a(e)
r=$.S
if(r===c)return d.$1(e)
$.S=c
s=r
try{r=d.$1(e)
return r}finally{$.S=s}},
oU(a,b,c,d,e,f,g,h,i){var s,r
t.ea.a(a)
t.di.a(b)
t.ay.a(c)
g.i("@<0>").B(h).B(i).i("1(2,3)").a(d)
h.a(e)
i.a(f)
r=$.S
if(r===c)return d.$2(e,f)
$.S=c
s=r
try{r=d.$2(e,f)
return r}finally{$.S=s}},
oS(a,b,c,d,e){return e.i("0()").a(d)},
oT(a,b,c,d,e,f){return e.i("@<0>").B(f).i("1(2)").a(d)},
oR(a,b,c,d,e,f,g){return e.i("@<0>").B(f).B(g).i("1(2,3)").a(d)},
u3(a,b,c,d,e){A.bc(d)
t.gO.a(e)
return null},
oV(a,b,c,d){var s,r
t.M.a(d)
if(B.f!==c){s=B.f.gau()
r=c.gau()
d=s!==r?c.cr(d):c.bw(d,t.H)}A.oX(d)},
u2(a,b,c,d,e){t.A.a(d)
t.M.a(e)
return A.on(d,B.f!==c?c.bw(e,t.H):e)},
u1(a,b,c,d,e){var s
t.A.a(d)
t.cB.a(e)
if(B.f!==c)e=c.cs(e,t.H,t.aF)
s=B.d.a2(d.a,1000)
return A.te(s<0?0:s,e)},
u5(a,b,c,d){A.v8(A.j(A.h(d)))},
oQ(a,b,c,d,e){var s,r,q
t.fr.a(d)
t.aK.a(e)
if(d==null)d=B.cc
if(e==null)s=c.gc7()
else{r=t.X
s=A.qw(e,r,r)}r=new A.eF(c.gcg(),c.gcj(),c.gci(),c.gcd(),c.gce(),c.gcc(),c.gc3(),c.gck(),c.gc0(),c.gc_(),c.gcb(),c.gc4(),c.gbq(),c,s)
q=d.a
if(q!=null)r.as=new A.V(r,q,t.ek)
return r},
kQ:function kQ(a){this.a=a},
kP:function kP(a,b,c){this.a=a
this.b=b
this.c=c},
kR:function kR(a){this.a=a},
kS:function kS(a){this.a=a},
du:function du(){this.c=0},
li:function li(a,b){this.a=a
this.b=b},
lh:function lh(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
eB:function eB(a,b){this.a=a
this.b=!1
this.$ti=b},
lo:function lo(a){this.a=a},
lp:function lp(a){this.a=a},
lD:function lD(a){this.a=a},
aZ:function aZ(a,b){var _=this
_.a=a
_.e=_.d=_.c=_.b=null
_.$ti=b},
bI:function bI(a,b){this.a=a
this.$ti=b},
aC:function aC(a,b){this.a=a
this.b=b},
eE:function eE(){},
dg:function dg(a,b){this.a=a
this.$ti=b},
bt:function bt(a,b,c,d,e){var _=this
_.a=null
_.b=a
_.c=b
_.d=c
_.e=d
_.$ti=e},
ag:function ag(a,b){var _=this
_.a=0
_.b=a
_.c=null
_.$ti=b},
kY:function kY(a,b){this.a=a
this.b=b},
l1:function l1(a,b){this.a=a
this.b=b},
l0:function l0(a,b){this.a=a
this.b=b},
l_:function l_(a,b){this.a=a
this.b=b},
kZ:function kZ(a,b){this.a=a
this.b=b},
l4:function l4(a,b,c){this.a=a
this.b=b
this.c=c},
l5:function l5(a,b){this.a=a
this.b=b},
l6:function l6(a){this.a=a},
l3:function l3(a,b){this.a=a
this.b=b},
l2:function l2(a,b){this.a=a
this.b=b},
eC:function eC(a){this.a=a
this.b=null},
eN:function eN(a){this.$ti=a},
V:function V(a,b,c){this.a=a
this.b=b
this.$ti=c},
cB:function cB(){},
eF:function eF(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m
_.at=null
_.ax=n
_.ay=o},
kU:function kU(a,b,c){this.a=a
this.b=b
this.c=c},
kV:function kV(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
kT:function kT(a,b){this.a=a
this.b=b},
eM:function eM(){},
lf:function lf(a,b,c){this.a=a
this.b=b
this.c=c},
lg:function lg(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
le:function le(a,b){this.a=a
this.b=b},
cC:function cC(a){this.a=a},
lw:function lw(a,b){this.a=a
this.b=b},
eT:function eT(a,b,c,d,e,f,g,h,i,j,k,l,m){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m},
nL(a,b){return new A.dh(a.i("@<0>").B(b).i("dh<1,2>"))},
or(a,b){var s=a[b]
return s===a?null:s},
mU(a,b,c){if(c==null)a[b]=a
else a[b]=c},
mT(){var s=Object.create(null)
A.mU(s,"<non-identifier-key>",s)
delete s["<non-identifier-key>"]
return s},
qH(a,b){return new A.b8(a.i("@<0>").B(b).i("b8<1,2>"))},
a2(a,b,c){return b.i("@<0>").B(c).i("mx<1,2>").a(A.p3(a,new A.b8(b.i("@<0>").B(c).i("b8<1,2>"))))},
K(a,b){return new A.b8(a.i("@<0>").B(b).i("b8<1,2>"))},
my(a){return new A.bu(a.i("bu<0>"))},
J(a){return new A.bu(a.i("bu<0>"))},
mz(a,b){return b.i("nR<0>").a(A.uM(a,new A.bu(b.i("bu<0>"))))},
mV(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
bv(a,b,c){var s=new A.aY(a,b,c.i("aY<0>"))
s.c=a.e
return s},
qw(a,b,c){var s=A.nL(b,c)
a.a_(0,new A.fR(s,b,c))
return s},
ms(a,b){var s=J.C(a.a)
if(new A.c5(s,a.b,a.$ti.i("c5<1>")).l())return s.gp()
return null},
U(a,b,c){var s=A.qH(b,c)
a.a_(0,new A.fZ(s,b,c))
return s},
cV(a,b){var s,r,q=A.my(b)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r)q.n(0,b.a(a[r]))
return q},
bW(a,b){var s=A.my(b)
s.C(0,a)
return s},
mA(a){var s,r
if(A.na(a))return"{...}"
s=new A.c2("")
try{r={}
B.b.n($.b_,a)
s.a+="{"
r.a=!0
a.a_(0,new A.h0(r,s))
s.a+="}"}finally{if(0>=$.b_.length)return A.b($.b_,-1)
$.b_.pop()}r=s.a
return r.charCodeAt(0)==0?r:r},
oD(){throw A.k(A.b2("Cannot change an unmodifiable set"))},
dh:function dh(a){var _=this
_.a=0
_.e=_.d=_.c=_.b=null
_.$ti=a},
di:function di(a,b){this.a=a
this.$ti=b},
dj:function dj(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
bu:function bu(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
eK:function eK(a){this.a=a
this.c=this.b=null},
aY:function aY(a,b,c){var _=this
_.a=a
_.b=b
_.d=_.c=null
_.$ti=c},
fR:function fR(a,b,c){this.a=a
this.b=b
this.c=c},
fZ:function fZ(a,b,c){this.a=a
this.b=b
this.c=c},
B:function B(){},
P:function P(){},
h_:function h_(a){this.a=a},
h0:function h0(a,b){this.a=a
this.b=b},
cv:function cv(){},
dz:function dz(){},
bj:function bj(){},
ds:function ds(){},
eS:function eS(){},
dd:function dd(a,b){this.a=a
this.$ti=b},
dA:function dA(){},
tZ(a,b){var s,r,q,p=null
try{p=JSON.parse(a)}catch(r){s=A.b0(r)
q=A.fN(String(s),null)
throw A.k(q)}q=A.ls(p)
return q},
ls(a){var s
if(a==null)return null
if(typeof a!="object")return a
if(!Array.isArray(a))return new A.eI(a,Object.create(null))
for(s=0;s<a.length;++s)a[s]=A.ls(a[s])
return a},
nP(a,b,c){return new A.cT(a,b)},
ty(a){return a.an()},
t5(a,b){return new A.l9(a,[],A.uG())},
t6(a,b,c){var s,r=new A.c2(""),q=A.t5(r,b)
q.bg(a)
s=r.a
return s.charCodeAt(0)==0?s:s},
eI:function eI(a,b){this.a=a
this.b=b
this.c=null},
eJ:function eJ(a){this.a=a},
dS:function dS(){},
dU:function dU(){},
cT:function cT(a,b){this.a=a
this.b=b},
e4:function e4(a,b){this.a=a
this.b=b},
fV:function fV(){},
fX:function fX(a){this.b=a},
fW:function fW(a){this.a=a},
la:function la(){},
lb:function lb(a,b){this.a=a
this.b=b},
l9:function l9(a,b,c){this.c=a
this.a=b
this.b=c},
bM(a){var s=A.h6(a,null)
if(s!=null)return s
throw A.k(A.fN(a,null))},
lK(a){var s=A.mD(a)
if(s!=null)return s
throw A.k(A.fN("Invalid double",a))},
qs(a,b){a=A.ab(a,new Error())
if(a==null)a=A.bc(a)
a.stack=b.t(0)
throw a},
aM(a,b,c,d){var s,r=c?J.nN(a,d):J.qC(a,d)
if(a!==0&&b!=null)for(s=0;s<r.length;++s)r[s]=b
return r},
bg(a,b,c){var s,r=A.d([],c.i("G<0>"))
for(s=J.C(a);s.l();)B.b.n(r,c.a(s.gp()))
if(b)return r
r.$flags=1
return r},
p(a,b){var s,r
if(Array.isArray(a))return A.d(a.slice(0),b.i("G<0>"))
s=A.d([],b.i("G<0>"))
for(r=J.C(a);r.l();)B.b.n(s,r.gp())
return s},
nS(a,b){var s=A.bg(a,!1,b)
s.$flags=3
return s},
rW(a){var s
A.d7(0,"start")
s=A.p(a,t.S)
return A.qS(s)},
f(a,b,c){return new A.bU(a,A.mu(a,!1,b,c,!1,""))},
om(a,b,c){var s=J.C(b)
if(!s.l())return a
if(c.length===0){do a+=A.j(s.gp())
while(s.l())}else{a+=A.j(s.gp())
while(s.l())a=a+c+A.j(s.gp())}return a},
rQ(){return A.bL(new Error())},
cL(a){if(a<-864e13||a>864e13)A.bd(A.an(a,-864e13,864e13,"millisecondsSinceEpoch",null))
A.by(!1,"isUtc",t.y)
return new A.al(a,0,!1)},
aj(a,b,c){var s=A.nX(a,b,c,0,0,0,0,0,!1)
return new A.al(s==null?new A.dV(a,b,c,0,0,0,0,0).$0():s,0,!1)},
qp(a,b,c){var s=A.nX(a,b,c,0,0,0,0,0,!0)
return new A.al(s==null?new A.dV(a,b,c,0,0,0,0,0).$0():s,0,!0)},
qr(a,b,c){var s="microsecond"
if(b<0||b>999)throw A.k(A.an(b,0,999,s,null))
if(a<-864e13||a>864e13)throw A.k(A.an(a,-864e13,864e13,"millisecondsSinceEpoch",null))
if(a===864e13&&b!==0)throw A.k(A.mi(b,s,"Time including microseconds is outside valid range"))
A.by(c,"isUtc",t.y)
return a},
qq(a){var s=Math.abs(a),r=a<0?"-":""
if(s>=1000)return""+a
if(s>=100)return r+"0"+s
if(s>=10)return r+"00"+s
return r+"000"+s},
nJ(a){if(a>=100)return""+a
if(a>=10)return"0"+a
return"00"+a},
dW(a){if(a>=10)return""+a
return"0"+a},
fJ(a,b,c){return new A.aK(b+1000*c+36e8*a)},
dX(a){if(typeof a=="number"||A.lt(a)||a==null)return J.q(a)
if(typeof a=="string")return JSON.stringify(a)
return A.nW(a)},
qt(a,b){A.by(a,"error",t.K)
A.by(b,"stackTrace",t.l)
A.qs(a,b)},
dN(a){return new A.dM(a)},
bP(a,b){return new A.bf(!1,null,b,a)},
mi(a,b,c){return new A.bf(!0,a,b,c)},
en(a,b){return new A.d6(null,null,!0,a,b,"Value not in range")},
an(a,b,c,d,e){return new A.d6(b,c,!0,a,d,"Invalid value")},
rr(a,b,c,d){if(a<b||a>c)throw A.k(A.an(a,b,c,d,null))
return a},
jE(a,b,c){if(0>a||a>c)throw A.k(A.an(a,0,c,"start",null))
if(b!=null){if(a>b||b>c)throw A.k(A.an(b,a,c,"end",null))
return b}return c},
d7(a,b){if(a<0)throw A.k(A.an(a,0,null,b,null))
return a},
fS(a,b,c,d,e){return new A.dY(b,!0,a,e,"Index out of range")},
b2(a){return new A.de(a)},
op(a){return new A.ex(a)},
kH(a){return new A.ct(a)},
ad(a){return new A.dT(a)},
fN(a,b){return new A.fM(a,b)},
qB(a,b,c){var s,r
if(A.na(a)){if(b==="("&&c===")")return"(...)"
return b+"..."+c}s=A.d([],t.s)
B.b.n($.b_,a)
try{A.tV(a,s)}finally{if(0>=$.b_.length)return A.b($.b_,-1)
$.b_.pop()}r=A.om(b,t.hf.a(s),", ")+c
return r.charCodeAt(0)==0?r:r},
mt(a,b,c){var s,r
if(A.na(a))return b+"..."+c
s=new A.c2(b)
B.b.n($.b_,a)
try{r=s
r.a=A.om(r.a,a,", ")}finally{if(0>=$.b_.length)return A.b($.b_,-1)
$.b_.pop()}s.a+=c
r=s.a
return r.charCodeAt(0)==0?r:r},
tV(a,b){var s,r,q,p,o,n,m,l=a.gv(a),k=0,j=0
for(;;){if(!(k<80||j<3))break
if(!l.l())return
s=A.j(l.gp())
B.b.n(b,s)
k+=s.length+2;++j}if(!l.l()){if(j<=5)return
if(0>=b.length)return A.b(b,-1)
r=b.pop()
if(0>=b.length)return A.b(b,-1)
q=b.pop()}else{p=l.gp();++j
if(!l.l()){if(j<=4){B.b.n(b,A.j(p))
return}r=A.j(p)
if(0>=b.length)return A.b(b,-1)
q=b.pop()
k+=r.length+2}else{o=l.gp();++j
for(;l.l();p=o,o=n){n=l.gp();++j
if(j>100){for(;;){if(!(k>75&&j>3))break
if(0>=b.length)return A.b(b,-1)
k-=b.pop().length+2;--j}B.b.n(b,"...")
return}}q=A.j(p)
r=A.j(o)
k+=r.length+q.length+4}}if(j>b.length+2){k+=5
m="..."}else m=null
for(;;){if(!(k>80&&b.length>3))break
if(0>=b.length)return A.b(b,-1)
k-=b.pop().length+2
if(m==null){k+=5
m="..."}}if(m!=null)B.b.n(b,m)
B.b.n(b,q)
B.b.n(b,r)},
mC(a,b,c,d){var s
if(B.j===c){s=J.aQ(a)
b=J.aQ(b)
return A.mR(A.bF(A.bF($.mf(),s),b))}if(B.j===d){s=J.aQ(a)
b=J.aQ(b)
c=J.aQ(c)
return A.mR(A.bF(A.bF(A.bF($.mf(),s),b),c))}s=J.aQ(a)
b=J.aQ(b)
c=J.aQ(c)
d=J.aQ(d)
d=A.mR(A.bF(A.bF(A.bF(A.bF($.mf(),s),b),c),d))
return d},
dV:function dV(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
al:function al(a,b,c){this.a=a
this.b=b
this.c=c},
aK:function aK(a){this.a=a},
kW:function kW(){},
X:function X(){},
dM:function dM(a){this.a=a},
br:function br(){},
bf:function bf(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
d6:function d6(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.a=c
_.b=d
_.c=e
_.d=f},
dY:function dY(a,b,c,d,e){var _=this
_.f=a
_.a=b
_.b=c
_.c=d
_.d=e},
de:function de(a){this.a=a},
ex:function ex(a){this.a=a},
ct:function ct(a){this.a=a},
dT:function dT(a){this.a=a},
ee:function ee(){},
db:function db(){},
kX:function kX(a){this.a=a},
fM:function fM(a,b){this.a=a
this.b=b},
e:function e(){},
a1:function a1(a,b,c){this.a=a
this.b=b
this.$ti=c},
am:function am(){},
l:function l(){},
eQ:function eQ(){},
bE:function bE(){this.b=this.a=0},
eq:function eq(a){var _=this
_.a=a
_.c=_.b=0
_.d=-1},
c2:function c2(a){this.a=a},
nK(a,b){return A.ll(new v.G.Promise(A.oK(new A.fQ(a))))},
h1:function h1(a){this.a=a},
fQ:function fQ(a){this.a=a},
fO:function fO(a){this.a=a},
fP:function fP(a){this.a=a},
mZ(a){var s
if(typeof a=="function")throw A.k(A.bP("Attempting to rewrap a JS function.",null))
s=function(b,c){return function(d){return b(c,d,arguments.length)}}(A.tv,a)
s[$.me()]=a
return s},
oK(a){var s
if(typeof a=="function")throw A.k(A.bP("Attempting to rewrap a JS function.",null))
s=function(b,c){return function(d,e){return b(c,d,e,arguments.length)}}(A.tw,a)
s[$.me()]=a
return s},
tv(a,b,c){t.Z.a(a)
if(A.aq(c)>=1)return a.$1(b)
return a.$0()},
tw(a,b,c,d){t.Z.a(a)
A.aq(d)
if(d>=2)return a.$2(b,c)
if(d===1)return a.$1(b)
return a.$0()},
uA(a,b,c){var s,r
if(b==null)return c.a(new a())
if(b instanceof Array)switch(b.length){case 0:return c.a(new a())
case 1:return c.a(new a(b[0]))
case 2:return c.a(new a(b[0],b[1]))
case 3:return c.a(new a(b[0],b[1],b[2]))
case 4:return c.a(new a(b[0],b[1],b[2],b[3]))}s=[null]
B.b.C(s,b)
r=a.bind.apply(a,s)
String(r)
return c.a(new r())},
pb(a,b){var s=new A.ag($.S,b.i("ag<0>")),r=new A.dg(s,b.i("dg<0>"))
a.then(A.ca(new A.lW(r,b),1),A.ca(new A.lX(r),1))
return s},
lW:function lW(a,b){this.a=a
this.b=b},
lX:function lX(a){this.a=a},
vi(a,b){var s,r,q,p,o,n,m,l,k=A.J(t.N),j=B.a.k(a).toLowerCase()
for(s=$.pN(),s=new A.ae(s,A.w(s).i("ae<1,2>")).gv(0);s.l();){r=s.d
q=r.a
if(!A.T(j,q,0))q=A.T(q,j,0)
else q=!0
if(q){k.C(0,r.b)
break}}for(s=b.length,q=t.s,p=0;p<b.length;b.length===s||(0,A.r)(b),++p){o=B.a.k(b[p])
if(o.length===0)continue
n=B.a.a6(o,A.f("\\s+",!0,!1))
m=n.length
if(m!==0){if(0>=m)return A.b(n,0)
l=B.a.k(n[0])
if(!B.b.h(A.d(["\u0639\u0631\u0636","\u0643\u064a\u0633","\u0639\u0644\u0628\u0629","\u0628\u0627\u0643\u064a\u062a","\u0643\u0631\u062a\u0648\u0646\u0629","\u0632\u062c\u0627\u062c\u0629","\u0628\u0631\u0637\u0645\u0627\u0646","\u0639\u0628\u0648\u0629","\u0642\u0637\u0639\u0629","\u0645\u0646\u062a\u062c","\u0645\u0646\u062a\u062c\u0627\u062a"],q),l))if(l.length>=3&&!k.u(0,new A.lZ(l)))k.n(0,l)}}s=A.p(k,k.$ti.c)
return s},
lZ:function lZ(a){this.a=a},
n4(a){var s=new A.lE(a.toLowerCase()),r=t.s
if(s.$1(A.d(["\u062e\u0637 \u0627\u0644\u064a\u062f","\u064a\u062f\u0648\u064a","handwritten"],r)))return B.G
if(s.$1(A.d(["\u0634\u0637\u0628","\u062a\u0644\u0627\u0639\u0628","tamper"],r)))return B.H
if(s.$1(A.d(["\u0634\u0627\u0634\u0629","screen"],r)))return B.z
if(s.$1(A.d(["\u0644\u064a\u0633 \u0628\u0648\u0646","\u0644\u064a\u0633\u062a \u0641\u0627\u062a\u0648\u0631\u0629","\u0646\u0648\u0639 \u0627\u0644\u0625\u064a\u0635\u0627\u0644 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f","not a receipt"],r)))return B.w
if(s.$1(A.d(["\u063a\u064a\u0631 \u0648\u0627\u0636\u062d","\u0645\u0637\u0645\u0648\u0633","\u063a\u064a\u0631 \u0645\u0642\u0631\u0648\u0621","\u0628\u0627\u0647\u062a","blurry","unreadable"],r)))return B.E
if(s.$1(A.d(["\u063a\u064a\u0631 \u0643\u0627\u0645\u0644","\u0645\u0642\u0637\u0648\u0639","\u0646\u0627\u0642\u0635","\u0643\u0639\u0628","incomplete"],r)))return B.F
if(s.$1(A.d(["\u062a\u0627\u0631\u064a\u062e","\u0641\u062a\u0631\u0629","date"],r)))return B.C
if(s.$1(A.d(["\u0641\u0631\u0639","branch"],r)))return B.B
if(s.$1(A.d(["\u0633\u0644\u0633\u0644\u0629","\u0645\u062a\u062c\u0631","chain","store"],r)))return B.A
if(s.$1(A.d(["\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649","\u062d\u062f \u0623\u062f\u0646\u0649","\u0623\u0642\u0644 \u0645\u0646","minimum","\u0625\u0646\u0641\u0627\u0642"],r)))return B.o
if(s.$1(A.d(["\u0645\u0646\u062a\u062c\u0627\u062a","\u0645\u0646\u062a\u062c","\u0623\u0635\u0646\u0627\u0641","products"],r)))return B.n
return B.D},
v5(a){var s,r,q
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=a[r]
if(B.a.k(q).length===0)continue
if(!B.bL.h(0,A.n4(q)))return!1}return!0},
ao:function ao(a,b){this.a=a
this.b=b},
lE:function lE(a){this.a=a},
nT(a){var s,r=A.f("[\u0623\u0625\u0622]",!0,!1)
r=A.n(a.toLowerCase(),r,"\u0627")
r=A.n(r,"\u0629","\u0647")
r=A.n(r,"\u0649","\u064a")
s=A.f("[\u0640\\u064B-\\u0652]",!0,!1)
r=A.n(r,s,"")
s=A.f("[^\\p{L}\\s]",!0,!0)
r=A.n(r,s," ")
s=A.f("\\s+",!0,!1)
return B.a.k(A.n(r,s," "))},
qJ(a){return"\u062a\u0646\u0628\u064a\u0647 \u062a\u062f\u0642\u064a\u0642 \u0623\u0633\u0639\u0627\u0631: \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0644\u064a\u0629 \u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0627\u0644\u0645\u0642\u0631\u0648\u0621\u0629 \u0628\u0639\u064a\u062f\u0629 \u062c\u062f\u0627\u064b \u0639\u0646 \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0639\u062a\u0627\u062f\u060c \u0631\u0628\u0645\u0627 \u0623\u064f\u062e\u0630 \u0627\u0644\u0633\u0639\u0631 \u0645\u0646 \u0633\u0637\u0631 \u0645\u062c\u0627\u0648\u0631. \u0623\u0639\u062f \u0642\u0631\u0627\u0621\u0629 \u0643\u0644 \u0635\u0646\u0641 \u0645\u0646\u0647\u0627 \u0628\u062f\u0642\u0629: \u062e\u0630 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0646 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641 \u0646\u0641\u0633\u0647 \u0641\u0642\u0637 (\u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u0641\u0642\u064a \u0644\u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641\u060c \u0623\u0648 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0628\u0648\u0646 \u0628\u064a\u0637\u0628\u0639 \u0627\u0644\u0627\u0633\u0645 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 \u0641\u0648\u0642 \u0627\u0644\u0623\u0631\u0642\u0627\u0645\u060c \u0632\u064a \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a)\u060c \u0648\u062a\u0623\u0643\u062f \u0623\u0646 \u0627\u0644\u0643\u0645\u064a\u0629 \xd7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631. \u0644\u0627 \u062a\u063a\u064a\u0651\u0631 \u0627\u0644\u0633\u0639\u0631 \u0625\u0644\u0627 \u0644\u0648 \u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u0639\u0644\u0627\u064b \u0645\u062e\u062a\u0644\u0641\u0627\u064b\u060c \u0648\u0644\u0627 \u062a\u062e\u062a\u0631\u0639 \u0623\u0631\u0642\u0627\u0645\u0627\u064b:\n"+J.aa(a,new A.h4(),t.N).D(0,"\n")},
qI(a,b,c){return(J.bA(c.f,new A.h3())||c.c>0)&&J.W(a)<J.W(b)},
aV:function aV(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
h4:function h4(){},
h3:function h3(){},
eh(a){return J.bA(a,new A.hd())},
nZ(a){var s,r,q,p,o,n=A.d([],t.gE)
for(s=J.C(a),r=t.N;s.l();){q=s.gp()
p=B.a.k(q.gb5())
o=q.gaw()
o=o==null?null:B.a.k(o)
n.push(A.a2(["barcode",p,"name",o==null?"":o],r,r))}return n},
qX(a){var s,r,q,p,o,n=new A.he(),m=t.N,l=A.K(m,t.gI)
t.fF.a(a)
s=a==null?B.b7:a
m=A.U(s,m,t.z)
m=new A.ae(m,A.w(m).i("ae<1,2>")).gv(0)
s=t.f
while(m.l()){r=m.d
q=r.a
p=s.a(r.b)
o=p.j(0,"productSetVersion")
o=o==null?null:J.q(o)
if(o==null)o=""
l.m(0,q+"|"+o,new A.bX(n.$1(p.j(0,"selectedBarcodes")),n.$1(p.j(0,"selectedProductNames"))))}return l},
bY(a,b){var s=0,r=A.au(t.L),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d
var $async$bY=A.av(function(c,a0){if(c===1){o.push(a0)
s=p}for(;;)switch(s){case 0:if(!A.eh(a)){q=a
s=1
break}n=A.nZ(b)
k=t.N
j=A.J(k)
for(i=J.C(a);i.l();){h=i.gp().dy
if(h!=null)j.n(0,h.z)}if(j.h(0,""))throw A.k(B.y)
g=A.K(k,t.gI)
k=A.bv(j,j.r,j.$ti.c),j=k.$ti.c
case 3:if(!k.l()){s=4
break}i=k.d
m=i==null?j.a(i):i
f=A.qV(m,a,n)
l=$.hb.j(0,f)
s=l==null?5:6
break
case 5:p=8
s=11
return A.Y($.o_.$2(m,n),$async$bY)
case 11:l=a0
p=2
s=10
break
case 8:p=7
d=o.pop()
throw A.k(B.y)
s=10
break
case 7:s=2
break
case 10:i=l
if($.hb.a>20)$.hb.aF(0)
$.hb.m(0,f,i)
case 6:g.C(0,l)
s=3
break
case 4:q=A.qW(a,g)
s=1
break
case 1:return A.as(q,r)
case 2:return A.ar(o.at(-1),r)}})
return A.at($async$bY,r)},
qV(a,b,c){var s,r,q,p=A.J(t.N)
for(s=J.C(b);s.l();){r=s.gp().dy
if(r!=null&&r.z===a)p.n(0,r.a)}s=A.x(c)
q=new A.D(c,s.i("a(1)").a(new A.hc()),s.i("D<1,a>")).D(0,"\x02")
return a+"\x03"+p.D(0,",")+"\x03"+q},
qW(b0,b1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8=null,a9=A.d([],t.n)
for(s=J.C(b0),r=t.bk;s.l();){q=s.gp()
p=q.dy
if(p==null)a9.push(q)
else{o=q.a
n=o+"|"+p.a
m=b1.j(0,n)
m=m==null?a8:m.a
if(m==null)m=B.i
n=b1.j(0,n)
n=n==null?a8:n.b
if(n==null)n=B.i
r.a(m)
r.a(B.i)
r.a(n)
l=q.b
k=q.c
j=q.d
i=q.e
h=q.f
g=q.r
f=q.w
e=q.x
d=q.y
c=q.at
b=q.ax
a=q.ay
a0=q.ch
a1=q.CW
a2=q.cx
a3=q.cy
a4=q.db
a5=q.dx
a6=q.fr
a7=q.fx
q=q.fy
a9.push(new A.M(o,l,k,j,i,h,g,f,e,d,B.i,m,n,c,b,a,a0,a1,a2,a3,a4,a5,p,a6,a7,q))}}return a9},
bX:function bX(a,b){this.a=a
this.b=b},
d3:function d3(){},
hd:function hd(){},
he:function he(){},
hf:function hf(){},
hc:function hc(){},
ei(a){var s,r,q,p,o,n,m,l,k=A.J(t.N)
for(s=J.C(a);s.l();){r=s.gp()
for(q=r.y,p=q.length,o=0;o<q.length;q.length===p||(0,A.r)(q),++o){n=B.a.k(q[o])
if(n.length!==0)k.n(0,n)}q=B.a.k(r.c)
if(q.length!==0)k.n(0,q)
q=B.a.k(r.b)
if(q.length!==0)k.n(0,q)
q=r.dy
m=q!=null?q.r:r.as
for(r=m.length,o=0;o<m.length;m.length===r||(0,A.r)(m),++o){l=B.a.k(m[o]).split(" ")
if(l.length!==0&&B.b.gF(l).length>=3)k.n(0,B.b.gF(l))}}return k},
rk(a7,a8,a9,b0,b1,b2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=J.Z(b1)
if(a6.gI(b1))return null
s=b2!=null
r=s&&b2.ch.length!==0?b2.ch:a9
q=s&&b2.cx.length!==0?b2.cx:b0
p=s&&b2.cy.length!==0?b2.cy:a8
o=s&&J.a9(b2.f)?b2.f:a7
n=B.a.k(r)
if(n.length!==0){m=A.ms(a6.Y(b1,new A.jg(n.toLowerCase())),t.p)
if(m!=null)return m}if(B.a.k(q).length!==0){m=A.ms(a6.Y(b1,new A.jh(A.z(q))),t.p)
if(m!=null)return m}if(B.a.k(p).length!==0){m=A.ms(a6.Y(b1,new A.ji(A.z(p))),t.p)
if(m!=null)return m}n=J.Z(o)
if(n.gS(o)){l=A.K(t.p,t.S)
k=A.ei(b1)
for(j=a6.gv(b1),i=t.N;j.l();){h=j.gp()
g=h.e
f=!0
if(g!=="by_spend")if(g!=="combo_spend")f=g!=="by_quantity"&&h.f>0
if(f){if(g!=="combo_spend")g=h.x==="AND"&&h.y.length>1
else g=!0
if(g&&h.y.length!==0){e=A.J(i)
for(g=n.gv(o),f=h.y;g.l();){d=A.z(g.gp().a)
for(c=f.length,b=0;b<f.length;f.length===c||(0,A.r)(f),++b){a=f[b]
a0=A.z(a)
if(A.T(d,a0,0))e.n(0,a)}}if(!B.b.am(f,new A.jj(e)))continue}for(g=n.gv(o),f=h.c,a1=0,a2=0;g.l();){c=g.gp()
if(A.ay(c,f,h,k,b1,!0)){a1+=c.ga7();++a2}}if(a2>0){g=h.f
g=g>0&&a1>=g}else g=!1
if(g)l.m(0,h,B.c.A(h.f)*100+a2)}else{for(g=n.gv(o),f=h.c,a3=0,a2=0;g.l();){c=g.gp()
if(A.ay(c,f,h,k,b1,!0)){a3+=A.cr(c);++a2}}if(a2>0&&a3>=h.d)l.m(0,h,h.d*100+a2)}}if(l.a!==0){a6=l.$ti.i("ae<1,2>")
a4=A.p(new A.ae(l,a6),a6.i("e.E"))
B.b.a5(a4,new A.jk())
return B.b.gF(a4).a}}if(s&&b2.c>0){a6=a6.Y(b1,new A.jl(b2))
a5=A.p(a6,a6.$ti.i("e.E"))
B.b.a5(a5,new A.jm())
if(a5.length!==0)return B.b.gF(a5)}return null},
rm(a,b,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=A.rk(B.l,"","","",b,a0)
if(c==null)return null
s=a0==null
r=!s
q=r&&J.a9(a0.f)?a0.f:B.l
p=A.ei(b)
o=J.Z(q)
n=0
if(o.gS(q))for(r=o.gv(q),o=c.c,m=0;r.l();){l=r.gp()
if(A.ay(l,o,c,p,b,!0)){n+=A.cr(l)
m+=l.ga7()}}else m=r&&a0.c>0&&c.gL()?a0.c:0
d.a=1
if(c.gL()){k=c.gT()>0?c.gT():c.f
if(k>0&&m>=k)if(a){j=c.f
j=j>0?j:k
i=j>0?B.c.aD(m,j):1
d.a=i
if(i<1)d.a=1}else d.a=1}else{r=c.d
if(r>0&&n>=r)if(a){i=B.d.aD(n,r)
d.a=i
if(i<1)d.a=1}}if(c.gX()>0)h=c.gX()
else{r=c.ay
if(r>0)h=r
else{s=s?null:a0.db
if(s==null)s=0
h=s}}g=h*d.a
s=c.cy
r=A.x(s)
o=r.i("D<1,a0>")
A.p(new A.D(s,r.i("a0(1)").a(new A.jf(d)),o),o.i("u.E"))
s=d.a
if(s>1)if(c.at==="voucher"||h>0){f=g===B.c.aM(g)?B.c.A(g):g
s=d.a
e=""+s+" \xd7 "+c.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f)+" \u062c\u0646\u064a\u0647)"}else e=""+s+" \xd7 "+c.ax
else e=c.ax
return new A.N(c,s,n>0?n:c.d,g,e,B.i,0)},
r6(b5,b6,b7,b8,b9,c0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=J.cf(b7,new A.hX()),b4=A.p(b3,b3.$ti.i("e.E"))
B.b.a5(b4,new A.hY())
b3=t.S
s=A.J(b3)
r=A.d([],t.s)
q=t.i
p=A.K(b3,q)
for(b3=J.Z(b8),o=0;o<b3.gq(b8);++o){n=c0.j(0,o)
if(n==null)n=0
if(n<=0)continue
m=b3.j(b8,o)
if(!B.b.u(b4,new A.hZ(m,b6,b9)))continue
l=A.cr(m)
k=m.gbH()
p.m(0,o,l>0?k*(n/l):k)
s.n(0,o)
B.b.n(r,m.a)}j=A.d([],t.q)
i=p.$ti
h=new A.ai(p,i.i("ai<2>")).U(0,0,new A.i_(),q)
for(q=b4.length,g=!b5,i=i.i("bp<1,2>"),f=t.h,e=0;e<b4.length;b4.length===q||(0,A.r)(b4),++e){d=b4[e]
c={}
b=d.f
if(!(b>0)){a=d.e
if(a!=="by_spend")a=a==="combo_spend"
else a=!0
b=a?B.c.ae(b-d.w,0,1/0):0}if(b<=0)continue
a0=A.d([],f)
for(a=new A.bp(p,p.r,p.e,i),a1=d.c,a2=0;a.l();){a3=a.d
a4=a3.b
if(a4<=0)continue
a5=a3.a
m=b3.j(b8,a5)
if(!(A.el(m,d,null)&&A.ay(m,a1,d,b6,b9,!1)))continue
a2+=a4
B.b.n(a0,a5)}a6=b5?B.c.aD(a2,b):0
c.a=a6
if(g&&a2+d.w>=b)a=c.a=1
else{a=!1
if(b5)if(a6<1){a=d.w
a=a>0&&a2+a>=b}if(a){c.a=1
a=1}else a=a6}if(a<1)continue
a7=b*a
for(a=a0.length,a8=0;a8<a0.length;a0.length===a||(0,A.r)(a0),++a8){a9=a0[a8]
if(a7<=0)break
b0=p.j(0,a9)
if(b0==null)b0=0
if(b0<=0)continue
b1=Math.min(b0,a7)
p.m(0,a9,b0-b1)
a7-=b1}if(d.gX()>0)b2=d.gX()
else{a=d.ay
b2=a>0?a:0}a=d.cy
a1=A.x(a)
a4=a1.i("D<1,a0>")
A.p(new A.D(a,a1.i("a0(1)").a(new A.i0(c)),a4),a4.i("u.E"))
a=c.a
B.b.n(j,new A.N(d,a,a,b2*a,A.o4(d,a,b2),r,h))
if(g)break}return new A.dr(s,j)},
em(a,b,c,d,e,f,g){var s,r,q,p,o,n,m,l={},k=new A.je(f,c,a,b,g)
l.a=null
if(d==null)l.a=0
else{if(A.dJ(g)!=="consuming"&&A.mM(e))s=d>1?d:0
else s=a&&d>0?d:0
l.a=s}r=new A.ja(l)
l.b=r.$1(k.$1(e))
r=new A.jd(l,r)
if(A.dJ(g)!=="consuming"){q=f!=null&&J.a9(f.f)?f.f:c
p=A.rp(q,e)
if(p.gS(p)){o=J.cf(e,new A.jb(p))
o=A.p(o,o.$ti.i("e.E"))
r.$1(k.$1(o))}n=A.rj(q,e)
if(n.gS(n)){m=A.ro(q,e,n)
if(m.a!==0){r.$1(k.$2$generalAcceptedLines(e,n))
o=J.cf(e,new A.jc(m))
o=A.p(o,o.$ti.i("e.E"))
r.$1(k.$1(o))}}}return l.b},
rp(a,b){var s,r,q=new A.jB(),p=J.a5(b),o=p.Y(b,new A.jz(q)),n=A.p(o,o.$ti.i("e.E"))
if(n.length===0)return B.q
s=A.J(t.N)
for(p=p.gv(b),o=J.a5(a);p.l();){r=p.gp()
if(!q.$1(r)||B.b.h(n,r))continue
if(o.u(a,new A.jA(r,b,n)))s.n(0,r.a)}return s},
r2(a){var s
t.p.a(a)
s=!1
if(!a.gaa())if(a.gL()||a.e==="by_spend")if(A.bZ(a))s=!(a.fx==null&&a.fr===!1&&a.gaf())
return s},
o8(a){var s
t.p.a(a)
if(!a.gaa())s=(a.gL()||a.e==="by_spend")&&a.gaf()&&!A.bZ(a)
else s=!1
return s},
o7(a){var s=a.d?1:0
return""+s+"|"+B.a.k(a.e)+"|"+A.z(a.a)},
rj(a,b){var s,r,q=J.a5(b),p=q.Y(b,A.vb()),o=A.p(p,p.$ti.i("e.E"))
if(o.length===0||!q.u(b,A.vd()))return B.q
s=A.J(t.N)
for(q=J.C(a);q.l();){p=q.gp()
if(!p.d)continue
r="1|"+B.a.k(p.e)+"|"+A.z(p.a)
if(s.h(0,r))continue
if(B.b.u(o,new A.j6(p,b)))s.n(0,r)}return s},
ro(a,b,c){var s,r,q,p,o,n,m,l,k=A.J(t.N)
for(s=J.C(b),r=J.a5(a);s.l();){q=s.gp()
p=q.e
o=p!=="combo_spend"
if(o)n=q.x==="AND"&&q.y.length>1
else n=!0
m=!1
if(!n){n=p==="by_spend"
l=!0
if(!n)if(o)p=p!=="by_quantity"&&q.f>0
else p=l
else p=l
if(p||n)p=(q.gav()>0||q.gba()>0)&&!A.bZ(q)
else p=m}else p=m
if(!p)continue
if(r.u(a,new A.js(c,q,b)))k.n(0,q.a)}return k},
mN(a){return J.pS(a,0,new A.jn(),t.i)},
mK(a){var s,r,q,p,o,n,m
for(s=a.a,r=s.cy,q=r.length,p=0,o=0;o<q;++o){n=r[o].d
if(n>p)p=n}for(r=s.dx,q=r.length,o=0;o<q;++o){m=r[o]
if(m.gbG()>p)p=m.gbG()}if(p>0)return p
r=s.ay
if(r>0)return r
return s.gX()>0?s.gX():0},
el(a,b,c){var s,r,q,p,o,n,m=B.a.k(a.e)
if(m.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.u(s,new A.j1(m)))return!0
if(B.b.u(s,new A.j2(m)))return!0}r=A.z(a.a)
if(r.length===0)return!1
if(B.b.u(b.as,new A.j3(r)))return!0
if(A.mL(a,b,c))return!0
if(b.fx==null&&b.fr===!1&&b.gaf())return!1
s=A.p(b.y,t.N)
q=B.a.k(b.c)
if(q.length!==0&&B.a.a6(q,A.f("\\s+",!0,!1)).length<=3)s.push(q)
for(q=s.length,p=0;p<s.length;s.length===q||(0,A.r)(s),++p){o=A.z(s[p])
if(o.length>=3)n=A.T(r,o,0)
else n=!1
if(n)return!0}return!1},
ri(a){t.p.a(a)
return a.e!=="by_quantity"&&a.f>0},
rq(a,b,c){var s,r,q=J.a5(a),p=q.U(a,0,new A.jC(),t.i),o=J.cf(b,A.pc()),n=A.p(o,o.$ti.i("e.E"))
o=c==="consuming"
if(o&&n.length===0)return new A.cz(0,p)
for(q=q.gv(a),s=0;q.l();){r=q.gp()
if(o?B.b.u(n,new A.jD(r)):r.d)s+=r.gbH()}return new A.cz(s,p)},
rc(a,b){var s,r,q=J.cf(b,new A.iM()),p=A.p(q,q.$ti.i("e.E"))
if(p.length===0)return a
q=A.d([],t.c)
for(s=J.C(a);s.l();){r=s.gp()
if(r.d&&!B.b.u(p,new A.iN(r)))q.push(r.al(!1))
else q.push(r)}return q},
o4(a,b,c){var s,r
if(b<=1)return a.ax
if(a.at==="voucher"||c>0){s=c*b
r=s===B.c.aM(s)?B.c.A(s):s
return""+b+" \xd7 "+a.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(r)+" \u062c\u0646\u064a\u0647)"}return""+b+" \xd7 "+a.ax},
ra(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g=J.Z(a)
if(g.gI(a))return a
s=c>0?c:0
if(s<=0)return a
if(g.U(a,0,new A.iJ(),t.S)<=s)return a
r=A.bg(a,!0,t.E)
B.b.a5(r,new A.iK())
q=A.d([],t.q)
for(g=r.length,p=s,o=0;o<r.length;r.length===g||(0,A.r)(r),++o){n=r[o]
if(p<=0)break
m=n.b
m=m>0?m:1
if(m<=p){B.b.n(q,n)
p-=m
continue}l=n.a
if(l.gX()>0)k=l.gX()
else{j=l.ay
k=j>0?j:0}j=l.cy
i=A.x(j)
h=i.i("D<1,a0>")
A.p(new A.D(j,i.i("a0(1)").a(new A.iL(p)),h),h.i("u.E"))
B.b.n(q,new A.N(l,p,n.c,k*p,A.o4(l,p,k),n.r,n.w))
p-=p}return q},
r5(a,b,c,d,e,f,g){var s,r=new A.hN(d,f,c,e,a,b,g),q=A.o0()
if(q==null||J.bB(e))return r.$0()
s=f!=null&&J.a9(f.f)?f.f:c
if(J.bB(s))return r.$0()
return q.dw(A.rl(a,b,s,d,f,g),e,r)},
rl(a,b,c,d,e,f){var s,r,q,p,o,n,m=null,l=a?"M1":"M0"
l=l+(b?"C1":"C0")+"|"+f
if(d!=null){s=A.p(d,A.w(d).c)
B.b.ap(s)
l=l+"|G"+B.e.W(s,m)}l=e==null?l+"|R-":l+"|R"+A.j(e.c)+"|"+B.e.W(e.ch,m)+B.e.W(e.CW,m)
for(s=J.C(c);s.l();l=r){r=s.gp()
q=B.e.W(r.a,m)
p=r.b
o=r.c
n=r.d?1:0
r=l+"|P"+q+","+A.j(p)+","+o+","+n+","+B.e.W(r.e,m)+","+A.j(r.f)+","+A.j(r.r)+","+A.j(r.w)}return l.charCodeAt(0)==0?l:l},
r4(g7,g8,g9,h0,h1,h2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6=J.Z(h0)
if(g6.gI(h0))return A.d([],t.q)
s=h1!=null
r=s&&J.a9(h1.f)?h1.f:g9
q=t.N
p=A.J(q)
if(s){o=h1.CW
if(o.length!==0)p.C(0,o)
o=B.a.k(h1.ch)
if(o.length!==0)p.n(0,o)}o=J.Z(r)
if(o.gI(r)){n=A.rm(g7,h0,h1)
g6=t.q
return n!=null?A.d([n],g6):A.d([],g6)}m=A.K(q,t.L)
l=t.S
k=A.K(q,l)
for(j=g6.gv(h0);j.l();){i=A.iE(j.gp())
if(i!=null){h=k.j(0,i)
k.m(0,i,(h==null?0:h)+1)}}for(g6=g6.gv(h0);g6.l();){j=g6.gp()
g=A.o2(j)
f=A.iE(j)
h=f==null
if(!h){e=k.j(0,f)
d=(e==null?0:e)>1}else d=!1
if(d)c=f
else if(A.T(g,"_family",0))c=g
else{h=h?g:f
c=h}J.dL(m.az(c,new A.hO()),j)}b=A.d([],t.q)
a=A.J(q)
a0=A.ei(h0)
a1=A.K(l,l)
for(a2=0;a2<o.gq(r);++a2)a1.m(0,a2,A.cr(o.j(r,a2)))
for(g6=new A.aL(m,m.r,m.e,m.$ti.i("aL<2>")),j=t.h,h=t.s,e=t.p;g6.l();){a3=g6.d
a4=J.a5(a3)
a5=a4.u(a3,new A.hP())
if(a5&&A.dJ(h2)==="consuming"){a6=A.r6(g7,a0,a3,r,h0,a1)
B.b.C(b,a6.b)
for(a3=a6.a,a4=A.w(a3),a7=new A.aY(a3,a3.r,a4.i("aY<1>")),a7.c=a3.e,a4=a4.c;a7.l();){a3=a7.d
a1.m(0,a3==null?a4.a(a3):a3,0)}continue}if(a5){a8=A.bg(a3,!0,e)
B.b.a5(a8,new A.hQ())
a9=a4.Y(a3,new A.hR()).gq(0)>1
if(a9){b0=A.bg(a3,!0,e)
B.b.a5(b0,new A.hS())}else{b0=A.bg(a3,!0,e)
B.b.a5(b0,A.vc())}b1=A.J(l)
for(a3=b0.length,a4=!a9,b2=null,b3=null,b4=0;b4<b0.length;b0.length===a3||(0,A.r)(b0),++b4){b5=b0[b4]
a7=b3==null
b6=!a7
if(b6&&b5.f>=b3)continue
b7=b5.e
b8=b7!=="combo_spend"
if(b8)b9=b5.x==="AND"&&b5.y.length>1
else b9=!0
if(b9&&b5.y.length!==0){c0=A.J(q)
for(b9=b5.y,c1=b5.Q,c2=b5.as,c3=b5.dy,c4=c3!=null,a2=0;a2<o.gq(r);++a2){c5=o.j(r,a2)
c6=a1.j(0,a2)
if((c6==null?0:c6)>0){c7=A.z(c5.a)
for(c8=b9.length,c9=c5.e,d0=c9.length!==0,d1=0;d1<b9.length;b9.length===c8||(0,A.r)(b9),++d1){d2=b9[d1]
d3=A.z(d2)
d4=d0&&B.b.h(c1,B.a.k(c9))
if(A.T(c7,d3,0)||d4)if(A.T(c7,d3,0)||A.bD(c7,b9).h(0,d3))c0.n(0,d2)
else if(d4){if(c4){d5=B.b.h(c3.x,d2)
if(d5)c0.n(0,d2)}else{d6=c2.length
d7=0
for(;;){if(!(d7<c2.length)){d5=!1
break}d8=A.z(c2[d7])
if(A.T(d8,d3,0)){c0.n(0,d2)
d5=!0
break}c2.length===d6||(0,A.r)(c2);++d7}}if(!d5)if(!A.T(c7,"\u0633\u064a\u062c",0))d6=A.T(c7,"\u0643\u0644\u0648\u0633",0)||d3.length<=4
else d6=!0
else d6=!1
if(d6)c0.n(0,d2)}}}}if(!B.b.am(b9,new A.hT(c0)))continue}d9=A.d([],j)
for(b9=b5.c,e0=0,e1=0,a2=0;a2<o.gq(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.ay(c5,b9,b5,a0,h0,!0)){e3=A.cr(c5)
e4=c5.ga7()
e0+=e3>0?e4*(e2/e3):e4
e1+=e2
B.b.n(d9,a2)}}b9=!1
if(g8)if(s){b9=h1.c
b9=b9>0&&e0>b9}if(b9)e0=h1.c
if(b2!=null&&e0>b2)e0=b2
b9=b5.a
c1=B.b.gF(a8).a!==b9
e5=!1
if(c1)if(a4){c2=!0
if(b7!=="by_spend")if(b8)c2=b7!=="by_quantity"&&b5.f>0
if(c2){c2=b5.r
c2=c2!=null&&c2>b5.f}else c2=!1
if(c2){c2=b5.r
c2=c2!=null&&c2>b5.f}else c2=e5
e5=c2}else e5=!0
c2=!0
if(b7!=="by_spend")if(b8)b7=b7!=="by_quantity"&&b5.f>0
else b7=c2
else b7=c2
e6=b7?B.c.ae(b5.f-b5.w,0,1/0):0
e7=e6>0&&e0>=e6
e8=!0
if(c1)if(a7){b7=b5.r
b7=b7==null||b7<=0||b7<=b5.f||e0<=b7+b5.w
e8=b7}if(e7&&e8){e9={}
e9.a=1
b7=1
if(!a7||e5)a7=b7
else if(g7){f0=b5.f
f0=f0>0?f0:e6
a7=b5.w
a7=a7>0?a7:0
f1=f0>0?B.c.aD(e0+a7,f0):1
e9.a=f1
if(f1<1){e9.a=1
a7=b7}else a7=f1}else a7=b7
f2=b5.f
f3=f2>0?f2:e6
b2=B.c.ae(e0-(e5&&a4?e0:f3*a7),0,1/0)
b1.C(0,d9)
if(b5.gX()>0)f4=b5.gX()
else{b7=b5.ay
f4=b7>0?b7:0}f5=f4*a7
a7=b5.cy
b7=A.x(a7)
b8=b7.i("D<1,a0>")
A.p(new A.D(a7,b7.i("a0(1)").a(new A.hU(e9)),b8),b8.i("u.E"))
a7=e9.a
if(a7>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aM(f5)?B.c.A(f5):f5
f7=""+e9.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a7+" \xd7 "+b5.ax
else f7=b5.ax
a.n(0,b9)
f8=A.d([],h)
for(a7=d9.length,d1=0;d1<d9.length;d9.length===a7||(0,A.r)(d9),++d1)B.b.n(f8,o.j(r,d9[d1]).a)
B.b.n(b,new A.N(b5,e9.a,e1,f5,f7,f8,e0))
if(a9){if(b6)break
b3=f2}if(b2<=0)break}}for(a3=b1.$ti,a4=new A.aY(b1,b1.r,a3.i("aY<1>")),a4.c=b1.e,a3=a3.c;a4.l();){a7=a4.d
a1.m(0,a7==null?a3.a(a7):a7,0)}}else{b0=A.bg(a3,!0,e)
B.b.a5(b0,new A.hV())
for(a3=b0.length,b4=0;b4<b0.length;b0.length===a3||(0,A.r)(b0),++b4){b5=b0[b4]
d9=A.d([],j)
for(a4=b5.c,f9=0,a2=0;a2<o.gq(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.ay(c5,a4,b5,a0,h0,!0)){f9+=e2
B.b.n(d9,a2)}}a4=b5.d
if(a4>0&&f9>=a4){g0={}
g0.a=1
a7=1
if(g7){f1=g0.a=B.d.aD(f9,a4)
if(f1<1)g0.a=1
else a7=f1}g1=a7*a4
for(a4=d9.length,g2=g1,d1=0;d1<d9.length;d9.length===a4||(0,A.r)(d9),++d1){g3=d9[d1]
if(g2<=0)break
g4=a1.j(0,g3)
if(g4==null)g4=0
g5=Math.min(g4,g2)
a1.m(0,g3,g4-g5)
g2-=g5}if(b5.gX()>0)f4=b5.gX()
else{a4=b5.ay
f4=a4>0?a4:0}f5=f4*g0.a
a4=b5.cy
a7=A.x(a4)
b7=a7.i("D<1,a0>")
A.p(new A.D(a4,a7.i("a0(1)").a(new A.hW(g0)),b7),b7.i("u.E"))
a4=g0.a
if(a4>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aM(f5)?B.c.A(f5):f5
f7=""+g0.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a4+" \xd7 "+b5.ax
else f7=b5.ax
a.n(0,b5.a)
f8=A.d([],h)
for(a4=d9.length,d1=0;d1<d9.length;d9.length===a4||(0,A.r)(d9),++d1)B.b.n(f8,o.j(r,d9[d1]).a)
B.b.n(b,new A.N(b5,g0.a,g1,f5,f7,f8,0))}}}}return b},
rf(a9,b0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=" \u062c.\u0645) \u0623\u0642\u0644 \u0645\u0646 \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0639\u0631\u0636 (",a7="\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0627 \u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0623\u064a \u0645\u0646 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062d\u0645\u0644\u0629 \u0627\u0644\u062d\u0627\u0644\u064a\u0629.",a8=J.Z(a9)
if(a8.gI(a9))return A.d([],t.s)
s=b0.f
r=s
if(r==null)r=B.l
if(J.a9(A.em(!0,!0,r,null,a9,b0,"exclusive")))return B.i
s=J.Z(r)
if(s.gI(r)){s=b0.c
if(s>0){a8=a8.Y(a9,new A.iX())
q=a8.$ti
p=new A.aU(a8,q.i("t(1)").a(new A.iY()),q.i("aU<1,t>")).U(0,1/0,B.X,t.i)
if(isFinite(p)&&s<p)return A.d(["\u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 ("+B.c.A(s)+a6+B.c.A(p)+" \u062c.\u0645)."],t.s)}return A.d([a7],t.s)}o=A.d([],t.s)
n=A.ei(a9)
for(a8=a8.gv(a9),q=t.N;a8.l();){m=a8.gp()
l=m.e
k=l!=="by_spend"
j=!0
if(k)if(l!=="combo_spend")j=l!=="by_quantity"&&m.f>0
if(j){j=l!=="combo_spend"
if(j)i=m.x==="AND"&&m.y.length>1
else i=!0
if(i&&m.y.length!==0){h=A.J(q)
for(i=s.gv(r),g=m.c,f=m.y,e=0;i.l();){d=i.gp()
c=A.z(d.a)
for(b=f.length,a=0;a<f.length;f.length===b||(0,A.r)(f),++a){a0=f[a]
a1=A.z(a0)
if(A.T(c,a1,0))h.n(0,a0)}if(A.ay(d,g,m,n,a9,!0))e+=d.ga7()}i=A.x(f)
g=i.i("v<1>")
a2=A.p(new A.v(f,i.i("i(1)").a(new A.iZ(h)),g),g.i("e.E"))
i=!0
if(k)if(j)l=l!=="by_quantity"&&m.f>0
else l=i
else l=i
a3=l?B.c.ae(m.f-m.w,0,1/0):0
if(a2.length!==0)B.b.n(o,m.b+": \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0639\u0631\u0636 \u0634\u0631\u0627\u0621 \u0645\u0646\u062a\u062c\u0627\u062a ("+B.b.D(f," \u0648 ")+") \u0645\u0639\u0627\u064b \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629. \u064a\u0646\u0642\u0635 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0645\u0646 ("+B.b.D(a2,"\u060c ")+").")
else if(a3>0&&e<a3){l=m.w
a4=l>0?" (\u0645\u0639 \u0633\u0645\u0627\u062d\u064a\u0629 "+B.c.A(l)+" \u062c.\u0645)":""
B.b.n(o,m.b+": \u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 ("+B.c.A(e)+a6+B.c.A(m.f)+" \u062c.\u0645"+a4+").")}}else{for(i=s.gv(r),g=m.c,e=0;i.l();){f=i.gp()
if(A.ay(f,g,m,n,a9,!0))e+=f.ga7()}i=!0
if(k)if(j)l=l!=="by_quantity"&&m.f>0
else l=i
else l=i
a3=l?B.c.ae(m.f-m.w,0,1/0):0
if(e>0&&a3>0&&e<a3){l=m.w
a4=l>0?" (\u0645\u0639 \u0633\u0645\u0627\u062d\u064a\u0629 "+B.c.A(l)+" \u062c.\u0645)":""
B.b.n(o,m.b+": \u0625\u062c\u0645\u0627\u0644\u064a \u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0627\u0644\u0645\u0624\u0647\u0644\u0629 ("+B.c.A(e)+" \u062c.\u0645) \u0623\u0642\u0644 \u0645\u0646 \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0639\u0631\u0636 ("+B.c.A(m.f)+" \u062c.\u0645"+a4+").")}}}else{for(l=s.gv(r),k=m.c,a5=0;l.l();){j=l.gp()
if(A.ay(j,k,m,n,a9,!0))a5+=A.cr(j)}if(a5>0&&a5<m.d)B.b.n(o,m.b+": \u062a\u0645 \u0631\u0635\u062f ("+a5+") \u0642\u0637\u0639\u0629 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u062d\u0635\u0648\u0644 \u0639\u0644\u0649 \u0627\u0644\u0647\u062f\u064a\u0629 \u0647\u0648 ("+m.d+") \u0642\u0637\u0639\u0629.")}}if(o.length===0)if(s.u(r,new A.j_()))B.b.n(o,"\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0644\u0643\u0646\u0647\u0627 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0641\u064a \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0627\u0644\u062d\u0627\u0644\u064a\u0629.")
else B.b.n(o,a7)
return o},
cr(a){var s,r,q,p,o,n,m,l,k,j,i=a.c
i=i>0?i:1
s=A.z(a.a)
r=B.a.k(a.e)
if(r.length!==0&&B.bM.h(0,r))return i*2
q=A.f("\\b(\u0634\u0631\u0646\u0643|\u062f\u0628\u0644|\u0645\u0632\u062f\u0648\u062c|\u0628\u0627\u0646\u062f\u0644|\u0628\u0646\u062f\u0644|\u062a\u0648\u064a\u0646|2\\s*\u0642\u0637\u0639\u0629|2\\s*\u0642\u0637\u0639|2\\s*\u0642|2x|2\\*)\\b",!0,!1)
p=q.b.test(s)
if(B.a.h(s,"\u0634\u0627\u0645\u0628\u0648")||B.a.h(s,"shampoo"))o=B.a.h(s,"\u0628\u0644\u0633\u0645")||B.a.h(s,"conditioner")
else o=!1
if(p||o)return i*2
q=A.f("(600\\s*\u0645[\u0644|\u0644\u064a]|700\\s*\u0645[\u0644|\u0644\u064a]|900\\s*\u0645[\u0644|\u0644\u064a]|1000\\s*\u0645[\u0644|\u0644\u064a]|1\\s*\u0644\u062a?\u0631|600\\s*ml|700\\s*ml|900\\s*ml|1000\\s*ml|1\\s*l|\u0666\u0660\u0660\\s*\u0645\u0644|\u0667\u0660\u0660\\s*\u0645\u0644|\u0669\u0660\u0660\\s*\u0645\u0644|\u0666\u0660\u0660\\s*\u0645|\u0667\u0660\u0660\\s*\u0645|\u0669\u0660\u0660\\s*\u0645)",!1,!1)
if(q.b.test(s))return i
n=B.a.h(s,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(s,"tresemme")
m=a.f
if(m==null)m=a.b
if(n){l=!0
if(!(m>=240)){q=a.b
if(!(q>=240))q=q>=220&&a.r>=30
else q=l
l=q}}else l=!1
if(B.a.h(s,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(s,"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(s,"\u0635\u0646\u0633\u0644\u0643")||B.a.h(s,"sunsilk")){k=!0
if(!(m>=170)){q=a.b
if(!(q>=170))q=q>=160&&a.r>=20
else q=k
k=q}}else k=!1
if(B.a.h(s,"\u0627\u0633\u0628\u0631\u0627\u064a")||B.a.h(s,"\u0627\u0643\u0633")||B.a.h(s,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")){j=!0
if(!(m>=240)){q=a.b
if(!(q>=240))q=q>=220&&a.r>=30
else q=j
j=q}}else j=!1
if(j||l||k)return i*2
return i},
o3(a){var s,r=A.w(a),q=r.i("bm<1,a>"),p=q.i("v<e.E>"),o=A.bW(new A.v(new A.bm(a,r.i("a(1)").a(new A.hK()),q),q.i("i(e.E)").a(new A.hL()),p),p.i("e.E"))
p=A.w(o)
q=p.i("v<1>")
s=A.bW(new A.v(o,p.i("i(1)").a(new A.hM()),q),q.i("e.E"))
return s.a!==0?s:o},
ej(a){var s,r,q=A.z(a),p=A.f("(?:\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0643\u0648\u0628\u0648\u0646|\u062e\u0635\u0645|\u0645\u0628\u0644\u063a|voucher|\u0643\u0627\u0634 \u0628\u0627\u0643|\u0643\u0627\u0634)\\s*\\d+",!0,!1)
q=A.n(q,p,"")
p=A.f("\\d+\\s*(?:\u062c\\.\u0645|\u062c\\s*\\.\\s*\u0645|\u062c\u0646\u064a\u0647|\u062c\u0646\u064a\u0647\u0627|\u062c|egp|le)\\b",!0,!1)
q=A.n(q,p,"")
s=$.pp().H(q)
if(s!=null){p=s.b
if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
return A.h6(p,null)}r=$.pq().H(q)
if(r!=null){p=r.b
if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
return A.h6(p,null)}return null},
mI(a,b){var s,r,q,p=a!=null
if(p)s=a.e==="by_spend"||a.f>0
else s=!1
if(s)return null
s=A.f("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)[^\\)]*\\)",!0,!1)
r=A.ej(A.n(b,s,""))
if(r!=null)return r
if(p&&a.b.length!==0){q=A.z(B.b.gF(B.a.a6(a.b,A.f("(?:->|=>|\u2192|\u0627\u062d\u0635\u0644|\u0648\u0627\u062d\u0635\u0644|\u0627\u0643\u0633\u0628|\u0648\u0627\u0643\u0633\u0628|\u0647\u062f\u064a\u0647|\u0647\u062f\u064a\u0629|\u0645\u062c\u0627\u0646\u0627|\u0645\u062c\u0627\u0646\u0627\u064b|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0643\u0648\u0628\u0648\u0646|voucher)",!0,!1))))
p=A.f("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*\\d{2,4}\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1)
return A.ej(A.n(q,p,""))}return null},
r_(a,b){var s=a==null?null:a.b,r=A.z((s==null?"":s)+" "+b),q=A.f("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*(\\d{2,4})\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1).H(r)
if(q!=null){s=q.b
if(1>=s.length)return A.b(s,1)
s=s[1]
s.toString
return A.h6(s,null)}return null},
bD(a,b){var s,r,q=A.z(a),p=t.N,o=A.J(p),n=J.Z(b),m=n.gS(b)
if(m){m=A.bW(B.x,p)
m.C(0,n.ah(b,new A.hH(),p).Y(0,new A.hI()))
s=m}else s=B.x
for(p=s.gv(s),n=t.s;p.l();){r=A.z(p.gp())
if(r.length===0)continue
if(r==="\u0627\u0643\u0633"||r==="axe"){if(B.b.u(A.d(q.split(" "),n),new A.hJ()))o.n(0,r)}else if(A.T(q,r,0))o.n(0,r)}return o},
bZ(a){var s
if(a.fx!=null)return!0
if(!A.mJ(a))return!0
s=A.z(a.b)+" "+A.z(a.c)
if(B.b.u(B.al,new A.j4(s)))return!0
return B.V.u(0,new A.j5(s))},
rh(a){if(!A.bZ(a))return!1
return Math.max(a.gav(),a.gba())>=20},
rg(a){if(a.gaa())return!1
if(!(a.gL()||a.e==="by_spend"))return!1
if(a.gav()===0)return!1
return!A.bZ(a)},
mH(a,b){var s,r,q,p,o=B.a.k(a.e)
if(o.length===0)return!1
s=b.Q
r=A.x(s)
q=r.i("D<1,a>")
q=new A.D(s,r.i("a(1)").a(new A.hC()),q).O(0,q.i("i(u.E)").a(new A.hD()))
p=A.p(q,q.$ti.i("e.E"))
if(b.gav()===0)return!1
if(B.b.h(p,o))return!1
if(B.b.u(p,new A.hE(o)))return!1
return!0},
c_(a,b){var s,r,q=B.a.k(a.e)
if(q.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.u(s,new A.j7(q)))return!0
if(B.b.u(s,new A.j8(q)))return!0}r=A.z(a.a)
return r.length!==0&&B.b.u(b.as,new A.j9(r))},
ek(a,b,c,d,e){return A.re(a,b,c,d,e)},
re(c6,c7,c8,c9,d0){var s=0,r=A.au(t.a),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5
var $async$ek=A.av(function(d1,d2){if(d1===1){o.push(d2)
s=p}for(;;)A:switch(s){case 0:c3={}
if(c6.length===0||J.bB(c7)){q=c7
s=1
break}if(!B.b.u(c8,new A.iO())){q=c7
s=1
break}m=t.S
l=t.u
k=A.K(m,l)
j=A.K(m,l)
if(d0==null){l=A.d([],t.s)
for(i=c6.length,h=0;h<c6.length;c6.length===i||(0,A.r)(c6),++h){g=c6[h]
if(B.a.k(g.b).length!==0)l.push(g.a)}d0=A.nE(l)}f=A.J(m)
e=A.J(m)
d=A.J(m)
l=t.N
c=A.K(l,l)
for(i=c6.length,h=0;b=c6.length,h<b;c6.length===i||(0,A.r)(c6),++h){g=c6[h]
b=B.a.k(g.b)
if(b.length!==0)c.az(b,new A.iP(g))}i=A.J(l)
for(h=0;h<c6.length;c6.length===b||(0,A.r)(c6),++h){a=B.a.k(c6[h].b)
if(a.length!==0)i.n(0,a)}for(b=J.Z(c7),a=t.s,a0=0;a0<b.gq(c7);++a0){a1=b.j(c7,a0)
a2=B.a.k(a1.e)
a3=i.h(0,a2)?null:a1.gbQ()
a4=a3==null
a5=!a4
if(a5)d.n(0,a0)
a6=a1.a
if(B.a.k(a6).length===0)continue
if(a5)a2=""
if(a2.length!==0){if(i.h(0,a2))continue
a7=A.fo(a6,c6,!1,!1,B.N)
a4=!1
if(a7.length===1)if(!A.nC(a2))if(A.nC(B.b.gaB(a7)))if(!A.qg(a2,B.b.gaB(a7)))a4=A.qf(a2,B.b.gaB(a7))&&B.b.u(c6,new A.iQ(a7,a1))
else a4=!0
if(a4){k.m(0,a0,a7)
f.n(0,a0)}continue}a7=A.fo(a6,c6,!0,!0,d0)
if(a7.length===0){a7=A.nB(a6,c6,d0)
if(a7.length!==0)e.n(0,a0)}a8=a7.length===0?a1.gcN():null
a5=a8==null
if(!a5){a6=a8.a
a7=A.fo(a6,c6,!0,!0,d0)
if(a7.length===0){a7=A.nB(a6,c6,d0)
if(a7.length!==0)e.n(0,a0)}a9=A.d([],a)
for(b0=a7.length,h=0;h<a7.length;a7.length===b0||(0,A.r)(a7),++h){g=a7[h]
b1=B.a.E(g,"name:")?B.a.J(g,5):null
if(b1==null)b1=c.j(0,g)
if(A.nD(a6,b1==null?"":b1))a9.push(g)}a7=a9}a4=a4?"":a3
a5=a5?null:a8.b
a4=A.mz([a4,a5==null?"":a5],l)
a5=a4.$ti
a6=new A.aY(a4,a4.r,a5.i("aY<1>"))
a6.c=a4.e
a5=a5.c
while(a6.l()){a4=a6.d
if(a4==null)a4=a5.a(a4)
if(a4.length===0)continue
a9=A.d([],a)
for(b0=a7.length,h=0;h<a7.length;a7.length===b0||(0,A.r)(a7),++h){g=a7[h]
b1=B.a.E(g,"name:")?B.a.J(g,5):null
if(b1==null)b1=c.j(0,g)
if(A.qe(a4,b1==null?"":b1))a9.push(g)}a7=a9}if(!e.h(0,a0)&&B.b.am(a7,new A.iR(a8,a1,c)))continue
a4=A.d([],a)
for(a5=a7.length,h=0;h<a7.length;a7.length===a5||(0,A.r)(a7),++h){g=a7[h]
if((B.a.E(g,"name:")?B.a.J(g,5):null)==null)a4.push(g)}a5=a4.length
if(a5!==0&&a5<=30)k.m(0,a0,a4)
a5=a7.length
if(a5!==a4.length&&a5<=30)j.m(0,a0,a7)}if(k.a===0&&j.a===0){q=c7
s=1
break}b2=new A.iU(c)
i=t.c
a=A.d([],i)
a4=A.J(l)
for(a5=k.$ti,a6=a5.i("aL<2>"),a9=new A.aL(k,k.r,k.e,a6);a9.l();)for(b0=J.C(a9.d);b0.l();)a4.n(0,A.h(b0.gp()))
a4=A.bv(a4,a4.r,a4.$ti.c)
a9=a4.$ti.c
while(a4.l()){b0=a4.d
a.push(b2.$1(b0==null?a9.a(b0):b0))}c3.a=c8
s=A.eh(c8)?3:4
break
case 3:a4=A.p(a,t.O)
for(a9=new A.bq(k,k.r,k.e,a5.i("bq<1>"));a9.l();)a4.push(b.j(c7,a9.d))
n=a4
b3=c9==null?$.nY:c9
if(J.W(n)>b3){q=c7
s=1
break}a4=A.J(l)
for(a9=a.length,h=0;h<a.length;a.length===a9||(0,A.r)(a),++h){a1=a[h]
b0=a1.e
a4.n(0,b0.length!==0?b0:"name:"+a1.a)}i=A.d([],i)
a=A.J(l)
for(a9=j.$ti,b0=new A.aL(j,j.r,j.e,a9.i("aL<2>"));b0.l();)for(b1=J.C(b0.d);b1.l();)a.n(0,A.h(b1.gp()))
a=A.bv(a,a.r,a.$ti.c)
b0=a.$ti.c
while(a.l()){b1=a.d
if(b1==null)b1=b0.a(b1)
if(!a4.h(0,b1))i.push(b2.$1(b1))}for(a=new A.bq(j,j.r,j.e,a9.i("bq<1>"));a.l();){a4=a.d
if(!k.a3(a4))i.push(b.j(c7,a4))}if(J.W(n)+i.length>b3)j.aF(0)
else J.pO(n,i)
if(k.a===0&&j.a===0){q=c7
s=1
break}p=6
c5=c3
s=9
return A.Y(A.bY(c8,n),$async$ek)
case 9:c5.a=d2
p=2
s=8
break
case 6:p=5
c4=o.pop()
q=c7
s=1
break
s=8
break
case 5:s=2
break
case 8:case 4:i=A.d([],t.n)
for(b=J.C(c3.a);b.l();){a=b.gp()
if(a.gav()>0||a.gba()>0)i.push(a)}b=t.O
a=A.K(l,b)
a4=A.J(l)
for(a6=new A.aL(k,k.r,k.e,a6);a6.l();)for(a9=J.C(a6.d);a9.l();)a4.n(0,A.h(a9.gp()))
for(a6=j.$ti,a9=new A.aL(j,j.r,j.e,a6.i("aL<2>"));a9.l();)for(b0=J.C(a9.d);b0.l();)a4.n(0,A.h(b0.gp()))
a4=A.bv(a4,a4.r,a4.$ti.c)
a9=a4.$ti.c
while(a4.l()){b0=a4.d
if(b0==null)b0=a9.a(b0)
a.m(0,b0,b2.$1(b0))}b5=new A.iV(A.K(l,t.cq),a,i)
b6=new A.iT(c3,A.ei(c3.a))
b7=A.p(c7,b)
m=A.bW(new A.aT(k,a5.i("aT<1>")),m)
m.C(0,new A.aT(j,a6.i("aT<1>")))
m=A.p(m,A.w(m).c)
B.b.ap(m)
l=m.length
b8=!1
h=0
for(;h<m.length;m.length===l||(0,A.r)(m),++h){a0=m[h]
a7=k.j(0,a0)
b9=a7==null?null:A.nA(a7,b5)
c0=f.h(0,a0)
if(b9==null&&!c0&&j.a3(a0)){b=j.j(0,a0)
b.toString
b9=A.nA(b,b5)}if(b9==null)continue
if(c0){if(!(a0>=0&&a0<b7.length)){q=A.b(b7,a0)
s=1
break A}if(B.b.u(i,new A.iS(b7[a0].bA(""))))continue}c1=B.a.E(b9,"name:")?B.a.J(b9,5):null
b=b7.length
if(c1!=null){if(!(a0>=0&&a0<b)){q=A.b(b7,a0)
s=1
break A}b=b7[a0]
a=d.h(0,a0)?"":null
a4=e.h(0,a0)?"catalog_guess":"catalog_name_fill"
if(!(a0<b7.length)){q=A.b(b7,a0)
s=1
break A}c2=b.e_(a,a4,!0,c1,b7[a0].a)}else{if(!(a0>=0&&a0<b)){q=A.b(b7,a0)
s=1
break A}b=b7[a0]
if(c0)a="catalog_digit_fix"
else a=e.h(0,a0)?"catalog_guess":"catalog_fill"
if(c0||d.h(0,a0)){if(!(a0<b7.length)){q=A.b(b7,a0)
s=1
break A}a4=B.a.k(b7[a0].e)}else a4=null
c2=b.dX(b9,a4,a,!0)}if(!(a0>=0&&a0<b7.length)){q=A.b(b7,a0)
s=1
break A}if(b6.$2(b7[a0],c2))continue
B.b.m(b7,a0,c2)
b8=!0}q=b8?b7:c7
s=1
break
case 1:return A.as(q,r)
case 2:return A.ar(o.at(-1),r)}})
return A.at($async$ek,r)},
rd(a,b){if(!A.bZ(b))return!1
return!A.mH(a,b)},
jt(a,b,c){var s,r,q,p,o,n,m,l,k=b.fx
if(k==null||k.a!=="all_company_except"||c==null)return!1
s=A.d([],t.n)
for(r=k.b,r=A.cV(r,A.x(r).c),r=A.bv(r,r.r,A.w(r).c),q=J.a5(c),p=r.$ti.c;r.l();){o=r.d
o=q.Y(c,new A.jv(o==null?p.a(o):o))
n=A.p(o,o.$ti.i("e.E"))
if(n.length===0||B.b.gF(n)===b)return!1
B.b.n(s,B.b.gF(n))}if(s.length===0)return!1
r=A.f("[\\p{L}\\p{N}]",!0,!0)
q=A.z(a.a)
m=r.b.test(q)
if(!A.c_(a,b))l=a.d&&m
else l=!0
if(!l)return!1
return!B.b.u(s,new A.jw(a,B.a.k(a.e)))},
mL(a,b,c){var s,r,q,p,o,n=b.fy
if(n==null||!a.d)return!1
s=a.a
r=A.d5(s)
if(r.length===0)return!1
q=n.a
p=A.x(q)
o=p.i("D<1,a>")
if(!new A.D(q,p.i("a(1)").a(A.nd()),o).O(0,o.i("i(u.E)").a(new A.iH())).u(0,new A.iI(r)))return!1
return!A.rn(s,A.r9(c==null?A.d([b],t.n):c))},
r9(a){var s,r,q,p,o=A.d([],t.s)
for(s=J.C(a);s.l();){r=s.gp()
B.b.C(o,r.y)
q=r.dy
B.b.C(o,q!=null?q.f:r.as)
p=B.a.k(r.c)
if(p.length!==0)B.b.n(o,p)
p=r.fx
p=p==null?null:p.c
B.b.C(o,p==null?B.i:p)
r=r.fy
r=r==null?null:r.a
B.b.C(o,r==null?B.i:r)}return o},
rn(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.d5(a)
if(g.length===0)return!1
s=A.x(b)
r=s.i("D<1,a>")
r=new A.D(b,s.i("a(1)").a(A.nd()),r).O(0,r.i("i(u.E)").a(new A.jo()))
q=A.p(r,r.$ti.i("e.E"))
p=new A.jq(q)
for(s=" "+g+" ",r=t.N,o=0;o<12;++o){n=B.aG[o]
m=n.b
l=J.aa(m,A.nd(),r)
k=l.O(0,l.$ti.i("i(u.E)").a(new A.jp())).u(0,p)
m=A.p(m,r)
B.b.C(m,n.a)
l=m.length
j=!k
i=0
for(;i<m.length;m.length===l||(0,A.r)(m),++i){h=A.d5(m[i])
if(h.length===0)continue
if(A.T(s," "+h+" ",0)&&j&&!p.$1(h))return!0}}return!1},
mJ(a){var s
if(a!=null)s=a.fx!=null||a.gaf()||B.b.u(a.y,new A.iA())
else s=!1
return s},
ay(g6,g7,g8,g9,h0,h1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8="tresemme",e9="\u0633\u062a\u064a\u0643",f0="\u0627\u0633\u0628\u0631\u0627\u064a",f1="\u0628\u062e\u0627\u062e",f2="spray",f3="150 \u0645\u0644",f4="toothpaste",f5="nescafe",f6="\u062c\u0648\u0644\u062f",f7="\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648",f8="\u0634\u064a\u0643\u0648\u0644\u0627\u062a\u0629",f9="\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629",g0="\u0627\u063326",g1="\u0627\u0633-26",g2="\u0633\u064a\u0631\u064a\u0644\u0627\u0643",g3="\u062d\u0644\u064a\u0628 \u0627\u0637\u0641\u0627\u0644",g4=g8==null,g5=!g4
if(g5&&g8.fx!=null)return A.jt(g6,g8,h0)
if(g5&&g8.fx==null&&g8.fr===!1&&g8.gaf())return A.c_(g6,g8)||A.mL(g6,g8,h0)
if(g5&&A.mL(g6,g8,h0))return!0
s=$.hG
if(s!=null&&g5&&A.o8(g8)&&s.h(0,A.o7(g6))&&!A.c_(g6,g8))return!1
r=!1
if(h1)if(g5){q=(g8.gL()||g8.e==="by_spend")&&g6.d&&A.rd(g6,g8)
r=q}if(r&&A.mJ(g8)&&h0!=null&&J.W(h0)>1)if(J.bA(h0,new A.i2(g8,g6,g9,h0))&&!A.ay(g6,g7,g8,g9,null,!1))r=!1
q=!1
if(!r)if(B.a.k(g7).length===0)if(g5)q=!g8.gaf()&&g8.y.length===0
else q=!0
if(q)return!1
if(!g6.d){p=B.a.k(g6.e)
o=!1
if(p.length!==0)if(g5){q=g8.Q
if(q.length!==0)q=B.b.h(q,p)||B.b.u(q,new A.i3(p))
else q=o
o=q}if(g5){q=g8.as
n=q.length!==0&&B.b.u(q,new A.i4(g6))}else n=!1
if(!o&&!n)return!1}q=t.N
m=A.J(q)
if(g9!=null)m.C(0,g9)
if(g5)for(l=g8.y,k=l.length,j=0;j<l.length;l.length===k||(0,A.r)(l),++j)m.n(0,l[j])
i=g5&&h0!=null&&A.rg(g8)&&A.mH(g6,g8)&&J.bA(h0,new A.ib(g8,g6,h0))
if(!i&&g5&&g8.as.length!==0){h=A.z(g6.a)
if(h.length!==0&&B.b.u(g8.as,new A.ic(h)))return!0}l=g6.e
p=B.a.k(l)
k=p.length
if(k!==0){if(g5&&g8.Q.length!==0){g=g8.Q
if(B.b.h(g,p))return!0
if(B.b.u(g,new A.id(p)))return!0}if(k>=6&&B.a.h(g7,p))return!0
if(B.U.h(0,p))k=B.a.h(A.z(g7),"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.z(g7),"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.z(g7),"sunsilk")
else k=!1
if(k)return!0
if(B.T.h(0,p))k=B.a.h(A.z(g7),"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(A.z(g7),e8)
else k=!1
if(k)return!0}if(i)return!1
f=A.z(g6.a)
e=A.z(g7)
d=g5?A.z(g8.b):""
c=e+" "+d
b=A.J(q)
if(g5&&g8.y.length!==0)for(k=g8.y,g=k.length,j=0;j<k.length;k.length===g||(0,A.r)(k),++j){a=A.z(k[j])
if(a.length!==0)b.n(0,a)
b.C(0,A.bD(a,m))}else{b.C(0,A.bD(g7,m))
if(g5&&b.a===0)b.C(0,A.bD(g8.b,m))}a0=A.o3(b)
if(a0.a!==0){a1=a0.u(0,new A.ie(A.bD(f,a0),f))
if(r)a2=(g4?null:g8.e)==="by_spend"
else a2=!1
if(!a1&&!a2)return!1}a3=A.ej(f)
a4=A.r_(g8,g7)
k=a4!=null
if(k&&a3!=null&&a4===a3)return!1
a5=A.mI(g8,g7)
g=a5!=null
if(g&&a3!=null&&a5!==a3)return!1
if(!B.a.h(f,"\u0631\u0648\u0644 \u0627\u0648\u0646"))a6=B.a.h(f,"\u0631\u0648\u0644")&&!B.a.h(f,"\u0628\u062a\u0631\u0648\u0644")||B.a.h(f,"\u0631\u0648\u0648\u0644")||B.a.h(f,e9)||B.a.h(f,"roll on")||B.a.h(f,"rollon")||B.a.h(f,"stick")
else a6=!0
a7=!0
if(!B.a.h(f,f0))if(!B.a.h(f,f1)){if(!B.a.h(f,f2))if(!B.a.h(f,"bodyspray"))a8=B.a.h(f,f3)&&!a6
else a8=a7
else a8=a7
a7=a8}a9=B.a.h(f,"\u0634\u0627\u0645\u0628\u0648")||B.a.h(f,"shampoo")
b0=B.a.h(f,"\u0645\u0639\u062c\u0648\u0646")||B.a.h(f,f4)||B.a.h(f,"\u062a\u0633\u0648\u0633")||B.a.h(f,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(f,"\u0643\u0644\u0648\u0633 \u0627\u0628")||B.a.h(f,"\u0643\u0644\u0648\u0633\u0627\u0628")
a8=!B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647")
b1=!a8||B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629")||B.a.h(f,f5)||B.a.h(f,f6)||B.a.h(f,f7)||B.a.h(f,"\u0644\u0627\u062a\u064a\u0647")||B.a.h(f,"\u0645\u0648\u0643\u0627")||B.a.h(f,"\u0627\u0633\u0628\u0631\u0633\u0648")||B.a.h(f,"\u0642\u0647\u0648\u0629")||B.a.h(f,"coffee")
b2=B.a.h(f,"\u0643\u064a\u062a")||B.a.h(f,"kitkat")||B.a.h(f,f8)||B.a.h(f,f9)||B.a.h(f,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0647")||B.a.h(f,"\u0648\u064a\u0641\u0631")||B.a.h(f,"\u0644\u0648\u062a\u0633")||B.a.h(f,"\u0628\u0631\u0627\u0648\u0646\u064a")||B.a.h(f,"\u0643\u0631\u0627\u0645\u064a\u0644 \u0635\u0646\u062f\u0627\u064a")||B.a.h(f,"\u0634\u0627\u0646\u0643\u064a")||B.a.h(f,"\u0633\u0646\u0627\u0643")
b3=B.a.h(f,g0)||B.a.h(f,"\u0627\u0633 26")||B.a.h(f,g1)||B.a.h(f,"s26")||B.a.h(f,"s-26")||B.a.h(f,g2)||B.a.h(f,"cerelac")||B.a.h(f,"\u0628\u0631\u0648\u062c\u0631\u0633")||B.a.h(f,"\u0628\u0631\u0648\u0645\u064a\u0644")||B.a.h(f,g3)
b4=B.a.h(c,"\u0631\u0648\u0644")||B.a.h(c,"roll")||B.a.h(c,e9)
b5=!0
if(!B.a.h(c,f0))if(!B.a.h(c,f1)){if(!B.a.h(c,f2))b6=B.a.h(c,f3)&&!b4
else b6=b5
b5=b6}if(g5)b7=(g8.gL()||g8.e==="by_spend")&&!g8.gaa()&&A.rh(g8)
else b7=!1
if(!b4)b8=b7&&b5
else b8=!0
if(!b5)b9=b7&&b4
else b9=!0
c0=!0
if(!B.a.h(c,"\u0634\u0627\u0645\u0628\u0648"))if(!B.a.h(c,"shampoo")){b6=A.f("\\b(sh|shmp|shamp)\\b",!0,!1)
b6=b6.b.test(c)
c0=b6}c1=!0
if(!B.a.h(c,"\u0645\u0639\u062c\u0648\u0646"))if(!B.a.h(c,f4)){if(!B.a.h(c,"\u0641\u0645"))if(!B.a.h(c,"oral"))b6=g5&&B.b.u(g8.y,new A.ig())
else b6=c1
else b6=c1
c1=b6}c2=!0
if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647"))if(!B.a.h(c,f5)){if(!B.a.h(c,f7))if(!B.a.h(c,"\u0627\u0633\u0628\u0631\u0633\u0648"))if(!B.a.h(c,"\u0642\u0647\u0648\u0629"))b6=B.a.h(c,f6)&&!B.a.h(c,g0)&&!B.a.h(c,g1)&&!B.a.h(c,g2)
else b6=c2
else b6=c2
else b6=c2
c2=b6}c3=B.a.h(c,"\u0643\u064a\u062a")||B.a.h(c,"kitkat")||B.a.h(c,f8)||B.a.h(c,f9)||B.a.h(c,"\u0648\u064a\u0641\u0631")
c4=B.a.h(c,g0)||B.a.h(c,"\u0627\u0633 26")||B.a.h(c,g1)||B.a.h(c,"s26")||B.a.h(c,g2)||B.a.h(c,g3)
if(a9&&c1&&!c0)return!1
b6=!a7
if((!b6||a6)&&c1&&!b9&&!b8)return!1
if(a6&&b6&&b9&&!b8)return!1
if(a7&&!a6&&b8&&!b9)return!1
if(a9)c5=(b9||b8||c1)&&!c0
else c5=!1
if(c5)return!1
if(b0)c5=(c0||b9||b8)&&!c1
else c5=!1
if(c5)return!1
if(b1&&c3&&!c2)return!1
if(b2&&c2&&!c3)return!1
if(b1&&c4&&!c2)return!1
if(b3)c5=(c2||c3)&&!c4
else c5=!1
if(c5)return!1
c6=!0
if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f"))if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")){if(!B.a.h(c,"nescafe gold"))c5=g5&&B.b.u(g8.y,new A.ih())
else c5=c6
c6=c5}if(!a8||B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629")||B.a.h(f,f5)||B.a.h(f,"\u0646\u0633\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0629"))c7=B.a.h(f,f6)||B.a.h(f,"gold")
else c7=!1
if(c6&&!c7)return!1
if(g5&&g8.as.length!==0){a8=t.U
c8=A.p(new A.v(A.d(f.split(" "),t.s),t.Q.a(new A.ii()),a8),a8.i("e.E"))
a8=A.x(c8)
c5=a8.i("v<1>")
c9=A.p(new A.v(c8,a8.i("i(1)").a(new A.ij()),c5),c5.i("e.E"))
d0=c8.length>=2&&c9.length>=2
for(a8=g8.as,c5=a8.length,j=0;j<a8.length;a8.length===c5||(0,A.r)(a8),++j){d1=A.z(a8[j])
d2=!0
if(f!==d1)if(!A.T(f,d1,0))d2=A.T(d1,f,0)
if(d2)return!0
if(c8.length>=2){d3=A.r8(d1)
if(d0&&B.b.am(c9,new A.i5(d3)))return!0
if(d3.a.a>=2&&d3.am(0,new A.i6(c9)))return!0}}}d4=A.J(q)
if(g5&&g8.y.length!==0)for(g5=g8.y,q=g5.length,j=0;j<g5.length;g5.length===q||(0,A.r)(g5),++j){a=A.z(g5[j])
if(a.length!==0)d4.n(0,a)
d4.C(0,A.bD(a,m))}else if(g5){d4.C(0,A.bD(g8.b,m))
d4.C(0,A.bD(g7,m))}d5=A.o3(d4)
if(r)d6=(g4?null:g8.e)==="by_spend"
else d6=!1
if(d5.a!==0||d6){d7=A.bD(f,d5)
if(d5.a===0||d5.u(0,new A.i7(d7,f))||d6){d8=c1||b9||b8||c0||c2||c3||c4
d9=!0
if(!(c1&&b0))if(!(b9&&a7)){if(!(b8&&a6))if(!(c0&&a9))if(!(c2&&b1))if(!(c3&&b2))g4=c4&&b3
else g4=d9
else g4=d9
else g4=d9
else g4=d9
d9=g4}if(!(d8&&!d9))if(!(k&&a3!=null&&a4===a3))if(!(g&&a3!=null&&a5!==a3))return!0}}if(l.length!==0){if(B.a.h(g7,p))return!0
if(B.U.h(0,p))g4=B.a.h(e,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"sunsilk")
else g4=!1
if(g4)return!0
if(B.T.h(0,p))g4=B.a.h(e,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(e,e8)
else g4=!1
if(g4)return!0}e0=A.ej(f)
g4=A.f("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)\\s*(?:-\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a))?\\s*\\)",!0,!1)
e1=B.a.a6(A.n(g7,g4,""),A.f("[|\u061b,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)|(\\s+\u0648\\s+)",!1,!1))
for(g4=e1.length,g5=t.s,q=t.Q,l=t.U,k=l.i("e.E"),g=!a6,j=0;j<e1.length;e1.length===g4||(0,A.r)(e1),++j){e2=A.z(e1[j])
if(e2.length===0)continue
e3=!0
if(!A.T(e2,"\u0631\u0648\u0644",0))if(!A.T(e2,"roll",0)){a8=A.T(e2,e9,0)
e3=a8}e4=!0
if(!A.T(e2,f0,0))if(!A.T(e2,f1,0)){if(!A.T(e2,f2,0))a8=A.T(e2,f3,0)
else a8=e4
e4=a8}if(a6&&b6&&e4&&!e3)continue
if(a7&&g&&e3&&!e4)continue
e5=A.ej(e2)
a8=e5==null
if(!a8&&e0!=null&&e5!==e0)continue
if(a8&&e0!=null){e6=A.mI(g8,g7)
if(e6!=null&&e6!==e0)continue}if(A.T(f,e2,0))return!0
e7=A.p(new A.v(A.d(e2.split(" "),g5),q.a(new A.i8()),l),k)
if(e7.length!==0){c8=A.p(new A.v(A.d(f.split(" "),g5),q.a(new A.i9()),l),k)
if(B.b.am(e7,new A.ia(c8,f,m)))return!0}}return!1},
r1(a,b,c){var s,r,q,p,o,n
if(a===b)return!0
s=a.length
if(s===0||b.length===0)return!1
if(B.x.h(0,a)||B.x.h(0,b))return!1
for(r=A.bv(c,c.r,A.w(c).c),q=r.$ti.c;r.l();){p=r.d
o=A.z(p==null?q.a(p):p)
if(o.length!==0)p=a===o||b===o
else p=!1
if(p)return!1}if(0>=s)return A.b(a,0)
r=a[0]
q=b.length
if(0>=q)return A.b(b,0)
if(r!==b[0])return!1
if(s>=4&&q>=4)if(B.a.E(a,b)||B.a.E(b,a))return!0
n=A.r3(a,b)
if(Math.max(s,q)>=5&&n<=1)return!0
return!1},
r3(a,b){var s,r,q,p,o,n,m,l,k,j,i
if(a===b)return 0
s=a.length
if(s===0)return b.length
r=b.length
if(r===0)return s
q=r+1
p=t.S
o=A.aM(q,0,!1,p)
n=A.aM(q,0,!1,p)
for(m=0;m<=r;++m)B.b.m(o,m,m)
for(m=0;m<s;m=l){l=m+1
B.b.m(n,0,l)
for(k=0;k<r;k=i){j=a[m]===b[k]?0:1
i=k+1
B.b.m(n,i,Math.min(n[k]+1,Math.min(o[i]+1,o[k]+j)))}for(k=0;k<=r;++k)B.b.m(o,k,n[k])}return n[r]},
z(a){var s,r=$.ik.j(0,a)
if(r!=null)return r
s=A.r7(a)
if($.ik.a>=2e4)$.ik.aF(0)
$.ik.m(0,a,s)
return s},
r8(a){var s,r,q=$.iB.j(0,a)
if(q!=null)return q
s=t.U
r=new A.dd(A.bW(new A.v(new A.v(A.d(a.split(" "),t.s),t.Q.a(new A.iC()),s),s.i("i(e.E)").a(new A.iD()),s.i("v<e.E>")),t.N),t.am)
if($.iB.a>=2e4)$.iB.aF(0)
$.iB.m(0,a,r)
return r},
r7(a){var s,r,q=null,p=B.a.k(A.b1(a,!1).toLowerCase()),o=A.f("[\\u064B-\\u0652\\u0640]",!0,!1)
p=A.n(p,o,"")
o=A.f("[\u0623\u0625\u0622]",!0,!1)
p=A.n(p,o,"\u0627")
p=A.n(p,"\u0649","\u064a")
p=A.n(p,"\u0629","\u0647")
p=A.n(p,"\u0624","\u0648")
o=t.gQ
s=t.ey
p=A.aP(A.aP(A.aP(A.aP(A.aP(A.aP(A.aP(A.aP(A.aP(A.n(p,"\u0626","\u064a"),A.f("(\\d+)\\s*(\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644\u0644|\u0645\u0644|\u062c\u0631\u0627\u0645|\u062c\u0645|\u0644\u062a\u0631|\u0643\u062c\u0645|g|ml|kg|l)",!0,!1),s.a(o.a(new A.il())),q),A.f("\\b(1000|900|750|700|650|600|550|500|450|400|360|350|300|250|220|200|180|150|120|100|90|75|50)(\\d{2,4}\\.\\d{2})\\b",!0,!1),s.a(o.a(new A.im())),q),A.f("(^|\\s)\u062f\\s+\u0631\\s+[\u0647\u0629]($|\\s)",!0,!1),s.a(o.a(new A.io())),q),A.f("(^|\\s)\u0643\u0633\\s+(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e|\u0627\u064a\u0633|\u0628\u0644\u0627\u0643|\u062f\u0627\u0631\u0643|\u0627\u0641\u0631\u064a\u0643\u0627\u0646|\u0645\u0627\u0631\u064a\u0646|\u0627\u0628\u0648\u0644\u0648|\u0634\u064a\u0644|\u0634\u0627\u0631\u062c|\u062c\u0648\u0644\u062f|\u0643\u0648\u0644\u062f|\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646)",!0,!1),s.a(o.a(new A.is())),q),A.f("(^|\\s)(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e)\\s+\u0643\u0633($|\\s)",!0,!1),s.a(o.a(new A.it())),q),A.f("(^|\\s)(\u0627\u064a\u0633\\s*\u0634\u064a\u0644|\u0627\u064a\u0633\\s*\u062a\u0634\u064a\u0644|ice\\s*chill|\u0628\u0644\u0627\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|black\\s*temptation|\u062f\u0627\u0631\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|dark\\s*temptation|\u0627\u0641\u0631\u064a\u0643\u0627\u0646\\s*\u0643\u0648\u0644)",!0,!1),s.a(o.a(new A.iu())),q),A.f("(^|\\s)\u0632\\s+(\u0645\u0635\u0631\u064a|\u0645\u0635\u0631\u0649|\u0628\u0633\u0645\u062a\u064a|\u0628\u0633\u0645\u062a\u0649|\u0627\u0628\u064a\u0636|\u0623\u0628\u064a\u0636|\u062d\u0628\u0629|\u062d\u0628\u0647|\u0641\u0627\u062e\u0631|\u0627\u0635\u0641\u0631|\u0623\u0635\u0641\u0631|\u0637\u0628\u064a\u0639\u064a|\u0637\u0628\u064a\u0639\u0649|\u0627\u0644\u0636\u062d\u0649|\u0627\u0644\u0636\u062d\u064a|1|2|5)",!0,!1),s.a(o.a(new A.iv())),q),A.f("\\b\u0627\u0631\u0632\\b",!0,!1),s.a(o.a(new A.iw())),q),A.f("(^|\\s)\u0633\u064a\u062f\\s+(\u0645\u0646\u0638\u0641|\u0628\u0627\u0648\u062f\u0631|\u0628\u0648\u062f\u0631|\u0627\u0631\u0636\u064a\u0627\u062a|\u062d\u0645\u0627\u0645|\u0633\u0627\u0626\u0644|\u062a\u0648\u0627\u0644\u064a\u062a)",!0,!1),s.a(o.a(new A.ix())),q)
p=A.n(p,"\u0634\u0627\u0645\u0628\u0648\u0632\u064a\u062a","\u0634\u0627\u0645\u0628\u0648 \u0632\u064a\u062a")
p=A.n(p,"\u0628\u0644\u0633\u0645\u0632\u064a\u062a","\u0628\u0644\u0633\u0645 \u0632\u064a\u062a")
r=A.f("\\b\u062d\u0631\\b",!0,!1)
p=A.n(p,r,"\u062d\u0631\u064a\u0645\u064a")
r=A.f("\\b\u0631\u062c\\b",!0,!1)
p=A.n(p,r,"\u0631\u062c\u0627\u0644\u064a")
r=A.f("\u0631\u0648\u0644\\s*\u0627\u0648\u0646|\u0631\u0648\u0648\u0644\\s*\u0627\u0648\u0646|\u0631\u0648\u0644\\s*\u0623\u0648\u0646|\u0631\u0648\u0648\u0644\\s*\u0623\u0648\u0646|roll\\s*on|roll-on|rollon|\u0631\u0648\u0648\u0644|\u0631\u0648\u0648\u0648\u0644",!0,!1)
p=A.n(p,r,"\u0631\u0648\u0644")
r=A.f("\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0628\u062e\u0627\u062e|body\\s*spray",!0,!1)
p=A.n(p,r,"\u0627\u0633\u0628\u0631\u0627\u064a")
r=A.f("\u0634\u0627\\s*\u0645\u0628\u0648|\u0634\u0627\\s*\u0645\u0628\u0648\u0627|\u0634\u0645\u0628\u0648|\u0634\u0627\u0645\u0628\u0648\u0627|shampoo",!0,!1)
p=A.n(p,r,"\u0634\u0627\u0645\u0628\u0648")
r=A.f("\u0635\u0627\\s*\u0646\u0633\u064a\u0644\u0643|\u0635\u0627\\s*\u0646\u0633\u0644\u0643|\u0635\u0646\\s*\u0633\u064a\u0644\u0643|\u0635\u0646\\s*\u0633\u0644\u0643|\u0635\u0646\u0633\u0644\u0643|\u0635\u0627\u0646\u0633\u064a\u0644\u0643|\u0635\u0627\u0646\u0633\u0644\u0643|sunsilk",!0,!1)
p=A.n(p,r,"\u0635\u0646\u0633\u064a\u0644\u0643")
r=A.f("\u062a\u0631\u064a\\s*\u0632\u064a\u0645[\u064a\u0647\u0649]|\u062a\u0631\u064a\\s*\u0633\u0645[\u064a\u0647\u0649]|\u062a\u0631\u0632\u064a\u0645[\u064a\u0647\u0649]|tresemme|treseme",!0,!1)
p=A.n(p,r,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a")
r=A.f("\u0631\u064a\\s*\u0643\u0633\u0648\u0646\u0627|\u0631\u0643\\s*\u0633\u0648\u0646\u0627|rexona",!0,!1)
p=A.n(p,r,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")
r=A.f("\\baxe\\b",!0,!1)
p=A.n(p,r,"\u0627\u0643\u0633")
r=A.f("\\bclear\\b",!0,!1)
p=A.n(p,r,"\u0643\u0644\u064a\u0631")
r=A.f("\\bdove\\b",!0,!1)
p=A.n(p,r,"\u062f\u0648\u0641")
r=A.f("\u0633\u064a\\s*\u062c\u0646\u0627\u0644|\u0633\u062c\\s*\u0646\u0627\u0644|\\bsignal\\b",!0,!1)
p=A.n(p,r,"\u0633\u064a\u062c\u0646\u0627\u0644")
r=A.f("\u0643\u0644\u0648\u0633\\s*\u0627\u0628|\u0643\u0644\u0648\u0633\u0627\u0628|close\\s*up|closeup|close-up",!0,!1)
p=A.n(p,r,"\u0643\u0644\u0648\u0633 \u0627\u0628")
p=A.n(p,"\u0641\u064a\u0634\u0627\u0631","\u0641\u0634\u0627\u0631")
r=A.f("\u0627\u064a\u0632\u0649\\s*\u0628\u0627\u0633\u062a\u0627|\u0627\u064a\u0632\u064a\\s*\u0628\u0627\u0633\u062a\u0627|easy\\s*pasta",!0,!1)
p=A.n(p,r,"\u0627\u064a\u0632\u064a \u0628\u0627\u0633\u062a\u0627")
r=A.f("\u0645\u064a\u0646\u0649\\s*\u0634\u064a\u0641|\u0645\u064a\u0646\u064a\\s*\u0634\u064a\u0641|mini\\s*chef",!0,!1)
p=A.aP(A.aP(A.aP(A.aP(A.n(p,r,"\u0645\u064a\u0646\u064a \u0634\u064a\u0641"),A.f("(\\d+)\\s*(?:\u0643\u062c\u0645|\u0643\u064a\u0644\u0648|\u0643\u064a\u0644\u0648\u062c\u0631\u0627\u0645|\u0643|kg)(?!\\S)",!1,!1),s.a(o.a(new A.iy())),q),A.f("(\\d+)\\s*(?:\u062c\u0631\u0627\u0645|\u062c\u0645|g)(?!\\S)",!1,!1),s.a(o.a(new A.iz())),q),A.f("(\\d+)\\s*(?:\u0645\u0644\u0649|\u0645\u0644|ml)(?!\\S)",!1,!1),s.a(o.a(new A.ip())),q),A.f("(\\d+)\\s*(?:\u0644\u062a\u0631|liter|l)(?!\\S)",!1,!1),s.a(o.a(new A.iq())),q)
p=A.n(p,"\u0627\u0644\u0635\u062d\u064a","\u0627\u0644\u0636\u062d\u064a")
p=A.n(p,"\u0627\u0644\u0635\u062d\u0649","\u0627\u0644\u0636\u062d\u064a")
if(B.a.h(p,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(p,"\u0627\u0643\u0633"))r=(B.a.h(p,"150 \u0645\u0644")||B.a.h(p,"150ml")||B.a.h(p,"150"))&&!B.a.h(p,"\u0627\u0633\u0628\u0631\u0627\u064a")&&!B.a.h(p,"\u0631\u0648\u0644")&&!B.a.h(p,"\u0633\u062a\u064a\u0643")
else r=!1
if(r)p=A.aP(p,A.f("(\u0631\u064a\u0643\u0633\u0648\u0646\u0627|\u0627\u0643\u0633)",!0,!1),s.a(o.a(new A.ir())),q)
o=A.f("([\u0648])\\1+",!0,!1)
p=A.n(p,o,"\u0648")
o=A.f("([\u064a])\\1+",!0,!1)
p=A.n(p,o,"\u064a")
o=A.f("([\u0627])\\1+",!0,!1)
p=A.n(p,o,"\u0627")
o=A.f("[^\\w\\s\\u0600-\\u06FF]",!0,!1)
p=A.n(p,o," ")
o=A.f("\\s+",!0,!1)
return B.a.k(A.n(p,o," "))},
o5(a,b){var s,r,q=B.a.k(a),p=A.f("^0\\d{13}$",!0,!1),o=p.b.test(q)?B.a.J(q,1):q
for(p=new A.ae(b,A.w(b).i("ae<1,2>")).gv(0);p.l();){s=p.d
r=s.b
if(B.a.k(r)===q||A.ux(o,r))return B.a.k(s.a)}return null},
rb(a,b){var s,r,q=B.a.k(b)
if(q.length===0)return a
s=A.d5(a)
r=A.d5(q)
if(r.length!==0&&B.a.h(" "+s+" "," "+r+" "))return a
return a+" "+q},
d5(a){var s,r
A.h(a)
s=A.f("[\u0623\u0625\u0622]",!0,!1)
s=A.n(a,s,"\u0627")
s=A.n(s,"\u0629","\u0647")
s=A.n(s,"\u0649","\u064a")
r=A.f("[^\\u0600-\\u06FFa-zA-Z0-9]+",!0,!1)
s=A.n(s,r," ")
r=A.f("\\s+",!0,!1)
return B.a.k(A.n(s,r," ")).toLowerCase()},
r0(a){var s,r,q,p,o,n,m=B.a.a6(a,A.f("[,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)",!1,!1)),l=t.s,k=A.d([],l)
for(s=m.length,r=t.Q,q=t.U,p=q.i("e.E"),o=0;o<m.length;m.length===s||(0,A.r)(m),++o){n=A.p(new A.v(A.d(A.z(m[o]).split(" "),l),r.a(new A.hF()),q),p)
B.b.C(k,n)}l=A.cV(k,t.N)
l=A.p(l,A.w(l).c)
return l},
o9(a){var s
if(a.gX()>0)return a.gX()
s=a.ay
if(s>0)return s
return B.b.U(a.cy,0,new A.jx(),t.i)},
o6(a,b){var s,r,q=t.p
q.a(a)
q.a(b)
s=A.o9(a)
r=A.o9(b)
q=s>0
if(q!==r>0)return q?-1:1
if(s!==r)return B.c.P(r,s)
return B.c.P(b.gT(),a.gT())},
mM(a){var s,r,q,p,o,n,m,l,k=t.N,j=t.S,i=A.K(k,j)
for(s=J.a5(a),r=s.gv(a);r.l();){q=A.iE(r.gp())
if(q!=null){p=i.j(0,q)
i.m(0,q,(p==null?0:p)+1)}}o=A.K(k,j)
for(k=s.gv(a);k.l();){j=k.gp()
s=j.e
r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&j.f>0
else s=r
else s=r
if(!s)continue
n=A.o2(j)
q=A.iE(j)
j=q==null
if(!j){s=i.j(0,q)
m=(s==null?0:s)>1}else m=!1
if(m)l=q
else if(A.T(n,"_family",0))l=n
else{j=j?n:q
l=j}j=o.j(0,l)
o.m(0,l,(j==null?0:j)+1)}return new A.ai(o,o.$ti.i("ai<2>")).u(0,new A.j0())},
iE(a){var s,r,q,p,o,n,m=null
if(!a.gL()||a.gaa())return m
s=a.fx
if(s!=null){r=s.b
r=A.cV(r,A.x(r).c)
q=A.p(r,A.w(r).c)
B.b.ap(q)
return"spend_pool_scope:"+s.a+":"+B.b.D(q,",")}r=a.dy
if(r!=null)return r.c>0&&r.e.length!==0?"spend_pool_#"+r.e:m
r=a.Q
if(r.length===0)return m
p=A.x(r)
o=p.i("D<1,a>")
o=new A.D(r,p.i("a(1)").a(new A.iF()),o).O(0,o.i("i(u.E)").a(new A.iG()))
o=A.bW(o,o.$ti.i("e.E"))
n=A.p(o,A.w(o).c)
B.b.ap(n)
if(n.length===0)return m
return"spend_pool_"+B.b.D(n,",")},
o2(a){var s,r,q,p,o="\u0633\u064a\u062c\u0646\u0627\u0644",n="\u0627\u0633\u0628\u0631\u0627\u064a",m=A.z(a.b),l=a.c,k=A.z(l),j=m+" "+k,i=!0
if(!a.gaa()){s=a.y
if(!(B.b.h(s,o)&&B.b.h(s,"\u0643\u0644\u0648\u0633 \u0627\u0628")))i=B.a.h(j,o)&&B.a.h(j,"\u0643\u0644\u0648\u0633")}if(i)return"oral_care_bundle_family"
if(B.a.h(j,"\u0643\u0644\u0648\u0633 \u0627\u0628")||B.a.h(j,"closeup"))return"closeup_family"
i=!0
if(!B.a.h(m,"\u0631\u0648\u0644"))if(!B.a.h(m,"roll"))if(!B.a.h(m,"\u0633\u062a\u064a\u0643"))i=B.a.h(k,"\u0631\u0648\u0644")&&!B.a.h(k,n)
if(i)return"rollon_family"
i=!0
if(!B.a.h(m,n))if(!B.a.h(m,"spray"))if(!B.a.h(m,"\u0628\u062e\u0627\u062e"))if(!B.a.h(m,"\u0634\u0631\u0646\u0643"))i=B.a.h(k,n)&&!B.a.h(k,"\u0631\u0648\u0644")
if(i)return"spray_family"
if(B.a.h(j,"\u0643\u0644\u064a\u0631")||B.a.h(j,"clear"))r="clear_family"
else if(B.a.h(j,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a")||B.a.h(j,"tresemme"))r="tresemme_family"
else if(B.a.h(j,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(j,"sunsilk"))r="sunsilk_family"
else if(B.a.h(j,"\u062f\u0648\u0641")||B.a.h(j,"dove"))r="dove_family"
else if(B.a.h(j,o)||B.a.h(j,"signal"))r="signal_family"
else if(B.a.h(j,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(j,"\u0627\u0643\u0633"))r="deodorant_general_family"
else if(B.a.h(j,"\u0643\u064a\u062a")||B.a.h(j,"kitkat"))r="kitkat_family"
else{i=!0
if(!B.a.h(j,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f"))if(!B.a.h(j,"nescafe gold"))i=B.a.h(j,"\u062c\u0648\u0644\u062f")&&!B.a.h(j,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643")&&!B.a.h(j,"\u0627\u063326")&&!B.a.h(j,"\u0627\u0633-26")
if(i)r="nescafe_gold_family"
else if(B.a.h(j,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647")||B.a.h(j,"nescafe"))r="nescafe_regular_family"
else if(B.a.h(j,"\u0627\u063326")||B.a.h(j,"\u0627\u0633-26")||B.a.h(j,"s26")||B.a.h(j,"s-26")||B.a.h(j,"\u0628\u0631\u0648\u062c\u0631\u0633")||B.a.h(j,"\u0628\u0631\u0648\u0645\u064a\u0644"))r="s26_family"
else if(B.a.h(j,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643")||B.a.h(j,"cerelac"))r="cerelac_family"
else r=B.a.h(j,"\u0646\u0633\u0643\u0648\u064a\u0643")||B.a.h(j,"nesquik")?"nesquik_family":null}if(r!=null){q=A.mI(a,l)
if(q!=null)return r+"_size_"+A.j(q)
return r}l=k.length!==0
p=A.r0(l?k:m)
B.b.ap(p)
if(p.length!==0)return B.b.D(p,"_")
return l?k:m},
p6(a){var s=a.toLowerCase()
return B.a.h(s,"\u0643\u0627\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u0627\u062f\u0628\u0648\u0631\u064a")||B.a.h(s,"cadbury")||B.a.h(s,"\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632")||B.a.h(s,"mondelez")},
ve(a){var s,r,q,p,o,n
for(s=J.C(a),r=0;s.l();){q=s.gp()
p=q.a
o=p.e
n=!0
if(o!=="by_spend")if(o!=="combo_spend")p=o!=="by_quantity"&&p.f>0
else p=n
else p=n
if(p&&q.w>r)r=q.w}return r},
pg(a,b,c,d){if(a<=0)return a
if(c){if(d>1&&a>d)return d
return a}return A.uC(a,b,d)},
uC(a,b,c){if(a<=0)return a
if(!b)return 1
if(c>0&&a>c)return c
return a},
o0(){var s=$.S.j(0,$.nf())
return s instanceof A.d4&&s.b?s:null},
o1(a,b){var s,r
if(A.o0()!=null)return a.$0()
s=new A.d4(A.K(t.N,t.cl))
r=t.X
return A.vk(new A.hl(a,s,b),A.a2([$.nf(),s],r,r),b.i("Q<0>"))},
jg:function jg(a){this.a=a},
jh:function jh(a){this.a=a},
ji:function ji(a){this.a=a},
jj:function jj(a){this.a=a},
jk:function jk(){},
jl:function jl(a){this.a=a},
jm:function jm(){},
jf:function jf(a){this.a=a},
hX:function hX(){},
hY:function hY(){},
hZ:function hZ(a,b,c){this.a=a
this.b=b
this.c=c},
i_:function i_(){},
i0:function i0(a){this.a=a},
je:function je(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
ja:function ja(a){this.a=a},
jd:function jd(a,b){this.a=a
this.b=b},
jb:function jb(a){this.a=a},
jc:function jc(a){this.a=a},
jB:function jB(){},
jz:function jz(a){this.a=a},
jA:function jA(a,b,c){this.a=a
this.b=b
this.c=c},
jy:function jy(a,b){this.a=a
this.b=b},
j6:function j6(a,b){this.a=a
this.b=b},
js:function js(a,b,c){this.a=a
this.b=b
this.c=c},
jn:function jn(){},
j1:function j1(a){this.a=a},
j2:function j2(a){this.a=a},
j3:function j3(a){this.a=a},
jC:function jC(){},
jD:function jD(a){this.a=a},
iM:function iM(){},
iN:function iN(a){this.a=a},
iJ:function iJ(){},
iK:function iK(){},
iL:function iL(a){this.a=a},
hN:function hN(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
hO:function hO(){},
hP:function hP(){},
hQ:function hQ(){},
hR:function hR(){},
hS:function hS(){},
hT:function hT(a){this.a=a},
hU:function hU(a){this.a=a},
hV:function hV(){},
hW:function hW(a){this.a=a},
iX:function iX(){},
iY:function iY(){},
iZ:function iZ(a){this.a=a},
j_:function j_(){},
hK:function hK(){},
hL:function hL(){},
hM:function hM(){},
hH:function hH(){},
hI:function hI(){},
hJ:function hJ(){},
j4:function j4(a){this.a=a},
j5:function j5(a){this.a=a},
hC:function hC(){},
hD:function hD(){},
hE:function hE(a){this.a=a},
j7:function j7(a){this.a=a},
j8:function j8(a){this.a=a},
j9:function j9(a){this.a=a},
iO:function iO(){},
iP:function iP(a){this.a=a},
iQ:function iQ(a,b){this.a=a
this.b=b},
iR:function iR(a,b,c){this.a=a
this.b=b
this.c=c},
iU:function iU(a){this.a=a},
iV:function iV(a,b,c){this.a=a
this.b=b
this.c=c},
iW:function iW(a,b,c){this.a=a
this.b=b
this.c=c},
iT:function iT(a,b){this.a=a
this.b=b},
iS:function iS(a){this.a=a},
jv:function jv(a){this.a=a},
jw:function jw(a,b){this.a=a
this.b=b},
ju:function ju(a){this.a=a},
iH:function iH(){},
iI:function iI(a){this.a=a},
jo:function jo(){},
jq:function jq(a){this.a=a},
jr:function jr(a){this.a=a},
jp:function jp(){},
iA:function iA(){},
i2:function i2(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
i3:function i3(a){this.a=a},
i4:function i4(a){this.a=a},
ib:function ib(a,b,c){this.a=a
this.b=b
this.c=c},
ic:function ic(a){this.a=a},
id:function id(a){this.a=a},
ie:function ie(a,b){this.a=a
this.b=b},
ig:function ig(){},
ih:function ih(){},
ii:function ii(){},
ij:function ij(){},
i5:function i5(a){this.a=a},
i6:function i6(a){this.a=a},
i7:function i7(a,b){this.a=a
this.b=b},
i8:function i8(){},
i9:function i9(){},
ia:function ia(a,b,c){this.a=a
this.b=b
this.c=c},
i1:function i1(a,b){this.a=a
this.b=b},
iC:function iC(){},
iD:function iD(){},
il:function il(){},
im:function im(){},
io:function io(){},
is:function is(){},
it:function it(){},
iu:function iu(){},
iv:function iv(){},
iw:function iw(){},
ix:function ix(){},
iy:function iy(){},
iz:function iz(){},
ip:function ip(){},
iq:function iq(){},
ir:function ir(){},
hF:function hF(){},
jx:function jx(){},
j0:function j0(){},
iF:function iF(){},
iG:function iG(){},
N:function N(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.r=f
_.w=g},
d4:function d4(a){var _=this
_.a=a
_.b=!0
_.d=_.c=0},
hl:function hl(a,b,c){this.a=a
this.b=b
this.c=c},
hk:function hk(){},
c9:function c9(a,b){this.a=a
this.b=b},
oa(a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4="{MIN_SPEND}",a5=b4===B.c.aM(b4)?""+B.c.A(b4):A.j(b4),a6=A.mO(c0,b6)
if(b1>1){s=""+b1
r=!a7?"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u0645\u062a\u0639\u062f\u062f\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 (Strict Single Long Receipt Stitching & Anti-Merging Policy - AIR-61):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0645\u0639\u064a\u0627\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u062d\u0635\u0631\u0627\u064b]: \u064a\u064f\u0633\u0645\u062d \u0628\u062a\u0639\u062f\u062f \u0627\u0644\u0635\u0648\u0631 \u062d\u0635\u0631\u0627\u064b \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0645\u062b\u0644 \u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629 (Single Continuous Receipt) \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644 \u0646\u0638\u0631\u0627\u064b \u0644\u0637\u0648\u0644\u0647\u0627 (\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u0648\u0644 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u062a\u0631\u0648\u064a\u0633\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u062a\u0627\u0644\u064a \u0644\u0628\u0627\u0642\u064a \u0627\u0644\u0623\u0635\u0646\u0627\u0641\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u062e\u064a\u0631 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0646\u0647\u0627\u0626\u064a \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f).\n  * [\u0645\u0637\u0627\u0628\u0642\u0629 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629]: \u064a\u062c\u0628 \u0623\u0646 \u062a\u062a\u0637\u0627\u0628\u0642 \u0641\u064a \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0646\u0641\u0633 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0646\u0641\u0633 \u0627\u0644\u0641\u0631\u0639\u060c \u0646\u0641\u0633 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0640 POS\u060c \u0646\u0641\u0633 \u0627\u0644\u062a\u0627\u0631\u064a\u062e \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a\u060c \u0646\u0641\u0633 \u0646\u0648\u0639 \u0648\u0631\u0642 \u0627\u0644\u0643\u0627\u0634\u064a\u0631).\n  * [\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication)]: \u0639\u0646\u062f \u0627\u0644\u062a\u0642\u0627\u0637 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629\u060c \u0642\u062f \u064a\u0638\u0647\u0631 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u062e\u064a\u0631 \u0645\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u0623\u0648\u0644\u0649 \u0641\u064a \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u062b\u0627\u0646\u064a\u0629 \u0646\u062a\u064a\u062c\u0629 \u062a\u062f\u0627\u062e\u0644 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u061b \u064a\u062c\u0628 \u062d\u062a\u0645\u0627\u064b \u0639\u062f \u0627\u0644\u0635\u0646\u0641 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 \u0648\u0639\u062f\u0645 \u062a\u0643\u0631\u0627\u0631 \u0643\u0645\u064a\u062a\u0647 \u0623\u0648 \u0642\u064a\u0645\u062a\u0647 \u0645\u0637\u0644\u0642\u0627\u064b.\n  * [\u062d\u0638\u0631 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 (Zero Tolerance for Multi-Receipt Splicing)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0641\u0648\u0627\u062a\u064a\u0631 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0628\u0623\u0631\u0642\u0627\u0645 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0631\u0648\u064a\u0633\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629\u060c \u0641\u0647\u0630\u0647 \u0645\u062e\u0627\u0644\u0641\u0629 \u062c\u0633\u064a\u0645\u0629 \u0648\u062a\u0632\u0648\u064a\u0631\u061b \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b:\n    isValid = false\n    status = "rejected"\n    \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n    \u0648\u0644\u0627 \u062a\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0628\u0631\u0627\u0628\u0637 "+" \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a\u0627\u062a \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 \u0645\u0637\u0644\u0642\u0627\u064b.\n':"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0633\u0645\u0629 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 (Multi-Part & Complementary Receipts Stitching):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0627\u0644\u0646\u0645\u0637 1: \u0623\u062c\u0632\u0627\u0621 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629]: \u062a\u0645 \u0627\u0644\u062a\u0642\u0627\u0637\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644. \u0642\u0645 \u0628\u062f\u0645\u062c \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 \u0639\u0646\u062f \u0641\u0648\u0627\u0635\u0644 \u0627\u0644\u0635\u0648\u0631 (Cross-Seam Deduplication).\n  * [\u0627\u0644\u0646\u0645\u0637 2: \u0628\u0648\u0646\u0627\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629 / \u0628\u0648\u0646 \u0645\u0643\u0645\u0644 \u0644\u0646\u0641\u0633 \u0627\u0644\u0639\u0645\u064a\u0644 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (Complementary Receipts)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0628\u0648\u0646\u0627\u062a \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u064a\u0648\u0645 (\u0623\u062d\u062f\u0647\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0644\u0632\u064a\u0627\u062f\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 \u0648\u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0639\u0631\u0636):\n    - \u0627\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0641\u064a (receiptNumber) \u0628\u0631\u0627\u0628\u0637 " + " (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926").\n    - \u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0648\u0632\u0639\u0629 \u0639\u0628\u0631 \u062c\u0645\u064a\u0639 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 ('+s+' \u0635\u0648\u0631) \u0641\u064a \u0633\u0644\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u062c\u0645\u0639\u0629 \u0645\u062a\u0643\u0627\u0645\u0644\u0629 \u0641\u064a (extractedProducts).\n    - \u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0644\u0643\u0627\u0641\u0629 \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0628\u062f\u0642\u0629\u060c \u0648\u0637\u0628\u0651\u0642 \u0639\u0644\u064a\u0647 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635.\n    - \u0627\u0644\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0627\u0644\u064a\u062f\u0648\u064a\u0629 \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0647\u064a \u0647\u0648\u0627\u0645\u0634 \u062a\u0648\u0636\u064a\u062d\u064a\u0629 \u062a\u0646\u0638\u064a\u0645\u064a\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631 \u0648\u0644\u064a\u0633\u062a \u062a\u0632\u0648\u064a\u0631\u0627\u064b.\n'}else r=""
q=a6.dK(c2)
p=b7.length
s=p!==0
o=s?p:b9
if(o>0)n=s&&p<=25?"\u0642\u0627\u0626\u0645\u0629 \u0643\u0631\u0648\u062a \u0645\u0646\u062a\u062c\u0627\u062a/\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629: "+B.b.D(b7,", ")+".":'\u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 \u0643\u0627\u0641\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0625\u062c\u0645\u0627\u0644\u064a '+o+" \u0635\u0646\u0641 \u0645\u0633\u062c\u0644 \u0628\u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c). \u0627\u0628\u062d\u062b \u0639\u0646 \u0623\u064a \u0645\u0646\u062a\u062c \u062a\u0627\u0628\u0639 \u0644\u0644\u0639\u0644\u0627\u0645\u0629 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629."
else n=""
m=A.vi(c2,a6.a)
l=A.p6(c2)?'- \ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0648\u0627\u0644\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629 \u0627\u0644\u0639\u0627\u0645\u0629 (AIR-71 - \u062e\u0627\u0635\u0629 \u0628\u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632): \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a" \u0623\u0648 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629" \u062f\u0648\u0646 \u0630\u0643\u0631 \u0635\u0631\u064a\u062d \u0644\u0645\u0627\u0631\u0643\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" \u0648\u0644\u0645 \u064a\u0643\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629\u060c \u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647 \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false. \u0623\u064a \u0633\u0637\u0631 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0647\u0627 (isTargetCompany = true).':'- \ud83d\uded1 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 / \u0627\u0644\u0628\u0627\u0646\u062f\u0644 / \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062c\u0645\u0639\u0629: \u0647\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0639\u0627\u062f\u064a\u0629. \u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c \u0643\u0644 \u0633\u0637\u0631 \u0645\u0646\u062a\u062c \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a extractedProducts \u062f\u0648\u0646 \u062d\u0630\u0641 \u0623\u0648 \u062f\u0645\u062c. \u0623\u064a \u0633\u0637\u0631 \u064a\u0643\u0648\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0623\u0648 \u0627\u0633\u0645\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a "'+c2+'" \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 (isTargetCompany = true) \u0648\u064a\u064f\u062d\u062a\u0633\u0628 \u0633\u0639\u0631\u0647 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 \u0636\u0645\u0646 targetCompanyTotal\u060c \u062d\u062a\u0649 \u0644\u0648 \u0643\u0627\u0646 \u0627\u0633\u0645\u0647 \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a". \u0642\u0627\u0639\u062f\u0629 AIR-71 \u062e\u0627\u0635\u0629 \u0628\u062d\u0645\u0644\u0627\u062a \u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632 \u0641\u0642\u0637 \u0648\u0644\u0627 \u062a\u0646\u0637\u0628\u0642 \u0647\u0646\u0627.'
k=m.length!==0?'\ud83c\udff7\ufe0f \u062d\u0648\u0643\u0645\u0629 \u062a\u0641\u0643\u064a\u0643 \u0648\u062a\u0648\u0631\u064a\u062b \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 (Umbrella Sub-Brands Inheritance - AIR-59):\n- \u0646\u0638\u0631\u0627\u064b \u0644\u0623\u0646 \u0623\u0646\u0638\u0645\u0629 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 (POS) \u0641\u064a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u062a\u0637\u0628\u0639 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0641\u0642\u0637 \u062f\u0648\u0646 \u0627\u0633\u0645 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0642\u0627\u0628\u0636\u0629 "'+c2+'":\n- \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0648\u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0641\u064a \u0647\u0630\u0647 \u0627\u0644\u062d\u0645\u0644\u0629 \u062a\u0634\u0645\u0644 \u0635\u0631\u0627\u062d\u0629\u064b:\n  ['+B.b.D(m,"\u060c ")+"]\n- \u26a0\ufe0f \u0625\u0644\u0632\u0627\u0645 \u0642\u0637\u0639\u064a \u0644\u0646\u0645\u0648\u0630\u062c \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a: \u0623\u064a \u0635\u0646\u0641 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0623\u064a\u0627\u064b \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0627\u0644: \u0635\u0627\u0628\u0648\u0646 \u0623\u0648 \u0633\u0627\u0626\u0644 \u0623\u0648 \u0634\u0627\u0645\u0628\u0648 \u0623\u0648 \u0645\u0633\u062d\u0648\u0642 \u0623\u0648 \u0645\u0646\u0627\u062f\u064a\u0644 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0642\u0627\u0626\u0645\u0629 \u0623\u0639\u0644\u0627\u0647 \u0645\u062b\u0644: "+A.ev(m,0,A.by(3,"count",t.S),A.x(m).c).D(0,"\u060c ")+') \u0647\u0648 \u0635\u0646\u0641 \u0634\u0631\u0639\u064a \u0648\u0623\u0635\u064a\u0644 \u0648\u0645\u0639\u062a\u0645\u062f \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0628\u0646\u0633\u0628\u0629 100% (\u0639\u064a\u0651\u0646: isTargetCompany = true)\u060c \u0648\u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c\u0647 \u0641\u0648\u0631\u0627\u064b \u0641\u064a (extractedProducts) \u0648\u062c\u0645\u0639 \u0642\u064a\u0645\u062a\u0647 \u0641\u064a (targetCompanyTotal) \u0648\u062a\u0637\u0628\u064a\u0642 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635 \u0639\u0644\u064a\u0647 \u062f\u0648\u0646 \u0623\u064a \u0627\u0633\u062a\u0628\u0639\u0627\u062f.\n':""
if(b6.length!==0){j=new A.cW(b6,A.x(b6).i("cW<1>")).ge7().ah(0,new A.jI(),t.N).D(0,"\n")
i=B.a.h(c2.toLowerCase(),"unilever")||B.a.h(c2,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631")||B.b.u(b6,new A.jJ())?'1. [\u062d\u0627\u0631\u0633 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0643\u0644 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a \u0644\u0644\u0639\u0628\u0648\u0629 (Physical Packaging & Form Guard)]:\n   - **\u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 (Roll-on / Stick \u0628\u062d\u062c\u0645 50 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0631\u0648\u0644 \u0623\u0648\u0646 / \u0631\u0648\u0648\u0644 / \u0633\u062a\u064a\u0643 (\u0645\u062b\u0644 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627 \u0631\u0648\u0644 \u0627\u0648\u0646" \u0623\u0648 "\u0627\u0643\u0633 \u0631\u0648\u0644 \u0627\u0648\u0646" 50 \u0645\u0644) \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0644 \u0634\u0631\u0627\u0621 2 \u0631\u0648\u0644 \u0623\u0648\u0646 -> \u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0645\u0637\u0644\u0642\u0627\u064b \u0645\u0637\u0627\u0628\u0642\u062a\u0647 \u0645\u0639 \u0623\u064a \u0642\u0627\u0639\u062f\u0629 \u062a\u062e\u0635 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0645\u062b\u0644 \u0639\u0631\u0648\u0636 \u0627\u0644\u0640 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646) \u062d\u062a\u0649 \u0644\u0648 \u062a\u0636\u0645\u0646\u062a \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0633\u0645 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627" \u0623\u0648 "\u0623\u0643\u0633" \u0623\u0648 "\u062d\u0631\u064a\u0645\u064a" \u0623\u0648 "\u0631\u062c\u0627\u0644\u064a".\n   - **\u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (Aerosol Bodyspray \u0628\u062d\u062c\u0645 150 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0627\u0633\u0628\u0631\u0627\u064a / \u0628\u062e\u0627\u062e \u0645\u0632\u064a\u0644 \u0639\u0631\u0642 \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0639\u0631\u0648\u0636 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0623\u0648 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646/\u0627\u0644\u0634\u0631\u0646\u0643 \u0627\u0644\u0645\u0632\u062f\u0648\u062c)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0645\u0646 \u0645\u0637\u0627\u0628\u0642\u0629 \u0639\u0631\u0648\u0636 \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646.\n   - **\u0627\u0644\u0634\u0627\u0645\u0628\u0648 \u0648\u0627\u0644\u0628\u0644\u0633\u0645 (400 \u0645\u0644 \u0648 360 \u0645\u0644)**: \u0639\u0628\u0648\u0627\u062a \u062a\u0631\u064a\u0632\u064a\u0645\u064a 400 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u062a\u0631\u064a\u0632\u064a\u0645\u064a (2 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 250 \u0645\u0644). \u0639\u0628\u0648\u0627\u062a \u0643\u0644\u064a\u0631 360 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u0643\u0644\u064a\u0631 (1 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 90 \u0645\u0644).\n   - **\u0645\u0639\u062c\u0648\u0646 \u0627\u0644\u0623\u0633\u0646\u0627\u0646 \u0648\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0628\u0639\u062f\u0629**: \u0623\u064a \u0645\u0646\u062a\u062c \u0645\u0639\u062c\u0648\u0646 \u0623\u0633\u0646\u0627\u0646 (\u0645\u062b\u0644 \u0633\u0646\u0633\u0648\u062f\u0627\u064a\u0646 \u0623\u0648 \u0633\u064a\u062c\u0646\u0627\u0644 \u063a\u064a\u0631 \u0645\u0634\u0631\u0648\u0637) \u0623\u0648 \u0645\u0646\u0638\u0641\u0627\u062a (\u0645\u062b\u0644 \u0643\u0644\u0648\u0631\u0643\u0633) \u064a\u064f\u0633\u062a\u0628\u0639\u062f \u0643\u0644\u064a\u0627\u064b \u0648\u0644\u0627 \u064a\u064f\u0645\u0646\u062d \u0623\u064a \u0647\u062f\u0627\u064a\u0627.\n   - **\u062d\u0632\u0645 \u0627\u0644\u0628\u0646\u062f\u0644 \u0627\u0644\u0645\u0632\u062f\u0648\u062c\u0629 \u0648\u0627\u0644\u0634\u0631\u0646\u0643 (Twin Bundles)**: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0635\u0646\u0641 \u062d\u0632\u0645\u0629 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0634\u0631\u0646\u0643 (\u0645\u062b\u0644 \u0639\u0628\u0648\u0629 \u0623\u0643\u0633 2 \u0642\u0637\u0639\u0629 \u0623\u0648 \u0633\u0639\u0631 335 \u062c.\u0645 \u0628\u0635\u0627\u0641\u064a 270 \u062c.\u0645\u060c \u0623\u0648 \u0631\u064a\u0643\u0633\u0648\u0646\u0627 150 \u0645\u0644 275 \u062c.\u0645\u060c \u0623\u0648 \u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 400 \u0645\u0644 \u0643\u0648\u062f 6221155612182\u060c \u0623\u0648 \u0635\u0627\u0646\u0633\u064a\u0644\u0643 \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 350 \u0645\u0644 \u0643\u0648\u062f 6221155611154 \u0628\u0633\u0639\u0631 184 \u062c.\u0645\u060c \u0623\u0648 \u0623\u064a \u0635\u0646\u0641 \u064a\u062a\u0636\u0645\u0646 \u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645 \u0645\u0639\u0627\u064b \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631)\u060c \u064a\u064f\u0639\u0627\u0645\u0644 \u0627\u0644\u0635\u0646\u0641 \u0643\u0640 (2 \u0642\u0637\u0639\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629) \u0648\u064a\u0637\u0627\u0628\u0642 \u0641\u0648\u0631\u0627\u064b \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0640 2 \u0642\u0637\u0639\u0629 \u0648\u062a\u0645\u0646\u062d \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0642\u0631\u0631\u0629 \u0645\u0628\u0627\u0634\u0631\u0629 \u062d\u062a\u0649 \u0644\u0648 \u0637\u064f\u0628\u0639\u062a \u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0641\u064a \u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n   - **\u062d\u0638\u0631 \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (Single Large Bottle Invariant - AIR-63)**: \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (\u0628\u062d\u062c\u0645 600 \u0645\u0644\u060c 700 \u0645\u0644\u060c 900 \u0645\u0644\u060c 1 \u0644\u062a\u0631\u060c \u0645\u062b\u0644 "\u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648 600\u0645\u0644" \u0623\u0648 "\u0643\u0644\u064a\u0631 600\u0645\u0644" \u0623\u0648 "\u0635\u0627\u0646\u0633\u064a\u0644\u0643 700\u0645\u0644") \u0647\u064a \u0639\u0628\u0648\u0627\u062a \u0641\u0631\u062f\u064a\u0629 \u0639\u0627\u062f\u064a\u0629 \u062a\u0628\u0627\u0639 \u0628\u0633\u0639\u0631 \u0645\u0631\u062a\u0641\u0639 \u0628\u0637\u0628\u064a\u0639\u062a\u0647\u0627 (200-350 \u062c.\u0645 \u0644\u0644\u0639\u0628\u0648\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0645\u0639\u0627\u0645\u0644\u062a\u0647\u0627 \u0643\u062d\u0632\u0645 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u062a\u0647\u0627 (quantity) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0633\u0639\u0631\u0647\u0627 \u0627\u0644\u0645\u0631\u062a\u0641\u0639 \u0637\u0627\u0644\u0645\u0627 \u0644\u0645 \u064a\u0630\u0643\u0631 \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0635\u0631\u0627\u062d\u0629 \u0623\u0646\u0647 \u0639\u0631\u0636 \u0645\u0632\u062f\u0648\u062c (\u0645\u062b\u0644 "\u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645" \u0623\u0648 "\u0639\u0631\u0636 2\u0642" \u0623\u0648 "\u0628\u0627\u0646\u062f\u0644"). \u0634\u0631\u0627\u0621 1 \u0639\u0628\u0648\u0629 600 \u0645\u0644 = 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637 \u0648\u062a\u0645\u0646\u062d \u0641\u0631\u0635\u0629/\u0647\u062f\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637.\n':'1. [\u062d\u0648\u0643\u0645\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0633\u0644\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062a\u0627\u0645]:\n   - \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" (\u0633\u0648\u0627\u0621 \u0623\u0644\u0628\u0627\u0646\u060c \u0632\u0628\u0627\u062f\u064a\u060c \u062d\u0644\u064a\u0628\u060c \u0623\u062c\u0628\u0627\u0646\u060c \u0639\u0635\u0627\u0626\u0631\u060c \u0628\u0642\u0648\u0644\u064a\u0627\u062a\u060c \u0625\u0644\u062e) \u0648\u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u062a\u064f\u062f\u0631\u062c \u0641\u064a (extractedProducts) \u0648\u062a\u062d\u0633\u0628 \u0641\u064a (targetCompanyTotal).\n   - \u0641\u064a \u0639\u0631\u0648\u0636 \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a (by_spend): \u064a\u064f\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0635\u0627\u0641\u064a \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0644\u0645\u0642\u0627\u0631\u0646\u062a\u0647 \u0628\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628.\n'
h="- \u0645\u062d\u0631\u0643 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0648\u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Promotional Rules Engine):\n"+j+"\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a (Strict Dynamic Rules & Tenant Isolation):\n"+i+'\n2. \u0627\u0641\u062d\u0635 \u0628\u062f\u0642\u0629 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0639 \u0645\u0631\u0627\u0639\u0627\u0629 \u0643\u0627\u0641\u0629 \u0627\u0644\u0627\u062e\u062a\u0644\u0627\u0641\u0627\u062a \u0627\u0644\u0625\u0645\u0644\u0627\u0626\u064a\u0629 \u0648\u0627\u0644\u0637\u0628\u0627\u0639\u064a\u0629 \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n3. [\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062a\u0632\u0627\u0645\u0646\u0629 (Multi-Offer Bundling)]: \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0623\u0635\u0646\u0627\u0641\u0627\u064b \u062a\u062d\u0642\u0642 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a \u0645\u062e\u062a\u0644\u0641 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0642\u0645 \u0628\u062a\u0636\u0645\u064a\u0646 \u0643\u0627\u0641\u0629 \u0645\u0639\u0631\u0641\u0627\u062a \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0641\u064a \u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0644: ["rule_3", "rule_5"])\u060c \u0648\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0643\u0627\u0641\u0622\u062a \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629 \u0641\u064a (matchedRewardAmount)\u060c \u0648\u0643\u062a\u0627\u0628\u0629 \u0645\u0644\u062e\u0635 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0641\u064a (matchedRewardValue).\n4. [\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 \u0623\u0648\u0644\u0627\u064b]: \u0625\u0630\u0627 \u0627\u0646\u0637\u0628\u0642\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0623\u0648 \u0646\u0641\u0633 \u0645\u0628\u0644\u063a \u0627\u0644\u0625\u0646\u0641\u0627\u0642\u060c \u0627\u0628\u062f\u0623 \u0628\u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0630\u0627\u062a \u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 (\u0627\u0644\u0641\u0648\u0627\u062a\u0634\u0631 \u0628\u0642\u064a\u0645\u062a\u0647 \u0627\u0644\u0646\u0642\u062f\u064a\u0629\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0639\u064a\u0646\u064a\u0629 \u0628\u0642\u064a\u0645\u062a\u0647\u0627 \u0641\u064a \u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0628\u062f\u0648\u0646 \u0642\u064a\u0645\u0629 \u062a\u0623\u062a\u064a \u0628\u0639\u062f\u0647\u0627 \u0645\u0631\u062a\u0628\u0629 \u0628\u0627\u0644\u0645\u0633\u062a\u0648\u0649 \u0627\u0644\u0623\u0639\u0644\u0649). \u0627\u0645\u0646\u062d\u0647\u0627 \u062b\u0645 \u0627\u062e\u0635\u0645 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0630\u064a \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647\u060c \u0648\u0644\u0627 \u062a\u064f\u0645\u0646\u062d \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0623\u0642\u0644 \u0625\u0644\u0627 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0645\u062a\u0628\u0642\u064a \u0641\u0642\u0637. \u0644\u0627 \u062a\u062c\u0645\u0639 \u0623\u0628\u062f\u0627\u064b \u0647\u062f\u064a\u0629 \u0623\u0642\u0644 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0628\u0644\u063a (\u0645\u062b\u0627\u0644: 627 \u062c.\u0645 \u0645\u0639 \u0642\u0648\u0627\u0639\u062f 450 \u0648350 \u0648150 = \u0641\u0648\u0627\u062a\u0634\u0631 \u0642\u0627\u0639\u062f\u0629 450 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 + \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0627\u0642\u064a 177\u060c \u0648\u0644\u064a\u0633 4 \xd7 \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150).\n5. [\u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u062a\u062a\u064a\u062d \u0627\u0644\u0645\u0636\u0627\u0639\u0641\u0629\u060c \u0627\u062d\u0633\u0628 \u0639\u062f\u062f \u0645\u0631\u0627\u062a \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0639\u0631\u0636 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0623\u0648 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u062a\u0627\u062d\u0629 \u0644\u0647\u0627 \u0641\u0642\u0637 (\u0628\u0639\u062f \u062e\u0635\u0645 \u0645\u0627 \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629) \u0648\u0627\u0636\u0631\u0628 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629 \u0628\u0639\u062f\u062f \u0627\u0644\u0645\u0631\u0627\u062a.\n6. \u0642\u0645 \u0628\u062a\u0639\u0628\u0626\u0629 \u062d\u0642\u0644 (matchedRuleId) \u0628\u0645\u0639\u0631\u0641 \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0623\u0648\u0644\u0649\u060c \u0648(matchedRuleTitle) \u0628\u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0642\u0627\u0639\u062f\u0629\u060c \u0648(matchedRewardType) \u0628\u0646\u0648\u0639 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629.\n7. [\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0633\u062a\u0647\u0644\u0627\u0643 \u0627\u0644\u0643\u0645\u064a\u0627\u062a]: \u0643\u0644 \u0635\u0646\u0641 \u064a\u0637\u0627\u0628\u0642 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0627\u0645\u062a\u0647 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0648\u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0641\u0642\u0637\u060c \u0648\u062a\u064f\u062e\u0635\u0645 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0633\u062a\u0647\u0644\u0643\u0629 \u0641\u0648\u0631\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0629 \u0644\u0645\u0646\u0639 \u0627\u062d\u062a\u0633\u0627\u0628 \u0646\u0641\u0633 \u0627\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636.\n8. \u0625\u0630\u0627 \u0644\u0645 \u062a\u0646\u0637\u0628\u0642 \u0623\u064a \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f\u060c \u0627\u062a\u0631\u0643 \u062d\u0642\u0644 (matchedRuleId) \u0641\u0627\u0631\u063a\u0627\u064b "" \u0648\u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 \u0641\u0627\u0631\u063a\u0629 [].\n'}else h=""
if(b8.length!==0){s=A.x(b8)
g="- \u062f\u0644\u064a\u0644 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0627\u0644\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0647\u064a\u0643\u0644\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 (Store Branches & POS Signatures):\n"+new A.D(b8,s.i("a(1)").a(new A.jK()),s.i("D<1,a>")).D(0,"\n")+'\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0648\u0642\u0648\u0627\u0639\u062f \u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f (Mandatory Branch Matching Rules):\n1. [\u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0644\u0642\u0629 \u0631\u0642\u0645 1]: \u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0648\u0631\u0642\u0645 \u0627\u0644\u0640 POS \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "Store: 224" \u0623\u0648 "Store: 243" \u0623\u0648 "POS: 224" \u0623\u0648 \u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 \u0636\u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u0639\u0627\u0645\u0644\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0645\u062b\u0644 "93/3/224/...") \u0645\u0639 \u062f\u0644\u064a\u0644 \u0623\u0643\u0648\u0627\u062f \u0648\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n2. [\u062a\u062c\u0627\u0647\u0644 \u0646\u0635\u0648\u0635 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0648\u0627\u0644\u0627\u0641\u062a\u062a\u0627\u062d\u0627\u062a \u0641\u064a \u0627\u0644\u062a\u0630\u064a\u064a\u0644]: \u0644\u0627 \u062a\u0633\u062a\u062e\u062f\u0645 \u0623\u0628\u062f\u0627\u064b \u0627\u0644\u0639\u0628\u0627\u0631\u0627\u062a \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 \u0623\u0633\u0641\u0644\u0647\u0627 (\u0645\u062b\u0644: "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 \u0645\u062f\u064a\u0646\u0629 \u0628\u062f\u0631" \u0623\u0648 "\u0632\u0648\u0631\u0648\u0627 \u0641\u0631\u0639\u0646\u0627 \u0627\u0644\u062c\u062f\u064a\u062f") \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0641\u0631\u0639\u061b \u0641\u0647\u0630\u0647 \u0625\u0639\u0644\u0627\u0646\u0627\u062a \u062a\u0633\u0648\u064a\u0642\u064a\u0629 \u0639\u0627\u0645\u0629 \u0644\u062c\u0645\u064a\u0639 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0644\u064a\u0633\u062a \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0630\u064a \u0623\u0635\u062f\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629. \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0627\u0644\u0645\u0635\u062f\u0631 \u0647\u0648 \u0627\u0644\u0645\u0643\u062a\u0648\u0628 \u0641\u064a \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 (Store Code / POS).\n3. [\u0627\u0644\u0646\u062a\u064a\u062c\u0629]: \u0625\u0630\u0627 \u062a\u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639 \u0623\u064a \u0641\u0631\u0639 \u0645\u0646 \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0641\u064a \u0627\u0644\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0627\u0644: Store 224 \u064a\u0637\u0627\u0628\u0642 \u0641\u0631\u0639 \u0639\u062c\u0645\u064a \u0633\u062a\u0627\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f)\u060c \u0641\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 (isBranchMatched = true) \u0648\u062a\u0639\u064a\u064a\u0646 (branchDetected = \u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0644\u0643\u0648\u062f).\n'}else g=""
if(B.a.k(c1).length!==0){s=B.a.a6(c1,A.f("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
f=A.x(s)
e=f.i("D<1,a>")
e=new A.D(s,f.i("a(1)").a(new A.jL()),e).O(0,e.i("i(u.E)").a(new A.jM()))
d=A.p(e,e.$ti.i("e.E"))
c=d.length>1?"\u062a\u0634\u0645\u0644 \u0623\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0622\u062a\u064a\u0629: ["+B.b.D(d," \u0623\u0648 ")+"] (\u0623\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u064a \u0633\u0644\u0633\u0644\u0629 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0645\u0639\u062a\u0645\u062f\u0629 \u0648\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647\u0627 \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629)":'"'+c1+'"'
s=!b2&&a9.length!==0
f="- \u0627\u0644\u0633\u0644\u0633\u0644\u0629/\u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0644\u062d\u0645\u0644\u0629: "+c
b=s?f+".\n- \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u062d\u0635\u0631\u0627\u064b \u0644\u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636: ["+B.b.D(a9,"\u060c ")+"].\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u0633\u0644\u0633\u0644\u0629: \u0627\u0641\u062d\u0635 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 (Store ID / POS) \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646\u0647 \u0623\u0648 \u0631\u0642\u0645\u0647 \u0641\u064a (branchDetected). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u062d\u062f \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 \u0623\u0648 \u062a\u062d\u0645\u0644 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0644\u0641\u0631\u0639 \u0645\u0639\u062a\u0645\u062f\u060c \u062d\u062f\u062f (isBranchMatched = true). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 ("+B.b.D(d," \u0623\u0648 ")+"), \u0641\u0644\u0627 \u062a\u0639\u062a\u0628\u0631\u0647\u0627 \u0623\u0628\u062f\u0627\u064b \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0644 \u062d\u062f\u062f (isBranchMatched = true) \u0637\u0627\u0644\u0645\u0627 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639\u062a\u0645\u062f.\n"+g+"\n":f+" (\u0643\u0627\u0641\u0629 \u0627\u0644\u0641\u0631\u0648\u0639 \u0645\u0634\u0645\u0648\u0644\u0629).\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639: \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected)\u060c \u0648\u062d\u062f\u062f (isBranchMatched = true) \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629.\n"+g+"\n"}else b=g.length!==0?g:""
b+='\n- \u0645\u0635\u062f\u0631 \u0627\u0644\u0641\u0631\u0639 (branchDetected): \u062e\u0630 \u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 (\u0636\u0645\u0646 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Store/POS) \u0623\u0648 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u0642\u0637\u060c \u0648\u0644\u0627 \u062a\u0623\u062e\u0630\u0647 \u0623\u0628\u062f\u0627\u064b \u0645\u0646 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0623\u0648 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 ...").\n'
if(a8){a=b3>0?" \u0628\u062d\u062f \u0623\u0642\u0635\u0649 "+b3+" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629":""
if(b5==="quantity")a0="- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0637\u0631\u062f\u064a\u0627\u064b \u0645\u0639 \u062a\u0643\u0631\u0627\u0631 \u0648\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0646\u062a\u062c \u0627\u0644\u0645\u0634\u0631\u0648\u0637 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0627\u0644: \u0634\u0631\u0627\u0621 1 \u0642\u0637\u0639\u0629 = 1 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u0629\u060c \u0634\u0631\u0627\u0621 2 \u0642\u0637\u0639\u0629 = 2 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u062a\u0627\u0646\u060c \u0634\u0631\u0627\u0621 3 \u0642\u0637\u0639 = 3 \u0647\u062f\u0627\u064a\u0627/\u0641\u0631\u0635)"+a+".\n"
else a0=b5==="spend"?"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0648\u0627\u0644\u0644\u0639\u0628 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0628\u0644\u063a: \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0647\u0648 "+a5+" \u062c.\u0645. \u0643\u0644 \u0645\u0636\u0627\u0639\u0641 \u0644\u0647\u0630\u0627 \u0627\u0644\u0645\u0628\u0644\u063a \u0645\u0646 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u064a\u0645\u0646\u062d \u0627\u0644\u0639\u0645\u064a\u0644 \u0641\u0631\u0635\u0629 \u0625\u0636\u0627\u0641\u064a\u0629"+a+".\n":"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0641\u0648\u0631\u064a\u0629 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062a\u0636\u0627\u0639\u0641 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0642\u064a\u0645\u0629 \u0627\u0644\u0634\u0631\u0627\u0621 ("+a5+" \u062c.\u0645)"+a+".\n"}else a0=""
a1=a7?'- [\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628]: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0639\u0644\u0649 \u0628\u0648\u0646\u064a\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u064a\u0646 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0648\u0627\u0644\u064a\u0648\u0645 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (\u0623\u062d\u062f\u0647\u0645\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 \u0645\u062f\u0648\u0646 \u0639\u0644\u064a\u0647 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629"): \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645\u064a \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0645\u062f\u0645\u062c\u064a\u0646 \u0628\u0641\u0627\u0635\u0644 " + " \u0641\u064a (receiptNumber) (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926")\u060c \u0648\u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0645\u0646 \u0643\u0644\u0627 \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0641\u064a (extractedProducts)\u060c \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0645\u062c\u0645\u0648\u0639 \u0642\u064a\u0645\u062a\u0647\u0645\u0627 \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0641\u064a (targetCompanyTotal) (\u0645\u062b\u0627\u0644: 751.00 + 55.00 = 806.00 \u062c.\u0645)\u060c \u0648\u0637\u0628\u0651\u0642 \u0627\u0644\u0639\u0631\u0636 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0639\u0644\u0649 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a.':'- [\u0645\u0639\u064a\u0627\u0631 \u0646\u0632\u0627\u0647\u0629 \u0648\u0627\u0633\u062a\u0642\u0644\u0627\u0644\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 - AIR-61]:\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u062f\u0645\u062c \u0623\u0648 \u062c\u0645\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0646\u0641\u0635\u0644 (\u0633\u0648\u0627\u0621 \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0645\u0627 \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u0623\u0648 \u062a\u0645 \u0631\u0641\u0639\u0647\u0645\u0627 \u0643\u0623\u062c\u0632\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629) \u0644\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0642\u064a\u0645\u0629 \u0623\u0648 \u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0625\u0646\u0641\u0627\u0642.\n  * \u0643\u0644 \u0645\u0637\u0627\u0644\u0628\u0629 \u0623\u0648 \u0645\u0639\u0627\u0645\u0644\u0629 \u064a\u062c\u0628 \u0623\u0646 \u062a\u0633\u062a\u0646\u062f \u0625\u0644\u0649 [\u0641\u0627\u062a\u0648\u0631\u0629 \u0643\u0627\u0634\u064a\u0631 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629 \u0628\u0630\u0627\u062a\u0647\u0627] \u0628\u0631\u0623\u0633 \u0648\u0627\u062d\u062f\u0629 \u0648\u0631\u0642\u0645 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f \u0648\u062a\u0627\u0631\u064a\u062e \u0648\u062a\u0648\u0642\u064a\u062a \u0648\u0627\u062d\u062f \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0648\u0627\u062d\u062f.\n  * \u0625\u0630\u0627 \u0638\u0647\u0631 \u0641\u064a \u0627\u0644\u0635\u0648\u0631\u0629 \u0623\u0648 \u0627\u0644\u0645\u0631\u0641\u0642\u0627\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0628\u0623\u0631\u0642\u0627\u0645 \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629: \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b isValid = false\u060c \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0642\u064a\u0645\u0647\u0645\u0627\u060c \u0648\u0644\u0627 \u062a\u0636\u0639 \u0641\u0627\u0635\u0644 "+" \u0641\u064a \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n  * \u0627\u0644\u0627\u0633\u062a\u062b\u0646\u0627\u0621 \u0627\u0644\u0648\u062d\u064a\u062f \u0644\u0644\u0635\u0648\u0631 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0647\u0648: \u0627\u0644\u062a\u0642\u0627\u0637 [\u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629] \u0627\u0644\u062a\u064a \u0644\u0627 \u064a\u062a\u0633\u0639 \u0644\u0647\u0627 \u0643\u0627\u062f\u0631 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u060c \u0645\u0639 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u062a\u0627\u0645 \u0644\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication).'
if(B.a.k(b0).length!==0){s=A.n(b0,"{TARGET_COMPANY}",c2)
f=B.b.D(a6.em(c0),", ")
s=A.n(s,"{REQUIRED_PRODUCTS}",f)
s=A.n(s,"{RETAIL_CHAIN}",c1)
f=B.b.D(a9,", ")
a2=A.n(s,"{BRANCHES}",f)
if(b4>0)a2=A.n(a2,a4,a5)
else{s=A.f("\\n?-?\\s*\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u064a\u062c\u0628 \u0623\u0646 \u064a\u0644\u0628\u064a \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649\\s*\\{MIN_SPEND\\}[^\\n]*",!0,!1)
s=A.n(a2,s,"")
a2=A.n(s,a4,"0")}a3=a2+("\n\u062a\u0646\u0628\u064a\u0647\u0627\u062a \u0625\u0636\u0627\u0641\u064a\u0629 \u0647\u0627\u0645\u0629 \u062c\u062f\u0627\u064b:\n1. \u0627\u0628\u062d\u062b \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 (Date / \u0627\u0644\u062a\u0627\u0631\u064a\u062e) \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647 \u0628\u0648\u0636\u0648\u062d \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n2. \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Transaction ID \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0639\u0645\u0644\u064a\u0629 \u0641\u064a \u062d\u0642\u0644 receiptNumber (\u0645\u062b\u0627\u0644: TP0001000420897 \u0623\u0648 07611-019260005484 \u0623\u0648 120001000420897). \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647. \u0648\u0644\u0648 \u0627\u0644\u0631\u0642\u0645 \u0627\u0644\u0645\u062e\u062a\u0635\u0631 \u0647\u0648 \u0627\u0644\u0645\u0648\u062c\u0648\u062f \u0628\u0633\u060c \u0627\u0643\u062a\u0628 \u0627\u0644\u0631\u0642\u0645 \u0645\u0646 \u063a\u064a\u0631 \u0643\u0644\u0645\u0629 Trans \u0642\u0628\u0644\u0647 (203 \u0645\u0634 Trans:203). \u0625\u064a\u0627\u0643 \u0648\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 \u0627\u0644\u0628\u0637\u0627\u0642\u0629 \u0627\u0644\u0636\u0631\u064a\u0628\u064a\u0629 (\u0628.\u0636 / Tax ID) \u0623\u0648 \u0627\u0644\u0633\u062c\u0644 \u0627\u0644\u062a\u062c\u0627\u0631\u064a (\u0633.\u062a / CR) \u0643\u0631\u0642\u0645 \u0644\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n3. \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u062f\u0642\u0629.\n"+b+"\n"+n+"\n"+q+"\n"+h+"\n"+a0+r+"\n\n"+k+'\n\ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n- \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n- \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n- \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n  * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n'+l+'\n- \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n\ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n- \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n- \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n\n\ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n- [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n- [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n'+a1+'\n- [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n- [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n- [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n- \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n- [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n  * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n  * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n  * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n- \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628 \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645\u060c \u0648\u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645\u060c \u0648\u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645\u060c \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n- \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n\n\u062a\u0623\u0643\u062f \u0645\u0646 \u0625\u0631\u062c\u0627\u0639 \u0627\u0644\u0646\u062a\u064a\u062c\u0629 \u0628\u0635\u064a\u063a\u0629 JSON \u0627\u0644\u0645\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0627\u0644\u062d\u0642\u0648\u0644 \u0627\u0644\u0645\u0641\u0631\u0648\u0636\u0629:\nisValid (boolean), receiptNumber (string), targetCompanyTotal (number), receiptDate (string), receiptTime (string), storeChainDetected (string), branchDetected (string), isBranchMatched (boolean), isHandwritten (boolean), isThermalPosReceipt (boolean), isTampered (boolean), isScreenCapture (boolean), chancesEarned (integer), message (string).\n')}else a3='        \u0623\u0646\u062a \u0645\u0633\u0627\u0639\u062f \u0630\u0643\u064a \u0648\u0645\u062f\u0642\u0642 \u0645\u0627\u0644\u064a \u0648\u0623\u0645\u0646\u064a \u0641\u0627\u0626\u0642 \u0627\u0644\u062f\u0642\u0629 \u0645\u062a\u062e\u0635\u0635 \u0641\u064a \u0641\u062d\u0635 \u0648\u062a\u062f\u0642\u064a\u0642 \u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a \u0648\u0643\u0634\u0641 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0644\u0639\u0631\u0648\u0636 "'+c2+'".\n        \u0642\u0645 \u0628\u062a\u062d\u0644\u064a\u0644 \u0635\u0648\u0631\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0645\u0631\u0641\u0642\u0629 \u0641\u0648\u0631\u064a\u0627\u064b \u0648\u0628\u0623\u0642\u0635\u0649 \u0633\u0631\u0639\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u062a\u0627\u0644\u064a\u0629:\n        \n        1. "\u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639": \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0633\u0644\u0633\u0644\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0641\u064a (storeChainDetected)\u060c \u0648\u0627\u0633\u0645 \u0623\u0648 \u0631\u0642\u0645 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected).\n        '+b+'\n        2. "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" (Receipt Number \u0623\u0648 Transaction ID). \u0642\u062f \u064a\u0643\u0648\u0646 \u0631\u0642\u0645 \u0627\u0644\u0628\u0648\u0646 \u0623\u0648 \u0627\u0644\u062a\u0631\u0643\u064a\u0628\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u0627\u0644\u0623\u0639\u0644\u0649 \u0623\u0648 \u0627\u0644\u0623\u0633\u0641\u0644 (\u0645\u062b\u0627\u0644: 295/8/211/220726)\u060c \u0627\u0628\u062d\u062b \u0639\u0646\u0647 \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647. \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647. \u0648\u0644\u0648 \u0627\u0644\u0631\u0642\u0645 \u0627\u0644\u0645\u062e\u062a\u0635\u0631 \u0647\u0648 \u0627\u0644\u0645\u0648\u062c\u0648\u062f \u0628\u0633\u060c \u0627\u0643\u062a\u0628 \u0627\u0644\u0631\u0642\u0645 \u0645\u0646 \u063a\u064a\u0631 \u0643\u0644\u0645\u0629 Trans \u0642\u0628\u0644\u0647 (203 \u0645\u0634 Trans:203).\n        3. "\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621" (Receipt Date). \u0627\u0633\u062a\u062e\u0631\u062c \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u064a\u0648\u0645 \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n        4. '+n+"\n        5. "+q+"\n        6. "+h+"\n        7. \u0627\u062d\u0633\u0628 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0624\u0647\u0644 \u0644\u0644\u062d\u0645\u0644\u0629 \u0641\u064a \u062d\u0642\u0644 (targetCompanyTotal).\n        8. "+a0+r+"\n        \n        "+k+'\n        \ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n        - \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n        - \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n        - \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n          * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n          * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n        - \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n        \ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n        - \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n        - \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n        \n        \ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n        - [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n        - [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n        '+a1+'\n        - [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n        - [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n        - [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n        \n        \u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n        - [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n          * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n          * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n          * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n        - \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628:\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 198).\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0642\u0628\u0644 \u0627\u0644\u062e\u0635\u0645 \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 230).\n          * \u0648\u0636\u0639 \u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 32).\n          * \u0648\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u062f\u0641\u0648\u0639 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n        - \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n        \n        \u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u0648\u0627\u0641\u0642\u0629 (isValid = true):\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0623\u0635\u0644\u064a \u0648\u062d\u0642\u064a\u0642\u064a \u0648\u0645\u0642\u0631\u0648\u0621 \u0648\u063a\u064a\u0631 \u0645\u0643\u062a\u0648\u0628 \u0628\u0627\u0644\u064a\u062f (isThermalPosReceipt = true \u0648 isHandwritten = false).\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u0643\u0648\u0646 "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0648\u0627\u0636\u062d\u0627\u064b \u0648\u0645\u0648\u062c\u0648\u062f\u0627\u064b.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0633\u0627\u0631\u064a\u0629 \u0648\u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u062a\u0627\u0631\u064a\u062e \u0634\u0631\u0627\u0621 \u0648\u0627\u0636\u062d.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0634\u062a\u0645\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0645\u0624\u0647\u0644\u0629 \u0644\u0644\u0639\u0631\u0636 \u0645\u0646 "'+c2+'" \u0648\u0641\u0642 \u0627\u0644\u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u062d\u062f\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u064a\u0646 \u0644\u0644\u0639\u0631\u0636 (isBranchMatched = true).\n        \n        \u0641\u064a \u062d\u0642\u0644 \u0627\u0644\u0640 (message)\u060c \u0642\u0645 \u0628\u0643\u062a\u0627\u0628\u0629 \u062a\u0642\u0631\u064a\u0631 \u0628\u0627\u0644\u0644\u063a\u0629 \u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0645\u0648\u062c\u0632 \u0648\u062f\u0642\u064a\u0642 \u0628\u0646\u062a\u064a\u062c\u0629 \u0627\u0644\u0641\u062d\u0635.\n      '
a3=B.a.h(a3,"TAG-84")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 (POS Name/Numbers Line Pairing - TAG-84):\n- \u0628\u0639\u0636 \u0627\u0644\u0628\u0648\u0646\u0627\u062a (\u0645\u062b\u0644 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a\u060c \u0648\u0645\u0646\u0647\u0627 \u0641\u0631\u0639 418) \u0628\u062a\u0637\u0628\u0639 \u0643\u0644 \u0635\u0646\u0641 \u0641\u064a \u0633\u0637\u0631\u064a\u0646: \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0648\u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647.\n- \u062d\u062f\u062f \u0623\u0648\u0644\u0627\u064b \u0627\u062a\u062c\u0627\u0647 \u0627\u0644\u0631\u0628\u0637 \u0641\u064a \u0627\u0644\u0628\u0648\u0646 \u0646\u0641\u0633\u0647 \u0642\u0628\u0644 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u064a \u0635\u0646\u0641:\n  * \u0644\u0648 \u0623\u0648\u0644 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0641\u064a \u0642\u0627\u0626\u0645\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0645\u0633\u0628\u0648\u0642 \u0628\u0627\u0633\u0645 \u0635\u0646\u0641 \u0641\u0648\u0642\u0647\u060c \u0623\u0648 \u0622\u062e\u0631 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0642\u0628\u0644 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a ("\u0639\u062f\u062f \u0627\u0644\u0642\u0637\u0639" / "\u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a") \u0645\u0634 \u0645\u062a\u0628\u0648\u0639 \u0628\u0627\u0633\u0645 \u062a\u062d\u062a\u0647\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 **\u0641\u0648\u0642** \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647: \u0627\u0631\u0628\u0637 \u0643\u0644 \u0627\u0633\u0645 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a **\u062a\u062d\u062a\u0647 \u0645\u0628\u0627\u0634\u0631\u0629**\u060c \u0648\u0625\u064a\u0627\u0643 \u062a\u0631\u0628\u0637\u0647 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a \u0641\u0648\u0642\u0647.\n  * \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u0641\u0642\u064a\u060c \u062e\u062f \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0645\u0646 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631.\n- \u0627\u062e\u062a\u0628\u0627\u0631 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u0625\u0644\u0632\u0627\u0645\u064a \u0628\u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0648\u0632\u0648\u0646\u0629: \u0633\u0637\u0631 \u0643\u0645\u064a\u062a\u0647 \u0643\u0633\u0631 \u0639\u0634\u0631\u064a (\u0645\u062b\u0644 0.250 \u0623\u0648 0.492) \u0644\u0627\u0632\u0645 \u064a\u062a\u062d\u0642\u0642 \u0641\u064a\u0647 \u0627\u0644\u0633\u0639\u0631 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 = \u0627\u0644\u0642\u064a\u0645\u0629 (\u0645\u062b\u0644\u0627\u064b 390.00 \xd7 0.250 = 97.50)\u060c \u0648\u0644\u0627\u0632\u0645 \u0627\u0633\u0645\u0647 \u064a\u0643\u0648\u0646 \u0635\u0646\u0641 \u0628\u064a\u062a\u0628\u0627\u0639 \u0628\u0627\u0644\u0648\u0632\u0646 (\u062c\u0628\u0646\u060c \u0645\u062e\u0644\u0644\u060c \u0644\u062d\u0648\u0645\u060c \u0641\u0627\u0643\u0647\u0629...). \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0627\u0644\u0644\u064a \u0631\u0628\u0637\u062a\u0647 \u0628\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u0648\u0632\u0648\u0646 \u0635\u0646\u0641 \u0645\u0639\u0628\u0623 \u0628\u0627\u0644\u0642\u0637\u0639\u0629\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0631\u0628\u0637 \u0645\u0632\u0627\u062d \u0628\u0633\u0637\u0631: \u0635\u062d\u062d \u0627\u0644\u0627\u062a\u062c\u0627\u0647 \u0644\u0643\u0644 \u0627\u0644\u0623\u0635\u0646\u0627\u0641.\n- \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0633\u0639\u0631 \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0644\u0644\u0635\u0646\u0641 \u0647\u0645\u0627 \u0627\u0644\u0644\u064a \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0645\u0631\u062a\u0628\u0637 \u0628\u064a\u0647 \u0628\u0627\u0644\u0638\u0628\u0637. \u0644\u0627 \u062a\u0627\u062e\u062f \u0628\u0627\u0631\u0643\u0648\u062f \u0623\u0648 \u0633\u0639\u0631 \u0645\u0646 \u0633\u0637\u0631 \u0635\u0646\u0641 \u0645\u062c\u0627\u0648\u0631.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a 36/13/418/271126\u060c \u0627\u0644\u0627\u0633\u0645 \u0641\u0648\u0642 \u0627\u0644\u0623\u0631\u0642\u0627\u0645):\n  "\u0627\u064a\u0632\u064a\u0633 \u0644\u064a\u0645\u0648\u0646 12 \u0641\u062a\u0644\u0629" \u2190 18.00 / 18.00 / 1 / 6223000470015\n  "\u0643\u0646\u0648\u0631 \u062a\u062a\u0628\u064a\u0644\u0629 \u0627\u0644\u0628\u0637\u0627\u0637\u0633 6 \u062c\u0645 \u0639\u0644\u0628\u0647 \xd7 40 \u0642\u0637\u0639\u0647" \u2190 130.00 / 130.00 / 1 / 6221155141507\n  "\u0631\u0648\u0632 \u062c\u0627\u0631\u062f\u0646 \u0632\u064a\u062a \u0630\u0631\u0629 1.5 \u0644\u062a\u0631" \u2190 195.00 / 195.00 / 1 / 6223006115798\n  "\u0634\u064a\u062f\u0631 \u0637\u0628\u064a\u0639\u064a \u0627\u0635\u0641\u0631 \u0627\u064a\u0631\u0644\u0627\u0646\u062f\u064a" \u2190 97.50 / 390.00 / 0.250 / 2303005000005 (\u0645\u0648\u0632\u0648\u0646: 390 \xd7 0.250 = 97.50 \u2714)\n  \u064a\u0639\u0646\u064a \u0635\u0646\u0641 \u0643\u0646\u0648\u0631 \u0647\u0646\u0627 \u0633\u0639\u0631\u0647 130 \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0647 6221155141507\u060c \u0645\u0634 18.\n'
return B.a.h(a3,"TAG-87")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u062e\u0635\u0645 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u0642\u0637 (Printed Discount Only - TAG-87):\n- \u0627\u0644\u062e\u0635\u0645 \u0628\u064a\u062a\u062d\u0633\u0628 \u0628\u0633 \u0644\u0648 \u0641\u064a \u0633\u0637\u0631 "\u062e\u0635\u0645" \u0645\u0637\u0628\u0648\u0639 **\u062a\u062d\u062a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0645\u0628\u0627\u0634\u0631\u0629** (\u0645\u0628\u0644\u063a \u0628\u0639\u0644\u0627\u0645\u0629 \u0646\u0627\u0642\u0635 \u0632\u064a 12.00-)\u060c \u0648\u0642\u0628\u0644 \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647.\n- \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0627\u0644\u0635\u0646\u0641: discountAmount = 0 \u0648 discountPercent = 0 \u0648 originalPrice = price = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0644\u0644\u0642\u0637\u0639\u0629 (\u0627\u0644\u0642\u064a\u0645\u0629 \xf7 \u0627\u0644\u0643\u0645\u064a\u0629). \u0645\u0645\u0646\u0648\u0639 \u062a\u062e\u062a\u0631\u0639 \u062e\u0635\u0645.\n- \u0645\u0645\u0646\u0648\u0639 \u062a\u0627\u062e\u062f \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0635\u0646\u0641 \u062a\u0627\u0646\u064a\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u062a\u062d\u0633\u0628 \u062e\u0635\u0645 \u0645\u0646 \u0643\u0644\u0645\u0629 \u0627\u0644\u0639\u0631\u0636 \u0623\u0648 \u0627\u0644\u0646\u0633\u0628\u0629 \u0627\u0644\u0645\u0643\u062a\u0648\u0628\u0629 \u0641\u064a \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 (\u0632\u064a "\u062e\u0635\u0645 20%") \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647.\n- \u0644\u0648 \u0627\u0644\u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639\u060c \u0627\u0643\u062a\u0628 \u0627\u0644\u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0628\u0627\u0644\u0638\u0628\u0637: price = \u0627\u0644\u0633\u0639\u0631 - \u0627\u0644\u062e\u0635\u0645\u060c originalPrice = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 62/12/224/27112026):\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 \u0628\u0631\u0627\u064a" 77.00 \u0648\u062a\u062d\u062a\u0647\u0627 "12.00-" \u062e\u0635\u0645 \u2190 price 65 \u0648 originalPrice 77 \u0648 discountAmount 12.\n  "\u062f\u0648\u0641 \u0635\u0627\u0628\u0648\u0646 90\u062c\u0645 \u0631\u0648" 45.00 \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647 \u0635\u0646\u0641 \u062a\u0627\u0646\u064a \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u2190 price 45 \u0648 originalPrice 45 \u0648 discountAmount 0 (\u0645\u0634 38).\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 50 \u0645" 77.00 \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647\u0627 \u2190 price 77 \u0648 discountAmount 0 (\u0645\u0634 43).\n'},
jI:function jI(){},
jJ:function jJ(){},
jK:function jK(){},
jL:function jL(){},
jM:function jM(){},
fK(b1,b2,b3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7=null,a8="isTargetCompany",a9=b1.j(0,"name"),b0=a9==null?a7:B.a.k(J.q(a9))
if(b0==null)b0=""
a9=A.E(b1.j(0,"quantity"))
s=a9==null?a7:B.c.A(a9)
if(s==null)s=1
if(s<=0)s=1
a9=A.E(b1.j(0,"price"))
r=a9==null?a7:a9
if(r==null)r=0
q=A.E(b1.j(0,"originalPrice"))
if(q==null)q=a7
a9=A.E(b1.j(0,"discountAmount"))
p=a9==null?a7:a9
if(p==null)p=0
a9=A.E(b1.j(0,"discountPercent"))
o=a9==null?a7:a9
if(o==null)o=0
a9=A.E(b1.j(0,"totalPrice"))
n=a9==null?a7:a9
if(n==null){a9=A.E(b1.j(0,"totalLinePrice"))
n=a9==null?a7:a9}m=J.I(b1.j(0,"isUnitNormalized"),!0)
if(s>1&&n!=null&&n>0&&r>0){if(Math.abs(n-r)<1.5)a9=q==null||q<=r*1.25
else a9=!1
if(a9)s=1
else{l=B.c.ei(n/r)
if(l>=1&&Math.abs(l*r-n)<1.5&&l!==s)s=l}}if(s>1&&!m){a9=n!=null
if(!(a9&&n>0&&Math.abs(r*s-n)<1.5)){if(q!=null&&q>0){if(Math.abs(r+p-q)<1.5&&r>50){r/=s
q/=s
if(p>0)p/=s}else if(r>=q*1.5)r/=s
else if(q>=1.8*r&&q>50)q/=s}else{k=!1
if(a9)if(n>0)a9=r===n||r>=n*0.95
else a9=k
else a9=k
if(a9)r/=s}if(p>=r&&p>0)p/=s}}if(q!=null&&q<=0)q=a7
j=b0.toLowerCase()
i=b1.a3(a8)&&b1.j(0,a8)!=null
h=J.I(b1.j(0,a8),!0)
a9=b3!=null
if(a9)g=B.a.h(b3,"\u0627\u062f\u0643\u0648")||B.a.h(b3,"\u0625\u062f\u0643\u0648")||B.a.h(b3.toLowerCase(),"adco")
else g=!1
f=B.a.h(j,"\u0643\u0644\u0648\u0631\u0643\u0633")||B.a.h(j,"clorox")
if(g&&f)h=!1
if(a9)e=B.a.h(b3,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(b3.toLowerCase(),"shoman")||B.a.h(b3.toLowerCase(),"shouman")
else e=!1
if(a9)d=B.a.h(b3,"\u0627\u0644\u062f\u0631\u0629")||B.a.h(b3,"\u0627\u0644\u062f\u0631\u0647")||B.a.h(b3,"\u062f\u0631\u0629")||B.a.h(b3,"\u062f\u0631\u0647")||B.a.h(b3.toLowerCase(),"dorra")||B.a.h(b3.toLowerCase(),"durra")
else d=!1
k=A.f(u.i,!1,!1)
c=k.b.test(j)
b=B.a.h(j,"\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648")||B.a.h(j,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648")||B.a.h(j,"\u0627\u0648\u063a\u0644\u0648")||B.a.h(j,"seyidoglu")
a=B.a.h(j,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(j,"shoman")||B.a.h(j,"shouman")||c||b
a0=B.a.h(j,"\u0647\u0627\u064a\u0646\u0632")||B.a.h(j,"heinz")||B.a.h(j,"\u0642\u0648\u062f\u064a")||B.a.h(j,"goody")||B.a.h(j,"\u0647\u0627\u0631\u0641\u0633\u062a")||B.a.h(j,"harvest")||B.a.h(j,"\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632")||B.a.h(j,"\u0643\u0646\u0648\u0631")||B.a.h(j,"\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627")||B.a.h(j,"\u0623\u0645\u0631\u064a\u0643\u0627\u0646\u0627")
a1=!0
if(!B.a.h(j,"\u0634\u0648\u0634\u0629"))if(!B.a.h(j,"\u0634\u0648\u0634\u0647")){if(!B.a.h(j,"\u0641\u0634\u0627\u0631"))if(!B.a.h(j,"\u062d\u0628\u0648\u0628"))if(!B.a.h(j,"\u0639\u0637\u0627\u0631\u0629"))if(!B.a.h(j,"\u0639\u0637\u0627\u0631\u0647"))if(!B.a.h(j,"\u0628\u0647\u0627\u0631\u0627\u062a"))if(!B.a.h(j,"\u0628\u0630\u0648\u0631"))if(!B.a.h(j,"\u0641\u0644\u0641\u0644 \u0635"))if(!B.a.h(j,"\u0628\u0627\u0648\u062f\u0631"))if(!B.a.h(j,"\u0643\u0645\u0648\u0646"))if(!B.a.h(j,"\u0641\u0627\u0646\u064a\u0644\u064a\u0627"))if(!B.a.h(j,"\u062f\u0631\u064a\u0645"))if(!B.a.h(j,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629"))if(!B.a.h(j,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0647"))if(!B.a.h(j,"\u0643\u0627\u0643\u0627\u0648"))k=B.a.h(j,"\u0630\u0631\u0629")&&!B.a.h(j,"\u0635\u0644\u0635\u0629")&&!B.a.h(j,"\u0643\u0627\u062a\u0634\u0628")&&!B.a.h(j,"\u0635\u0648\u0635")&&!B.a.h(j,"\u0645\u0631\u0628\u0649")&&!B.a.h(j,"\u0645\u0639\u062c\u0648\u0646")&&!B.a.h(j,"\u062e\u0644")&&!B.a.h(j,"\u0645\u0627\u064a\u0648\u0646\u064a\u0632")&&!B.a.h(j,"\u0637\u062d\u064a\u0646\u0629")&&!B.a.h(j,"\u062d\u0644\u0627\u0648\u0629")
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
else k=a1
a1=k}a2=B.a.h(j,"\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(j,"\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(j,"\u0627\u0644\u0633\u0627\u0639\u0629")||B.a.h(j,"\u0627\u0644\u0633\u0627\u0639\u0647")||B.a.h(j,"\u0631\u064a\u062d\u0627\u0646\u0629")||B.a.h(j,"\u0631\u064a\u062d\u0627\u0646\u0647")||B.a.h(j,"\u0627\u0631\u0632")||B.a.h(j,"\u0623\u0631\u0632")
if(e||d)if(a0||a1||a2)h=!1
else if(a)h=!0
if(!i)k=!(g&&f)&&!a1&&!a2
else k=!1
if(k){if(a9&&B.a.k(b3).length!==0)h=B.a.h(j,B.a.k(b3).toLowerCase())?!0:h
if(!h&&b2!=null&&b2.length!==0)for(a9=b2.length,a3=0;a3<b2.length;b2.length===a9||(0,A.r)(b2),++a3){a4=B.a.k(b2[a3]).toLowerCase()
if(a4.length!==0)k=A.T(j,a4,0)
else k=!1
if(k){h=!0
break}}if(!h)h=B.a.h(j,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(j,"\u062a\u0631\u064a\u0632\u0645")||B.a.h(j,"tresem")||B.a.h(j,"\u0643\u0644\u064a\u0631")||B.a.h(j,"clear")||B.a.h(j,"\u0623\u0643\u0633")||B.a.h(j,"\u0627\u0643\u0633")||B.a.h(j,"axe")||B.a.h(j,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(j,"rexona")||B.a.h(j,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(j,"\u0635\u0646\u0633\u0644\u0643")||B.a.h(j,"sunsilk")||B.a.h(j,"\u062f\u0648\u0641")||B.a.h(j,"dove")||B.a.h(j,"\u0644\u0627\u064a\u0641\u0628\u0648\u064a")||B.a.h(j,"lifebuoy")||B.a.h(j,"\u0644\u0648\u0643\u0633")||B.a.h(j,"lux")||B.a.h(j,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(j,"signal")||B.a.h(j,"\u0643\u0644\u0648\u0632 \u0627\u0628")||B.a.h(j,"close up")||B.a.h(j,"\u0641\u0627\u0632\u0644\u064a\u0646")||B.a.h(j,"vaseline")||B.a.h(j,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a")||B.a.h(j,"almarai")||B.a.h(j,"\u0627\u0644\u0636\u062d\u0649")||B.a.h(j,"doha")}a9=b1.j(0,"barcode")
a9=a9==null?a7:B.a.k(J.q(a9))
if(a9==null)a9=""
k=b1.j(0,"barcodeSource")
k=k==null?a7:B.a.k(J.q(k))
if(k==null)k=""
a5=b1.j(0,"barcodeRead")
a5=a5==null?a7:B.a.k(J.q(a5))
if(a5==null)a5=""
a6=b1.j(0,"nameRead")
a6=a6==null?a7:B.a.k(J.q(a6))
return new A.F(b0,r,s,h,a9,q,p,o,k,a5,a6==null?"":a6)},
nn(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0){var s,r
if(a2==null)s=A.np(h>0?h:g/1000)
else s=a2
if(a1==null)r=A.no(h>0?h:g/1000)
else r=a1
return new A.bl(a0,b4,b8,b3,b5,i,b6,c,m,a9,c0,g,h,s,r,d,a6,a7,a8,a5,a3,a4,n,q,p,o,k,j,b7,b1,b9,e,l,b,b0,a,f,b2)},
np(a){var s="\u26a1 \u0641\u0627\u0626\u0642 \u0627\u0644\u0633\u0631\u0639\u0629 (Ultra Fast)"
if(a<=0)return s
if(a<2)return s
if(a<=3.5)return"\ud83d\udfe2 \u0645\u0645\u062a\u0627\u0632 (Excellent)"
if(a<=5)return"\ud83d\udfe1 \u0645\u0642\u0628\u0648\u0644 (Acceptable)"
return"\ud83d\udd34 \u0628\u0637\u064a\u0621 (Slow)"},
no(a){if(a<=0)return"#00C853"
if(a<2)return"#00C853"
if(a<=3.5)return"#2E7D32"
if(a<=5)return"#F57F17"
return"#D50000"},
pZ(c6,c7,c8,c9){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0=null,c1="durationMs",c2="durationSeconds",c3=c6.j(0,"extractedProducts"),c4=A.d([],t.c),c5=t.j
if(c5.b(c3)){s=J.aa(c3,new A.eX(c9,c8),t.O)
c4=A.p(s,s.$ti.i("u.E"))}r=c6.j(0,"unfulfilledConditions")
s=t.s
q=A.d([],s)
if(c5.b(r)){p=J.aa(r,new A.eY(),t.N)
p=p.O(0,p.$ti.i("i(u.E)").a(new A.eZ()))
q=A.p(p,p.$ti.i("e.E"))}o=J.I(c6.j(0,"isHandwritten"),!0)
p=c6.j(0,"isThermalPosReceipt")
n=A.cD(p==null?!o:p)
m=J.I(c6.j(0,"isTampered"),!0)
l=J.I(c6.j(0,"isScreenCapture"),!0)
p=A.E(c6.j(0,"fraudRiskScore"))
k=p==null?c0:B.c.A(p)
if(k==null)k=o?100:0
j=c6.j(0,"fraudReasons")
i=A.d([],s)
if(c5.b(j)){p=J.aa(j,new A.f_(),t.N)
p=p.O(0,p.$ti.i("i(u.E)").a(new A.f0()))
i=A.p(p,p.$ti.i("e.E"))}if(o&&!B.b.u(i,new A.f1()))B.b.n(i,u.l)
h=typeof c6.j(0,c1)=="number"?B.c.A(A.dB(c6.j(0,c1))):c7
g=typeof c6.j(0,c2)=="number"?A.dB(c6.j(0,c2)):h/1000
f=c6.j(0,"matchedRuleIds")
e=A.d([],s)
if(c5.b(f)){c5=J.aa(f,new A.f2(),t.N)
c5=c5.O(0,c5.$ti.i("i(u.E)").a(new A.f3()))
e=A.p(c5,c5.$ti.i("e.E"))}c5=c6.j(0,"matchedRuleId")
d=c5==null?c0:B.a.k(J.q(c5))
if(d==null)d=""
if(d.length!==0&&!B.b.h(e,d))B.b.aJ(e,0,d)
c5=c6.j(0,"isValid")
c5=A.cD(c5==null?!1:c5)
s=c6.j(0,"receiptNumber")
s=s==null?c0:J.q(s)
s=A.rt(s==null?"":s)
p=A.E(c6.j(0,"targetCompanyTotal"))
if(p==null)p=c0
if(p==null)p=0
c=c6.j(0,"receiptDate")
c=c==null?c0:J.q(c)
if(c==null)c=""
b=A.v9(c6.j(0,"receiptTime"))
a=c6.j(0,"storeChainDetected")
a=a==null?c0:J.q(a)
if(a==null){a=c6.j(0,"store_chain_detected")
a=a==null?c0:J.q(a)}if(a==null)a=""
a0=c6.j(0,"branchDetected")
a0=a0==null?c0:J.q(a0)
if(a0==null){a0=c6.j(0,"branch_detected")
a0=a0==null?c0:J.q(a0)}if(a0==null)a0=""
a1=c6.j(0,"isBranchMatched")
a1=A.cD(a1==null?!0:a1)
a2=c6.j(0,"message")
a2=a2==null?c0:J.q(a2)
if(a2==null)a2=""
a3=c6.j(0,"kpiRating")
a3=a3==null?c0:J.q(a3)
a4=c6.j(0,"kpiColorHex")
a4=a4==null?c0:J.q(a4)
a5=A.E(c6.j(0,"chancesEarned"))
a5=a5==null?c0:B.c.A(a5)
if(a5==null)a5=1
a6=c6.j(0,"matchedRuleTitle")
a6=a6==null?c0:J.q(a6)
if(a6==null)a6=""
a7=c6.j(0,"matchedRewardValue")
a7=a7==null?c0:J.q(a7)
if(a7==null)a7=""
a8=A.E(c6.j(0,"matchedRewardAmount"))
if(a8==null)a8=c0
if(a8==null)a8=0
a9=c6.j(0,"matchedRewardType")
a9=a9==null?c0:J.q(a9)
if(a9==null)a9=""
b0=c6.j(0,"storeId")
b0=b0==null?c0:J.q(b0)
if(b0==null){b0=c6.j(0,"store_id")
b0=b0==null?c0:J.q(b0)}if(b0==null)b0=""
b1=c6.j(0,"posNumber")
b1=b1==null?c0:J.q(b1)
if(b1==null){b1=c6.j(0,"pos_number")
b1=b1==null?c0:J.q(b1)}if(b1==null)b1=""
b2=c6.j(0,"taxNumber")
b2=b2==null?c0:J.q(b2)
if(b2==null){b2=c6.j(0,"tax_number")
b2=b2==null?c0:J.q(b2)}if(b2==null)b2=""
b3=c6.j(0,"commercialReg")
b3=b3==null?c0:J.q(b3)
if(b3==null){b3=c6.j(0,"commercial_reg")
b3=b3==null?c0:J.q(b3)}if(b3==null)b3=""
b4=c6.j(0,"hotline")
b4=b4==null?c0:J.q(b4)
if(b4==null)b4=""
b5=c6.j(0,"branchAddress")
b5=b5==null?c0:J.q(b5)
if(b5==null){b5=c6.j(0,"branch_address")
b5=b5==null?c0:J.q(b5)}if(b5==null)b5=""
b6=c6.j(0,"pipelineTierUsed")
b6=b6==null?c0:J.q(b6)
if(b6==null)b6="fast_tier"
b7=A.E(c6.j(0,"aiDurationMs"))
b7=b7==null?c0:B.c.A(b7)
if(b7==null)b7=0
b8=A.E(c6.j(0,"dartDurationMs"))
b8=b8==null?c0:B.c.A(b8)
if(b8==null)b8=0
b9=c6.j(0,"readingRepair")
b9=b9==null?c0:J.q(b9)
return A.nn(b7,b5,a0,a5,b3,b8,h,g,c4,i,k,b4,a1,o,l,m,n,c5,a4,a3,a8,a9,a7,d,e,a6,a2,b6,b1,b9==null?"":b9,c,s,b,a,b0,p,b2,q)},
F:function F(a,b,c,d,e,f,g,h,i,j,k){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k},
fL:function fL(a){this.a=a},
bl:function bl(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m
_.at=n
_.ax=o
_.ay=p
_.ch=q
_.CW=r
_.cx=s
_.cy=a0
_.db=a1
_.dx=a2
_.dy=a3
_.fr=a4
_.fx=a5
_.fy=a6
_.go=a7
_.id=a8
_.k1=a9
_.k2=b0
_.k3=b1
_.k4=b2
_.ok=b3
_.p1=b4
_.p2=b5
_.p3=b6
_.p4=b7
_.R8=b8},
eX:function eX(a,b){this.a=a
this.b=b},
eY:function eY(){},
eZ:function eZ(){},
f_:function f_(){},
f0:function f0(){},
f1:function f1(){},
f2:function f2(){},
f3:function f3(){},
f4:function f4(){},
c0(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5){return A.rz(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5)},
rz(g9,h0,h1,h2,h3,h4,h5,h6,h7,h8,h9,i0,i1,i2,i3,i4,i5,i6,i7,i8,i9,j0,j1,j2,j3){var s=0,r=A.au(t.r),q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6,g7,g8
var $async$c0=A.av(function(j4,j5){if(j4===1)return A.ar(j5,r)
for(;;)switch(s){case 0:g8={}
g8.a=h6
p=A.mO(i8,i6)
o=new A.bE()
$.cd()
o.aC()
n=g8.b=A.pZ(A.rv(g9),j2.gaI(),p.a,j3)
p=n.dy
if(p||!n.fr||n.fx||n.fy){m=A.bg(n.z,!0,t.N)
if(p){if(!B.b.h(m,u.l))B.b.aJ(m,0,u.l)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u062d\u0635\u0631\u0627\u064b \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."}else if(n.fx){if(!B.b.h(m,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645"))B.b.aJ(m,0,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0648\u062c\u0648\u062f \u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u0634\u0637\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0648\u0627\u0644\u0623\u0633\u0639\u0627\u0631."}else if(n.fy){if(!B.b.h(m,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629"))B.b.aJ(m,0,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629. \u064a\u0631\u062c\u0649 \u062a\u0635\u0648\u064a\u0631 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0631\u0642\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0645\u0628\u0627\u0634\u0631\u0629."}else if(!n.fr){if(!B.b.h(m,u.b))B.b.aJ(m,0,u.b)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0645\u0639\u062a\u0645\u062f."}else l=""
n=n.cB(0,!1,l.length!==0?l:n.y,m)
g8.b=n
p=n}else p=n
k=!h1
if(k){j=B.a.k(p.b)
i=B.a.h(j,"+")||B.a.h(j," + ")||B.a.h(j," \u0648 ")||B.a.h(j," AND ")||B.a.h(j," and ")
h=p.y
g=B.a.h(h,"\u0628\u0648\u0646\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646\u0627\u062a \u0645\u062f\u0645\u062c\u0629")||B.a.h(h,"\u0641\u0627\u062a\u0648\u0631\u062a\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a")||B.a.h(h,"\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629")
h=p.z
f=B.b.u(h,new A.jS())
if(!i)e=g&&p.a||f
else e=!0
if(e){m=A.bg(h,!0,t.N)
if(!B.b.h(m,u.d))B.b.aJ(m,0,u.d)
n=p.cB(0,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0639\u0645\u0644\u064a\u0629: \u063a\u064a\u0631 \u0645\u0633\u0645\u0648\u062d \u0628\u062f\u0645\u062c \u0623\u0648 \u062a\u062c\u0645\u064a\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644 \u0644\u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0642\u064a\u0645\u0629 \u0627\u0644\u0639\u0631\u0636. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629.",m)
g8.b=n
p=n}}d=p.a
if(k&&i0>1&&J.a9(p.f)){n=p.aG(A.rx(p.f))
g8.b=n
p=n}g8.c=null
s=h7!=null&&h8.length===0&&h6.a===0&&J.a9(p.f)?3:5
break
case 3:s=6
return A.Y(h7.$1(p.f),$async$c0)
case 6:c=j5
if(c!=null){h8=c.a
h6=c.b
g8.a=h6
g8.c=c.c
k=h6}else k=h6
s=4
break
case 5:k=h6
case 4:b=A.p6(j3)
h=A.w(k)
e=h.i("ai<2>")
a=t.N
e=A.mB(new A.ai(k,e),e.i("a(e.E)").a(new A.jT()),e.i("e.E"),a)
a0=A.w(e)
a1=a0.i("v<e.E>")
a2=A.bW(new A.v(e,a0.i("i(e.E)").a(new A.jU()),a1),a1.i("e.E"))
if(b&&J.a9(p.f)){e=J.aa(p.f,new A.k4(a2),t.O)
a3=A.p(e,e.$ti.i("u.E"))
n=p.aG(a3)
g8.b=n
p=n}a4=B.a.h(j3,"\u0627\u062f\u0643\u0648")||B.a.h(j3,"\u0625\u062f\u0643\u0648")||B.a.h(j3.toLowerCase(),"adco")
if(a4&&J.a9(p.f)){e=J.aa(p.f,new A.kb(),t.O)
a3=A.p(e,e.$ti.i("u.E"))
p=g8.b=p.aG(a3)}a5=B.a.h(j3,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(j3.toLowerCase(),"shoman")||B.a.h(j3.toLowerCase(),"shouman")
a6=B.a.h(j3,"\u0627\u0644\u062f\u0631\u0629")||B.a.h(j3,"\u0627\u0644\u062f\u0631\u0647")||B.a.h(j3,"\u062f\u0631\u0629")||B.a.h(j3,"\u062f\u0631\u0647")||B.a.h(j3.toLowerCase(),"dorra")||B.a.h(j3.toLowerCase(),"durra")
e=!a5
if((!e||a6)&&J.a9(p.f)){a0=J.aa(p.f,new A.kc(),t.O)
a3=A.p(a0,a0.$ti.i("u.E"))
n=g8.b=p.aG(a3)
if(!J.bA(n.f,new A.kd()))g8.b=n.e2(0,"","",B.i,"",0)}if(h8.length!==0)a7=h8
else{p=A.d([],t.d)
for(k=new A.ae(k,h.i("ae<1,2>")).gv(0);k.l();){a8=k.d
p.push(new A.aJ(a8.a,a8.b))}a7=p}a9=A.t4(new A.ke(g8,a7))
s=i6.length!==0&&J.a9(g8.b.f)?7:8
break
case 7:s=9
return A.Y(A.ek(a7,g8.b.f,i6,null,g8.c),$async$c0)
case 9:b0=j5
p=g8.b
if(b0!==p.f)g8.b=p.aG(b0)
case 8:s=A.eh(i6)&&J.a9(g8.b.f)?10:11
break
case 10:s=12
return A.Y(A.bY(i6,g8.b.f),$async$c0)
case 12:i6=j5
case 11:p=j0==="consuming"
if(p){b1=J.bA(i6,A.pc())
k=g8.b
if(!b1){h=A.d([],t.c)
for(a0=J.C(g8.b.f);a0.l();){a1=a0.gp()
if(a1.d)h.push(a1.al(!1))
else h.push(a1)}a0=A.p(g8.b.z,a)
a0.push("\u062a\u0639\u0630\u0631 \u0627\u062d\u062a\u0633\u0627\u0628 \u0627\u0644\u0647\u062f\u0627\u064a\u0627: \u062d\u0645\u0644\u0629 \u0634\u0631\u0627\u0626\u062d \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0627 \u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0642\u0627\u0639\u062f\u0629 \u0625\u0646\u0641\u0627\u0642\u060c \u0648\u0644\u0627 \u062a\u064f\u062d\u062a\u0633\u0628 \u0625\u0634\u0627\u0631\u0629 \u0627\u0644\u0634\u0631\u0643\u0629 \u0628\u062f\u064a\u0644\u0627\u064b \u0639\u0646 \u0630\u0644\u0643.")
g8.b=k.e1(0,h,!1,0,a0)}else{b2=A.rc(k.f,i6)
b3=A.rq(b2,i6,j0)
g8.b=g8.b.dR(b2,b3.a)}}if(!p){p=g8.b
k=b||a4||!e||a6
g8.b=p.bB(A.rw(k,p.f,p.c))}b4=A.dJ(j0)!=="consuming"&&A.mM(i6)
b5=0
if(g8.b.a){p=J.Z(i6)
b6=p.gS(i6)?A.em(h2,!0,B.l,i2,i6,g8.b,j0):A.d([],t.q)
k=J.a5(b6)
b7=k.u(b6,new A.kf())
b8=k.gS(b6)
if(b7){b9=k.U(b6,0,new A.kg(),t.S)
b5=b9>0?b9:1
if(!(b4&&i2<=1)&&i2>0&&b5>i2)b5=i2}else if(b8){b9=k.U(b6,0,new A.kh(),t.S)
b5=b9>0?b9:1
if(i2>0&&b5>i2)b5=i2}else if(!p.gS(i6)){c0=1
if(i3>0&&g8.b.c>=i3){if(h2)p=i4==="spend"||i4==="both"
else p=!1
if(p){c1=B.c.cJ(g8.b.c/i3)
c0=c1>0?c1:1
if(i2>0&&c0>i2)c0=i2}}if(h2)p=i4==="quantity"||i4==="both"
else p=!1
c2=1
if(p){p=J.cf(g8.b.f,new A.jV())
c3=A.p(p,p.$ti.i("e.E"))
c4=B.b.U(c3,0,new A.jW(),t.S)
if(c4>1)c2=i2>0&&c4>i2?i2:c4}if(i4==="quantity")b5=c2
else b5=i4==="spend"?c0:Math.max(c2,c0)
if(b5<=0){b5=g8.b.ay
b5=b5>0?b5:1}if(i2>0&&b5>i2)b5=i2}}b5=A.pg(b5,h2,b4,i2)
n=g8.b.dN(b5)
g8.b=n
if(g8.a.a!==0&&J.a9(n.f)){p=J.aa(g8.b.f,new A.jX(g8,a7,a9),t.O)
c5=A.p(p,p.$ti.i("u.E"))
n=g8.b.aG(c5)
g8.b=n
c6=J.cf(n.f,new A.jY()).U(0,0,new A.jZ(),t.i)
p=g8.b
if(c6>p.c)g8.b=p.bB(c6)}c7=A.ok(g8.b.b).length===0?g8.b.k1:""
c8=new A.jR(g8,h4,h5,c7)
if(i7.length!==0){p=t.dj
c9=A.rS(g8.b.b,i7,p)
if(c9==null)c9=A.rT(c7,i7,p)
if(c9!=null&&B.a.k(c9.G("branchName")).length!==0){p=g8.b
d0=p.w
k=c9.G("branchName")
h=B.a.k(d0).length!==0&&d0!==c9.G("branchName")
e=g8.b.y
if(h){h=c9.G("branchName")
h=A.n(e,d0,h)}else h=e
g8.b=p.dQ(k,h)}}else c9=null
if(i7.length!==0){p=g8.b
d1=A.b1(p.b+" "+p.w+" "+p.y+" "+p.r,!0)
p=i7.length
k=t.f
h=t.z
e=c9!=null
d3=0
for(;;){if(!(d3<i7.length)){d2=c9
break}d4=i7[d3]
if(e){d2=c9
break}a0=d4.a
a1=a0.j(0,"receiptSignature")==null?null:new A.bH(A.U(k.a(a0.j(0,"receiptSignature")),a,h))
if(a1==null)a1=null
else{a1=a1.a.j(0,"storeId")
a1=B.a.k(A.j(a1==null?"":a1))}d5=A.b1(B.a.k(a1==null?"":a1),!0)
a0=a0.j(0,"branchCode")
d6=A.b1(B.a.k(B.a.k(A.j(a0==null?"":a0))),!0)
if(d5.length!==0&&d5!=="0"){d7=A.f("(?:Store|\u0627\u0644\u0645\u062a\u062c\u0631|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dK(d5)+"\\b|[\\/\\-_]"+A.dK(d5)+"[\\/\\-_]",!1,!1)
if(!d7.b.test(d1))d8=A.T(d1,"/"+d5+"/",0)
else d8=!0}else d8=!1
if(!d8&&d6.length!==0&&d6!=="0"&&d6!=="DEF"){d9=A.f("(?:Store|\u0643\u0648\u062f|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dK(d6)+"\\b|[\\/\\-_]"+A.dK(d6)+"[\\/\\-_]",!1,!1)
if(!d9.b.test(d1))a0=A.T(d1,"/"+d6+"/",0)
else a0=!0
if(a0)d8=!0}if(d8){d2=d4
break}i7.length===p||(0,A.r)(i7);++d3}if(d2!=null){e0=A.nv(d2.G("branchName"),h3)
e1=i1||h3.length===0||e0!=null
e2=e0==null?d2.G("branchName"):e0
p=g8.b
e3=p.w
if(e1){e4=!p.x
if(e4&&B.a.h(p.y,"\u0641\u0631\u0639"))d=!0
k=d2.G("retailChainName").length!==0?d2.G("retailChainName"):g8.b.r
if(e4){h=g8.b
e=i3>0?i3:0
if(h.c>=e)h=J.bB(i6)||J.a9(g8.b.f)||g8.b.ch.length!==0
else h=!1}else h=g8.b.a
if(e4){e=g8.b.y
if(B.a.h(e,"\u0641\u0631\u0639"))e="\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f ("+e2+")."}else{e=g8.b.y
if(e3.length!==0)e=A.n(e,e3,e2)}g8.b=p.e0(e2,!0,h,e,k)}else g8.b=p.dV(e2,!1,d2.G("retailChainName").length!==0?d2.G("retailChainName"):g8.b.r)}}if(h3.length!==0){e5=B.a.k(g8.b.w)
e6=A.ml(e5)
e7=A.nv(e5,h3)
e8=c8.$0()
if(e8!=null){p=g8.b
k=p.z
h=A.x(k)
e=h.i("v<1>")
k=A.p(new A.v(k,h.i("i(1)").a(new A.k_()),e),e.i("e.E"))
g8.b=p.cA(e8,!0,k)}else if(e7!=null)g8.b=g8.b.dP(e7,!0)
else if(!i1&&e6.length!==0)g8.b=g8.b.dS(!1,!1)}p=g8.b.w
if(B.a.h(p,"(")||B.a.h(p,")")){e9=B.a.k(p)
for(;;){if(!(B.a.E(e9,"(")&&B.a.a8(e9,")")&&B.a.ad("(",e9).gq(0)>1))break
e9=B.a.k(B.a.K(e9,1,e9.length-1))}for(;;){if(!(B.a.E(e9,"(")&&B.a.ad("(",e9).gq(0)>B.a.ad(")",e9).gq(0)))break
e9=B.a.k(B.a.J(e9,1))}for(;;){if(!(B.a.a8(e9,")")&&B.a.ad(")",e9).gq(0)>B.a.ad("(",e9).gq(0)))break
e9=B.a.k(B.a.K(e9,0,e9.length-1))}g8.b=g8.b.dM(e9)}if(h4.length!==0){e8=c8.$0()
if(e8!=null&&g8.b.w!==e8){p=g8.b
k=p.z
h=A.x(k)
e=h.i("v<1>")
k=A.p(new A.v(k,h.i("i(1)").a(new A.k0()),e),e.i("e.E"))
g8.b=p.cA(e8,!0,k)}}p=B.a.a6(i9,A.f("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
k=A.x(p)
h=k.i("D<1,a>")
h=new A.D(p,k.i("a(1)").a(new A.k1()),h).O(0,h.i("i(u.E)").a(new A.k2()))
f0=A.p(h,h.$ti.i("e.E"))
p=B.a.k(g8.b.r)
f1=f0.length===0||B.b.u(f0,new A.k3(p.toLowerCase()))
p=g8.b
if(p.x&&f1){p=p.z
k=A.x(p)
h=k.i("v<1>")
f2=A.p(new A.v(p,k.i("i(1)").a(new A.k5()),h),h.i("e.E"))
p=f2.length===0
if(p&&g8.b.z.length!==0)d=!0
if(p)f3=i3>0&&g8.b.c<i3
else f3=!0
p=g8.b
k=!f3
if(k){h=p.y
h=B.a.h(h,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")||B.a.h(h,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629")}else h=!1
g8.b=p.dW(k,h?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d.":p.y,f2)}s=A.eh(i6)&&J.a9(g8.b.f)?13:14
break
case 13:s=15
return A.Y(A.bY(i6,g8.b.f),$async$c0)
case 15:i6=j5
case 14:p=J.Z(i6)
if(p.gS(i6)&&J.a9(g8.b.f)){f4=A.em(h2,!1,B.l,null,i6,g8.b,j0)
k=J.Z(f4)
if(k.gS(f4)){f5=A.ve(f4)
h=g8.b
if(f5>h.c)g8.b=h.bB(f5)
h=p.Y(i6,new A.k6())
e=h.$ti
a0=t.i
f6=new A.aU(h,e.i("t(1)").a(new A.k7()),e.i("aU<1,t>")).U(0,i3,new A.k8(),a0)
e=g8.b
h=f6<=0||e.c>=f6
f2=A.rA(e.z,h)
if(f2.length===0)f3=f6>0&&g8.b.c<f6||!g8.b.x
else f3=!0
f7=k.gF(f4)
h=g8.b
e=!f3
a1=f7.a
f8=a1.b
a=k.ah(f4,new A.k9(),a).D(0," + ")
a0=k.U(f4,0,new A.ka(),a0)
k=e?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0639\u0631\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a \u0628\u0646\u062c\u0627\u062d ("+f8+").":g8.b.y
g8.b=h.e4(e,a0,a1.at,a,a1.a,f8,k,f2)}}if(o.b==null)o.b=$.cq.$0()
f9=o.gaI()
if(j2.b==null)j2.b=$.cq.$0()
g0=j2.gaI()
g1=g0/1000
if(B.a.k(i9).length!==0&&!i1&&h3.length!==0){k=g8.b
if(!k.x){g2=k.w
g2=B.a.k(g2).length!==0?g2:"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f"
q=k.e3(h0,f9,g0,g1,!1,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 ("+g2+") \u0628\u064a\u0646\u0645\u0627 \u0627\u0644\u0639\u0631\u0636 \u0633\u0627\u0631\u064d \u062d\u0635\u0631\u064a\u0627\u064b \u0641\u064a \u0641\u0631\u0648\u0639: ["+B.b.D(h3,"\u060c ")+"].",i5)
s=1
break}}k=j1==null
if(!k||h9!=null){g3=B.a.k(g8.b.d)
if(g3.length!==0){g4=A.p9(g3,h9,j1)
if(g4!=null){if(A.pf(g4,j1)){g5=k?null:A.dI(j1)
g6=g5==null?"":""+A.aW(g5)+"/"+A.aX(g5)+"/"+A.ak(g5)
q=g8.b.cC(h0,f9,g0,g1,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g3+") \u0623\u0642\u062f\u0645 \u0645\u0646 \u062a\u0627\u0631\u064a\u062e \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g6+"). \u0627\u0644\u0634\u0631\u0627\u0621 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644 \u0628\u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}if(A.pe(g4,h9)){g5=h9==null?null:A.dI(h9)
g7=g5==null?"":""+A.aW(g5)+"/"+A.aX(g5)+"/"+A.ak(g5)
q=g8.b.cC(h0,f9,g0,g1,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g3+") \u0645\u062a\u0623\u062e\u0631 \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0646\u0647\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g7+"). \u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0646\u062a\u0647\u0649 \u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}k=B.a.bb(B.d.t(A.aW(g4)),2,"0")
h=B.a.bb(B.d.t(A.aX(g4)),2,"0")
g8.b=g8.b.dO(k+"/"+h+"/"+A.ak(g4))}}}if(d)g8.b=A.rB(g8.b,p.gS(i6),i3)
q=g8.b.dZ(h0,f9,g0,g1,i5)
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$c0,r)},
rB(a,b,c){var s,r
if(a.a||!a.x||a.z.length!==0||c<=0||a.c>=c)return a
s=new A.kj()
r="\u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 "+A.j(s.$1(a.c))+" \u062c.\u0645\u060c \u0623\u0642\u0644 \u0645\u0646 \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 "+A.j(s.$1(c))+" \u062c.\u0645."
return a.dU(r,b?null:A.d([r],t.s))},
ry(a){var s,r
if(B.a.h(a,"\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649")||B.a.h(a,"\u0623\u0642\u0644 \u0645\u0646"))return!0
s=A.f("[\u0623\u0625\u0622]",!0,!1)
s=A.n(a,s,"\u0627")
r=A.n(s,"\u0649","\u064a")
s=A.f("(^|[^\\u0621-\\u064A])[\u0648\u0641]?(\u0627\u0644\u062d\u062f|\u0644\u0644\u062d\u062f|\u0628\u0627\u0644\u062d\u062f|\u0644\u062d\u062f|\u0628\u062d\u062f|\u062d\u062f)\\s+(\u0627\u0644)?\u0627\u062f\u0646\u064a",!0,!1)
if(!s.b.test(r))return!1
return!B.b.u(B.au,B.a.gcv(r))},
rA(a,b){var s=A.x(a),r=s.i("v<1>")
s=A.p(new A.v(a,s.i("i(1)").a(new A.ki(b)),r),r.i("e.E"))
return s},
rw(a,b,c){var s,r,q,p=A.d([],t.c)
for(s=J.C(b);s.l();){r=s.gp()
if(r.d)p.push(r)}q=B.b.U(p,0,new A.jO(),t.i)
if(q>c||a)return q
return p.length!==0&&B.b.am(p,new A.jP())&&c-q>0.005?q:c},
rx(a){var s,r,q,p,o,n,m,l,k,j,i=J.Z(a)
if(i.gq(a)<=1)return a
s=A.d([],t.c)
for(r=0;r<i.gq(a);++r){q=i.j(a,r)
if(s.length!==0){p=B.b.gaK(s)
o=B.a.k(q.a)
n=B.a.k(p.a)
m=q.e
l=m.length===0
k=!l&&m===p.e
j=q.c===p.c
m=!1
if(o.toLowerCase()===n.toLowerCase())if(Math.abs(q.b-p.b)<0.01){if(!k)o=l&&p.e.length===0
else o=!0
o=o&&j}else o=m
else o=m
if(o)continue}B.b.n(s,q)}return s},
rv(b6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=null,b4="readingRepair",b5=B.a.k(b6)
if(J.nk(b5,"```json"))b5=J.nl(b5,7)
else if(J.nk(b5,"```"))b5=J.nl(b5,3)
if(J.pQ(b5,"```"))b5=J.mh(b5,0,J.W(b5)-3)
b5=J.pX(b5)
r=J.pU(b5,"{")
q=J.pV(b5,"}")
if(r!==-1&&q!==-1&&q>r)b5=J.mh(b5,r,q+1)
try{p=A.U(t.f.a(B.e.a4(b5,b3)),t.N,t.z)
p.aU(0,b4)
return p}catch(o){s=A.ru(b5)
if(s!=null){p=s
p.m(0,b4,"repaired")
return p}n=A.f('"isValid"\\s*:\\s*(true|false)',!1,!1).H(b6)
m=A.f('"receiptNumber"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
l=A.f('"targetCompanyTotal"\\s*:\\s*([\\d\\.]+)',!0,!1).H(b6)
k=A.f('"receiptDate"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
j=A.f('"receiptTime"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
i=A.f('"storeChainDetected"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
h=A.f('"branchDetected"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
g=A.f('"isBranchMatched"\\s*:\\s*(true|false)',!1,!1).H(b6)
f=A.f('"message"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
e=A.f('"matchedRuleId"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
d=A.f('"matchedRuleTitle"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
c=A.f('"matchedRewardValue"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
b=A.f('"matchedRewardAmount"\\s*:\\s*([\\d\\.]+)',!0,!1).H(b6)
a=A.f('"matchedRewardType"\\s*:\\s*"([^"]*)"',!0,!1).H(b6)
p=n==null
if(p)a0=b3
else{a0=n.b
if(1>=a0.length)return A.b(a0,1)
a0=a0[1]
a0=a0==null?b3:a0.toLowerCase()}if(m==null)a1=b3
else{a1=m.b
if(1>=a1.length)return A.b(a1,1)
a1=a1[1]}if(a1==null)a1=""
if(l==null)a2=b3
else{a2=l.b
if(1>=a2.length)return A.b(a2,1)
a2=a2[1]}a2=A.mD(a2==null?"":a2)
if(a2==null)a2=0
if(k==null)a3=b3
else{a3=k.b
if(1>=a3.length)return A.b(a3,1)
a3=a3[1]}if(a3==null)a3=""
if(j==null)a4=b3
else{a4=j.b
if(1>=a4.length)return A.b(a4,1)
a4=a4[1]}if(a4==null)a4=""
if(i==null)a5=b3
else{a5=i.b
if(1>=a5.length)return A.b(a5,1)
a5=a5[1]}if(a5==null)a5=""
if(h==null)a6=b3
else{a6=h.b
if(1>=a6.length)return A.b(a6,1)
a6=a6[1]}if(a6==null)a6=""
if(g==null)a7=b3
else{a7=g.b
if(1>=a7.length)return A.b(a7,1)
a7=a7[1]
a7=a7==null?b3:a7.toLowerCase()}if(f==null)a8=b3
else{a8=f.b
if(1>=a8.length)return A.b(a8,1)
a8=a8[1]}if(a8==null){if(p)p=b3
else{p=n.b
if(1>=p.length)return A.b(p,1)
p=p[1]
p=p==null?b3:p.toLowerCase()}p=p==="true"?"\u062a\u0645\u062a \u0642\u0631\u0627\u0621\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0646\u062c\u0627\u062d":"\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u063a\u064a\u0631 \u0645\u0637\u0627\u0628\u0642\u0629 \u0644\u0644\u0634\u0631\u0648\u0637"}else p=a8
if(e==null)a8=b3
else{a8=e.b
if(1>=a8.length)return A.b(a8,1)
a8=a8[1]}if(a8==null)a8=""
if(d==null)a9=b3
else{a9=d.b
if(1>=a9.length)return A.b(a9,1)
a9=a9[1]}if(a9==null)a9=""
if(c==null)b0=b3
else{b0=c.b
if(1>=b0.length)return A.b(b0,1)
b0=b0[1]}if(b0==null)b0=""
if(b==null)b1=b3
else{b1=b.b
if(1>=b1.length)return A.b(b1,1)
b1=b1[1]}b1=A.mD(b1==null?"":b1)
if(b1==null)b1=0
if(a==null)b2=b3
else{b2=a.b
if(1>=b2.length)return A.b(b2,1)
b2=b2[1]}if(b2==null)b2=""
b2=A.a2(["isValid",a0==="true","receiptNumber",a1,"targetCompanyTotal",a2,"receiptDate",a3,"receiptTime",a4,"storeChainDetected",a5,"branchDetected",a6,"isBranchMatched",a7!=="false","message",p,"matchedRuleId",a8,"matchedRuleTitle",a9,"matchedRewardValue",b0,"matchedRewardAmount",b1,"matchedRewardType",b2,"extractedProducts",A.d([],t.Y),"unfulfilledConditions",A.d([],t.s)],t.N,t.z)
b2.m(0,b4,"repair_failed")
return b2}},
ru(a){var s,r,q,p,o,n,m,l,k,j,i,h=null
try{s=new A.c2("")
r=0
q=0
p=!1
o=!1
n=0
l=a.length
for(;;){k=n
if(typeof k!=="number")return k.bh()
if(!(k<l))break
A:{m=B.a.j(a,n)
k=!1
if(!p)if(J.I(m,",")){k=$.pt()
j=A.aq(n)
if(j<0||j>l)A.bd(A.an(j,0,l,h,h))
k=k.dr(a,j)!=null}if(k)break A
k=s
j=A.j(m)
k.a+=j
if(o){o=!1
break A}if(J.I(m,"\\")){o=!0
break A}if(J.I(m,'"')){p=!p
break A}if(!p){if(J.I(m,"{")){k=r
if(typeof k!=="number")return k.aW()
r=k+1}if(J.I(m,"}")){k=r
if(typeof k!=="number")return k.bj()
r=k-1}if(J.I(m,"[")){k=q
if(typeof k!=="number")return k.aW()
q=k+1}if(J.I(m,"]")){k=q
if(typeof k!=="number")return k.bj()
q=k-1}}}k=n
if(typeof k!=="number")return k.aW()
n=k+1}if(p)s.a+='"'
for(;;){l=q
if(typeof l!=="number")return l.aj()
if(!(l>0))break
s.a+="]"
l=q
if(typeof l!=="number")return l.bj()
q=l-1}for(;;){l=r
if(typeof l!=="number")return l.aj()
if(!(l>0))break
s.a+="}"
l=r
if(typeof l!=="number")return l.bj()
r=l-1}l=s.a
l=A.U(t.f.a(B.e.a4(l.charCodeAt(0)==0?l:l,h)),t.N,t.z)
return l}catch(i){return h}},
ci:function ci(a,b,c){this.a=a
this.b=b
this.c=c},
jS:function jS(){},
jT:function jT(){},
jU:function jU(){},
k4:function k4(a){this.a=a},
jQ:function jQ(a){this.a=a},
kb:function kb(){},
kc:function kc(){},
kd:function kd(){},
ke:function ke(a,b){this.a=a
this.b=b},
kf:function kf(){},
kg:function kg(){},
kh:function kh(){},
jV:function jV(){},
jW:function jW(){},
jX:function jX(a,b,c){this.a=a
this.b=b
this.c=c},
jY:function jY(){},
jZ:function jZ(){},
jR:function jR(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
k_:function k_(){},
k0:function k0(){},
k1:function k1(){},
k2:function k2(){},
k3:function k3(a){this.a=a},
k5:function k5(){},
k6:function k6(){},
k7:function k7(){},
k8:function k8(){},
k9:function k9(){},
ka:function ka(){},
kj:function kj(){},
ki:function ki(a){this.a=a},
jO:function jO(){},
jP:function jP(){},
ob(a,b){var s,r,q=b.gbK(),p=B.a.k(q),o=B.a.k(a.r)
if(p.length===0||o.length===0)return null
q=new A.ko()
s=q.$1(o)
r=t.dv
return new A.D(A.d(p.split("\u2022"),t.s),t.dG.a(new A.kl(q)),r).O(0,r.i("i(u.E)").a(new A.km())).u(0,new A.kn(s))},
oc(a,b){var s=null,r=b.b,q=r.j(0,"startDate")
q=typeof q=="number"?A.cL(B.c.A(q)):s
r=r.j(0,"endDate")
r=typeof r=="number"?A.cL(B.c.A(r)):s
return A.vf(a.d,q,r)},
d9:function d9(a,b,c){this.a=a
this.b=b
this.c=c},
kk:function kk(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
kr:function kr(a,b){this.a=a
this.b=b},
kq:function kq(a){this.a=a},
kp:function kp(a){this.a=a},
ko:function ko(){},
kl:function kl(a){this.a=a},
km:function km(){},
kn:function kn(a){this.a=a},
uY(a,b,c,d,e,f,g,h,i,j,k,l,m){var s,r
if(f)return B.G
if(h)return B.H
if(g)return B.z
if(!i)return B.w
s=A.n4(j+" "+B.b.D(l," "))
if(s===B.E||s===B.F||s===B.w)return s
if(!d)return B.n
if(a===!1)return B.A
if(!e)return B.B
if(b===!1)return B.C
if(k>0&&m<k)return B.o
r=l.length!==0?A.n4(B.b.gF(l)):s
if(r===B.n&&c!=null&&c>0&&c<k)return B.o
return r},
vg(a,b,c,d,e,f){var s,r,q,p
if(a.a)return null
s=A.vh(a,f)
r=a.f
q=J.bA(r,new A.lY())||a.c>0
p=A.uY(b,c,A.uK(r,e),q,a.x,a.dy,a.fy,a.fx,a.fr,a.y,d,s,a.c)
s=B.b5.j(0,p)
return s==null?null:A.a2(["code",p.b,"title",s.a,"hint",s.b,"action",s.c.b],t.N,t.z)},
vh(a,b){var s,r,q=t.s,p=A.d([],q),o=a.z
if(o.length!==0)q=o
else if(J.a9(b))q=A.rf(b,a)
else{o=B.a.k(a.y)
q=A.d([o.length!==0?o:"\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u063a\u064a\u0631 \u0645\u0637\u0627\u0628\u0642\u0629 \u0644\u0634\u0631\u0648\u0637 \u0627\u0644\u062d\u0645\u0644\u0629"],q)}o=q.length
s=0
for(;s<q.length;q.length===o||(0,A.r)(q),++s){r=q[s]
if(B.a.k(r).length!==0)p.push(r)}return p},
ep:function ep(a,b){this.a=a
this.b=b},
aG:function aG(a,b,c){this.a=a
this.b=b
this.c=c},
lY:function lY(){},
rE(a,b,c){var s,r,q,p,o,n,m,l,k,j="requiredProducts",i=t.N,h=A.J(i),g=new A.kt(h),f=A.J(i),e=A.d([],t.n)
for(s=a.length,r=t.g,q=0;q<a.length;a.length===s||(0,A.r)(a),++q){p=a[q]
o=p.b
if(b){o=r.a(o.j(0,j))
g.$1(A.bg(o==null?B.u:o,!0,i))}else{o=r.a(o.j(0,j))
h.C(0,A.bg(o==null?B.u:o,!0,i))}for(o=J.C(p.c),n=p.a+"_";o.l();){m=o.gp()
if(b){l=m.a
l=f.n(0,n+(l.length!==0?l:m.b))}else l=!0
if(l)B.b.n(e,m)
l=m.dy
g.$1(l!=null?l.r:m.as)
g.$1(m.y)}}s=A.p(h,h.$ti.c)
if(b){i=A.J(i)
for(r=a.length,q=0;q<a.length;a.length===r||(0,A.r)(a),++q)for(o=a[q].gbx(),n=o.length,k=0;k<o.length;o.length===n||(0,A.r)(o),++k){m=B.a.k(o[k])
if(m.length!==0)i.n(0,m)}i=A.p(i,i.$ti.c)}else i=B.b.gaB(a).gbx()
r=B.b.u(a,new A.ku())
return new A.ks(c,b,e,s,i,r,b?0:new A.aU(new A.v(e,t.dK.a(new A.kv()),t.gY),t.by.a(new A.kw()),t.gq).U(0,B.b.gaB(a).gaL(),new A.kx(),t.i))},
rF(a){var s,r,q,p,o,n=t.N,m=A.K(n,n)
for(n=a.length,s=0;s<a.length;a.length===n||(0,A.r)(a),++s){r=a[s]
for(q=0;p=r.gdJ(),q<p.length;++q){o=B.a.k(p[q])
if(o.length!==0)m.az(o,new A.ky(q,r))}}n=m.$ti
p=n.i("aT<1>")
p=A.p(new A.aT(m,p),p.i("e.E"))
n=n.i("ai<2>")
n=A.p(new A.ai(m,n),n.i("e.E"))
return new A.dq(p,n)},
ks:function ks(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
kt:function kt(a){this.a=a},
ku:function ku(){},
kv:function kv(){},
kw:function kw(){},
kx:function kx(){},
kz:function kz(){},
ky:function ky(a,b){this.a=a
this.b=b},
rG(a,b){var s,r,q,p=A.d([],t.n),o=t.g.a(b.j(0,"promotionalRules"))
o=J.C(o==null?B.u:o)
s=t.f
r=t.N
q=t.z
while(o.l())p.push(A.mG(A.U(s.a(o.gp()),r,q),a))
return new A.ba(a,b,p)},
rH(a){var s
t.g.a(a)
s=a==null?B.u:a
return A.bg(s,!0,t.N)},
oe(a){var s,r,q,p,o=A.J(t.N)
for(s=A.rH(a),r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=B.a.k(s[q])
if(p.length!==0)o.n(0,p)}o=A.p(o,o.$ti.c)
return o},
ba:function ba(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.e=_.d=$},
of(a,b){return J.bA(b,new A.kE(a))},
rK(a,b){var s=b.c
if(J.bB(s))return a.c>=b.gaL()
return J.a9(A.em(J.I(b.b.j(0,"allowMultipleChances"),!0),!0,B.l,b.gbF(),s,a,b.gbR()))},
rI(a){var s,r
t.h2.a(a)
s=a.c
r=J.Z(s)
return r.gI(s)?a.gaL()>0:r.u(s,new A.kB())},
es(a){var s,r,q=A.d([],t.c)
for(s=J.C(a.f);s.l();){r=s.gp()
if(r.d)q.push(r)}return q},
rN(a,b,c,d,e,f){var s,r,q=null
if(a||c)return q
if(d.a>=25e6)return q
if(f.dy||f.fx||f.fy||!f.fr||!f.x||!e)return q
s=A.b1(f.b,!0)
r=A.f("[^0-9]+",!0,!1)
if(B.a.k(A.n(s,r," ")).length===0)return q
if(!J.bA(b,A.vs()))return q
if(A.of(f,b))return q
if(A.es(f).length===0)return"no_company_lines"
return"short_amount"},
rO(a,b,c,d){var s,r,q
if(!d.a)return"not_valid"
s=A.b1(b.b,!0)
r=A.f("[^0-9]+",!0,!1)
s=B.a.k(A.n(s,r," "))
r=A.b1(d.b,!0)
q=A.f("[^0-9]+",!0,!1)
if(s!==B.a.k(A.n(r,q," ")))return"other_number"
if(B.a.k(b.d)!==B.a.k(d.d))return"other_date"
if(!A.of(d,a))return"still_short"
if(c)return"price_flags"
if(A.rJ(b,d))return"lost_discounts"
if(!A.rM(b,d))return"other_lines"
return null},
cs(a,b,c,d,e,f){return A.rP(a,b,c,d,e,f)},
rP(a1,a2,a3,a4,a5,a6){var s=0,r=A.au(t.h0),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0
var $async$cs=A.av(function(a7,a8){if(a7===1){o.push(a8)
s=p}for(;;)switch(s){case 0:d=new A.bE()
$.cd()
d.aC()
n=null
m=null
p=4
s=7
return A.Y(a5.$0(),$async$cs)
case 7:j=a8
n=j
l=j
s=8
return A.Y(a4.$1(l.f),$async$cs)
case 8:b=A
a=a1.$0()
a0=a2
s=9
return A.Y(a3.$1(l.f),$async$cs)
case 9:m=b.rO(a,a0,a8,l)
p=2
s=6
break
case 4:p=3
c=o.pop()
k=A.b0(c)
m="error"
s=6
break
case 3:s=2
break
case 6:h=n!=null&&m==null
s=!h?10:11
break
case 10:s=12
return A.Y(a4.$1(a2.f),$async$cs)
case 12:case 11:if(d.b==null)d.b=$.cq.$0()
g=h?n.cz(a2.Q+n.Q):a2
f=A.K(t.N,t.K)
f.m(0,"reason",a6)
f.m(0,"used",h)
e=m
if(e!=null)f.m(0,"not_used",e)
f.m(0,"ms",d.gaI())
f.m(0,"first_total",a2.c)
f.m(0,"first_lines",J.W(a2.f))
e=n
e=e==null?null:e.c
if(e!=null)f.m(0,"second_total",e)
e=n
e=e==null?null:J.W(e.f)
if(e!=null)f.m(0,"second_lines",e)
q=new A.b4(g,f)
s=1
break
case 1:return A.as(q,r)
case 2:return A.ar(o.at(-1),r)}})
return A.at($async$cs,r)},
rJ(a,b){var s=new A.kC()
return B.b.u(A.es(a),s)&&!B.b.u(A.es(b),s)},
rM(a,b){var s,r,q,p,o,n,m=A.es(a),l=A.es(b)
for(s=m.length,r=l.$flags|0,q=0,p=0;o=m.length,p<o;m.length===s||(0,A.r)(m),++p){n=B.b.ea(l,new A.kD(m[p]))
if(n<0)continue
r&1&&A.bO(l,"removeAt",1)
o=l.length
if(n>=o)A.bd(A.en(n,null))
l.splice(n,1)[0];++q}return q*3>=o*2},
rL(a,b){var s,r=B.a.k(a.e)
if(r.length!==0&&r===B.a.k(b.e))return!0
s=A.nT(a.a)
if(s.length!==0&&s===A.nT(b.a))return!0
return a.ga7()>0&&Math.abs(a.ga7()-b.ga7())<0.01},
kE:function kE(a){this.a=a},
kB:function kB(){},
kC:function kC(){},
kD:function kD(a){this.a=a},
q3(a){var s,r,q,p,o,n,m="brand_words",l="misaligned"
if(a.dy!=null)return"set_backed"
if(a.fx!=null)return"product_scope"
if(a.fr!==!1)return m
if(a.e==="combo_spend"&&B.b.u(a.y,new A.f8()))return m
if(!a.gaf())return"no_listed_items"
s=a.as
r=a.Q
q=s.length
p=r.length
if(q!==p)return l
for(o=0;o<q;++o){if(B.a.k(s[o]).length!==0){if(!(o<p))return A.b(r,o)
n=B.a.k(r[o]).length===0}else n=!0
if(n)return l}return null},
nu(a){var s,r,q,p=A.d(a.slice(0),A.x(a))
if(p.length===0)return B.M
if(B.b.u(p,new A.f9()))return B.a4
s=A.d([],t.n)
for(r=p.length,q=0;q<p.length;p.length===r||(0,A.r)(p),++q)B.b.C(s,p[q])
return A.mm(s)},
mm(a){var s,r,q,p,o,n,m,l,k=J.pW(a),j=k.length
if(j===0)return B.M
s=t.W
r=A.K(t.N,s)
for(q=0;q<k.length;k.length===j||(0,A.r)(k),++q){p=k[q]
o=A.q3(p)
if(o!=null){j=p.a
return new A.ch(null,o,j.length!==0?j:p.b)}for(n=p.Q,m=0;m<n.length;++m){l=B.a.k(n[m])
r.az(l,new A.fa(p,m,l))}}return new A.ch(A.nS(new A.ai(r,r.$ti.i("ai<2>")),s),"campaign_rules","")},
ch:function ch(a,b,c){this.a=a
this.b=b
this.c=c},
f8:function f8(){},
f9:function f9(){},
fa:function fa(a,b,c){this.a=a
this.b=b
this.c=c},
nE(a){var s,r,q,p,o,n,m,l,k=t.N,j=A.J(k),i=A.K(k,t.cq)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=A.aw(a[r])
if(q.length===0)continue
j.n(0,B.b.gF(q))
for(p=A.x(q),o=p.i("c3<1>"),n=new A.c3(q,1,null,o),n.d7(q,1,null,p.c),n=new A.a7(n,n.gq(0),o.i("a7<u.E>")),o=o.i("u.E");n.l();){p=n.d
if(p==null)p=o.a(p)
if(p.length>=3){m=$.a6()
m=m.b.test(p)}else m=!0
if(m)continue
m=i.j(0,p)
if(m==null){m=A.J(k)
i.m(0,p,m)
p=m}else p=m
p.n(0,B.b.gF(q))}}k=A.J(k)
for(s=new A.ae(i,i.$ti.i("ae<1,2>")).gv(0);s.l();){l=s.d
p=l.b
if(p.gq(p)>=2)k.n(0,l.a)}return new A.bS(j,k)},
mq(a){var s=A.bR(a),r=A.f("[\u0623\u0625\u0622]",!0,!1)
s=A.n(s,r,"\u0627")
s=A.n(s,"\u0629","\u0647")
s=A.n(s,"\u0649","\u064a")
r=A.f("[^\u0600-\u06ffa-zA-Z0-9]+",!0,!1)
s=A.n(s,r," ")
r=A.f("[\u064b-\u065f\u0670\u0640]",!0,!1)
s=A.n(s,r,"")
r=A.f("\\s+",!0,!1)
return B.a.k(A.n(s,r," ")).toLowerCase()},
bR(a){var s,r,q
for(s=new A.eq(a),r="";s.l();){q=s.d
if(q>=1632&&q<=1641)r+=A.af(48+q-1632)
else r=q>=1776&&q<=1785?r+A.af(48+q-1776):r+A.af(q)}return r.charCodeAt(0)==0?r:r},
aw(a){var s=t.U
s=A.p(new A.v(A.d(A.mq(a).split(" "),t.s),t.Q.a(new A.fn()),s),s.i("e.E"))
return s},
fC(a,b){var s,r,q,p,o,n,m,l
if(a===b)return!1
s=a.length
if(s<4||b.length<4)return!1
r=b.length
if(Math.abs(s-r)>1)return!1
q=r>s
p=s>r
o=0
n=0
m=0
for(;;){if(!(o<s&&n<r))break
A:{if(!(o<s))return A.b(a,o)
l=a[o]
if(!(n<r))return A.b(b,n)
if(l===b[n]){++o;++n
break A}++m
if(m>1)return!1
if(p)++o
else{++n
o=q?o:o+1}}}return m+(s-o+(r-n))===1},
mr(a,b){var s,r,q,p,o,n,m,l
if(a===b)return!1
s=a.length
if(s<3||b.length<3)return!1
r=$.a6().b
if(!r.test(a))r=r.test(b)
else r=!0
if(r)return!1
r=b.length
if(s===r){for(q=-1,p=0;p<s;++p){o=a[p]
if(!(p<r))return A.b(b,p)
if(o===b[p])continue
if(q>=0)return!1
q=p}if(q<0)return!1
if(!(q<s))return A.b(a,q)
s=a[q]
if(!(q<r))return A.b(b,q)
n=A.mz([s,b[q]],t.N)
return n.a===2&&n.h(0,"\u0648")&&n.h(0,"\u064a")}if(Math.abs(s-r)!==1)return!1
s=s>r
m=s?a:b
l=s?b:a
for(s=m.length,p=0;p<s;++p){if(!B.bK.h(0,m[p]))continue
if(B.a.K(m,0,p)+B.a.J(m,p+1)===l)return!0}return!1},
nx(a){return new A.bI(A.qb(a),t.c3)},
qb(a){return function(){var s=a
var r=0,q=1,p=[],o,n
return function $async$nx(b,c,d){if(c===1){p.push(d)
r=q}for(;;)switch(r){case 0:o=s.length,n=0
case 2:if(!(n<o)){r=4
break}r=s[n]==="\u0648"?5:6
break
case 5:r=7
return b.b=B.a.K(s,0,n)+"\u064a"+B.a.J(s,n+1),1
case 7:case 6:r=s[n]==="\u064a"?8:9
break
case 8:r=10
return b.b=B.a.K(s,0,n)+"\u0648"+B.a.J(s,n+1),1
case 10:case 9:case 3:++n
r=2
break
case 4:return 0
case 1:return b.c=p.at(-1),3}}}},
nC(a){var s,r,q,p,o,n=a.length
if(!B.bI.h(0,n))return!1
s=A.f("^\\d+$",!0,!1)
if(!s.b.test(a))return!1
for(r=n-2,q=0,p=3;r>=0;--r,p=4-p)q+=(a.charCodeAt(r)-48)*p
o=B.d.ao(10-B.d.ao(q,10),10)
s=n-1
if(!(s>=0))return A.b(a,s)
return o===a.charCodeAt(s)-48},
qf(a,b){var s,r,q,p=a.length,o=b.length
if(p!==o||p<8)return!1
s=A.f("^\\d+$",!0,!1)
if(s.b.test(a)){s=A.f("^\\d+$",!0,!1)
s=!s.b.test(b)}else s=!0
if(s)return!1
for(r=0,q=0;q<p;++q){s=a[q]
if(!(q<o))return A.b(b,q)
if(s!==b[q]){++r
s=r>1}else s=!1
if(s)return!1}return r===1},
qg(a,b){var s,r,q,p=A.f("^\\d{14}$",!0,!1)
if(p.b.test(a)){p=A.f("^\\d{13}$",!0,!1)
p=!p.b.test(b)}else p=!0
if(p)return!1
for(p=a.length,s=0;s<p;s=r){r=s+1
q=A.jE(s,r,p)
if(a.substring(0,s)+a.substring(q)===b)return!0}return!1},
qe(a,b){return $.pi().ad(0,A.bR(b)).u(0,new A.fB(a))},
nD(a,b){var s,r,q,p=A.aw(a),o=A.aw(b)
if(p.length===0||o.length===0)return!1
s=B.b.gF(p)
r=B.b.gF(o)
q=!0
if(s!==r)if(!A.fC(s,r))if(!A.fH(s,r))if(!(p.length>1&&s+p[1]===r))q=o.length>1&&r+o[1]===s
return q},
qi(a,b){var s,r,q=$.a6(),p=A.bR(a)
q=q.b
if(q.test(p))return!1
p=A.bR(b)
if(!q.test(p))return!1
if(A.dP(a)+2>17)return!1
s=A.aw(a)
for(r=0;r<s.length;++r)if(A.nD(B.b.D(B.b.aY(s,r)," "),b))return!1
return!A.q8(s,A.aw(b))},
q8(a,b){var s,r,q,p,o,n,m,l
for(s=a.length,r=0,q=0;q<a.length;a.length===s||(0,A.r)(a),++q,r=l){p=a[q]
o=p.length>=3
for(;;){n=b.length
if(r<n){if(!(r>=0))return A.b(b,r)
n=b[r]
m=!0
if(n!==p)if(!(o&&B.a.E(n,p)))if(!A.fC(p,n)){if(!(r<b.length))return A.b(b,r)
if(!A.mr(p,b[r])){if(!(r<b.length))return A.b(b,r)
n=A.fH(p,b[r])}else n=m}else n=m
else n=m
else n=m
n=!n}else n=!1
if(!n)break;++r}l=r+1
if(r>=b.length)return!1}return!0},
mp(a,b,c,d){var s,r,q,p=A.aw(a),o=A.aw(b)
if(o.length===0)return!1
if(A.mo(A.mq(a).length,p,o,d,!1))return!0
if(!c)return!1
s=A.dP(a)
if(A.mo(s,p,o,d,!0))return!0
r=A.fG(p)
q=A.fG(o)
if(r.length===p.length&&q.length===o.length)return!1
return A.mo(s,r,q,d,!0)},
mo(a,b,c,d,e){var s,r
if(A.cK(b,c,1,!1))return!0
if(A.nw(b,c,a,e)||A.q9(b,c))return!0
s=A.fg(b)
r=A.fg(c)
if(A.cK(s,r,1,!0))return!0
return d!=null&&A.q7(a,s,r,d)},
dP(a){var s,r,q=A.bR(a),p=A.f("[\u064b-\u0670\u065f\u0640]",!0,!1)
q=A.n(q,p,"")
p=A.f("\\s+",!0,!1)
s=B.a.k(A.n(q,p," ")).length
r=A.mq(a).length
return s>r?s:r},
fG(a){var s,r,q,p,o,n,m,l=A.d([],t.s)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=a[r]
for(p=q.length,o=0,n=1;n<p;++n){m=q.charCodeAt(n)
if(m>=48&&m<=57){m=q.charCodeAt(n-1)
m=!(m>=48&&m<=57)}else m=!1
if(m){B.b.n(l,B.a.K(q,o,n))
o=n}}B.b.n(l,B.a.J(q,o))}return l},
fg(a){var s,r,q,p,o,n,m=A.d([],t.s)
for(s=0;s<a.length;++s){r=a[s]
q=$.pk().H(r)
if(q==null){B.b.n(m,r)
continue}p=q.b
if(2>=p.length)return A.b(p,2)
o=p[2]
n=o.length===0
if(!n&&!B.R.h(0,o)){B.b.n(m,r)
continue}if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
B.b.n(m,p)
p=!1
if(n){n=s+1
if(n<a.length){p=a[n]
p=p!=="\u062c"&&B.R.h(0,p)}}if(p)++s}return m},
q6(a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=a1.length,a0=a2.length
if(Math.abs(a-a0)>a3)return a3+1
s=a+1
r=J.nM(s,t.bW)
for(q=a0+1,p=t.S,o=0;o<s;++o)r[o]=A.aM(q,0,!1,p)
for(n=0;n<=a;++n){if(!(n<r.length))return A.b(r,n)
B.b.m(r[n],0,n)}for(m=0;m<=a0;++m){if(0>=r.length)return A.b(r,0)
B.b.m(r[0],m,m)}for(n=1;n<=a;++n)for(q=n>1,p=n-1,l=n-2,m=1;m<=a0;++m){k=a1[p]
j=m-1
i=a2[j]
h=k===i?0:1
g=r.length
if(!(p<g))return A.b(r,p)
f=r[p]
e=f.length
if(!(m<e))return A.b(f,m)
d=f[m]+1
if(!(n<g))return A.b(r,n)
c=r[n]
if(!(j<c.length))return A.b(c,j)
b=c[j]+1
if(b<d)d=b
if(!(j<e))return A.b(f,j)
b=f[j]+h
if(b<d)d=b
j=!1
if(q)if(m>1){f=m-2
if(k===a2[f]){if(!(l>=0))return A.b(a1,l)
if(a1[l]===i){if(!(l<g))return A.b(r,l)
k=r[l]
if(!(f<k.length))return A.b(k,f)
f=k[f]+1<d
k=f}else k=j}else k=j}else k=j
else k=j
if(k){if(!(l>=0&&l<g))return A.b(r,l)
k=r[l]
j=m-2
if(!(j>=0&&j<k.length))return A.b(k,j)
d=k[j]+1}B.b.m(c,m,d)}if(!(a<r.length))return A.b(r,a)
a=r[a]
if(!(a0<a.length))return A.b(a,a0)
return a[a0]},
fH(a,b){var s,r,q,p
if(a===b)return!1
s=$.a6().b
if(!s.test(a))s=s.test(b)
else s=!0
if(s)return!1
a=A.nz(a)
b=A.nz(b)
r=a.length
q=b.length
r=r<q?r:q
if(a===b)return r>=5
if(r<5)return!1
p=r>=8?2:1
return A.q6(a,b,p)<=p},
nz(a){return a.length>4&&B.a.E(a,"\u0627\u0644")?B.a.J(a,2):a},
q7(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h
if(c.length===0||b.length<2)return!1
s=B.b.gF(c)
if(s.length>=3){r=$.a6()
r=r.b.test(s)||d.b.h(0,s)}else r=!0
if(r)return!1
r=d.b
q=d.a
p=a>=17
o=1
for(;;){if(!(o<=2&&o<b.length))break
A:{n=B.b.aY(b,o)
if(B.b.gF(n)!==s)break A
m=!1
l=!0
k=0
for(;;){if(!(k<o&&l))break
B:{if(!(k<b.length))return A.b(b,k)
j=b[k]
i=!1
if(B.b.h(c,j))l=i
else if(r.h(0,j))break B
else{h=k===0
if(h&&q.h(0,j))break B
else if(h&&q.u(0,new A.fh(s,j)))m=!0
else l=i}}++k}if(!l)break A
if(n.length===1){if(p)return!0
break A}if(A.cK(n,c,m?0:1,!0))return!0}++o}return!1},
cK(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e
if(a.length<2||b.length===0)return!1
s=b.length
r=A.aM(s,!1,!1,t.y)
for(q=0,p=0;p<a.length;++p){o=a[p]
n=$.a6()
m=n.b.test(o)
n=b.length
l=-1
k=0
for(;;){if(!(k<n&&l<0))break
if(!(k<s))return A.b(r,k)
if(!r[k]){if(!(k<n))return A.b(b,k)
j=b[k]===o}else j=!1
if(j)l=k;++k}if(l<0&&!m&&p>0&&o.length>=3){k=0
for(;;){n=b.length
if(!(k<n&&l<0))break
if(!(k<s))return A.b(r,k)
j=!1
if(!r[k]){i=$.a6()
if(!(k<n))return A.b(b,k)
n=b[k]
if(!i.b.test(n)){if(!(k<b.length))return A.b(b,k)
n=B.a.E(b[k],o)}else n=j}else n=j
if(n)l=k;++k}}h=!1
if(l<0&&!m){n=p>0
k=0
for(;;){j=b.length
if(!(k<j&&l<0))break
if(!(k<s))return A.b(r,k)
i=!1
if(!r[k]){if(!(k<j))return A.b(b,k)
if(!A.fC(o,b[k])){if(n){if(!(k<b.length))return A.b(b,k)
j=A.mr(o,b[k])}else j=!1
if(!j)if(d){if(!(k<b.length))return A.b(b,k)
j=A.fH(o,b[k])}else j=i
else j=!0}else j=!0}else j=i
if(j){l=k
h=!0}++k}}if(l<0&&!m&&p>0&&o.length>=3)for(n=A.nx(o),j=n.$ti,n=new A.aZ(n.a(),j.i("aZ<1>")),j=j.c;n.l();){i=n.b
if(i==null)i=j.a(i)
k=0
for(;;){g=b.length
if(!(k<g&&l<0))break
if(!(k<s))return A.b(r,k)
f=!1
if(!r[k]){e=$.a6()
if(!(k<g))return A.b(b,k)
g=b[k]
if(!e.b.test(g)){if(!(k<b.length))return A.b(b,k)
g=B.a.E(b[k],i)}else g=f}else g=f
if(g){l=k
h=!0}++k}if(l>=0)break}if(l<0)return!1
if(h){++q
n=q>c}else n=!1
if(n)return!1
B.b.m(r,l,!0)}return!0},
nw(a,b,c,d){var s,r,q,p,o,n,m,l,k
if(a.length<3)return!1
s=B.b.D(a," ").length
if((d&&c>s?c:s)<17)return!1
r=B.b.gaK(a)
q=r.length
p=!0
if(q!==0)if(q<=2){q=$.a6()
q=q.b.test(r)}else q=p
else q=p
if(q)return!1
o=a.length-1
q=A.ev(a,0,A.by(o,"count",t.S),A.x(a).c)
n=q.O(0,q.$ti.i("i(u.E)").a(new A.fk())).gq(0)
if(n<2)q=!(d&&n>=1&&o>=3)
else q=!1
if(q)return!1
m=A.aM(b.length,!1,!1,t.y)
for(l=0;l<a.length-1;++l){k=A.dO(b,m,new A.fl(a,l))
if(k<0)return!1
B.b.m(m,k,!0)}return A.dO(b,m,new A.fm(r))>=0},
q9(a,b){var s,r,q,p,o,n,m,l
for(s=t.N,r=0;q=r+1,p=a.length,q<p;r=q){if(!(r<p))return A.b(a,r)
o=a[r]
n=a[q]
if(o.length>2&&n.length>2)continue
p=$.a6().b
if(!p.test(o))p=p.test(n)
else p=!0
if(p)continue
m=o+n
if(m.length<4||!B.b.h(b,m))continue
p=A.p(B.b.aZ(a,0,r),s)
p.push(m)
B.b.C(p,B.b.aY(a,r+2))
l=A.x(p)
if(new A.v(p,l.i("i(1)").a(new A.fi()),l.i("v<1>")).gq(0)<2)continue
if(A.cK(p,b,0,!1))return!0}return!1},
qd(a,b){var s,r,q,p,o,n,m,l,k=A.fg(A.aw(a)),j=A.fg(A.aw(b)),i=new A.fA()
for(s=0;r=s+1,q=j.length,r<q;s=r){if(!(s<q))return A.b(j,s)
q=j[s]
if(q.length>=4){p=$.a6()
q=!p.b.test(q)}else q=!1
if(q){if(!(r<j.length))return A.b(j,r)
q=j[r]
if(q.length>=4){p=$.a6()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=j.length
if(!(s<q))return A.b(j,s)
p=j[s]
if(!(r<q))return A.b(j,r)
o=B.b.bD(k,p+j[r])
if(o<0||!i.$2(k,o))continue
if(A.cK(k,A.mn(j,s),0,!1))return!0}for(n=0;m=n+1,q=k.length,m<q;n=m){if(!(n<q))return A.b(k,n)
q=k[n]
if(q.length>=4){p=$.a6()
q=!p.b.test(q)}else q=!1
if(q){if(!(m<k.length))return A.b(k,m)
q=k[m]
if(q.length>=4){p=$.a6()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=k.length
if(!(n<q))return A.b(k,n)
p=k[n]
if(!(m<q))return A.b(k,m)
if(!B.b.h(j,p+k[m]))continue
l=A.mn(k,n)
if(!i.$2(l,n))continue
if(A.cK(l,j,0,!1))return!0}return!1},
mn(a,b){var s,r,q=A.p(B.b.aZ(a,0,b),t.N),p=a.length
if(!(b<p))return A.b(a,b)
s=a[b]
r=b+1
if(!(r<p))return A.b(a,r)
q.push(s+a[r])
B.b.C(q,B.b.aY(a,b+2))
return q},
qc(a,b){var s,r,q,p,o,n,m,l,k,j,i=A.aw(a),h=A.aw(b)
if(i.length<3||A.dP(a)<17)return!1
s=B.b.gaK(i)
if(s.length===2){r=$.a6()
r=r.b.test(s)}else r=!0
if(r)return!1
q=B.b.aZ(i,0,i.length-1)
r=A.x(q)
if(new A.v(q,r.i("i(1)").a(new A.fw()),r.i("v<1>")).gq(0)<2)return!1
r=h.length
p=A.aM(r,!1,!1,t.y)
for(o=-1,n=0;m=q.length,n<m;++n){l=A.dO(h,p,new A.fx(q,n))
if(l>=0)B.b.m(p,l,!0)
else{if(n===0||o>=0)return!1
o=n}}if(o<0)return!1
k=new A.fz()
if(!(o<m))return A.b(q,o)
j=q[o]
if(!k.$1(j))return!1
for(l=0;l<h.length;++l){if(!(l<r))return A.b(p,l)
m=!0
if(!p[l])if(k.$1(h[l])){if(!(l<h.length))return A.b(h,l)
m=!A.mr(j,h[l])}if(m)continue
B.b.m(p,l,!0)
if(A.dO(h,p,new A.fy(s))>=0)return!0
B.b.m(p,l,!1)}return!1},
qj(a,b){var s,r,q,p,o,n,m=A.aw(a),l=A.aw(b)
if(m.length<4||B.b.gaK(m).length!==2)return!1
for(s=0;r=m.length,s+2<r;s=p){if(!(s<r))return A.b(m,s)
q=m[s]
p=s+1
if(!(p<r))return A.b(m,p)
o=m[p]
if(q.length>2&&o.length>2)continue
r=$.a6().b
if(!r.test(q))r=r.test(o)
else r=!0
if(r)continue
n=q+o
if(n.length<4||!B.b.h(l,n))continue
if(A.nw(A.mn(m,s),l,0,!1))return!0}return!1},
qa(a,b,c){var s,r,q=new A.fj(c),p=A.f("^(\\d+)(.*)$",!0,!1)
if(!(b>=0&&b<a.length))return A.b(a,b)
s=p.H(a[b])
if(s==null)return null
p=s.b
if(2>=p.length)return A.b(p,2)
r=p[2]
r.toString
if(q.$1(r)){if(1>=p.length)return A.b(p,1)
q=p[1]
q.toString
return new A.b4(q,1)}if(r.length===0){r=b+1
q=r<a.length&&q.$1(a[r])}else q=!1
if(q){if(1>=p.length)return A.b(p,1)
q=p[1]
q.toString
return new A.b4(q,2)}return null},
ny(a,b){var s,r,q,p,o,n=A.d([],t.s)
for(s=0;s<a.length;++s){r=A.qa(a,s,b)
if(r==null){if(!(s>=0&&s<a.length))return A.b(a,s)
B.b.n(n,a[s])
continue}if(s>0){q=$.pj()
p=s-1
if(!(p<a.length))return A.b(a,p)
p=a[p]
o=q.b.test(p)}else o=!1
q=r.a
if(o){if(0>=n.length)return A.b(n,-1)
q=n.pop()+"+"+q+"#"}else q+="#"
B.b.n(n,q)
s+=r.b-1}return n},
qh(a,b){var s,r,q,p,o,n=$.ne(),m=A.bR(a)
if(n.b.test(m))return!1
s=A.ny(A.aw(a),!1)
if(!B.b.u(s,new A.fD()))return!1
n=A.x(s)
if(new A.v(s,n.i("i(1)").a(new A.fE()),n.i("v<1>")).gq(0)<2)return!1
r=A.ny(A.aw(b),!0)
q=A.aM(r.length,!1,!1,t.y)
for(n=s.length,p=0;p<s.length;s.length===n||(0,A.r)(s),++p){o=A.dO(r,q,new A.fF(s[p]))
if(o<0)return!1
B.b.m(q,o,!0)}return!0},
dO(a,b,c){var s,r
for(s=b.length,r=0;r<a.length;++r){if(!(r<s))return A.b(b,r)
if(!b[r]&&c.$1(a[r]))return r}return-1},
fo(a,b,c,d,e){var s,r,q,p,o,n=new A.fv(b,d),m=n.$1(new A.fp(a,e))
if(J.W(m)!==0||!c)return m
s=n.$1(new A.fq(a,e))
if(J.W(s)!==0)return s
r=n.$1(new A.fr(a))
if(J.W(r)!==0)return r
q=n.$1(new A.fs(a))
p=J.Z(q)
if(p.gq(q)!==0)return p.gq(q)===1?q:B.i
o=n.$1(new A.ft(a))
p=J.Z(o)
if(p.gq(o)!==0)return p.gq(o)===1?o:B.i
return n.$1(new A.fu(a))},
nB(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=$.ne(),d=A.bR(a)
if(e.b.test(d))return B.i
s=A.vy(a)
r=A.nF(A.fG(A.aw(s)))
q=A.dP(s)
p=A.K(t.N,t.i)
for(e=b.length,d=c.b,o=1/0,n=0;n<b.length;b.length===e||(0,A.r)(b),++n){m=b[n]
l=B.a.k(m.a)
if(l.length===0)continue
k=A.uD(r,A.nF(A.fG(A.aw(l))),d,q)
if(k==null)continue
j=B.a.k(m.b)
i=j.length!==0?j:"name:"+l
h=p.j(0,i)
if(h==null||k<h)p.m(0,i,k)
if(k<o)o=k}e=A.d([],t.s)
for(d=new A.ae(p,p.$ti.i("ae<1,2>")).gv(0),g=o+1;d.l();){f=d.d
if(f.b<=g)e.push(f.a)}B.b.ap(e)
return e},
nA(a,b){var s,r,q,p=null,o=a.length
if(o===0||o>30)return p
for(s=p,r=0;r<a.length;a.length===o||(0,A.r)(a),++r){q=b.$1(a[r])
if(q.gI(q))return p
if(s==null)s=q
else if(s.gq(s)!==q.gq(q)||!s.dL(q))return p}return B.b.gF(a)},
aJ:function aJ(a,b){this.a=a
this.b=b},
bS:function bS(a,b){this.a=a
this.b=b},
fn:function fn(){},
fB:function fB(a){this.a=a},
fh:function fh(a,b){this.a=a
this.b=b},
fk:function fk(){},
fl:function fl(a,b){this.a=a
this.b=b},
fm:function fm(a){this.a=a},
fi:function fi(){},
fA:function fA(){},
fw:function fw(){},
fx:function fx(a,b){this.a=a
this.b=b},
fz:function fz(){},
fy:function fy(a){this.a=a},
fj:function fj(a){this.a=a},
fD:function fD(){},
fE:function fE(){},
fF:function fF(a){this.a=a},
fv:function fv(a,b){this.a=a
this.b=b},
fp:function fp(a,b){this.a=a
this.b=b},
fq:function fq(a,b){this.a=a
this.b=b},
fr:function fr(a){this.a=a},
fs:function fs(a){this.a=a},
ft:function ft(a){this.a=a},
fu:function fu(a){this.a=a},
nF(a){var s,r,q,p,o,n,m,l,k,j,i=A.d([],t.s)
for(s=!1,r=0;r<a.length;++r){q=$.pH().H(a[r])
s=!1
if(q==null){if(!(r<a.length))return A.b(a,r)
B.b.n(i,a[r])
continue}p=!1
if(r>0){o=r-1
if(!(o<a.length))return A.b(a,o)
o=a[o]
n=o.length
if(n!==0){if(0>=n)return A.b(o,0)
p=o.charCodeAt(0)>=48&&o.charCodeAt(0)<=57}}if(!p){m=!1
if(r>1){p=r-1
if(!(p<a.length))return A.b(a,p)
if(B.I.h(0,a[p])){p=r-2
if(!(p<a.length))return A.b(a,p)
p=a[p]
o=p.length
if(o!==0){if(0>=o)return A.b(p,0)
p=p.charCodeAt(0)>=48&&p.charCodeAt(0)<=57}else p=m}else p=m
m=p}}else m=!0
p=q.b
if(2>=p.length)return A.b(p,2)
l=p[2]
k=l.length===0
if(k&&r+1<a.length){o=r+1
if(!(o<a.length))return A.b(a,o)
j=a[o]
if(B.S.h(0,j)||B.I.h(0,j)){l=j
r=o}else s=k}else s=k
if(B.I.h(0,l)){o=m?"+":""
if(1>=p.length)return A.b(p,1)
B.b.n(i,o+A.j(p[1])+"#")}else{if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
B.b.n(i,p)
if(l.length!==0&&!B.S.h(0,l))B.b.n(i,l)}}return new A.fI(i,s)},
dC(a){var s,r,q
for(s=new A.bT(a),r=t.e8,s=new A.a7(s,s.gq(0),r.i("a7<B.E>")),r=r.i("B.E");s.l();){q=s.d
if(q==null)q=r.a(q)
if(q>=48&&q<=57)return!0}return!1},
tx(a,b){var s,r
if(a===b)return 0
s=$.cJ()
if(s.h(0,a)&&s.h(0,b))return 0.5
s=$.pJ()
r=s.j(0,a)
return r!=null&&r===s.j(0,b)?0.5:1},
dF(a6,a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4=a6.length,a5=a7.length
if(a4-a5<=4)s=!a8&&a5-a4>4
else s=!0
if(s)return 99
s=a5+1
r=t.i
q=A.aM(s,0,!1,r)
p=A.aM(s,0,!1,r)
o=A.aM(s,0,!1,r)
for(n=1;n<=a5;++n){s=n-1
r=p[s]
B.b.m(p,n,r+($.cJ().h(0,a7.charCodeAt(s))?0.5:1))}for(m=1;m<=a4;++m,l=o,o=q,q=p,p=l){k=a6.charCodeAt(m-1)
s=p.length
if(0>=s)return A.b(p,0)
r=p[0]
j=$.cJ()
B.b.m(o,0,r+(j.h(0,k)?0.5:1))
r=o.length
if(0>=r)return A.b(o,0)
i=o[0]
for(h=m>1,g=m-2,f=q.length,n=1;n<=a5;++n){e=n-1
d=a7.charCodeAt(e)
if(!(e<s))return A.b(p,e)
c=p[e]+A.tx(k,d)
if(!(n<s))return A.b(p,n)
b=p[n]
a=b+(j.h(0,k)?0.5:1)
if(!(e<r))return A.b(o,e)
e=o[e]
a0=e+(j.h(0,d)?0.5:1)
if(a<c)c=a
if(a0<c)c=a0
e=!1
if(h)if(n>1)if(k===a7.charCodeAt(n-2)){if(!(g>=0))return A.b(a6,g)
e=a6.charCodeAt(g)===d}if(e){e=n-2
if(!(e>=0&&e<f))return A.b(q,e)
a1=q[e]+0.75
if(a1<c)c=a1}B.b.m(o,n,c)
if(c<i)i=c}if(i>3)return 99}if(!a8){if(!(a5<p.length))return A.b(p,a5)
return p[a5]}for(s=p.length,a2=99,n=2;n<=a5;++n){if(!(n<s))return A.b(p,n)
a3=p[n]
if(a3<a2)a2=a3}return a2},
oH(a){var s=t.e8
return A.rW(new A.v(new A.bT(a),s.i("i(B.E)").a(new A.lr()),s.i("v<B.E>")))},
vy(a){var s=$.pK(),r=t.gQ.a(new A.md())
A.rr(0,0,a.length,"startIndex")
return A.vv(a,s,r,0)},
oL(a){var s,r,q,p,o
if(a.length<3)return null
for(s=0;s<3;++s){if(!(s<a.length))return A.b(a,s)
r=a[s]
if(r.length>3||A.dC(r))return null}r=a.length
if(0>=r)return A.b(a,0)
q=a[0]
if(1>=r)return A.b(a,1)
p=a[1]
if(2>=r)return A.b(a,2)
o=q+p+a[2]
return o.length>=6?o:null},
uD(a,b,c,d){var s,r,q,p={},o=a.a,n=b.a
if(o.length<2||n.length===0||A.dC(B.b.gF(o)))return null
s=c.h(0,B.b.gF(n))
r=s?2:1
q=A.aM(n.length,!1,!1,t.y)
p.a=null
new A.lG(p,o,r,q,n,a,d,s,c,new A.lF(q)).$5(0,0,0,0,!0)
return p.a},
fI:function fI(a,b){this.a=a
this.b=b},
lr:function lr(){},
md:function md(){},
lF:function lF(a){this.a=a},
lG:function lG(a,b,c,d,e,f,g,h,i,j){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j},
lH:function lH(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
rs(a){var s,r,q,p=a.as,o=a.Q
if(p.length!==o.length||B.b.u(p,new A.jH()))return null
s=A.d([],t.cg)
for(r=0;r<p.length;++r){q=B.a.k(p[r])
if(!(r<o.length))return A.b(o,r)
s.push(new A.dp(B.a.k(o[r]),q))}return s},
mO(a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=t.N,a=A.bW(a2,b),a0=A.J(b),a1=A.J(b)
for(s=a3.length,r=t.s,q=!1,p=0;p<a3.length;a3.length===s||(0,A.r)(a3),++p){o=a3[p]
n=o.dy
m=n==null
l=m?null:n.y
if(l==null)l=B.i
m=!m
if(m&&l.length!==0){a.C(0,l)
n=n.r
a.C(0,n)
a0.C(0,l)
a1.C(0,n)
q=!0
continue}k=A.d([],r)
n=m?n.r:o.as
j=n.length
i=0
for(;i<n.length;n.length===j||(0,A.r)(n),++i){h=B.a.k(n[i])
if(h.length!==0)k.push(h)}a.C(0,k)
n=A.d([],r)
for(j=o.y,h=j.length,i=0;i<j.length;j.length===h||(0,A.r)(j),++i){g=B.a.k(j[i])
if(g.length!==0)n.push(g)}a.C(0,n)
a0.C(0,n)
f=m?null:A.rs(o)
if(f==null||B.b.u(f,new A.jG())){a0.C(0,k)
continue}e=A.J(b)
for(n=f.length,i=0;i<f.length;f.length===n||(0,A.r)(f),++i){d=f[i]
m=$.pr()
k=d.b
if(m.b.test(k)&&e.n(0,d.a))a0.n(0,k)
else a1.n(0,k)}}a1.eg(a0)
b=A.d([],r)
for(s=A.w(a),r=A.bv(a,a.r,s.c),n=r.$ti.c;r.l();){m=r.d
if(m==null)m=n.a(m)
if(!a1.h(0,B.a.k(m)))b.push(m)}c=A.p(a,s.c)
return new A.jF(c,b.length===0?c:b,q)},
jF:function jF(a,b,c){this.a=a
this.b=b
this.c=c},
jH:function jH(){},
jG:function jG(){},
ml(a){if($.mk.a>5000)$.mk.aF(0)
return $.mk.az(a,new A.f6(a))},
q1(a){var s,r,q,p,o,n,m=A.f("[\\u064B-\\u065F\\u0670\\u0640]",!0,!1)
m=A.n(a.toLowerCase(),m,"")
s=A.f("[\u0623\u0625\u0622]",!0,!1)
m=A.n(m,s,"\u0627")
m=A.n(m,"\u0629","\u0647")
m=A.n(m,"\u0649","\u064a")
m=A.n(m,"\u0624","\u0648")
r=A.n(m,"\u0626","\u064a")
m=A.f("\\s*\\([^)]*\\)|\\s*\\[[^\\]]*\\]",!0,!1)
r=A.n(r,m," ")
for(q=0;q<11;++q){p=B.aw[q]
r=A.n(r,p," ")}m=A.f("[^\\w\\s\\d\\u0600-\\u06FF]",!0,!1)
m=B.a.a6(A.n(r,m," "),A.f("\\s+",!0,!1))
s=A.x(m)
o=s.i("v<1>")
n=A.p(new A.v(m,s.i("i(1)").a(new A.f5()),o),o.i("e.E"))
return B.a.k(B.b.D(n," "))},
f6:function f6(a){this.a=a},
f5:function f5(){},
nv(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.ml(a)
if(g.length===0||b.length===0)return null
s=A.K(t.S,t.N)
for(r=0;r<b.length;++r){q=A.ml(b[r])
if(q.length!==0)s.m(0,r,q)}if(s.a===0)return null
p=s.$ti
o=p.i("ae<1,2>")
n=o.i("i(e.E)")
m=o.i("v<e.E>")
l=m.i("e.E")
k=A.p(new A.v(new A.ae(s,o),n.a(new A.fb(g)),m),l)
j=k.length
if(j===1){p=B.b.gF(k).a
if(!(p>=0&&p<b.length))return A.b(b,p)
return b[p]}if(j>1)return null
i=A.p(new A.v(new A.ae(s,o),n.a(new A.fc(g)),m),l)
if(i.length!==0){B.b.a5(i,new A.fd())
o=A.x(i)
n=o.i("v<1>")
h=A.p(new A.v(i,o.i("i(1)").a(new A.fe(B.b.gF(i).b.length)),n),n.i("e.E"))
if(h.length===1)if(!new A.ai(s,p.i("ai<2>")).u(0,new A.ff(B.b.gF(h).b,g))){p=B.b.gF(h).a
if(!(p>=0&&p<b.length))return A.b(b,p)
return b[p]}}return A.q5(g,s,b)},
q4(a,b){if(!B.a.E(b,a)||b.length<=a.length)return!1
return B.a.E(B.a.J(b,a.length)," ")},
q5(a,b,c){var s,r,q,p,o,n,m=A.J(t.S)
for(s=A.w(b).i("bp<1,2>"),r=0;r<14;++r){q=B.aF[r]
if(!A.T(a,q,0))continue
for(p=new A.bp(b,b.r,b.e,s);p.l();){o=p.d
n=o.b
if(A.T(n,q,0))m.n(0,o.a)}}if(m.a!==1)return null
s=m.gF(0)
if(!(s>=0&&s<c.length))return A.b(c,s)
return c[s]},
fb:function fb(a){this.a=a},
fc:function fc(a){this.a=a},
fd:function fd(){},
fe:function fe(a){this.a=a},
ff:function ff(a,b){this.a=a
this.b=b},
p9(c4,c5,c6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0=null,c1=864e8,c2=c6==null?c0:A.dI(c6),c3=c5==null?c0:A.dI(c5)
try{s=A.f("(\\d{4})\\s*[/\\-.]\\s*(\\d{1,2})\\s*[/\\-.]\\s*(\\d{1,2})(?!\\d)",!0,!1).H(c4)
r=s==null?A.f("(?<!\\d)(\\d{1,2})\\s*[/\\-.]\\s*(\\d{1,2})\\s*[/\\-.]\\s*(\\d{2,4})(?!\\d)",!0,!1).H(c4):c0
if(s!=null){b5=s.b
if(1>=b5.length)return A.b(b5,1)
b5=b5[1]
b6=s.b
if(2>=b6.length)return A.b(b6,2)
b6=b6[2]
b7=s.b
if(3>=b7.length)return A.b(b7,3)
b8=A.j(b5)+"/"+A.j(b6)+"/"+A.j(b7[3])}else if(r!=null){b5=r.b
if(1>=b5.length)return A.b(b5,1)
b5=b5[1]
b6=r.b
if(2>=b6.length)return A.b(b6,2)
b6=b6[2]
b7=r.b
if(3>=b7.length)return A.b(b7,3)
b7=A.j(b5)+"/"+A.j(b6)+"/"+A.j(b7[3])
b8=b7}else{b5=A.f("[^\\d/\\-]",!0,!1)
b5=A.n(c4,b5,"")
b8=b5}q=b8
if(J.nh(q,"/")){p=J.nj(q,"/")
if(J.W(p)>=3){o=A.bM(J.ac(p,0))
n=A.bM(J.ac(p,1))
m=A.bM(J.ac(p,2))
b5=m
if(typeof b5!=="number")return b5.bh()
if(b5<100){b5=m
if(typeof b5!=="number")return b5.aW()
m=b5+2000}l=new A.lT(c2,c3)
b5=o
if(typeof b5!=="number")return b5.aj()
if(b5>1000){b5=l.$3(o,n,A.bM(J.ac(p,2)))
return b5}b5=o
if(typeof b5!=="number")return b5.aj()
if(b5>12){b5=n
if(typeof b5!=="number")return b5.aX()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,n,o)
return b5}b5=n
if(typeof b5!=="number")return b5.aj()
if(b5>12){b5=o
if(typeof b5!=="number")return b5.aX()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,o,n)
return b5}k=l.$3(m,n,o)
j=l.$3(m,o,n)
i=new A.al(Date.now(),0,!1)
h=i.ak(c1)
g=k.Z(h)
f=j.Z(h)
if(g&&!f)return j
if(f&&!g)return k
if(c2!=null||c3!=null){e=c2!=null?A.aj(A.ak(c2),A.aX(c2),A.aW(c2)):A.aj(2000,1,1)
d=c3!=null?A.aj(A.ak(c3),A.aX(c3),A.aW(c3)):A.aj(2100,1,1)
c=!k.a9(e)&&!k.Z(d)
b=!j.a9(e)&&!j.Z(d)
if(b&&!c)return j
if(c&&!b)return k}a=Math.abs(B.d.a2(i.cD(k).a,c1))
a0=Math.abs(B.d.a2(i.cD(j).a,c1))
b5=a0
b6=a
if(typeof b5!=="number")return b5.bh()
if(typeof b6!=="number")return A.uR(b6)
if(b5<b6){b5=a0
if(typeof b5!=="number")return b5.aX()
b5=b5<=60}else b5=!1
if(b5)return j
return k}}else if(J.nh(q,"-")){a1=J.nj(q,"-")
if(J.W(a1)>=3){a2=A.bM(J.ac(a1,0))
a3=A.bM(J.ac(a1,1))
a4=A.bM(J.ac(a1,2))
a5=new A.lU(c2,c3)
b5=a2
if(typeof b5!=="number")return b5.aj()
if(b5>1000){b5=a5.$3(a2,a3,a4)
return b5}else{b5=a4
if(typeof b5!=="number")return b5.bh()
if(b5<100){b5=a4
if(typeof b5!=="number")return b5.aW()
m=b5+2000}else m=a4
a6=m
b5=a2
if(typeof b5!=="number")return b5.aj()
if(b5>12){b5=a3
if(typeof b5!=="number")return b5.aX()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a3,a2)
return b5}b5=a3
if(typeof b5!=="number")return b5.aj()
if(b5>12){b5=a2
if(typeof b5!=="number")return b5.aX()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a2,a3)
return b5}a7=a5.$3(a6,a3,a2)
a8=a5.$3(a6,a2,a3)
a9=new A.al(Date.now(),0,!1)
b0=a9.ak(c1)
if(a7.Z(b0)&&!a8.Z(b0))return a8
if(a8.Z(b0)&&!a7.Z(b0))return a7
if(c2!=null||c3!=null){b1=c2!=null?A.aj(A.ak(c2),A.aX(c2),A.aW(c2)):A.aj(2000,1,1)
b2=c3!=null?A.aj(A.ak(c3),A.aX(c3),A.aW(c3)):A.aj(2100,1,1)
b3=!a7.a9(b1)&&!a7.Z(b2)
b4=!a8.a9(b1)&&!a8.Z(b2)
if(b4&&!b3)return a8
if(b3&&!b4)return a7}return a7}}}}catch(b9){}return c0},
lT:function lT(a,b){this.a=a
this.b=b},
lU:function lU(a,b){this.a=a
this.b=b},
rt(a){return A.aP(a,$.ps(),t.ey.a(t.gQ.a(new A.jN())),null)},
jN:function jN(){},
v9(a){var s,r,q,p,o,n=$.pL(),m=n.H(B.a.k(A.b1(A.j(a==null?"":a),!0)).toLowerCase())
if(m==null)return""
n=m.b
if(1>=n.length)return A.b(n,1)
s=n[1]
s.toString
r=A.bM(s)
if(2>=n.length)return A.b(n,2)
s=n[2]
s.toString
q=A.bM(s)
if(3>=n.length)return A.b(n,3)
p=n[3]
if(q>59||r>23)return""
if(p!=null&&r<=12){o=B.a.E(p,"p")||p==="\u0645"
if(r===0)return""
n=B.d.ao(r,12)
r=n+(o?12:0)}n=new A.lV()
return A.j(n.$1(r))+":"+A.j(n.$1(q))},
lV:function lV(){},
mQ(a){var s=B.a.a6(B.a.k(A.b1(a,!0)),A.f("[\\/\\-\\\\\\s]+",!0,!1)),r=A.x(s),q=r.i("v<1>")
s=A.p(new A.v(s,r.i("i(1)").a(new A.kL()),q),q.i("e.E"))
return s},
oi(a){return a.length!==0&&a!=="0"&&a.toUpperCase()!=="DEF"},
rU(a){var s,r=A.f("(\\d+)$",!0,!1).H(A.b1(B.a.k(a),!0))
if(r==null)s=""
else{s=r.b
if(1>=s.length)return A.b(s,1)
s=s[1]
s.toString}return s},
oj(a){var s,r=A.d([],t.s),q=new A.kJ(r)
q.$1(a.G("branchCode"))
s=a.gbI()
s=s==null?null:s.G("storeId")
q.$1(s==null?"":s)
return r},
rR(a,b){var s,r,q,p,o,n=a.gbI()
n=n==null?null:n.G("receiptPattern")
s=B.a.k(n==null?"":n)
if(s.length===0)return null
n=A.mQ(s)
r=A.x(n)
q=r.i("D<1,a>")
p=A.p(new A.D(n,r.i("a(1)").a(new A.kI()),q),q.i("u.E"))
o=B.b.b9(p,b.toUpperCase())
if(o<0)return null
return p.length-1-o},
rS(a,b,c){var s,r,q,p,o,n,m,l,k,j=A.mQ(a),i=A.x(j),h=i.i("D<1,a>"),g=A.p(new A.D(j,i.i("a(1)").a(new A.kK()),h),h.i("u.E"))
if(g.length<2)return null
s=A.K(t.N,c)
for(j=b.length,r=0;r<b.length;b.length===j||(0,A.r)(b),++r){q=b[r]
for(i=A.oj(q),h=i.length,p=0;p<i.length;i.length===h||(0,A.r)(i),++p){o=i[p]
n=A.rR(q,o)
if(n==null){m=B.b.gaK(g)
l=A.f("^\\d{6,8}$",!0,!1)
if(!l.b.test(m))continue
n=1}m=g.length
k=m-1-n
if(k<0||k>=m)continue
if(!(k>=0&&k<m))return A.b(g,k)
if(g[k]===o){i=q.a.j(0,"id")
s.m(0,B.a.k(A.j(i==null?"":i)),q)
break}}}return s.a===1?new A.ai(s,s.$ti.i("ai<2>")).gF(0):null},
ok(a){var s,r,q,p=A.mQ(a)
if(p.length>=3){s=B.b.gaK(p)
r=A.f("^\\d{6,8}$",!0,!1)
s=!r.b.test(s)}else s=!0
if(s)return""
s=p.length
r=s-2
if(!(r>=0))return A.b(p,r)
q=p[r]
s=A.f("^\\d{1,6}$",!0,!1)
return s.b.test(q)?q:""},
og(a,b){var s,r,q,p,o,n,m
if(a.length===0)return null
s=A.d([],t.h)
for(r="_"+a,q=0;q<b.length;++q){p=B.a.k(b[q])
o=A.T(p,"_",0)?B.a.J(p,B.a.b9(p,"_")+1):p
n=!0
if(p!==a)if(!B.a.a8(p,r)){m=A.f("(\\d+)$",!0,!1).H(A.b1(B.a.k(o),!0))
if(m==null)n=""
else{n=m.b
if(1>=n.length)return A.b(n,1)
n=n[1]
n.toString}n=n===a}if(n)B.b.n(s,q)}return s.length===1?B.b.gF(s):null},
ol(a){var s=A.f("^\\D*0*([1-9]\\d{2,5})$",!0,!1).H(B.a.k(A.b1(a,!0)))
if(s==null)s=null
else{s=s.b
if(1>=s.length)return A.b(s,1)
s=s[1]}return s==null?"":s},
rT(a,b,c){var s,r,q,p,o,n=A.ol(a)
if(n.length===0)return null
s=A.K(t.N,c)
for(r=b.length,q=0;q<b.length;b.length===r||(0,A.r)(b),++q){p=b[q]
if(B.b.h(A.oj(p),n)){o=p.a.j(0,"id")
s.m(0,B.a.k(A.j(o==null?"":o)),p)}}return s.a===1?new A.ai(s,s.$ti.i("ai<2>")).gF(0):null},
oh(a,b){var s
if(a==null||a>=b.length)return null
if(a>>>0!==a||a>=b.length)return A.b(b,a)
s=B.a.k(b[a])
return s.length===0?null:s},
kL:function kL(){},
kJ:function kJ(a){this.a=a},
kI:function kI(){},
kK:function kK(){},
qY(a,b){var s,r,q,p,o,n=null,m=a.j(0,"productSetVersion"),l=m==null?n:B.a.k(J.q(m))
if(l==null)l=""
if(l.length===0)return n
m=new A.hh()
s=A.E(a.j(0,"productSetCount"))
if(s!=null)B.c.A(s)
s=A.E(a.j(0,"productSetBarcodeCount"))
s=s==null?n:B.c.A(s)
if(s==null)s=0
r=A.E(a.j(0,"productSetNameCount"))
r=r==null?n:B.c.A(r)
if(r==null)r=0
q=a.j(0,"productSetHash")
q=q==null?n:J.q(q)
if(q==null)q=""
p=m.$1(a.j(0,"productSetCoveredBrandTokens"))
o=m.$1(a.j(0,"productSetBrandHints"))
J.I(a.j(0,"productSetMentionsRollOn"),!0)
return new A.hg(l,s,r,q,p,o,m.$1(a.j(0,"productSetBrandsInNames")),m.$1(a.j(0,"productSetReadingNames")),b)},
mF(a){var s
if(t.j.b(a)){s=J.aa(a,new A.h9(),t.N)
s=s.O(0,s.$ti.i("i(u.E)").a(new A.ha()))
s=A.p(s,s.$ti.i("e.E"))}else s=B.i
return s},
qU(a){var s
if(!t.f.b(a))return null
s=a.j(0,"type")
s=s==null?null:J.q(s)
if(s==null)s=""
return new A.h8(s,A.mF(a.j(0,"excludeRuleIds")),A.mF(a.j(0,"brandWords")))},
q2(a){if(!t.f.b(a))return null
return new A.f7(A.mF(a.j(0,"brandWords")))},
qZ(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){return new A.M(f,a2,a6,m,c,n,l,d,k,q,a4,a3,a5,a0,a1,r,a,g,h,i,e,s,p,j,o,b)},
mG(b3,b4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5="linkedGifts",a6=null,a7="rewardAmount",a8="rewardType",a9="rewardOptions",b0="matchBrandWords",b1=A.d([],t.ce),b2=t.j
if(b2.b(b3.j(0,a5))){s=J.aa(b2.a(b3.j(0,a5)),new A.hm(),t.G)
s=s.O(0,s.$ti.i("i(u.E)").a(new A.hn()))
b1=A.p(s,s.$ti.i("e.E"))}s=b3.j(0,"linkedGiftId")
r=s==null?a6:J.q(s)
s=b3.j(0,"linkedGiftName")
q=s==null?a6:J.q(s)
if(b1.length===0&&r!=null&&r.length!==0){s=q==null?"":q
p=A.E(b3.j(0,a7))
if(p==null)p=a6
if(p==null)p=0
o=b3.j(0,a8)
o=o==null?a6:J.q(o)
B.b.n(b1,new A.a0(r,s,1,p,o==null?"product":o,a6))}s=t.g
p=s.a(b3.j(0,"requiredBrands"))
if(p==null)n=a6
else{p=J.aa(p,new A.ho(),t.N)
p=p.O(0,p.$ti.i("i(u.E)").a(new A.hq()))
p=A.p(p,p.$ti.i("e.E"))
n=p}if(n==null)n=A.d([],t.s)
p=s.a(b3.j(0,"selectedProductIds"))
if(p==null)m=a6
else{p=J.aa(p,new A.hr(),t.N)
p=p.O(0,p.$ti.i("i(u.E)").a(new A.hs()))
p=A.p(p,p.$ti.i("e.E"))
m=p}if(m==null)m=A.d([],t.s)
p=s.a(b3.j(0,"selectedBarcodes"))
if(p==null)l=a6
else{p=J.aa(p,new A.ht(),t.N)
p=p.O(0,p.$ti.i("i(u.E)").a(new A.hu()))
p=A.p(p,p.$ti.i("e.E"))
l=p}if(l==null)l=A.d([],t.s)
s=s.a(b3.j(0,"selectedProductNames"))
if(s==null)k=a6
else{s=J.aa(s,new A.hv(),t.N)
s=s.O(0,s.$ti.i("i(u.E)").a(new A.hw()))
s=A.p(s,s.$ti.i("e.E"))
k=s}if(k==null)k=A.d([],t.s)
s=b3.j(0,"conditionType")
j=s==null?a6:J.q(s)
if(j==null)j="by_quantity"
s=A.E(b3.j(0,"minSpend"))
i=s==null?a6:s
if(i==null)i=0
s=j==="by_quantity"
h=s?0:i
if(s)g=a6
else{p=A.E(b3.j(0,"maxSpend"))
g=p==null?a6:p}if(s)f=0
else{s=A.E(b3.j(0,"discountTolerance"))
if(s==null)s=a6
f=s==null?0:s}if(b2.b(b3.j(0,a9))){b2=J.pY(b2.a(b3.j(0,a9)),t.f)
s=b2.$ti
s=A.mB(b2,s.i("bi(e.E)").a(new A.hx()),s.i("e.E"),t.bG)
b2=A.w(s)
p=b2.i("v<e.E>")
e=A.p(new A.v(s,b2.i("i(e.E)").a(new A.hp()),p),p.i("e.E"))}else e=A.d([],t.dM)
b2=b3.j(0,"id")
b2=b2==null?a6:J.q(b2)
if(b2==null)b2=""
s=b3.j(0,"ruleTitle")
s=s==null?a6:J.q(s)
if(s==null)s=""
p=b3.j(0,"triggerProduct")
p=p==null?a6:J.q(p)
if(p==null)p=""
o=A.E(b3.j(0,"minQuantity"))
o=o==null?a6:B.c.A(o)
if(o==null)o=1
d=b3.j(0,"matchMode")
d=d==null?a6:J.q(d)
if(d==null)d="OR"
c=b3.j(0,a8)
c=c==null?a6:J.q(c)
if(c==null)c="free_product"
b=b3.j(0,"rewardValue")
b=b==null?a6:J.q(b)
if(b==null)b=""
a=A.E(b3.j(0,a7))
if(a==null)a=a6
if(a==null)a=0
a0=J.I(b3.j(0,"allowMultipliers"),!1)
a1=b3.j(0,"gameType")
a1=a1==null?a6:J.q(a1)
a2=A.qY(b3,b4)
a3=A.lt(b3.j(0,b0))?A.cD(b3.j(0,b0)):a6
a4=A.qU(b3.j(0,"productScope"))
return A.qZ(!a0,A.q2(b3.j(0,"brandFallback")),j,f,a1,b2,r,q,b1,a3,d,g,o,h,a4,a2,n,a,e,c,b,s,l,m,k,p)},
dJ(a){if((a==null?null:B.a.k(J.q(a)).toLowerCase())==="consuming")return"consuming"
return"exclusive"},
a0:function a0(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
bi:function bi(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
hg:function hg(a,b,c,d,e,f,g,h,i){var _=this
_.a=a
_.c=b
_.d=c
_.e=d
_.f=e
_.r=f
_.x=g
_.y=h
_.z=i},
hh:function hh(){},
hi:function hi(){},
hj:function hj(){},
h8:function h8(a,b,c){this.a=a
this.b=b
this.c=c},
h9:function h9(){},
ha:function ha(){},
f7:function f7(a){this.a=a},
M:function M(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m
_.at=n
_.ax=o
_.ay=p
_.ch=q
_.CW=r
_.cx=s
_.cy=a0
_.db=a1
_.dx=a2
_.dy=a3
_.fr=a4
_.fx=a5
_.fy=a6},
hy:function hy(){},
hz:function hz(){},
hA:function hA(){},
hB:function hB(){},
hm:function hm(){},
hn:function hn(){},
ho:function ho(){},
hq:function hq(){},
hr:function hr(){},
hs:function hs(){},
ht:function ht(){},
hu:function hu(){},
hv:function hv(){},
hw:function hw(){},
hx:function hx(){},
hp:function hp(){},
lB(a){return A.mZ(new A.lC(a))},
oG(a){return A.mZ(new A.ln(a))},
u9(a){$.o_=new A.lA(t.R.a(a))},
u7(a,b){var s=t.N
return A.nK(A.m0(A.h(a),new A.ly(t.R.a(b))).cS(new A.lz(),s),s)},
v0(){v.G.globalThis.tashilScan={judgeReceipt:A.oG(A.vo()),buildInstructions:A.lB(A.vm()),judgeReading:A.oG(A.vn()),ruleCatalog:A.lB(A.vr()),linesForCatalog:A.lB(A.vp()),originalLines:A.lB(A.vq()),setMemberLoader:A.mZ(A.v2()),scanReceipt:A.oK(A.v1())}},
lC:function lC(a){this.a=a},
ln:function ln(a){this.a=a},
lm:function lm(){},
lA:function lA(a){this.a=a},
ly:function ly(a){this.a=a},
lz:function lz(){},
tX(a){return A.U(t.f.a(a),t.N,t.z)},
b6(a){t.g.a(a)
return a==null?B.aA:a},
bk(a){var s,r=A.d([],t.s)
for(s=J.C(A.b6(a));s.l();)r.push(A.j(s.gp()))
return r},
uy(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=t.f,d=t.N,c=t.z,b=A.U(e.a(B.e.a4(a,null)),d,c)
c=A.U(e.a(b.j(0,"campaign")),d,c)
s=new A.eD(c)
d=A.E(b.j(0,"imageCount"))
e=d==null?null:B.c.A(d)
if(e==null)e=1
d=s.aV("targetCompany")
r=s.gaL()
q=A.bk(c.j(0,"requiredProducts"))
p=A.bk(c.j(0,"registeredBarcodes"))
o=s.bO("registeredProductCount")
n=s.aV("retailChainName")
m=A.bk(c.j(0,"allowedBranches"))
l=J.I(c.j(0,"isAllBranches"),!1)
k=s.gct()
j=s.aV("customPrompt")
i=J.I(c.j(0,"allowMultipleChances"),!0)
h=s.be("multiplierBasis","both")
g=s.bO("maxChancesPerReceipt")
f=s.gbL()
return A.oa(J.I(c.j(0,"allowComplementaryReceipts"),!0),i,m,j,e,!l,g,r,h,f,p,k,o,q,n,d)},
lP(a){var s=0,r=A.au(t.N),q,p,o,n,m,l,k,j,i
var $async$lP=A.av(function(b,c){if(b===1)return A.ar(c,r)
for(;;)switch(s){case 0:n=t.f
m=t.N
l=t.z
k=A.U(n.a(B.e.a4(a,null)),m,l)
j=new A.eD(A.U(n.a(k.j(0,"campaign")),m,l))
if(A.eh(j.gbL())){q=B.e.W(A.a2(["error","product_set_unavailable"],m,m),null)
s=1
break}n=A.d([],t.d)
for(m=J.aa(A.b6(k.j(0,"catalog")),A.mb(),t.b),l=m.$ti,m=new A.a7(m,m.gq(0),l.i("a7<u.E>")),l=l.i("u.E");m.l();){p=m.d
if(p==null)p=l.a(p)
o=p.j(0,"name")
o=A.j(o==null?"":o)
p=p.j(0,"barcode")
n.push(new A.aJ(o,A.j(p==null?"":p)))}i=B.e
s=3
return A.Y(A.o1(new A.lQ(k,j,n),t.r),$async$lP)
case 3:q=i.W(c.an(),null)
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$lP,r)},
n2(a){var s,r,q,p,o,n,m=A.d([],t.n)
for(s=J.C(A.b6(a.j(0,"rules"))),r=t.f,q=t.N,p=t.z;s.l();){o=A.U(r.a(s.gp()),q,p)
n=a.j(0,"eventId")
m.push(A.mG(o,A.j(n==null?"":n)))}return m},
lq(a){var s,r,q,p,o=A.d([],t.d)
for(s=J.aa(A.b6(a),A.mb(),t.b),r=s.$ti,s=new A.a7(s,s.gq(0),r.i("a7<u.E>")),r=r.i("u.E");s.l();){q=s.d
if(q==null)q=r.a(q)
p=q.j(0,"name")
p=A.j(p==null?"":p)
q=q.j(0,"barcode")
o.push(new A.aJ(p,A.j(q==null?"":q)))}return o},
oZ(a){var s,r,q
if(a==null)s=null
else{t.f.a(a)
s=t.N
r=t.z
q=A.bk(A.U(a,s,r).j(0,"brands"))
r=A.bk(A.U(a,s,r).j(0,"common"))
r=new A.bS(A.cV(q,A.x(q).c),A.cV(r,A.x(r).c))
s=r}return s},
uZ(a){var s,r,q,p,o=null,n=[]
for(s=t.f,r=t.N,q=t.z,p=J.C(A.b6(A.U(s.a(B.e.a4(a,o)),r,q).j(0,"lines")));p.l();)n.push(A.fK(A.U(s.a(p.gp()),r,q),o,o))
return B.e.W(A.a2(["lines",A.p1(n)],r,t.x),o)},
vj(a){var s,r,q,p="campaigns",o=t.N,n=t.z,m=A.U(t.f.a(B.e.a4(a,null)),o,n)
if(m.j(0,p)==null)s=A.mm(A.n2(m))
else{r=A.d([],t.J)
for(q=J.C(A.b6(m.j(0,p)));q.l();)r.push(A.n2(A.a2(["rules",q.gp()],o,n)))
s=A.nu(r)}n=s.a
if(n==null)n=null
else{r=A.x(n)
q=r.i("D<1,A<a,a>>")
n=A.p(new A.D(n,r.i("A<a,a>(1)").a(new A.m_()),q),q.i("u.E"))}return B.e.W(A.a2(["items",n,"reason",s.b,"ruleId",s.c],o,t.X),null)},
v7(a){var s,r,q,p,o,n=null,m=t.f,l=t.N,k=t.z,j=A.U(m.a(B.e.a4(a,n)),l,k),i=A.K(l,l)
for(s=A.lq(j.j(0,"catalog")),r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=s[q]
i.m(0,p.a,p.b)}s=A.d([],t.bM)
for(r=J.C(A.b6(j.j(0,"lines")));r.l();){o=A.v6(A.fK(A.U(m.a(r.gp()),l,k),n,n),i)
s.push(o==null?n:o.an())}return B.e.W(A.a2(["lines",s],l,t.d7),n)},
eW(a2){var s=0,r=A.au(t.N),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
var $async$eW=A.av(function(a3,a4){if(a3===1){o.push(a4)
s=p}for(;;)switch(s){case 0:e=t.f
d=t.N
c=t.z
b=A.U(e.a(B.e.a4(a2,null)),d,c)
a=A.n2(b)
a0=A.d([],t.c)
for(l=J.C(A.b6(J.ac(b,"lines")));l.l();)a0.push(A.fK(A.U(e.a(l.gp()),d,c),null,null))
n=a0
m=A.lq(J.ac(b,"catalog"))
p=4
s=J.W(m)!==0?7:8
break
case 7:e=n
c=a
a0=A.oZ(J.ac(b,"vocabulary"))
l=A.E(J.ac(b,"setLookupLines"))
l=l==null?null:B.c.A(l)
if(l==null)l=80
s=9
return A.Y(A.ek(m,e,c,l,a0),$async$eW)
case 9:n=a4
case 8:s=10
return A.Y(A.bY(a,n),$async$eW)
case 10:a=a4
p=2
s=6
break
case 4:p=3
a1=o.pop()
if(A.b0(a1) instanceof A.d3){q=B.e.W(A.a2(["error","product_set_unavailable"],d,d),null)
s=1
break}else throw a1
s=6
break
case 3:s=2
break
case 6:e=n
c=a
j=A.em(J.I(J.ac(b,"allowMultipleChances"),!0),!1,e,null,c,null,A.dJ(J.ac(b,"spendLadderMode")))
c=J.a5(j)
i=c.U(j,0,new A.lR(),t.S)
e=c.gS(j)
a0=J.I(J.ac(b,"allowMultipleChances"),!0)
l=A.E(J.ac(b,"maxChancesPerReceipt"))
l=l==null?null:B.c.A(l)
if(l==null)l=0
a0=A.pg(i,a0,A.mM(a)&&!J.I(J.ac(b,"spendLadderMode"),"consuming"),l)
l=A.mN(j)
h=A.d([],t.ez)
for(c=c.gv(j),g=t.K;c.l();){f=c.gp()
h.push(A.a2(["id",f.a.a,"times",f.b],d,g))}c=A.d([],t.Y)
for(f=J.C(n);f.l();)c.push(f.gp().an())
q=B.e.W(A.a2(["eligible",e,"units",i,"chances",a0,"value",l,"rules",h,"lines",c],d,g),null)
s=1
break
case 1:return A.as(q,r)
case 2:return A.ar(o.at(-1),r)}})
return A.at($async$eW,r)},
m0(a,b){return A.vl(a,b)},
vl(b8,b9){var s=0,r=A.au(t.N),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7
var $async$m0=A.av(function(c0,c1){if(c0===1){o.push(c1)
s=p}for(;;)switch(s){case 0:b1={}
b2=t.f
b3=t.N
b4=t.z
b5=A.U(b2.a(B.e.a4(b8,null)),b3,b4)
b6=A.d([],t.gb)
for(a0=J.aa(A.b6(b5.j(0,"campaigns")),A.mb(),t.b),a1=a0.$ti,a0=new A.a7(a0,a0.gq(0),a1.i("a7<u.E>")),a1=a1.i("u.E");a0.l();){a2=a0.d
if(a2==null)a2=a1.a(a2)
b6.push(A.rG(A.j(a2.j(0,"id")),a2))}n=b6
m=J.pR(n,new A.m3(b5))
l=J.I(b5.j(0,"isMulti"),!0)
b6=A.E(b5.j(0,"imageCount"))
a3=b6==null?null:B.c.A(b6)
if(a3==null)a3=1
b6=A.d([],t.ft)
for(a0=J.C(A.b6(b5.j(0,"branches")));a0.l();)b6.push(new A.bH(A.U(b2.a(a0.gp()),b3,b4)))
a4=A.rF(n)
k=A.rE(n,l,m)
if(l){a0=A.d([],t.J)
for(a1=n,a2=a1.length,a5=0;a5<a1.length;a1.length===a2||(0,A.r)(a1),++a5)a0.push(a1[a5].c)
a6=A.nu(a0)}else a6=A.mm(m.c)
j=a6
a7=j.a!=null||b5.j(0,"summary")==null?null:A.U(b2.a(b5.j(0,"summary")),b3,b4)
a8=j.a
if(a8==null)a8=B.az
if(j.a!=null)a9=a8
else a9=A.lq(a7==null?null:a7.j(0,"items"))
b1.a=j.a==null&&a7==null
i=new A.m1(b9)
h=new A.m9(i,a3,k,a9,a7,b6,m,a8,j,new A.m2(b1,i),a4)
b1.b=n
p=4
s=7
return A.Y(new A.kk(h,new A.m4(j,i),new A.m5(b1,n),new A.m6(b1),m,new A.m7(b1)).ai(),$async$m0)
case 7:g=c1
f=B.b.cI(b1.b,new A.m8(m))
b2=g.a
b4=f.c
b6=t.J
if(l){e=A.d([],b6)
for(b6=b1.b,a0=b6.length,a5=0;a5<b6.length;b6.length===a0||(0,A.r)(b6),++a5){d=b6[a5]
J.dL(e,d.c)}e=e}else e=A.d([f.c],b6)
c=A.vg(b2,A.ob(g.a,m),A.oc(g.a,m),k.r,e,b4)
b=A.K(b3,t.K)
J.ce(b,"result",g.a.an())
if(c!=null)J.ce(b,"issue",c)
J.ce(b,"price_check",g.b)
J.ce(b,"second_read",g.c)
e=k
J.ce(b,"reading_names",A.mO(e.d,e.c).gbP())
J.ce(b,"catalog_failed",b1.a)
J.ce(b,"set_lines",A.nZ(g.a.f))
b=B.e.W(b,null)
q=b
s=1
break
p=2
s=6
break
case 4:p=3
b7=o.pop()
e=A.b0(b7)
if(e instanceof A.d3){q=B.e.W(A.a2(["error","product_set_unavailable"],b3,b3),null)
s=1
break}else{a=e
e=B.e.W(A.a2(["error","scan_failed","message",A.j(a)],b3,b3),null)
q=e
s=1
break}s=6
break
case 3:s=2
break
case 6:case 1:return A.as(q,r)
case 2:return A.ar(o.at(-1),r)}})
return A.at($async$m0,r)},
bH:function bH(a){this.a=a},
eD:function eD(a){this.a=a
this.c=this.b=$},
lQ:function lQ(a,b,c){this.a=a
this.b=b
this.c=c},
m_:function m_(){},
lR:function lR(){},
m3:function m3(a){this.a=a},
m1:function m1(a){this.a=a},
m2:function m2(a,b){this.a=a
this.b=b},
m9:function m9(a,b,c,d,e,f,g,h,i,j,k){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k},
ma:function ma(a,b,c,d,e,f,g,h,i){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i},
m4:function m4(a,b){this.a=a
this.b=b},
m5:function m5(a,b){this.a=a
this.b=b},
m6:function m6(a){this.a=a},
m7:function m7(a){this.a=a},
m8:function m8(a){this.a=a},
v8(a){if(typeof dartPrint=="function"){dartPrint(a)
return}if(typeof console=="object"&&typeof console.log!="undefined"){console.log(a)
return}if(typeof print=="function"){print(a)
return}throw"Unable to print message: "+String(a)},
p8(a,b,c){A.uB(c,t.o,"T","min")
return Math.min(c.a(a),c.a(b))},
p1(a){var s,r,q,p,o,n,m,l,k,j,i=null,h=t.gE,g=A.d([],h),f=A.d([],h)
for(h=J.C(a),s=t.N;h.l();){r=h.gp()
q=r.gaw()
p=q==null?i:B.a.k(q)
if(p==null)p=""
o=B.a.k(r.gb5())
n=r instanceof A.F?r:i
q=n==null
m=(q?i:n.gbQ())!=null
if(m){l=A.f("[.,]",!0,!1)
k=A.T(o,l,0)}else k=!1
B.b.n(g,A.a2(["name",p,"barcode",k?"":o],s,s))
if(m&&!k)B.b.n(f,A.a2(["name",p,"barcode",""],s,s))
j=q?i:n.gcN()
if(j!=null)q=o.length===0||m
else q=!1
if(q)B.b.n(f,A.a2(["name",j.a,"barcode",""],s,s))}h=A.p(g,t.ck)
B.b.C(h,f)
return h},
uJ(a,b){var s,r,q,p,o,n,m,l
for(s=J.C(b),r=J.a5(a),q=null;s.l();){p=s.gp()
o=p.e
n=!0
if(o!=="by_spend")if(o!=="combo_spend")n=o!=="by_quantity"&&p.f>0
m=!0
if(n)if(o!=="combo_spend")o=p.x==="AND"&&p.y.length>1
else o=m
else o=m
if(o)continue
for(o=r.gv(a),n=p.fx!=null,l=0;o.l();){m=o.gp()
if(n?A.jt(m,p,b):A.el(m,p,b))l+=m.ga7()}if(q==null||l>q)q=l}return q},
uK(a,b){var s,r,q,p,o
for(s=b.length,r=null,q=0;q<b.length;b.length===s||(0,A.r)(b),++q){p=A.uJ(a,b[q])
if(p!=null)o=r==null||p>r
else o=!1
if(o)r=p}return r},
n6(a,b){return A.uI(a,t.x.a(b))},
uI(a,b){var s=0,r=A.au(t.I),q
var $async$n6=A.av(function(c,d){if(c===1)return A.ar(d,r)
for(;;)switch(s){case 0:q=A.bd(B.y)
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$n6,r)},
b1(a,b){var s,r,q,p
for(s=a,r=0;r<10;++r){q=B.ap[r]
p=B.O[r]
s=A.n(s,q,p)
q=B.ab[r]
p=B.O[r]
s=A.n(s,q,p)}if(b){q=A.n(s,"\u066b",".")
s=A.n(q,"\u060c",".")}return s},
ux(a,b){var s=B.a.k(a),r=B.a.k(b)
if(s.length===0||r.length===0)return!1
if(s===r)return!0
return A.dH(s,r)},
dH(a,b){var s=B.a.k(a),r=B.a.k(b),q=s.length<=r.length?new A.b4(s,r):new A.b4(r,s),p=q.a,o=q.b,n=$.pM()
if(n.b.test(p)){n=$.pF()
n=n.b.test(o)&&B.a.E(o,p)}else n=!1
return n},
uQ(a,b){var s,r,q=B.a.k(a),p=B.a.k(b),o=A.f("^\\d+$",!0,!1).b
if(o.test(q))o=!o.test(p)
else o=!0
if(o)return!1
s=q.length===14?q:p
r=s===q?p:q
if(s.length!==14||r.length!==13)return!1
return B.a.K(s,1,13)===B.a.K(r,0,12)},
oP(a,b,c){var s=A.qp(a,b+1,0)
while(A.qQ(s)!==c)s=s.ak(-864e8)
return s},
uz(a){var s,r,q=a.cU()
if(A.ak(q)<2023)return 2
s=A.oP(A.ak(q),4,5).ak(-72e8)
r=A.oP(A.ak(q),10,4).ak(756e8)
return!q.a9(s)&&q.a9(r)?3:2},
dI(a){var s=a.cU(),r=s.ak(A.fJ(A.uz(s),0,0).a)
return A.aj(A.ak(r),A.aX(r),A.aW(r))},
lu(a){return A.ak(a)*1e4+A.aX(a)*100+A.aW(a)},
pf(a,b){var s=b==null?null:A.dI(b)
return s!=null&&A.lu(a)<A.lu(s)},
pe(a,b){var s=b==null?null:A.dI(b)
return s!=null&&A.lu(a)>A.lu(s)},
vf(a,b,c){var s
if(b==null&&c==null)return null
if(B.a.k(a).length===0)return null
s=A.p9(a,c,b)
if(s==null)return null
return!A.pf(s,b)&&!A.pe(s,c)},
v6(a,b){var s,r=null,q=B.a.k(a.e),p=q.length===0,o=p?r:A.o5(q,b),n=o==null?"":" "+o,m=n.length,l=m>1&&B.a.a8(a.a,n),k=a.a
if(l)k=B.a.K(k,0,k.length-m)
A:{s=a.x
if(""===s)return a.bA(k)
if("catalog_name_fill"===s)return r
if("catalog_digit_fix"===s){if(a.y.length===0)return r
break A}if("catalog_fill"===s||"catalog_guess"===s){if(a.z.length!==0||p)return r
break A}return r}return a.dY(a.y,"","",k)}},B={}
var w=[A,J,B]
var $={}
A.mv.prototype={}
J.e_.prototype={
ac(a,b){return a===b},
gR(a){return A.d2(a)},
t(a){return"Instance of '"+A.eg(a)+"'"},
gV(a){return A.bz(A.n_(this))}}
J.e1.prototype={
t(a){return String(a)},
gR(a){return a?519018:218159},
gV(a){return A.bz(t.y)},
$iR:1,
$ii:1}
J.cQ.prototype={
ac(a,b){return null==b},
t(a){return"null"},
gR(a){return 0},
$iR:1}
J.a4.prototype={$ia_:1}
J.bC.prototype={
gR(a){return 0},
t(a){return String(a)}}
J.ef.prototype={}
J.c4.prototype={}
J.ax.prototype={
t(a){var s=a[$.pl()]
if(s==null)s=a[$.me()]
if(s==null)return this.d6(a)
return"JavaScript function for "+J.q(s)},
$ibn:1}
J.cR.prototype={
gR(a){return 0},
t(a){return String(a)}}
J.cS.prototype={
gR(a){return 0},
t(a){return String(a)}}
J.G.prototype={
n(a,b){A.x(a).c.a(b)
a.$flags&1&&A.bO(a,29)
a.push(b)},
aJ(a,b,c){var s
A.x(a).c.a(c)
a.$flags&1&&A.bO(a,"insert",2)
s=a.length
if(b>s)throw A.k(A.en(b,null))
a.splice(b,0,c)},
Y(a,b){var s=A.x(a)
return new A.v(a,s.i("i(1)").a(b),s.i("v<1>"))},
C(a,b){var s
A.x(a).i("e<1>").a(b)
a.$flags&1&&A.bO(a,"addAll",2)
if(Array.isArray(b)){this.de(a,b)
return}for(s=J.C(b);s.l();)a.push(s.gp())},
de(a,b){var s,r
t.D.a(b)
s=b.length
if(s===0)return
if(a===b)throw A.k(A.ad(a))
for(r=0;r<s;++r)a.push(b[r])},
ah(a,b,c){var s=A.x(a)
return new A.D(a,s.B(c).i("1(2)").a(b),s.i("@<1>").B(c).i("D<1,2>"))},
D(a,b){var s,r=A.aM(a.length,"",!1,t.N)
for(s=0;s<a.length;++s)this.m(r,s,A.j(a[s]))
return r.join(b)},
cQ(a,b){return A.ev(a,0,A.by(b,"count",t.S),A.x(a).c)},
U(a,b,c,d){var s,r,q
d.a(b)
A.x(a).B(d).i("1(1,2)").a(c)
s=a.length
for(r=b,q=0;q<s;++q){r=c.$2(r,a[q])
if(a.length!==s)throw A.k(A.ad(a))}return r},
cI(a,b){var s,r,q
A.x(a).i("i(1)").a(b)
s=a.length
for(r=0;r<s;++r){q=a[r]
if(b.$1(q))return q
if(a.length!==s)throw A.k(A.ad(a))}throw A.k(A.cO())},
a0(a,b){if(!(b>=0&&b<a.length))return A.b(a,b)
return a[b]},
aZ(a,b,c){var s=a.length
if(b>s)throw A.k(A.an(b,0,s,"start",null))
if(c==null)c=s
else if(c<b||c>s)throw A.k(A.an(c,b,s,"end",null))
if(b===c)return A.d([],A.x(a))
return A.d(a.slice(b,c),A.x(a))},
aY(a,b){return this.aZ(a,b,null)},
gF(a){if(a.length>0)return a[0]
throw A.k(A.cO())},
gaK(a){var s=a.length
if(s>0)return a[s-1]
throw A.k(A.cO())},
gaB(a){var s=a.length
if(s===1){if(0>=s)return A.b(a,0)
return a[0]}if(s===0)throw A.k(A.cO())
throw A.k(A.qA())},
cH(a,b,c,d){var s
A.x(a).i("1?").a(d)
a.$flags&2&&A.bO(a,"fillRange")
A.jE(b,c,a.length)
for(s=b;s<c;++s)a[s]=d},
u(a,b){var s,r
A.x(a).i("i(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(b.$1(a[r]))return!0
if(a.length!==s)throw A.k(A.ad(a))}return!1},
am(a,b){var s,r
A.x(a).i("i(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(!b.$1(a[r]))return!1
if(a.length!==s)throw A.k(A.ad(a))}return!0},
a5(a,b){var s,r,q,p,o,n=A.x(a)
n.i("c(1,1)?").a(b)
a.$flags&2&&A.bO(a,"sort")
s=a.length
if(s<2)return
if(b==null)b=J.tJ()
if(s===2){r=a[0]
q=a[1]
n=b.$2(r,q)
if(typeof n!=="number")return n.aj()
if(n>0){a[0]=q
a[1]=r}return}p=0
if(n.c.b(null))for(o=0;o<a.length;++o)if(a[o]===void 0){a[o]=null;++p}a.sort(A.ca(b,2))
if(p>0)this.dD(a,p)},
ap(a){return this.a5(a,null)},
dD(a,b){var s,r=a.length
for(;s=r-1,r>0;r=s)if(a[s]===null){a[s]=void 0;--b
if(b===0)break}},
bD(a,b){var s,r=a.length
if(0>=r)return-1
for(s=0;s<r;++s){if(!(s<a.length))return A.b(a,s)
if(J.I(a[s],b))return s}return-1},
b9(a,b){var s,r=a.length,q=r-1
if(q<0)return-1
q<r
for(s=q;s>=0;--s){if(!(s<a.length))return A.b(a,s)
if(J.I(a[s],b))return s}return-1},
h(a,b){var s
for(s=0;s<a.length;++s)if(J.I(a[s],b))return!0
return!1},
gI(a){return a.length===0},
gS(a){return a.length!==0},
t(a){return A.mt(a,"[","]")},
bN(a,b){var s=A.d(a.slice(0),A.x(a))
return s},
cT(a){return this.bN(a,!0)},
gv(a){return new J.bQ(a,a.length,A.x(a).i("bQ<1>"))},
gR(a){return A.d2(a)},
gq(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.k(A.eV(a,b))
return a[b]},
m(a,b,c){A.x(a).c.a(c)
a.$flags&2&&A.bO(a)
if(!(b>=0&&b<a.length))throw A.k(A.eV(a,b))
a[b]=c},
cV(a,b){return new A.c6(a,b.i("c6<0>"))},
ea(a,b){var s
A.x(a).i("i(1)").a(b)
if(0>=a.length)return-1
for(s=0;s<a.length;++s)if(b.$1(a[s]))return s
return-1},
$iy:1,
$ie:1,
$im:1}
J.e0.prototype={
el(a){var s,r,q
if(!Array.isArray(a))return null
s=a.$flags|0
if((s&4)!==0)r="const, "
else if((s&2)!==0)r="unmodifiable, "
else r=(s&1)!==0?"fixed, ":""
q="Instance of '"+A.eg(a)+"'"
if(r==="")return q
return q+" ("+r+"length: "+a.length+")"}}
J.fT.prototype={}
J.bQ.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=q.length
if(r.b!==p){q=A.r(q)
throw A.k(q)}s=r.c
if(s>=p){r.d=null
return!1}r.d=q[s]
r.c=s+1
return!0},
$iO:1}
J.cm.prototype={
P(a,b){var s
A.dB(b)
if(a<b)return-1
else if(a>b)return 1
else if(a===b){if(a===0){s=this.gb8(b)
if(this.gb8(a)===s)return 0
if(this.gb8(a))return-1
return 1}return 0}else if(isNaN(a)){if(isNaN(b))return 0
return 1}else return-1},
gb8(a){return a===0?1/a<0:a<0},
A(a){var s
if(a>=-2147483648&&a<=2147483647)return a|0
if(isFinite(a)){s=a<0?Math.ceil(a):Math.floor(a)
return s+0}throw A.k(A.b2(""+a+".toInt()"))},
cJ(a){var s,r
if(a>=0){if(a<=2147483647)return a|0}else if(a>=-2147483648){s=a|0
return a===s?s:s-1}r=Math.floor(a)
if(isFinite(r))return r
throw A.k(A.b2(""+a+".floor()"))},
ei(a){if(a>0){if(a!==1/0)return Math.round(a)}else if(a>-1/0)return 0-Math.round(0-a)
throw A.k(A.b2(""+a+".round()"))},
aM(a){if(a<0)return-Math.round(-a)
else return Math.round(a)},
ae(a,b,c){if(B.d.P(b,c)>0)throw A.k(A.dG(b))
if(this.P(a,b)<0)return b
if(this.P(a,c)>0)return c
return a},
aP(a,b){var s
if(b>20)throw A.k(A.an(b,0,20,"fractionDigits",null))
s=a.toFixed(b)
if(a===0&&this.gb8(a))return"-"+s
return s},
t(a){if(a===0&&1/a<0)return"-0.0"
else return""+a},
gR(a){var s,r,q,p,o=a|0
if(a===o)return o&536870911
s=Math.abs(a)
r=Math.log(s)/0.6931471805599453|0
q=Math.pow(2,r)
p=s<1?s/q:q/s
return((p*9007199254740992|0)+(p*3542243181176521|0))*599197+r*1259&536870911},
ao(a,b){var s=a%b
if(s===0)return 0
if(s>0)return s
return s+b},
aD(a,b){if((a|0)===a)if(b>=1||b<-1)return a/b|0
return this.cm(a,b)},
a2(a,b){return(a|0)===a?a/b|0:this.cm(a,b)},
cm(a,b){var s=a/b
if(s>=-2147483648&&s<=2147483647)return s|0
if(s>0){if(s!==1/0)return Math.floor(s)}else if(s>-1/0)return Math.ceil(s)
throw A.k(A.b2("Result of truncating division is "+A.j(s)+": "+A.j(a)+" ~/ "+A.j(b)))},
bv(a,b){var s
if(a>0)s=this.dH(a,b)
else{s=b>31?31:b
s=a>>s>>>0}return s},
dH(a,b){return b>31?0:a>>>b},
gV(a){return A.bz(t.o)},
$iaR:1,
$it:1,
$iaB:1}
J.cP.prototype={
gV(a){return A.bz(t.S)},
$iR:1,
$ic:1}
J.e2.prototype={
gV(a){return A.bz(t.i)},
$iR:1}
J.bo.prototype={
b4(a,b,c){var s=b.length
if(c>s)throw A.k(A.an(c,0,s,null,null))
return new A.eO(b,a,c)},
ad(a,b){return this.b4(a,b,0)},
a8(a,b){var s=b.length,r=a.length
if(s>r)return!1
return b===this.J(a,r-s)},
a6(a,b){var s
if(typeof b=="string")return A.d(a.split(b),t.s)
else{if(b instanceof A.bU){s=b.e
s=!(s==null?b.e=b.dk():s)}else s=!1
if(s)return A.d(a.split(b.b),t.s)
else return this.dn(a,b)}},
eh(a,b,c,d){var s=A.jE(b,c,a.length)
return a.substring(0,b)+d+a.substring(s)},
dn(a,b){var s,r,q,p,o,n,m=A.d([],t.s)
for(s=J.mg(b,a),s=s.gv(s),r=0,q=1;s.l();){p=s.gp()
o=p.gbi()
n=p.gaT()
q=n-o
if(q===0&&r===o)continue
B.b.n(m,this.K(a,r,o))
r=n}if(r<a.length||q>0)B.b.n(m,this.J(a,r))
return m},
E(a,b){var s=b.length
if(s>a.length)return!1
return b===a.substring(0,s)},
K(a,b,c){return a.substring(b,A.jE(b,c,a.length))},
J(a,b){return this.K(a,b,null)},
k(a){var s,r,q,p=a.trim(),o=p.length
if(o===0)return p
if(0>=o)return A.b(p,0)
if(p.charCodeAt(0)===133){s=J.qF(p,1)
if(s===o)return""}else s=0
r=o-1
if(!(r>=0))return A.b(p,r)
q=p.charCodeAt(r)===133?J.qG(p,r):o
if(s===0&&q===o)return p
return p.substring(s,q)},
d4(a,b){var s,r
if(0>=b)return""
if(b===1||a.length===0)return a
if(b!==b>>>0)throw A.k(B.a3)
for(s=a,r="";;){if((b&1)===1)r=s+r
b=b>>>1
if(b===0)break
s+=s}return r},
bb(a,b,c){var s=b-a.length
if(s<=0)return a
return this.d4(c,s)+a},
bD(a,b){var s=a.indexOf(b,0)
return s},
b9(a,b){var s=a.length,r=b.length
if(s+r>s)s-=r
return a.lastIndexOf(b,s)},
cw(a,b,c){var s
t.eh.a(b)
s=a.length
if(c>s)throw A.k(A.an(c,0,s,null,null))
return A.T(a,b,c)},
h(a,b){return this.cw(a,b,0)},
P(a,b){var s
A.h(b)
if(a===b)s=0
else s=a<b?-1:1
return s},
t(a){return a},
gR(a){var s,r,q
for(s=a.length,r=0,q=0;q<s;++q){r=r+a.charCodeAt(q)&536870911
r=r+((r&524287)<<10)&536870911
r^=r>>6}r=r+((r&67108863)<<3)&536870911
r^=r>>11
return r+((r&16383)<<15)&536870911},
gV(a){return A.bz(t.N)},
gq(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.k(A.eV(a,b))
return a[b]},
$iR:1,
$iaR:1,
$icp:1,
$ia:1}
A.cU.prototype={
t(a){return"LateInitializationError: "+this.a}}
A.bT.prototype={
gq(a){return this.a.length},
j(a,b){var s=this.a
if(!(b>=0&&b<s.length))return A.b(s,b)
return s.charCodeAt(b)}}
A.kF.prototype={}
A.y.prototype={}
A.u.prototype={
gv(a){var s=this
return new A.a7(s,s.gq(s),A.w(s).i("a7<u.E>"))},
gI(a){return this.gq(this)===0},
D(a,b){var s,r,q,p=this,o=p.gq(p)
if(b.length!==0){if(o===0)return""
s=A.j(p.a0(0,0))
if(o!==p.gq(p))throw A.k(A.ad(p))
for(r=s,q=1;q<o;++q){r=r+b+A.j(p.a0(0,q))
if(o!==p.gq(p))throw A.k(A.ad(p))}return r.charCodeAt(0)==0?r:r}else{for(q=0,r="";q<o;++q){r+=A.j(p.a0(0,q))
if(o!==p.gq(p))throw A.k(A.ad(p))}return r.charCodeAt(0)==0?r:r}},
Y(a,b){return this.O(0,A.w(this).i("i(u.E)").a(b))},
ah(a,b,c){var s=A.w(this)
return new A.D(this,s.B(c).i("1(u.E)").a(b),s.i("@<u.E>").B(c).i("D<1,2>"))}}
A.c3.prototype={
d7(a,b,c,d){var s,r=this.b
A.d7(r,"start")
s=this.c
if(s!=null){A.d7(s,"end")
if(r>s)throw A.k(A.an(r,0,s,"start",null))}},
gdq(){var s=J.W(this.a),r=this.c
if(r==null||r>s)return s
return r},
gdI(){var s=J.W(this.a),r=this.b
if(r>s)return s
return r},
gq(a){var s,r=J.W(this.a),q=this.b
if(q>=r)return 0
s=this.c
if(s==null||s>=r)return r-q
return s-q},
a0(a,b){var s=this,r=s.gdI()+b
if(b<0||r>=s.gdq())throw A.k(A.fS(b,s.gq(0),s,null,"index"))
return J.ni(s.a,r)}}
A.a7.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=J.Z(q),o=p.gq(q)
if(r.b!==o)throw A.k(A.ad(q))
s=r.c
if(s>=o){r.d=null
return!1}r.d=p.a0(q,s);++r.c
return!0},
$iO:1}
A.aU.prototype={
gv(a){return new A.cX(J.C(this.a),this.b,A.w(this).i("cX<1,2>"))},
gq(a){return J.W(this.a)}}
A.bm.prototype={$iy:1}
A.cX.prototype={
l(){var s=this,r=s.b
if(r.l()){s.a=s.c.$1(r.gp())
return!0}s.a=null
return!1},
gp(){var s=this.a
return s==null?this.$ti.y[1].a(s):s},
$iO:1}
A.D.prototype={
gq(a){return J.W(this.a)},
a0(a,b){return this.b.$1(J.ni(this.a,b))}}
A.v.prototype={
gv(a){return new A.c5(J.C(this.a),this.b,this.$ti.i("c5<1>"))}}
A.c5.prototype={
l(){var s,r
for(s=this.a,r=this.b;s.l();)if(r.$1(s.gp()))return!0
return!1},
gp(){return this.a.gp()},
$iO:1}
A.kM.prototype={
gv(a){var s=this.a
return new A.dc(s.gv(s),this.b,A.w(this).i("dc<1>"))}}
A.dc.prototype={
l(){if(--this.b>=0)return this.a.l()
this.b=-1
return!1},
gp(){if(this.b<0){this.$ti.c.a(null)
return null}return this.a.gp()},
$iO:1}
A.kG.prototype={
gv(a){var s=this.a
return new A.da(s.gv(s),this.b,A.w(this).i("da<1>"))}}
A.da.prototype={
l(){var s,r
for(s=this.a,r=0;r<this.b;++r)s.l()
this.b=0
return s.l()},
gp(){return this.a.gp()},
$iO:1}
A.c6.prototype={
gv(a){return new A.df(J.C(this.a),this.$ti.i("df<1>"))}}
A.df.prototype={
l(){var s,r
for(s=this.a,r=this.$ti.c;s.l();)if(r.b(s.gp()))return!0
return!1},
gp(){return this.$ti.c.a(this.a.gp())},
$iO:1}
A.a3.prototype={
sq(a,b){throw A.k(A.b2("Cannot change the length of a fixed-length list"))},
n(a,b){A.aA(a).i("a3.E").a(b)
throw A.k(A.b2("Cannot add to a fixed-length list"))}}
A.bG.prototype={
m(a,b,c){A.w(this).i("bG.E").a(c)
throw A.k(A.b2("Cannot modify an unmodifiable list"))},
sq(a,b){throw A.k(A.b2("Cannot change the length of an unmodifiable list"))},
n(a,b){A.w(this).i("bG.E").a(b)
throw A.k(A.b2("Cannot add to an unmodifiable list"))}}
A.cu.prototype={}
A.eL.prototype={
gq(a){return J.W(this.a)},
a0(a,b){var s=J.W(this.a)
if(0>b||b>=s)A.bd(A.fS(b,s,this,null,"index"))
return b}}
A.cW.prototype={
j(a,b){return this.a3(b)?J.ac(this.a,A.aq(b)):null},
gq(a){return J.W(this.a)},
gag(){return new A.eL(this.a)},
gI(a){return J.bB(this.a)},
a3(a){return A.eU(a)&&a>=0&&a<J.W(this.a)},
a_(a,b){var s,r,q,p
this.$ti.i("~(c,1)").a(b)
s=this.a
r=J.Z(s)
q=r.gq(s)
for(p=0;p<q;++p){b.$2(p,r.j(s,p))
if(q!==r.gq(s))throw A.k(A.ad(s))}}}
A.b4.prototype={$r:"+(1,2)",$s:1}
A.dp.prototype={
gb5(){return this.a},
gaw(){return this.b},
$r:"+barcode,name(1,2)",
$s:2}
A.az.prototype={$r:"+brands,company(1,2)",$s:3}
A.cz.prototype={$r:"+eligibleNet,invoiceNet(1,2)",$s:4}
A.dq.prototype={$r:"+ids,names(1,2)",$s:5}
A.dr.prototype={$r:"+indices,results(1,2)",$s:6}
A.bw.prototype={
gaw(){return this.a},
$r:"+name,size(1,2)",
$s:7}
A.cj.prototype={
gI(a){return this.gq(this)===0},
t(a){return A.mA(this)},
$iA:1}
A.L.prototype={
gq(a){return this.b.length},
gdv(){var s=this.$keys
if(s==null){s=Object.keys(this.a)
this.$keys=s}return s},
a3(a){if(typeof a!="string")return!1
if("__proto__"===a)return!1
return this.a.hasOwnProperty(a)},
j(a,b){if(!this.a3(b))return null
return this.b[this.a[b]]},
a_(a,b){var s,r,q,p
this.$ti.i("~(1,2)").a(b)
s=this.gdv()
r=this.b
for(q=s.length,p=0;p<q;++p)b.$2(s[p],r[p])}}
A.c7.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c
if(r>=s.b){s.d=null
return!1}s.d=s.a[r]
s.c=r+1
return!0},
$iO:1}
A.cN.prototype={
aR(){var s=this,r=s.$map
if(r==null){r=new A.bV(s.$ti.i("bV<1,2>"))
A.p3(s.a,r)
s.$map=r}return r},
j(a,b){return this.aR().j(0,b)},
a_(a,b){this.$ti.i("~(1,2)").a(b)
this.aR().a_(0,b)},
gq(a){return this.aR().a}}
A.ck.prototype={
n(a,b){A.w(this).c.a(b)
A.nI()},
aU(a,b){A.nI()}}
A.aE.prototype={
gq(a){return this.b},
gI(a){return this.b===0},
gS(a){return this.b!==0},
gv(a){var s,r=this,q=r.$keys
if(q==null){q=Object.keys(r.a)
r.$keys=q}s=q
return new A.c7(s,s.length,r.$ti.i("c7<1>"))},
h(a,b){if(typeof b!="string")return!1
if("__proto__"===b)return!1
return this.a.hasOwnProperty(b)}}
A.b7.prototype={
gq(a){return this.a.length},
gI(a){return this.a.length===0},
gS(a){return this.a.length!==0},
gv(a){var s=this.a
return new A.c7(s,s.length,this.$ti.i("c7<1>"))},
aR(){var s,r,q,p,o=this,n=o.$map
if(n==null){n=new A.bV(o.$ti.i("bV<1,1>"))
for(s=o.a,r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=s[q]
n.m(0,p,p)}o.$map=n}return n},
h(a,b){return this.aR().a3(b)}}
A.dZ.prototype={
ac(a,b){if(b==null)return!1
return b instanceof A.cl&&this.a.ac(0,b.a)&&A.n8(this)===A.n8(b)},
gR(a){return A.mC(this.a,A.n8(this),B.j,B.j)},
t(a){var s=B.b.D([A.bz(this.$ti.c)],", ")
return this.a.t(0)+" with "+("<"+s+">")}}
A.cl.prototype={
$2(a,b){return this.a.$1$2(a,b,this.$ti.y[0])},
$4(a,b,c,d){return this.a.$1$4(a,b,c,d,this.$ti.y[0])},
$S(){return A.uW(A.lI(this.a),this.$ti)}}
A.h5.prototype={
$0(){return B.c.cJ(1000*this.a.now())},
$S:33}
A.d8.prototype={}
A.kN.prototype={
ab(a){var s,r,q=this,p=new RegExp(q.a).exec(a)
if(p==null)return null
s=Object.create(null)
r=q.b
if(r!==-1)s.arguments=p[r+1]
r=q.c
if(r!==-1)s.argumentsExpr=p[r+1]
r=q.d
if(r!==-1)s.expr=p[r+1]
r=q.e
if(r!==-1)s.method=p[r+1]
r=q.f
if(r!==-1)s.receiver=p[r+1]
return s}}
A.d1.prototype={
t(a){return"Null check operator used on a null value"}}
A.e3.prototype={
t(a){var s,r=this,q="NoSuchMethodError: method not found: '",p=r.b
if(p==null)return"NoSuchMethodError: "+r.a
s=r.c
if(s==null)return q+p+"' ("+r.a+")"
return q+p+"' on '"+s+"' ("+r.a+")"}}
A.ey.prototype={
t(a){var s=this.a
return s.length===0?"Error":"Error: "+s}}
A.h2.prototype={
t(a){return"Throw of null ('"+(this.a===null?"null":"undefined")+"' from JavaScript)"}}
A.cM.prototype={}
A.dt.prototype={
t(a){var s,r=this.b
if(r!=null)return r
r=this.a
s=r!==null&&typeof r==="object"?r.stack:null
return this.b=s==null?"":s},
$iap:1}
A.aD.prototype={
t(a){var s=this.constructor,r=s==null?null:s.name
return"Closure '"+A.ph(r==null?"unknown":r)+"'"},
$ibn:1,
gep(){return this},
$C:"$1",
$R:1,
$D:null}
A.dQ.prototype={$C:"$0",$R:0}
A.dR.prototype={$C:"$2",$R:2}
A.ew.prototype={}
A.et.prototype={
t(a){var s=this.$static_name
if(s==null)return"Closure of unknown static method"
return"Closure '"+A.ph(s)+"'"}}
A.cg.prototype={
ac(a,b){if(b==null)return!1
if(this===b)return!0
if(!(b instanceof A.cg))return!1
return this.$_target===b.$_target&&this.a===b.a},
gR(a){return(A.nc(this.a)^A.d2(this.$_target))>>>0},
t(a){return"Closure '"+this.$_name+"' of "+("Instance of '"+A.eg(this.a)+"'")}}
A.er.prototype={
t(a){return"RuntimeError: "+this.a}}
A.b8.prototype={
gq(a){return this.a},
gI(a){return this.a===0},
gag(){return new A.aT(this,A.w(this).i("aT<1>"))},
a3(a){var s,r
if(typeof a=="string"){s=this.b
if(s==null)return!1
return s[a]!=null}else if(typeof a=="number"&&(a&0x3fffffff)===a){r=this.c
if(r==null)return!1
return r[a]!=null}else return this.eb(a)},
eb(a){var s=this.d
if(s==null)return!1
return this.b7(s[this.b6(a)],a)>=0},
C(a,b){A.w(this).i("A<1,2>").a(b).a_(0,new A.fU(this))},
j(a,b){var s,r,q,p,o=null
if(typeof b=="string"){s=this.b
if(s==null)return o
r=s[b]
q=r==null?o:r.b
return q}else if(typeof b=="number"&&(b&0x3fffffff)===b){p=this.c
if(p==null)return o
r=p[b]
q=r==null?o:r.b
return q}else return this.ec(b)},
ec(a){var s,r,q=this.d
if(q==null)return null
s=q[this.b6(a)]
r=this.b7(s,a)
if(r<0)return null
return s[r].b},
m(a,b,c){var s,r,q=this,p=A.w(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"){s=q.b
q.bS(s==null?q.b=q.bs():s,b,c)}else if(typeof b=="number"&&(b&0x3fffffff)===b){r=q.c
q.bS(r==null?q.c=q.bs():r,b,c)}else q.ed(b,c)},
ed(a,b){var s,r,q,p,o=this,n=A.w(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=o.bs()
r=o.b6(a)
q=s[r]
if(q==null)s[r]=[o.bt(a,b)]
else{p=o.b7(q,a)
if(p>=0)q[p].b=b
else q.push(o.bt(a,b))}},
az(a,b){var s,r,q=this,p=A.w(q)
p.c.a(a)
p.i("2()").a(b)
if(q.a3(a)){s=q.j(0,a)
return s==null?p.y[1].a(s):s}r=b.$0()
q.m(0,a,r)
return r},
aU(a,b){var s=this.da(this.b,b)
return s},
aF(a){var s=this
if(s.a>0){s.b=s.c=s.d=s.e=s.f=null
s.a=0
s.br()}},
a_(a,b){var s,r,q=this
A.w(q).i("~(1,2)").a(b)
s=q.e
r=q.r
while(s!=null){b.$2(s.a,s.b)
if(r!==q.r)throw A.k(A.ad(q))
s=s.c}},
bS(a,b,c){var s,r=A.w(this)
r.c.a(b)
r.y[1].a(c)
s=a[b]
if(s==null)a[b]=this.bt(b,c)
else s.b=c},
da(a,b){var s
if(a==null)return null
s=a[b]
if(s==null)return null
this.dc(s)
delete a[b]
return s.b},
br(){this.r=this.r+1&1073741823},
bt(a,b){var s=this,r=A.w(s),q=new A.fY(r.c.a(a),r.y[1].a(b))
if(s.e==null)s.e=s.f=q
else{r=s.f
r.toString
q.d=r
s.f=r.c=q}++s.a
s.br()
return q},
dc(a){var s=this,r=a.d,q=a.c
if(r==null)s.e=q
else r.c=q
if(q==null)s.f=r
else q.d=r;--s.a
s.br()},
b6(a){return J.aQ(a)&1073741823},
b7(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.I(a[r].a,b))return r
return-1},
t(a){return A.mA(this)},
bs(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
$imx:1}
A.fU.prototype={
$2(a,b){var s=this.a,r=A.w(s)
s.m(0,r.c.a(a),r.y[1].a(b))},
$S(){return A.w(this.a).i("~(1,2)")}}
A.fY.prototype={}
A.aT.prototype={
gq(a){return this.a.a},
gI(a){return this.a.a===0},
gv(a){var s=this.a
return new A.bq(s,s.r,s.e,this.$ti.i("bq<1>"))}}
A.bq.prototype={
gp(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.k(A.ad(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.a
r.c=s.c
return!0}},
$iO:1}
A.ai.prototype={
gq(a){return this.a.a},
gv(a){var s=this.a
return new A.aL(s,s.r,s.e,this.$ti.i("aL<1>"))}}
A.aL.prototype={
gp(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.k(A.ad(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.b
r.c=s.c
return!0}},
$iO:1}
A.ae.prototype={
gq(a){return this.a.a},
gv(a){var s=this.a
return new A.bp(s,s.r,s.e,this.$ti.i("bp<1,2>"))}}
A.bp.prototype={
gp(){var s=this.d
s.toString
return s},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.k(A.ad(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=new A.a1(s.a,s.b,r.$ti.i("a1<1,2>"))
r.c=s.c
return!0}},
$iO:1}
A.bV.prototype={
b6(a){return A.uE(a)&1073741823},
b7(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.I(a[r].a,b))return r
return-1}}
A.lL.prototype={
$1(a){return this.a(a)},
$S:26}
A.lM.prototype={
$2(a,b){return this.a(a,b)},
$S:65}
A.lN.prototype={
$1(a){return this.a(A.h(a))},
$S:50}
A.aN.prototype={
t(a){return this.co(!1)},
co(a){var s,r,q,p,o,n=this.dt(),m=this.c6(),l=(a?"Record ":"")+"("
for(s=n.length,r="",q=0;q<s;++q,r=", "){l+=r
p=n[q]
if(typeof p=="string")l=l+p+": "
if(!(q<m.length))return A.b(m,q)
o=m[q]
l=a?l+A.nW(o):l+A.j(o)}l+=")"
return l.charCodeAt(0)==0?l:l},
dt(){var s,r=this.$s
while($.lc.length<=r)B.b.n($.lc,null)
s=$.lc[r]
if(s==null){s=this.dj()
B.b.m($.lc,r,s)}return s},
dj(){var s,r,q,p=this.$r,o=p.indexOf("("),n=p.substring(1,o),m=p.substring(o),l=m==="()"?0:m.replace(/[^,]/g,"").length+1,k=t.K,j=J.nM(l,k)
for(s=0;s<l;++s)j[s]=s
if(n!==""){r=n.split(",")
s=r.length
for(q=l;s>0;){--q;--s
B.b.m(j,q,r[s])}}return A.nS(j,k)}}
A.b3.prototype={
c6(){return[this.a,this.b]},
ac(a,b){if(b==null)return!1
return b instanceof A.b3&&this.$s===b.$s&&J.I(this.a,b.a)&&J.I(this.b,b.b)},
gR(a){return A.mC(this.$s,this.a,this.b,B.j)}}
A.bU.prototype={
t(a){return"RegExp/"+this.a+"/"+this.b.flags},
gc8(){var s=this,r=s.c
if(r!=null)return r
r=s.b
return s.c=A.mu(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"g")},
gdz(){var s=this,r=s.d
if(r!=null)return r
r=s.b
return s.d=A.mu(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"y")},
dk(){var s,r=this.a
if(!B.a.h(r,"("))return!1
s=this.b.unicode?"u":""
return new RegExp("(?:)|"+r,s).exec("").length>1},
H(a){var s=this.b.exec(a)
if(s==null)return null
return new A.cy(s)},
b4(a,b,c){var s=b.length
if(c>s)throw A.k(A.an(c,0,s,null,null))
return new A.eA(this,b,c)},
ad(a,b){return this.b4(0,b,0)},
ds(a,b){var s,r=this.gc8()
if(r==null)r=A.bc(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.cy(s)},
dr(a,b){var s,r=this.gdz()
if(r==null)r=A.bc(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.cy(s)},
$icp:1,
$irC:1}
A.cy.prototype={
gbi(){return this.b.index},
gaT(){var s=this.b
return s.index+s[0].length},
M(a){var s=this.b
if(!(a<s.length))return A.b(s,a)
return s[a]},
j(a,b){var s=this.b
if(!(b<s.length))return A.b(s,b)
return s[b]},
$ibh:1,
$ic1:1}
A.eA.prototype={
gv(a){return new A.cw(this.a,this.b,this.c)}}
A.cw.prototype={
gp(){var s=this.d
return s==null?t.v.a(s):s},
l(){var s,r,q,p,o,n,m=this,l=m.b
if(l==null)return!1
s=m.c
r=l.length
if(s<=r){q=m.a
p=q.ds(l,s)
if(p!=null){m.d=p
o=p.gaT()
if(p.b.index===o){s=!1
if(q.b.unicode){q=m.c
n=q+1
if(n<r){if(!(q>=0&&q<r))return A.b(l,q)
q=l.charCodeAt(q)
if(q>=55296&&q<=56319){if(!(n>=0))return A.b(l,n)
s=l.charCodeAt(n)
s=s>=56320&&s<=57343}}}o=(s?o+1:o)+1}m.c=o
return!0}}m.b=m.d=null
return!1},
$iO:1}
A.eu.prototype={
gaT(){return this.a+this.c.length},
j(a,b){if(b!==0)throw A.k(A.en(b,null))
return this.c},
M(a){if(a!==0)A.bd(A.en(a,null))
return this.c},
$ibh:1,
gbi(){return this.a}}
A.eO.prototype={
gv(a){return new A.eP(this.a,this.b,this.c)}}
A.eP.prototype={
l(){var s,r,q=this,p=q.c,o=q.b,n=o.length,m=q.a,l=m.length
if(p+n>l){q.d=null
return!1}s=m.indexOf(o,p)
if(s<0){q.c=l+1
q.d=null
return!1}r=s+n
q.d=new A.eu(s,o)
q.c=r===q.c?r+1:r
return!0},
gp(){var s=this.d
s.toString
return s},
$iO:1}
A.l7.prototype={}
A.cn.prototype={
gV(a){return B.bO},
$iR:1}
A.d_.prototype={}
A.e5.prototype={
gV(a){return B.bP},
$iR:1}
A.co.prototype={
gq(a){return a.length},
$iaS:1}
A.cY.prototype={
j(a,b){A.bx(b,a,a.length)
return a[b]},
m(a,b,c){A.aO(c)
a.$flags&2&&A.bO(a)
A.bx(b,a,a.length)
a[b]=c},
$iy:1,
$ie:1,
$im:1}
A.cZ.prototype={
m(a,b,c){A.aq(c)
a.$flags&2&&A.bO(a)
A.bx(b,a,a.length)
a[b]=c},
$iy:1,
$ie:1,
$im:1}
A.e6.prototype={
gV(a){return B.bQ},
$iR:1}
A.e7.prototype={
gV(a){return B.bR},
$iR:1}
A.e8.prototype={
gV(a){return B.bS},
j(a,b){A.bx(b,a,a.length)
return a[b]},
$iR:1}
A.e9.prototype={
gV(a){return B.bT},
j(a,b){A.bx(b,a,a.length)
return a[b]},
$iR:1}
A.ea.prototype={
gV(a){return B.bU},
j(a,b){A.bx(b,a,a.length)
return a[b]},
$iR:1}
A.eb.prototype={
gV(a){return B.bW},
j(a,b){A.bx(b,a,a.length)
return a[b]},
$iR:1}
A.ec.prototype={
gV(a){return B.bX},
j(a,b){A.bx(b,a,a.length)
return a[b]},
$iR:1}
A.d0.prototype={
gV(a){return B.bY},
gq(a){return a.length},
j(a,b){A.bx(b,a,a.length)
return a[b]},
$iR:1}
A.ed.prototype={
gV(a){return B.bZ},
gq(a){return a.length},
j(a,b){A.bx(b,a,a.length)
return a[b]},
$iR:1}
A.dk.prototype={}
A.dl.prototype={}
A.dm.prototype={}
A.dn.prototype={}
A.b9.prototype={
i(a){return A.dy(v.typeUniverse,this,a)},
B(a){return A.oC(v.typeUniverse,this,a)}}
A.eH.prototype={}
A.eR.prototype={
t(a){return A.aI(this.a,null)}}
A.eG.prototype={
t(a){return this.a}}
A.cA.prototype={$ibr:1}
A.kQ.prototype={
$1(a){var s=this.a,r=s.a
s.a=null
r.$0()},
$S:29}
A.kP.prototype={
$1(a){var s,r
this.a.a=t.M.a(a)
s=this.b
r=this.c
s.firstChild?s.removeChild(r):s.appendChild(r)},
$S:41}
A.kR.prototype={
$0(){this.a.$0()},
$S:12}
A.kS.prototype={
$0(){this.a.$0()},
$S:12}
A.du.prototype={
d8(a,b){if(self.setTimeout!=null)self.setTimeout(A.ca(new A.li(this,b),0),a)
else throw A.k(A.b2("`setTimeout()` not found."))},
d9(a,b){if(self.setTimeout!=null)self.setInterval(A.ca(new A.lh(this,a,Date.now(),b),0),a)
else throw A.k(A.b2("Periodic timer."))},
$ibb:1}
A.li.prototype={
$0(){this.a.c=1
this.b.$0()},
$S:4}
A.lh.prototype={
$0(){var s,r=this,q=r.a,p=q.c+1,o=r.b
if(o>0){s=Date.now()-r.c
if(s>(p+1)*o)p=B.d.aD(s,o)}q.c=p
r.d.$1(q)},
$S:12}
A.eB.prototype={
by(a){var s,r=this,q=r.$ti
q.i("1/?").a(a)
if(a==null)a=q.c.a(a)
if(!r.b)r.a.bT(a)
else{s=r.a
if(q.i("Q<1>").b(a))s.bU(a)
else s.bY(a)}},
bz(a,b){var s=this.a
if(this.b)s.bn(new A.aC(a,b))
else s.bk(new A.aC(a,b))}}
A.lo.prototype={
$1(a){return this.a.$2(0,a)},
$S:19}
A.lp.prototype={
$2(a,b){this.a.$2(1,new A.cM(a,t.l.a(b)))},
$S:48}
A.lD.prototype={
$2(a,b){this.a(A.aq(a),b)},
$S:57}
A.aZ.prototype={
gp(){var s=this.b
return s==null?this.$ti.c.a(s):s},
dE(a,b){var s,r,q
a=A.aq(a)
b=b
s=this.a
for(;;)try{r=s(this,a,b)
return r}catch(q){b=q
a=1}},
l(){var s,r,q,p,o=this,n=null,m=0
for(;;){s=o.d
if(s!=null)try{if(s.l()){o.b=s.gp()
return!0}else o.d=null}catch(r){n=r
m=1
o.d=null}q=o.dE(m,n)
if(1===q)return!0
if(0===q){o.b=null
p=o.e
if(p==null||p.length===0){o.a=A.ox
return!1}if(0>=p.length)return A.b(p,-1)
o.a=p.pop()
m=0
n=null
continue}if(2===q){m=0
n=null
continue}if(3===q){n=o.c
o.c=null
p=o.e
if(p==null||p.length===0){o.b=null
o.a=A.ox
throw n
return!1}if(0>=p.length)return A.b(p,-1)
o.a=p.pop()
m=1
continue}throw A.k(A.kH("sync*"))}return!1},
eq(a){var s,r,q=this
if(a instanceof A.bI){s=a.a()
r=q.e
if(r==null)r=q.e=[]
B.b.n(r,q.a)
q.a=s
return 2}else{q.d=J.C(a)
return 2}},
$iO:1}
A.bI.prototype={
gv(a){return new A.aZ(this.a(),this.$ti.i("aZ<1>"))}}
A.aC.prototype={
t(a){return A.j(this.a)},
$iX:1,
gaQ(){return this.b}}
A.eE.prototype={
bz(a,b){var s=this.a
if((s.a&30)!==0)throw A.k(A.kH("Future already completed"))
s.bk(A.tI(a,b))},
cu(a){return this.bz(a,null)}}
A.dg.prototype={
by(a){var s,r=this.$ti
r.i("1/?").a(a)
s=this.a
if((s.a&30)!==0)throw A.k(A.kH("Future already completed"))
s.bT(r.i("1/").a(a))}}
A.bt.prototype={
ee(a){if((this.c&15)!==6)return!0
return this.b.b.aO(t.al.a(this.d),a.a,t.y,t.K)},
e8(a){var s,r=this,q=r.e,p=null,o=t.z,n=t.K,m=a.a,l=r.b.b
if(t.ag.b(q))p=l.cP(q,m,a.b,o,n,t.l)
else p=l.aO(t.bI.a(q),m,o,n)
try{o=r.$ti.i("2/").a(p)
return o}catch(s){if(t.eK.b(A.b0(s))){if((r.c&1)!==0)throw A.k(A.bP("The error handler of Future.then must return a value of the returned future's type","onError"))
throw A.k(A.bP("The error handler of Future.catchError must return a value of the future's type","onError"))}else throw s}}}
A.ag.prototype={
bf(a,b,c){var s,r,q,p=this.$ti
p.B(c).i("1/(2)").a(a)
s=$.S
if(s===B.f){if(b!=null&&!t.ag.b(b)&&!t.bI.b(b))throw A.k(A.mi(b,"onError",u.c))}else{a=s.bd(a,c.i("0/"),p.c)
if(b!=null)b=A.u0(b,s)}r=new A.ag($.S,c.i("ag<0>"))
q=b==null?1:3
this.b_(new A.bt(r,q,a,b,p.i("@<1>").B(c).i("bt<1,2>")))
return r},
cS(a,b){return this.bf(a,null,b)},
cn(a,b,c){var s,r=this.$ti
r.B(c).i("1/(2)").a(a)
s=new A.ag($.S,c.i("ag<0>"))
this.b_(new A.bt(s,19,a,b,r.i("@<1>").B(c).i("bt<1,2>")))
return s},
dG(a){this.a=this.a&1|16
this.c=a},
b0(a){this.a=a.a&30|this.a&1
this.c=a.c},
b_(a){var s,r=this,q=r.a
if(q<=3){a.a=t.F.a(r.c)
r.c=a}else{if((q&4)!==0){s=t._.a(r.c)
if((s.a&24)===0){s.b_(a)
return}r.b0(s)}r.b.aA(new A.kY(r,a))}},
ca(a){var s,r,q,p,o,n,m=this,l={}
l.a=a
if(a==null)return
s=m.a
if(s<=3){r=t.F.a(m.c)
m.c=a
if(r!=null){q=a.a
for(p=a;q!=null;p=q,q=o)o=q.a
p.a=r}}else{if((s&4)!==0){n=t._.a(m.c)
if((n.a&24)===0){n.ca(a)
return}m.b0(n)}l.a=m.b3(a)
m.b.aA(new A.l1(l,m))}},
b2(){var s=t.F.a(this.c)
this.c=null
return this.b3(s)},
b3(a){var s,r,q
for(s=a,r=null;s!=null;r=s,s=q){q=s.a
s.a=r}return r},
bY(a){var s,r=this
r.$ti.c.a(a)
s=r.b2()
r.a=8
r.c=a
A.cx(r,s)},
di(a){var s,r,q,p=this
if((a.a&16)!==0){s=p.b
r=a.b
s=!(s===r||s.gau()===r.gau())}else s=!1
if(s)return
q=p.b2()
p.b0(a)
A.cx(p,q)},
bn(a){var s=this.b2()
this.dG(a)
A.cx(this,s)},
bT(a){var s=this.$ti
s.i("1/").a(a)
if(s.i("Q<1>").b(a)){this.bU(a)
return}this.df(a)},
df(a){var s=this
s.$ti.c.a(a)
s.a^=2
s.b.aA(new A.l_(s,a))},
bU(a){A.mS(this.$ti.i("Q<1>").a(a),this,!1)
return},
bk(a){this.a^=2
this.b.aA(new A.kZ(this,a))},
$iQ:1}
A.kY.prototype={
$0(){A.cx(this.a,this.b)},
$S:4}
A.l1.prototype={
$0(){A.cx(this.b,this.a.a)},
$S:4}
A.l0.prototype={
$0(){A.mS(this.a.a,this.b,!0)},
$S:4}
A.l_.prototype={
$0(){this.a.bY(this.b)},
$S:4}
A.kZ.prototype={
$0(){this.a.bn(this.b)},
$S:4}
A.l4.prototype={
$0(){var s,r,q,p,o,n,m,l,k=this,j=null
try{q=k.a.a
j=q.b.b.aN(t.fO.a(q.d),t.z)}catch(p){s=A.b0(p)
r=A.bL(p)
if(k.c&&t.t.a(k.b.a.c).a===s){q=k.a
q.c=t.t.a(k.b.a.c)}else{q=s
o=r
if(o==null)o=A.mj(q)
n=k.a
n.c=new A.aC(q,o)
q=n}q.b=!0
return}if(j instanceof A.ag&&(j.a&24)!==0){if((j.a&16)!==0){q=k.a
q.c=t.t.a(j.c)
q.b=!0}return}if(j instanceof A.ag){m=k.b.a
l=new A.ag(m.b,m.$ti)
j.bf(new A.l5(l,m),new A.l6(l),t.H)
q=k.a
q.c=l
q.b=!1}},
$S:4}
A.l5.prototype={
$1(a){this.a.di(this.b)},
$S:29}
A.l6.prototype={
$2(a,b){A.bc(a)
t.l.a(b)
this.a.bn(new A.aC(a,b))},
$S:116}
A.l3.prototype={
$0(){var s,r,q,p,o,n,m,l
try{q=this.a
p=q.a
o=p.$ti
n=o.c
m=n.a(this.b)
q.c=p.b.b.aO(o.i("2/(1)").a(p.d),m,o.i("2/"),n)}catch(l){s=A.b0(l)
r=A.bL(l)
q=s
p=r
if(p==null)p=A.mj(q)
o=this.a
o.c=new A.aC(q,p)
o.b=!0}},
$S:4}
A.l2.prototype={
$0(){var s,r,q,p,o,n,m,l=this
try{s=t.t.a(l.a.a.c)
p=l.b
if(p.a.ee(s)&&p.a.e!=null){p.c=p.a.e8(s)
p.b=!1}}catch(o){r=A.b0(o)
q=A.bL(o)
p=t.t.a(l.a.a.c)
if(p.a===r){n=l.b
n.c=p
p=n}else{p=r
n=q
if(n==null)n=A.mj(p)
m=l.b
m.c=new A.aC(p,n)
p=m}p.b=!0}},
$S:4}
A.eC.prototype={}
A.eN.prototype={}
A.V.prototype={}
A.cB.prototype={
bu(a,b,c){var s,r,q,p,o,n,m,l,k,j
t.l.a(c)
l=this.gbq()
s=l.a
if(s===B.f){A.lv(b,c)
return}r=l.b
q=s.ga1()
k=s.gcO()
k.toString
p=k
o=$.S
try{$.S=p
r.$5(s,q,a,b,c)
$.S=o}catch(j){n=A.b0(j)
m=A.bL(j)
$.S=o
k=b===n?c:m
p.bu(s,n,k)}},
$io:1}
A.eF.prototype={
gc1(){var s=this.at
return s==null?this.at=new A.cC(this):s},
ga1(){return this.ax.gc1()},
gau(){return this.as.a},
bM(a){var s,r,q
t.M.a(a)
try{this.aN(a,t.H)}catch(q){s=A.b0(q)
r=A.bL(q)
this.bu(this,A.bc(s),t.l.a(r))}},
bw(a,b){return new A.kU(this,this.bc(b.i("0()").a(a),b),b)},
cs(a,b,c){return new A.kV(this,this.bd(b.i("@<0>").B(c).i("1(2)").a(a),b,c),c,b)},
cr(a){return new A.kT(this,this.bc(t.M.a(a),t.H))},
j(a,b){var s,r=this.ay,q=r.j(0,b)
if(q!=null||r.a3(b))return q
s=this.ax.j(0,b)
if(s!=null)r.m(0,b,s)
return s},
bC(a,b){this.bu(this,a,t.l.a(b))},
cK(a,b){var s=this.Q,r=s.a
return s.b.$5(r,r.ga1(),this,a,b)},
aN(a,b){var s,r
b.i("0()").a(a)
s=this.a
r=s.a
return s.b.$1$4(r,r.ga1(),this,a,b)},
aO(a,b,c,d){var s,r
c.i("@<0>").B(d).i("1(2)").a(a)
d.a(b)
s=this.b
r=s.a
return s.b.$2$5(r,r.ga1(),this,a,b,c,d)},
cP(a,b,c,d,e,f){var s,r
d.i("@<0>").B(e).B(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
s=this.c
r=s.a
return s.b.$3$6(r,r.ga1(),this,a,b,c,d,e,f)},
bc(a,b){var s,r
b.i("0()").a(a)
s=this.d
r=s.a
return s.b.$1$4(r,r.ga1(),this,a,b)},
bd(a,b,c){var s,r
b.i("@<0>").B(c).i("1(2)").a(a)
s=this.e
r=s.a
return s.b.$2$4(r,r.ga1(),this,a,b,c)},
bJ(a,b,c,d){var s,r
b.i("@<0>").B(c).B(d).i("1(2,3)").a(a)
s=this.f
r=s.a
return s.b.$3$4(r,r.ga1(),this,a,b,c,d)},
cG(a,b){var s=this.r,r=s.a
if(r===B.f)return null
return s.b.$5(r,r.ga1(),this,a,b)},
aA(a){var s,r
t.M.a(a)
s=this.w
r=s.a
return s.b.$4(r,r.ga1(),this,a)},
gcg(){return this.a},
gcj(){return this.b},
gci(){return this.c},
gcd(){return this.d},
gce(){return this.e},
gcc(){return this.f},
gc3(){return this.r},
gck(){return this.w},
gc0(){return this.x},
gc_(){return this.y},
gcb(){return this.z},
gc4(){return this.Q},
gbq(){return this.as},
gcO(){return this.ax},
gc7(){return this.ay}}
A.kU.prototype={
$0(){return this.a.aN(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.kV.prototype={
$1(a){var s=this,r=s.c
return s.a.aO(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").B(this.c).i("1(2)")}}
A.kT.prototype={
$0(){return this.a.bM(this.b)},
$S:4}
A.eM.prototype={
gcg(){return B.c7},
gcj(){return B.c9},
gci(){return B.c8},
gcd(){return B.c6},
gce(){return B.c1},
gcc(){return B.cb},
gc3(){return B.c3},
gck(){return B.ca},
gc0(){return B.c2},
gc_(){return B.c0},
gcb(){return B.c5},
gc4(){return B.c4},
gbq(){return B.c_},
gcO(){return null},
gc7(){return $.pE()},
gc1(){var s=$.ld
return s==null?$.ld=new A.cC(this):s},
ga1(){var s=$.ld
return s==null?$.ld=new A.cC(this):s},
gau(){return this},
bM(a){var s,r,q
t.M.a(a)
try{if(B.f===$.S){a.$0()
return}A.lx(null,null,this,a,t.H)}catch(q){s=A.b0(q)
r=A.bL(q)
A.lv(A.bc(s),t.l.a(r))}},
bw(a,b){return new A.lf(this,b.i("0()").a(a),b)},
cs(a,b,c){return new A.lg(this,b.i("@<0>").B(c).i("1(2)").a(a),c,b)},
cr(a){return new A.le(this,t.M.a(a))},
j(a,b){return null},
bC(a,b){A.lv(a,t.l.a(b))},
cK(a,b){return A.oQ(null,null,this,a,b)},
aN(a,b){b.i("0()").a(a)
if($.S===B.f)return a.$0()
return A.lx(null,null,this,a,b)},
aO(a,b,c,d){c.i("@<0>").B(d).i("1(2)").a(a)
d.a(b)
if($.S===B.f)return a.$1(b)
return A.n1(null,null,this,a,b,c,d)},
cP(a,b,c,d,e,f){d.i("@<0>").B(e).B(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
if($.S===B.f)return a.$2(b,c)
return A.oU(null,null,this,a,b,c,d,e,f)},
bc(a,b){return b.i("0()").a(a)},
bd(a,b,c){return b.i("@<0>").B(c).i("1(2)").a(a)},
bJ(a,b,c,d){return b.i("@<0>").B(c).B(d).i("1(2,3)").a(a)},
cG(a,b){return null},
aA(a){A.oV(null,null,this,t.M.a(a))}}
A.lf.prototype={
$0(){return this.a.aN(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.lg.prototype={
$1(a){var s=this,r=s.c
return s.a.aO(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").B(this.c).i("1(2)")}}
A.le.prototype={
$0(){return this.a.bM(this.b)},
$S:4}
A.cC.prototype={$iH:1}
A.lw.prototype={
$0(){A.qt(this.a,this.b)},
$S:4}
A.eT.prototype={$iez:1}
A.dh.prototype={
gq(a){return this.a},
gI(a){return this.a===0},
gag(){return new A.di(this,A.w(this).i("di<1>"))},
a3(a){var s=this.dm(a)
return s},
dm(a){var s=this.d
if(s==null)return!1
return this.aq(this.c5(s,a),a)>=0},
j(a,b){var s,r,q
if(typeof b=="string"&&b!=="__proto__"){s=this.b
r=s==null?null:A.or(s,b)
return r}else if(typeof b=="number"&&(b&1073741823)===b){q=this.c
r=q==null?null:A.or(q,b)
return r}else return this.du(b)},
du(a){var s,r,q=this.d
if(q==null)return null
s=this.c5(q,a)
r=this.aq(s,a)
return r<0?null:s[r+1]},
m(a,b,c){var s,r,q=this,p=A.w(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
q.bW(s==null?q.b=A.mT():s,b,c)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
q.bW(r==null?q.c=A.mT():r,b,c)}else q.dF(b,c)},
dF(a,b){var s,r,q,p,o=this,n=A.w(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=A.mT()
r=o.aE(a)
q=s[r]
if(q==null){A.mU(s,r,[a,b]);++o.a
o.e=null}else{p=o.aq(q,a)
if(p>=0)q[p+1]=b
else{q.push(a,b);++o.a
o.e=null}}},
a_(a,b){var s,r,q,p,o,n,m=this,l=A.w(m)
l.i("~(1,2)").a(b)
s=m.bZ()
for(r=s.length,q=l.c,l=l.y[1],p=0;p<r;++p){o=s[p]
q.a(o)
n=m.j(0,o)
b.$2(o,n==null?l.a(n):n)
if(s!==m.e)throw A.k(A.ad(m))}},
bZ(){var s,r,q,p,o,n,m,l,k,j,i=this,h=i.e
if(h!=null)return h
h=A.aM(i.a,null,!1,t.z)
s=i.b
r=0
if(s!=null){q=Object.getOwnPropertyNames(s)
p=q.length
for(o=0;o<p;++o){h[r]=q[o];++r}}n=i.c
if(n!=null){q=Object.getOwnPropertyNames(n)
p=q.length
for(o=0;o<p;++o){h[r]=+q[o];++r}}m=i.d
if(m!=null){q=Object.getOwnPropertyNames(m)
p=q.length
for(o=0;o<p;++o){l=m[q[o]]
k=l.length
for(j=0;j<k;j+=2){h[r]=l[j];++r}}}return i.e=h},
bW(a,b,c){var s=A.w(this)
s.c.a(b)
s.y[1].a(c)
if(a[b]==null){++this.a
this.e=null}A.mU(a,b,c)},
aE(a){return J.aQ(a)&1073741823},
c5(a,b){return a[this.aE(b)]},
aq(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;r+=2)if(J.I(a[r],b))return r
return-1}}
A.di.prototype={
gq(a){return this.a.a},
gI(a){return this.a.a===0},
gv(a){var s=this.a
return new A.dj(s,s.bZ(),this.$ti.i("dj<1>"))}}
A.dj.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.b,q=s.c,p=s.a
if(r!==p.e)throw A.k(A.ad(p))
else if(q>=r.length){s.d=null
return!1}else{s.d=r[q]
s.c=q+1
return!0}},
$iO:1}
A.bu.prototype={
gv(a){var s=this,r=new A.aY(s,s.r,A.w(s).i("aY<1>"))
r.c=s.e
return r},
gq(a){return this.a},
gI(a){return this.a===0},
gS(a){return this.a!==0},
h(a,b){var s,r
if(typeof b=="string"&&b!=="__proto__"){s=this.b
if(s==null)return!1
return t.V.a(s[b])!=null}else if(typeof b=="number"&&(b&1073741823)===b){r=this.c
if(r==null)return!1
return t.V.a(r[b])!=null}else return this.dl(b)},
dl(a){var s=this.d
if(s==null)return!1
return this.aq(s[this.aE(a)],a)>=0},
gF(a){var s=this.e
if(s==null)throw A.k(A.kH("No elements"))
return A.w(this).c.a(s.a)},
n(a,b){var s,r,q=this
A.w(q).c.a(b)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
return q.bV(s==null?q.b=A.mV():s,b)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
return q.bV(r==null?q.c=A.mV():r,b)}else return q.dd(b)},
dd(a){var s,r,q,p=this
A.w(p).c.a(a)
s=p.d
if(s==null)s=p.d=A.mV()
r=p.aE(a)
q=s[r]
if(q==null)s[r]=[p.bm(a)]
else{if(p.aq(q,a)>=0)return!1
q.push(p.bm(a))}return!0},
aU(a,b){var s=this
if(typeof b=="string"&&b!=="__proto__")return s.cf(s.b,b)
else if(typeof b=="number"&&(b&1073741823)===b)return s.cf(s.c,b)
else return s.dC(b)},
dC(a){var s,r,q,p,o=this,n=o.d
if(n==null)return!1
s=o.aE(a)
r=n[s]
q=o.aq(r,a)
if(q<0)return!1
p=r.splice(q,1)[0]
if(0===r.length)delete n[s]
o.cp(p)
return!0},
bV(a,b){A.w(this).c.a(b)
if(t.V.a(a[b])!=null)return!1
a[b]=this.bm(b)
return!0},
cf(a,b){var s
if(a==null)return!1
s=t.V.a(a[b])
if(s==null)return!1
this.cp(s)
delete a[b]
return!0},
bX(){this.r=this.r+1&1073741823},
bm(a){var s,r=this,q=new A.eK(A.w(r).c.a(a))
if(r.e==null)r.e=r.f=q
else{s=r.f
s.toString
q.c=s
r.f=s.b=q}++r.a
r.bX()
return q},
cp(a){var s=this,r=a.c,q=a.b
if(r==null)s.e=q
else r.b=q
if(q==null)s.f=r
else q.c=r;--s.a
s.bX()},
aE(a){return J.aQ(a)&1073741823},
aq(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.I(a[r].a,b))return r
return-1},
$inR:1}
A.eK.prototype={}
A.aY.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c,q=s.a
if(s.b!==q.r)throw A.k(A.ad(q))
else if(r==null){s.d=null
return!1}else{s.d=s.$ti.i("1?").a(r.a)
s.c=r.b
return!0}},
$iO:1}
A.fR.prototype={
$2(a,b){this.a.m(0,this.b.a(a),this.c.a(b))},
$S:32}
A.fZ.prototype={
$2(a,b){this.a.m(0,this.b.a(a),this.c.a(b))},
$S:32}
A.B.prototype={
gv(a){return new A.a7(a,this.gq(a),A.aA(a).i("a7<B.E>"))},
a0(a,b){return this.j(a,b)},
gI(a){return this.gq(a)===0},
gS(a){return this.gq(a)!==0},
gF(a){if(this.gq(a)===0)throw A.k(A.cO())
return this.j(a,0)},
u(a,b){var s,r
A.aA(a).i("i(B.E)").a(b)
s=this.gq(a)
for(r=0;r<s;++r){if(b.$1(this.j(a,r)))return!0
if(s!==this.gq(a))throw A.k(A.ad(a))}return!1},
Y(a,b){var s=A.aA(a)
return new A.v(a,s.i("i(B.E)").a(b),s.i("v<B.E>"))},
cV(a,b){return new A.c6(a,b.i("c6<0>"))},
ah(a,b,c){var s=A.aA(a)
return new A.D(a,s.B(c).i("1(B.E)").a(b),s.i("@<B.E>").B(c).i("D<1,2>"))},
U(a,b,c,d){var s,r,q
d.a(b)
A.aA(a).B(d).i("1(1,B.E)").a(c)
s=this.gq(a)
for(r=b,q=0;q<s;++q){r=c.$2(r,this.j(a,q))
if(s!==this.gq(a))throw A.k(A.ad(a))}return r},
cQ(a,b){return A.ev(a,0,A.by(b,"count",t.S),A.aA(a).i("B.E"))},
bN(a,b){var s,r,q,p,o=this
if(o.gq(a)===0){s=J.nN(0,A.aA(a).i("B.E"))
return s}r=o.j(a,0)
q=A.aM(o.gq(a),r,!0,A.aA(a).i("B.E"))
for(p=1;p<o.gq(a);++p)B.b.m(q,p,o.j(a,p))
return q},
cT(a){return this.bN(a,!0)},
ek(a){var s,r=A.my(A.aA(a).i("B.E"))
for(s=0;s<this.gq(a);++s)r.n(0,this.j(a,s))
return r},
n(a,b){var s
A.aA(a).i("B.E").a(b)
s=this.gq(a)
this.sq(a,s+1)
this.m(a,s,b)},
t(a){return A.mt(a,"[","]")},
$iy:1,
$ie:1,
$im:1}
A.P.prototype={
a_(a,b){var s,r,q,p=A.w(this)
p.i("~(P.K,P.V)").a(b)
for(s=this.gag(),s=s.gv(s),p=p.i("P.V");s.l();){r=s.gp()
q=this.j(0,r)
b.$2(r,q==null?p.a(q):q)}},
ge7(){return this.gag().ah(0,new A.h_(this),A.w(this).i("a1<P.K,P.V>"))},
gq(a){var s=this.gag()
return s.gq(s)},
gI(a){var s=this.gag()
return s.gI(s)},
t(a){return A.mA(this)},
$iA:1}
A.h_.prototype={
$1(a){var s=this.a,r=A.w(s)
r.i("P.K").a(a)
s=s.j(0,a)
if(s==null)s=r.i("P.V").a(s)
return new A.a1(a,s,r.i("a1<P.K,P.V>"))},
$S(){return A.w(this.a).i("a1<P.K,P.V>(P.K)")}}
A.h0.prototype={
$2(a,b){var s,r=this.a
if(!r.a)this.b.a+=", "
r.a=!1
r=this.b
s=A.j(a)
r.a=(r.a+=s)+": "
s=A.j(b)
r.a+=s},
$S:22}
A.cv.prototype={}
A.dz.prototype={}
A.bj.prototype={
gI(a){return this.gq(this)===0},
gS(a){return this.gq(this)!==0},
C(a,b){var s
for(s=J.C(A.w(this).i("e<1>").a(b));s.l();)this.n(0,s.gp())},
eg(a){var s,r,q
for(s=A.bv(a,a.r,A.w(a).c),r=s.$ti.c;s.l();){q=s.d
this.aU(0,q==null?r.a(q):q)}},
dL(a){var s
for(s=a.gv(a);s.l();)if(!this.h(0,s.gp()))return!1
return!0},
ah(a,b,c){var s=A.w(this)
return new A.bm(this,s.B(c).i("1(2)").a(b),s.i("@<1>").B(c).i("bm<1,2>"))},
t(a){return A.mt(this,"{","}")},
am(a,b){var s
A.w(this).i("i(1)").a(b)
for(s=this.gv(this);s.l();)if(!b.$1(s.gp()))return!1
return!0},
D(a,b){var s,r,q=this.gv(this)
if(!q.l())return""
s=J.q(q.gp())
if(!q.l())return s
if(b.length===0){r=s
do r+=A.j(q.gp())
while(q.l())}else{r=s
do r=r+b+A.j(q.gp())
while(q.l())}return r.charCodeAt(0)==0?r:r},
u(a,b){var s
A.w(this).i("i(1)").a(b)
for(s=this.gv(this);s.l();)if(b.$1(s.gp()))return!0
return!1},
$iy:1,
$ie:1,
$iaH:1}
A.ds.prototype={}
A.eS.prototype={
n(a,b){this.$ti.c.a(b)
return A.oD()},
aU(a,b){return A.oD()}}
A.dd.prototype={
h(a,b){return this.a.h(0,b)},
gq(a){return this.a.a},
gv(a){var s=this.a
return A.bv(s,s.r,A.w(s).c)}}
A.dA.prototype={}
A.eI.prototype={
j(a,b){var s,r=this.b
if(r==null)return this.c.j(0,b)
else if(typeof b!="string")return null
else{s=r[b]
return typeof s=="undefined"?this.dB(b):s}},
gq(a){return this.b==null?this.c.a:this.b1().length},
gI(a){return this.gq(0)===0},
gag(){if(this.b==null){var s=this.c
return new A.aT(s,A.w(s).i("aT<1>"))}return new A.eJ(this)},
a_(a,b){var s,r,q,p,o=this
t.cA.a(b)
if(o.b==null)return o.c.a_(0,b)
s=o.b1()
for(r=0;r<s.length;++r){q=s[r]
p=o.b[q]
if(typeof p=="undefined"){p=A.ls(o.a[q])
o.b[q]=p}b.$2(q,p)
if(s!==o.c)throw A.k(A.ad(o))}},
b1(){var s=t.g.a(this.c)
if(s==null)s=this.c=A.d(Object.keys(this.a),t.s)
return s},
dB(a){var s
if(!Object.prototype.hasOwnProperty.call(this.a,a))return null
s=A.ls(this.a[a])
return this.b[a]=s}}
A.eJ.prototype={
gq(a){return this.a.gq(0)},
a0(a,b){var s=this.a
if(s.b==null)s=s.gag().a0(0,b)
else{s=s.b1()
if(!(b>=0&&b<s.length))return A.b(s,b)
s=s[b]}return s},
gv(a){var s=this.a
if(s.b==null){s=s.gag()
s=s.gv(s)}else{s=s.b1()
s=new J.bQ(s,s.length,A.x(s).i("bQ<1>"))}return s}}
A.dS.prototype={}
A.dU.prototype={}
A.cT.prototype={
t(a){var s=A.dX(this.a)
return(this.b!=null?"Converting object to an encodable object failed:":"Converting object did not return an encodable object:")+" "+s}}
A.e4.prototype={
t(a){return"Cyclic error in JSON stringify"}}
A.fV.prototype={
a4(a,b){var s=A.tZ(a,this.ge5().a)
return s},
W(a,b){var s=A.t6(a,this.ge6().b,null)
return s},
ge6(){return B.aa},
ge5(){return B.a9}}
A.fX.prototype={}
A.fW.prototype={}
A.la.prototype={
cX(a){var s,r,q,p,o,n,m=a.length
for(s=this.c,r=0,q=0;q<m;++q){p=a.charCodeAt(q)
if(p>92){if(p>=55296){o=p&64512
if(o===55296){n=q+1
n=!(n<m&&(a.charCodeAt(n)&64512)===56320)}else n=!1
if(!n)if(o===56320){o=q-1
o=!(o>=0&&(a.charCodeAt(o)&64512)===55296)}else o=!1
else o=!0
if(o){if(q>r)s.a+=B.a.K(a,r,q)
r=q+1
o=A.af(92)
s.a+=o
o=A.af(117)
s.a+=o
o=A.af(100)
s.a+=o
o=p>>>8&15
o=A.af(o<10?48+o:87+o)
s.a+=o
o=p>>>4&15
o=A.af(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.af(o<10?48+o:87+o)
s.a+=o}}continue}if(p<32){if(q>r)s.a+=B.a.K(a,r,q)
r=q+1
o=A.af(92)
s.a+=o
switch(p){case 8:o=A.af(98)
s.a+=o
break
case 9:o=A.af(116)
s.a+=o
break
case 10:o=A.af(110)
s.a+=o
break
case 12:o=A.af(102)
s.a+=o
break
case 13:o=A.af(114)
s.a+=o
break
default:o=A.af(117)
s.a+=o
o=A.af(48)
s.a=(s.a+=o)+o
o=p>>>4&15
o=A.af(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.af(o<10?48+o:87+o)
s.a+=o
break}}else if(p===34||p===92){if(q>r)s.a+=B.a.K(a,r,q)
r=q+1
o=A.af(92)
s.a+=o
o=A.af(p)
s.a+=o}}if(r===0)s.a+=a
else if(r<m)s.a+=B.a.K(a,r,m)},
bl(a){var s,r,q,p
for(s=this.a,r=s.length,q=0;q<r;++q){p=s[q]
if(a==null?p==null:a===p)throw A.k(new A.e4(a,null))}B.b.n(s,a)},
bg(a){var s,r,q,p,o=this
if(o.cW(a))return
o.bl(a)
try{s=o.b.$1(a)
if(!o.cW(s)){q=A.nP(a,null,o.gc9())
throw A.k(q)}q=o.a
if(0>=q.length)return A.b(q,-1)
q.pop()}catch(p){r=A.b0(p)
q=A.nP(a,r,o.gc9())
throw A.k(q)}},
cW(a){var s,r,q=this
if(typeof a=="number"){if(!isFinite(a))return!1
q.c.a+=B.c.t(a)
return!0}else if(a===!0){q.c.a+="true"
return!0}else if(a===!1){q.c.a+="false"
return!0}else if(a==null){q.c.a+="null"
return!0}else if(typeof a=="string"){s=q.c
s.a+='"'
q.cX(a)
s.a+='"'
return!0}else if(t.j.b(a)){q.bl(a)
q.en(a)
s=q.a
if(0>=s.length)return A.b(s,-1)
s.pop()
return!0}else if(t.f.b(a)){q.bl(a)
r=q.eo(a)
s=q.a
if(0>=s.length)return A.b(s,-1)
s.pop()
return r}else return!1},
en(a){var s,r,q=this.c
q.a+="["
s=J.Z(a)
if(s.gS(a)){this.bg(s.j(a,0))
for(r=1;r<s.gq(a);++r){q.a+=","
this.bg(s.j(a,r))}}q.a+="]"},
eo(a){var s,r,q,p,o,n,m=this,l={}
if(a.gI(a)){m.c.a+="{}"
return!0}s=a.gq(a)*2
r=A.aM(s,null,!1,t.X)
q=l.a=0
l.b=!0
a.a_(0,new A.lb(l,r))
if(!l.b)return!1
p=m.c
p.a+="{"
for(o='"';q<s;q+=2,o=',"'){p.a+=o
m.cX(A.h(r[q]))
p.a+='":'
n=q+1
if(!(n<s))return A.b(r,n)
m.bg(r[n])}p.a+="}"
return!0}}
A.lb.prototype={
$2(a,b){var s,r
if(typeof a!="string")this.a.b=!1
s=this.b
r=this.a
B.b.m(s,r.a++,a)
B.b.m(s,r.a++,b)},
$S:22}
A.l9.prototype={
gc9(){var s=this.c.a
return s.charCodeAt(0)==0?s:s}}
A.dV.prototype={
$0(){var s=this
return A.bd(A.bP("("+s.a+", "+s.b+", "+s.c+", "+s.d+", "+s.e+", "+s.f+", "+s.r+", "+s.w+")",null))},
$S:99}
A.al.prototype={
ak(a){var s=1000,r=B.d.ao(a,s),q=B.d.a2(a-r,s),p=this.b+r,o=B.d.ao(p,s),n=this.c
return new A.al(A.qr(this.a+B.d.a2(p-o,s)+q,o,n),o,n)},
cD(a){return A.fJ(0,this.b-a.b,this.a-a.a)},
ac(a,b){if(b==null)return!1
return b instanceof A.al&&this.a===b.a&&this.b===b.b&&this.c===b.c},
gR(a){return A.mC(this.a,this.b,B.j,B.j)},
a9(a){var s=this.a,r=a.a
if(s>=r)s=s===r&&this.b<a.b
else s=!0
return s},
Z(a){var s=this.a,r=a.a
if(s<=r)s=s===r&&this.b>a.b
else s=!0
return s},
P(a,b){var s
t.dy.a(b)
s=B.d.P(this.a,b.a)
if(s!==0)return s
return B.d.P(this.b,b.b)},
cU(){var s=this
if(s.c)return s
return new A.al(s.a,s.b,!0)},
t(a){var s=this,r=A.qq(A.ak(s)),q=A.dW(A.aX(s)),p=A.dW(A.aW(s)),o=A.dW(A.qM(s)),n=A.dW(A.qO(s)),m=A.dW(A.qP(s)),l=A.nJ(A.qN(s)),k=s.b,j=k===0?"":A.nJ(k)
k=r+"-"+q
if(s.c)return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j+"Z"
else return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j},
$iaR:1}
A.aK.prototype={
ac(a,b){if(b==null)return!1
return b instanceof A.aK&&this.a===b.a},
gR(a){return B.d.gR(this.a)},
P(a,b){return B.d.P(this.a,t.A.a(b).a)},
t(a){var s,r,q,p,o,n=this.a,m=B.d.a2(n,36e8),l=n%36e8
if(n<0){m=0-m
n=0-l
s="-"}else{n=l
s=""}r=B.d.a2(n,6e7)
n%=6e7
q=r<10?"0":""
p=B.d.a2(n,1e6)
o=p<10?"0":""
return s+m+":"+q+r+":"+o+p+"."+B.a.bb(B.d.t(n%1e6),6,"0")},
$iaR:1}
A.kW.prototype={
t(a){return this.c2()}}
A.X.prototype={
gaQ(){return A.qL(this)}}
A.dM.prototype={
t(a){var s=this.a
if(s!=null)return"Assertion failed: "+A.dX(s)
return"Assertion failed"}}
A.br.prototype={}
A.bf.prototype={
gbp(){return"Invalid argument"+(!this.a?"(s)":"")},
gbo(){return""},
t(a){var s=this,r=s.c,q=r==null?"":" ("+r+")",p=s.d,o=p==null?"":": "+p,n=s.gbp()+q+o
if(!s.a)return n
return n+s.gbo()+": "+A.dX(s.gbE())},
gbE(){return this.b},
gaw(){return this.c}}
A.d6.prototype={
gbE(){return A.E(this.b)},
gbp(){return"RangeError"},
gbo(){var s,r=this.e,q=this.f
if(r==null)s=q!=null?": Not less than or equal to "+A.j(q):""
else if(q==null)s=": Not greater than or equal to "+A.j(r)
else if(q>r)s=": Not in inclusive range "+A.j(r)+".."+A.j(q)
else s=q<r?": Valid value range is empty":": Only valid value is "+A.j(r)
return s}}
A.dY.prototype={
gbE(){return A.aq(this.b)},
gbp(){return"RangeError"},
gbo(){if(A.aq(this.b)<0)return": index must not be negative"
var s=this.f
if(s===0)return": no indices are valid"
return": index should be less than "+s},
gq(a){return this.f}}
A.de.prototype={
t(a){return"Unsupported operation: "+this.a}}
A.ex.prototype={
t(a){return"UnimplementedError: "+this.a}}
A.ct.prototype={
t(a){return"Bad state: "+this.a}}
A.dT.prototype={
t(a){var s=this.a
if(s==null)return"Concurrent modification during iteration."
return"Concurrent modification during iteration: "+A.dX(s)+"."}}
A.ee.prototype={
t(a){return"Out of Memory"},
gaQ(){return null},
$iX:1}
A.db.prototype={
t(a){return"Stack Overflow"},
gaQ(){return null},
$iX:1}
A.kX.prototype={
t(a){return"Exception: "+this.a}}
A.fM.prototype={
t(a){var s=this.a,r=""!==s?"FormatException: "+s:"FormatException",q=this.b
if(typeof q=="string"){if(q.length>78)q=B.a.K(q,0,75)+"..."
return r+"\n"+q}else return r}}
A.e.prototype={
ah(a,b,c){var s=A.w(this)
return A.mB(this,s.B(c).i("1(e.E)").a(b),s.i("e.E"),c)},
Y(a,b){var s=A.w(this)
return new A.v(this,s.i("i(e.E)").a(b),s.i("v<e.E>"))},
h(a,b){var s
for(s=this.gv(this);s.l();)if(J.I(s.gp(),b))return!0
return!1},
U(a,b,c,d){var s,r
d.a(b)
A.w(this).B(d).i("1(1,e.E)").a(c)
for(s=this.gv(this),r=b;s.l();)r=c.$2(r,s.gp())
return r},
D(a,b){var s,r,q=this.gv(this)
if(!q.l())return""
s=J.q(q.gp())
if(!q.l())return s
if(b.length===0){r=s
do r+=J.q(q.gp())
while(q.l())}else{r=s
do r=r+b+J.q(q.gp())
while(q.l())}return r.charCodeAt(0)==0?r:r},
u(a,b){var s
A.w(this).i("i(e.E)").a(b)
for(s=this.gv(this);s.l();)if(b.$1(s.gp()))return!0
return!1},
gq(a){var s,r=this.gv(this)
for(s=0;r.l();)++s
return s},
gI(a){return!this.gv(this).l()},
gF(a){var s=this.gv(this)
if(!s.l())throw A.k(A.cO())
return s.gp()},
a0(a,b){var s,r
A.d7(b,"index")
s=this.gv(this)
for(r=b;s.l();){if(r===0)return s.gp();--r}throw A.k(A.fS(b,b-r,this,null,"index"))},
t(a){return A.qB(this,"(",")")}}
A.a1.prototype={
t(a){return"MapEntry("+A.j(this.a)+": "+A.j(this.b)+")"}}
A.am.prototype={
gR(a){return A.l.prototype.gR.call(this,0)},
t(a){return"null"}}
A.l.prototype={$il:1,
ac(a,b){return this===b},
gR(a){return A.d2(this)},
t(a){return"Instance of '"+A.eg(this)+"'"},
gV(a){return A.uO(this)},
toString(){return this.t(this)}}
A.eQ.prototype={
t(a){return""},
$iap:1}
A.bE.prototype={
gcE(){var s=this.gcF()
if($.cd()===1e6)return s
return s*1000},
gaI(){var s=this.gcF()
if($.cd()===1000)return s
return B.d.a2(s,1000)},
aC(){var s=this,r=s.b
if(r!=null){s.a=s.a+($.cq.$0()-r)
s.b=null}},
gcF(){var s=this.b
if(s==null)s=$.cq.$0()
return s-this.a}}
A.eq.prototype={
gp(){return this.d},
l(){var s,r,q,p=this,o=p.b=p.c,n=p.a,m=n.length
if(o===m){p.d=-1
return!1}if(!(o<m))return A.b(n,o)
s=n.charCodeAt(o)
r=o+1
if((s&64512)===55296&&r<m){if(!(r<m))return A.b(n,r)
q=n.charCodeAt(r)
if((q&64512)===56320){p.c=r+1
p.d=65536+((s&1023)<<10)+(q&1023)
return!0}}p.c=r
p.d=s
return!0},
$iO:1}
A.c2.prototype={
gq(a){return this.a.length},
t(a){var s=this.a
return s.charCodeAt(0)==0?s:s},
$irV:1}
A.h1.prototype={
t(a){return"Promise was rejected with a value of `"+(this.a?"undefined":"null")+"`."}}
A.fQ.prototype={
$2(a,b){var s=t.R
this.a.bf(new A.fO(s.a(a)),new A.fP(s.a(b)),t.X)},
$S:90}
A.fO.prototype={
$1(a){var s=this.a
s.call(s,a)
return a},
$S:87}
A.fP.prototype={
$2(a,b){var s,r,q,p
A.bc(a)
t.l.a(b)
s=t.R.a(v.G.Error)
r=A.uA(s,["Dart exception thrown from converted Future. Use the properties 'error' to fetch the boxed error and 'stack' to recover the stack trace."],t.m)
if(t.aX.b(a))A.bd("Attempting to box non-Dart object.")
q={}
q[$.pG()]=a
r.error=q
r.stack=b.t(0)
p=this.a
p.call(p,r)
return r},
$S:82}
A.lW.prototype={
$1(a){return this.a.by(this.b.i("0/?").a(a))},
$S:19}
A.lX.prototype={
$1(a){if(a==null)return this.a.cu(new A.h1(a===undefined))
return this.a.cu(a)},
$S:19}
A.lZ.prototype={
$1(a){return B.a.h(A.h(a),this.a)},
$S:0}
A.ao.prototype={
c2(){return"ReceiptIssueKind."+this.b}}
A.lE.prototype={
$1(a){return B.b.u(t.u.a(a),B.a.gcv(this.a))},
$S:79}
A.aV.prototype={
an(){var s=this
return A.a2(["name",s.a,"price",s.b,"ref",A.lK(B.c.aP(s.c,2)),"by",s.d],t.N,t.z)},
gaw(){return this.a}}
A.h4.prototype={
$1(a){t.cN.a(a)
return'- "'+a.a+'": \u0642\u0631\u0623\u062a \u0627\u0644\u0633\u0639\u0631 '+A.j(a.b)+"\u060c \u0648\u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0639\u062a\u0627\u062f \u062d\u0648\u0627\u0644\u064a "+B.c.aP(a.c,1)},
$S:68}
A.h3.prototype={
$1(a){return t.O.a(a).d},
$S:5}
A.bX.prototype={}
A.d3.prototype={
t(a){return"\u062a\u0639\u0630\u0631 \u0642\u0631\u0627\u0621\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062d\u0645\u0644\u0629 \u062d\u0627\u0644\u064a\u0627\u064b. \u062d\u0627\u0648\u0644 \u062a\u0627\u0646\u064a \u0628\u0639\u062f \u0634\u0648\u064a\u0629."}}
A.hd.prototype={
$1(a){return t.p.a(a).dy!=null},
$S:1}
A.he.prototype={
$1(a){var s
t.g.a(a)
if(a==null)s=null
else{s=J.aa(a,new A.hf(),t.N)
s=A.p(s,s.$ti.i("u.E"))}return s==null?B.i:s},
$S:28}
A.hf.prototype={
$1(a){return J.q(a)},
$S:6}
A.hc.prototype={
$1(a){t.ck.a(a)
return A.j(a.j(0,"barcode"))+"\x01"+A.j(a.j(0,"name"))},
$S:49}
A.jg.prototype={
$1(a){return B.a.k(t.p.a(a).a).toLowerCase()===this.a},
$S:1}
A.jh.prototype={
$1(a){return A.z(t.p.a(a).b)===this.a},
$S:1}
A.ji.prototype={
$1(a){return A.z(t.p.a(a).ax)===this.a},
$S:1}
A.jj.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.jk.prototype={
$2(a,b){var s=t.bg
s.a(a)
return B.d.P(s.a(b).b,a.b)},
$S:42}
A.jl.prototype={
$1(a){t.p.a(a)
return a.gL()&&!a.gaa()&&this.a.c>=a.gT()},
$S:1}
A.jm.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gT(),a.gT())},
$S:7}
A.jf.prototype={
$1(a){t.G.a(a)
return a.aS(a.c*this.a.a)},
$S:8}
A.hX.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.hY.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gT(),a.gT())},
$S:7}
A.hZ.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return A.el(s,a,null)&&A.ay(s,a.c,a,this.b,this.c,!1)},
$S:1}
A.i_.prototype={
$2(a,b){return A.aO(a)+A.aO(b)},
$S:13}
A.i0.prototype={
$1(a){t.G.a(a)
return a.aS(a.c*this.a.a)},
$S:8}
A.je.prototype={
$2$generalAcceptedLines(a,b){var s=this
t.L.a(a)
return A.r5(s.c,s.d,s.b,t.g5.a(b),a,s.a,s.e)},
$1(a){return this.$2$generalAcceptedLines(a,null)},
$S:40}
A.ja.prototype={
$1(a){var s
t.bz.a(a)
s=this.a.a
return s<=0?a:A.ra(a,!0,s)},
$S:36}
A.jd.prototype={
$1(a){var s=this.b.$1(t.bz.a(a)),r=this.a
if(A.mN(s)>A.mN(r.b))r.b=s},
$S:35}
A.jb.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.jc.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.jB.prototype={
$1(a){var s
if(!a.gaa())s=a.gL()||a.e==="by_spend"
else s=!1
return s},
$S:1}
A.jz.prototype={
$1(a){var s
t.p.a(a)
s=!1
if(this.a.$1(a))if(A.bZ(a))s=!(a.fx==null&&a.fr===!1&&a.gaf())
return s},
$S:1}
A.jA.prototype={
$1(a){var s,r
t.O.a(a)
if(a.d){s=this.a
r=this.b
s=A.ay(a,s.c,s,null,r,!1)&&B.b.u(this.c,new A.jy(a,r))}else s=!1
return s},
$S:5}
A.jy.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return a.fx!=null?A.jt(s,a,this.b):A.c_(s,a)},
$S:1}
A.j6.prototype={
$1(a){t.p.a(a)
return A.ay(this.a,a.c,a,null,this.b,!1)},
$S:1}
A.js.prototype={
$1(a){var s
t.O.a(a)
if(this.a.h(0,A.o7(a))){s=this.b
s=!A.c_(a,s)&&A.ay(a,s.c,s,null,this.c,!1)}else s=!1
return s},
$S:5}
A.jn.prototype={
$2(a,b){var s,r
A.aO(a)
t.E.a(b)
s=A.mK(b)
r=b.b
return a+s*(r>0?r:1)},
$S:34}
A.j1.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.j2.prototype={
$1(a){return A.dH(this.a,A.h(a))},
$S:0}
A.j3.prototype={
$1(a){var s=A.z(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.jC.prototype={
$2(a,b){return A.aO(a)+t.O.a(b).gbH()},
$S:21}
A.jD.prototype={
$1(a){return A.el(this.a,t.p.a(a),null)},
$S:1}
A.iM.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.iN.prototype={
$1(a){return A.el(this.a,t.p.a(a),null)},
$S:1}
A.iJ.prototype={
$2(a,b){var s
A.aq(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.iK.prototype={
$2(a,b){var s=t.E
s.a(a)
return B.c.P(A.mK(s.a(b)),A.mK(a))},
$S:37}
A.iL.prototype={
$1(a){t.G.a(a)
return a.aS(a.c*this.a)},
$S:8}
A.hN.prototype={
$0(){var s,r=this,q=$.hG
$.hG=r.a
try{s=A.r4(r.e,r.f,r.c,r.d,r.b,r.r)
return s}finally{$.hG=q}},
$S:38}
A.hO.prototype={
$0(){return A.d([],t.n)},
$S:58}
A.hP.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.hQ.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.P(s.a(b).gT(),a.gT())},
$S:7}
A.hR.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.hS.prototype={
$2(a,b){var s,r=t.p
r.a(a)
r.a(b)
s=B.c.P(b.gT(),a.gT())
return s!==0?s:A.o6(a,b)},
$S:7}
A.hT.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.hU.prototype={
$1(a){t.G.a(a)
return a.aS(a.c*this.a.a)},
$S:8}
A.hV.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.d.P(s.a(b).d,a.d)},
$S:7}
A.hW.prototype={
$1(a){t.G.a(a)
return a.aS(a.c*this.a.a)},
$S:8}
A.iX.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.iY.prototype={
$1(a){return t.p.a(a).gT()},
$S:20}
A.iZ.prototype={
$1(a){return!this.a.h(0,A.h(a))},
$S:0}
A.j_.prototype={
$1(a){return t.O.a(a).d},
$S:5}
A.hK.prototype={
$1(a){return A.z(A.h(a))},
$S:2}
A.hL.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hM.prototype={
$1(a){return!B.V.h(0,A.h(a))},
$S:0}
A.hH.prototype={
$1(a){return A.z(A.h(a))},
$S:2}
A.hI.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hJ.prototype={
$1(a){A.h(a)
return(a==="\u0627\u0643\u0633"||a==="axe")&&!B.a.h(a,"\u0643\u0633\u0628")},
$S:0}
A.j4.prototype={
$1(a){return B.a.h(this.a,A.z(A.h(a)))},
$S:0}
A.j5.prototype={
$1(a){return B.a.h(this.a,A.z(A.h(a)))},
$S:0}
A.hC.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.hD.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hE.prototype={
$1(a){return A.dH(this.a,A.h(a))},
$S:0}
A.j7.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.j8.prototype={
$1(a){return A.dH(this.a,A.h(a))},
$S:0}
A.j9.prototype={
$1(a){var s=A.z(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.iO.prototype={
$1(a){return t.p.a(a).gaf()},
$S:1}
A.iP.prototype={
$0(){return this.a.a},
$S:18}
A.iQ.prototype={
$1(a){t.W.a(a)
return B.a.k(a.b)===B.b.gaB(this.a)&&A.mp(a.a,this.b.a,!1,null)},
$S:43}
A.iR.prototype={
$1(a){var s,r
A.h(a)
s=this.a
s=s==null?null:s.a
if(s==null)s=this.b.a
r=B.a.E(a,"name:")?B.a.J(a,5):null
if(r==null)r=this.c.j(0,a)
return A.qi(s,r==null?"":r)},
$S:0}
A.iU.prototype={
$1(a){var s=B.a.E(a,"name:")?B.a.J(a,5):null,r=s==null,q=r?this.a.j(0,a):s
if(q==null)q=""
return new A.F(q,0,1,!0,r?a:"",null,0,0,"","","")},
$S:44}
A.iV.prototype={
$1(a){return this.a.az(a,new A.iW(this.b,a,this.c))},
$S:45}
A.iW.prototype={
$0(){var s,r,q,p,o,n=this.a.j(0,this.b)
if(n==null)return B.q
s=n.e.length!==0?n.bA(""):n
r=A.J(t.N)
for(q=this.c,p=0;p<q.length;++p)if(A.c_(s,q[p])){if(!(p<q.length))return A.b(q,p)
o=q[p].a
r.n(0,o.length!==0?o:"rule_"+p)}return r},
$S:46}
A.iT.prototype={
$2(a,b){var s,r,q,p,o,n=a.al(!0)
for(s=this.a,r=J.C(s.a),q=this.b;r.l();){p=r.gp()
o=p.c
if(A.ay(n,o,p,q,s.a,!0)&&!A.ay(b,o,p,q,s.a,!0))return!0}return!1},
$S:47}
A.iS.prototype={
$1(a){return A.c_(this.a,t.p.a(a))},
$S:1}
A.jv.prototype={
$1(a){return B.a.k(t.p.a(a).a)===this.a},
$S:1}
A.jw.prototype={
$1(a){var s
t.p.a(a)
if(!A.c_(this.a,a)){s=this.b
s=s.length!==0&&B.b.u(a.Q,new A.ju(s))}else s=!0
return s},
$S:1}
A.ju.prototype={
$1(a){return A.uQ(this.a,A.h(a))},
$S:0}
A.iH.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.iI.prototype={
$1(a){return B.a.h(" "+this.a+" "," "+A.h(a)+" ")},
$S:0}
A.jo.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jq.prototype={
$1(a){return B.b.u(this.a,new A.jr(A.h(a)))},
$S:0}
A.jr.prototype={
$1(a){return B.a.h(" "+A.h(a)+" "," "+this.a+" ")},
$S:0}
A.jp.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.iA.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.i2.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(a.gL()||a.e==="by_spend")if(A.mJ(a)){s=a.fx!=null?r.d:null
s=A.ay(r.b,a.c,a,r.c,s,!1)}return s},
$S:1}
A.i3.prototype={
$1(a){return A.dH(this.a,A.h(a))},
$S:0}
A.i4.prototype={
$1(a){return A.z(A.h(a))===A.z(this.a.a)},
$S:0}
A.ib.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(!a.gaa())if(a.gL()||a.e==="by_spend")if(a.fx!=null)s=A.jt(r.b,a,r.c)
else s=a.gav()>0&&A.bZ(a)&&!A.mH(r.b,a)
return s},
$S:1}
A.ic.prototype={
$1(a){return A.z(A.h(a))===this.a},
$S:0}
A.id.prototype={
$1(a){return A.dH(this.a,A.h(a))},
$S:0}
A.ie.prototype={
$1(a){A.h(a)
return this.a.h(0,a)||B.a.h(this.b,a)},
$S:0}
A.ig.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(a,"\u0643\u0644\u0648\u0633")},
$S:0}
A.ih.prototype={
$1(a){A.h(a)
return B.a.h(A.z(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f")||B.a.h(A.z(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")||B.a.h(A.z(a),"nescafe gold")},
$S:0}
A.ii.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.p.h(0,a)},
$S:0}
A.ij.prototype={
$1(a){return!B.W.h(0,A.h(a))},
$S:0}
A.i5.prototype={
$1(a){return this.a.a.h(0,A.h(a))},
$S:0}
A.i6.prototype={
$1(a){return B.b.h(this.a,A.h(a))},
$S:0}
A.i7.prototype={
$1(a){var s=A.z(A.h(a))
return this.a.h(0,s)||B.a.h(this.b,s)},
$S:0}
A.i8.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.p.h(0,a)},
$S:0}
A.i9.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.p.h(0,a)},
$S:0}
A.ia.prototype={
$1(a){var s
A.h(a)
s=this.a
if(B.b.h(s,a)||B.a.h(this.b,a))return!0
return B.b.u(s,new A.i1(a,this.c))},
$S:0}
A.i1.prototype={
$1(a){return A.r1(A.h(a),this.a,this.b)},
$S:0}
A.iC.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.p.h(0,a)},
$S:0}
A.iD.prototype={
$1(a){return!B.W.h(0,A.h(a))},
$S:0}
A.il.prototype={
$1(a){return A.j(a.M(1))+" "+A.j(a.M(2))},
$S:3}
A.im.prototype={
$1(a){return A.j(a.M(1))+" "+A.j(a.M(2))},
$S:3}
A.io.prototype={
$1(a){return A.j(a.M(1))+"\u062f\u0631\u0647"+A.j(a.M(2))},
$S:3}
A.is.prototype={
$1(a){return A.j(a.M(1))+"\u0627\u0643\u0633 "+A.j(a.M(2))},
$S:3}
A.it.prototype={
$1(a){return A.j(a.M(1))+A.j(a.M(2))+" \u0627\u0643\u0633"+A.j(a.M(3))},
$S:3}
A.iu.prototype={
$1(a){return A.j(a.M(1))+"\u0627\u0643\u0633 "+A.j(a.M(2))},
$S:3}
A.iv.prototype={
$1(a){return A.j(a.M(1))+"\u0631\u0632 "+A.j(a.M(2))},
$S:3}
A.iw.prototype={
$1(a){return"\u0631\u0632"},
$S:3}
A.ix.prototype={
$1(a){return A.j(a.M(1))+"\u0633\u0628\u064a\u062f "+A.j(a.M(2))},
$S:3}
A.iy.prototype={
$1(a){return A.j(a.M(1))+" \u0643\u062c\u0645"},
$S:3}
A.iz.prototype={
$1(a){return A.j(a.M(1))+" \u062c\u0645"},
$S:3}
A.ip.prototype={
$1(a){return A.j(a.M(1))+" \u0645\u0644"},
$S:3}
A.iq.prototype={
$1(a){return A.j(a.M(1))+" \u0644\u062a\u0631"},
$S:3}
A.ir.prototype={
$1(a){return A.j(a.M(1))+" \u0627\u0633\u0628\u0631\u0627\u064a"},
$S:3}
A.hF.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.p.h(0,a)},
$S:0}
A.jx.prototype={
$2(a,b){A.aO(a)
t.G.a(b)
return a+b.d*b.c},
$S:30}
A.j0.prototype={
$1(a){return A.aq(a)>1},
$S:17}
A.iF.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.iG.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.N.prototype={}
A.d4.prototype={
dh(){this.b=!1
this.a.aF(0)},
dw(a,b,c){var s,r,q,p,o
t.L.a(b)
t.gP.a(c)
s=this.a.az(a,new A.hk())
for(r=J.a5(s),q=r.gv(s);q.l();){p=q.gp()
if(p.d5(b)){++this.c
r=A.p(p.b,t.E)
return r}}++this.d
o=c.$0()
q=A.p(b,t.p)
p=A.p(o,t.E)
r.n(s,new A.c9(q,p))
return o}}
A.hl.prototype={
$0(){var s=this.a.$0(),r=t.fO.a(this.b.gdg()),q=s.$ti,p=$.S,o=new A.ag(p,q)
if(p!==B.f)r=p.bc(r,t.z)
s.b_(new A.bt(o,8,r,null,q.i("bt<1,1>")))
return o},
$S(){return this.c.i("Q<0>()")}}
A.hk.prototype={
$0(){return A.d([],t.fs)},
$S:51}
A.c9.prototype={
d5(a){var s,r,q
t.L.a(a)
s=J.Z(a)
r=this.a
if(s.gq(a)!==r.length)return!1
for(q=0;q<r.length;++q)if(r[q]!==s.j(a,q))return!1
return!0}}
A.jI.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j
t.fn.a(a)
s=a.a+1
r=a.b
q=r.a
q=q.length!==0?q:"rule_"+s
if(r.gX()>0)p=" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.A(r.gX())+" \u062c.\u0645]"
else{o=r.ay
p=o>0?" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.A(o)+" \u062c.\u0645]":""}if(r.gL()){n=r.gT()>0?B.c.A(r.gT()):B.c.A(r.f)
o=r.w
m=o>0?" (\u0633\u0645\u0627\u062d\u064a\u0629 \u062e\u0635\u0645 "+B.c.A(o)+" \u062c.\u0645\u060c \u0623\u064a \u062a\u0642\u0628\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0635\u0627\u0641\u064a\u0629 "+n+" \u062c.\u0645 \u0623\u0648 \u0623\u0643\u062b\u0631)":""
if(r.gaa()&&r.y.length!==0)l="\u0634\u0631\u0627\u0621 \u0628\u0642\u064a\u0645\u0629 \u0625\u062c\u0645\u0627\u0644\u064a\u0629 ("+n+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u062a\u0634\u0645\u0644 \u0645\u0646\u062a\u062c\u0627\u062a ("+B.b.D(r.y," \u0648 ")+") \u0645\u0639\u0627\u064b \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+r.c+"]"
else{if(r.ge9()){o=r.r
o=o!=null&&o>r.f}else o=!1
k=""+n
j=r.c
if(o){o=r.r
o.toString
l="\u0625\u0646\u0641\u0627\u0642 \u0641\u064a \u0627\u0644\u0646\u0637\u0627\u0642 \u0645\u0646 ("+k+" \u062c.\u0645"+m+") \u062d\u062a\u0649 ("+B.c.A(o)+" \u062c.\u0645) \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}else l="\u0625\u0646\u0641\u0627\u0642 \u0628\u0642\u064a\u0645\u0629 ("+k+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}}else l="\u0634\u0631\u0627\u0621 ("+r.d+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 ["+r.c+"]"
return""+s+'. [\u0645\u0639\u0631\u0641 ID: "'+q+'"] "'+r.b+'" \u2794 \u0627\u0644\u0634\u0631\u0637: '+l+" \u2794 \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629: ["+r.ax+p+"] (\u0646\u0648\u0639: "+r.at+")"},
$S:52}
A.jJ.prototype={
$1(a){var s,r
t.p.a(a)
s=a.b
r=!0
if(!B.a.h(s,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627"))if(!B.a.h(s,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a"))if(!B.a.h(s,"\u0643\u0644\u064a\u0631"))if(!B.a.h(s,"\u0623\u0643\u0633"))if(!B.a.h(s,"\u0627\u0643\u0633"))if(!B.a.h(s,"\u0631\u0648\u0644"))if(!B.a.h(s,"\u0627\u0633\u0628\u0631\u0627\u064a")){s=a.c
s=B.a.h(s,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(s,"\u062a\u0631\u064a\u0632\u064a\u0645\u064a")||B.a.h(s,"\u0643\u0644\u064a\u0631")||B.a.h(s,"\u0623\u0643\u0633")||B.a.h(s,"\u0627\u0643\u0633")}else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
return s},
$S:1}
A.jK.prototype={
$1(a){var s,r,q,p,o,n,m="branchCode",l="receiptPattern",k="headerKeywords"
t.dj.a(a)
s=a.gbI()
r=a.G(m).length!==0?'\u0643\u0648\u062f: "'+a.G(m)+'", ':""
q=a.G("city").length!==0?'\u0627\u0644\u0645\u062f\u064a\u0646\u0629: "'+a.G("city")+'", ':""
p=a.G("address").length!==0?'\u0627\u0644\u0639\u0646\u0648\u0627\u0646: "'+a.G("address")+'", ':""
if(s!=null)o=s.G("storeId").length!==0||s.G(l).length!==0||A.bk(s.a.j(0,k)).length!==0
else o=!1
n=o?'Store ID: "'+s.G("storeId")+'", \u0646\u0633\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f: "'+s.G(l)+'", \u0646\u0633\u0642 \u0627\u0644\u0640 POS: "'+s.G("posNumberPattern")+'", \u0627\u0644\u0631\u0642\u0645 \u0627\u0644\u0636\u0631\u064a\u0628\u064a: "'+s.G("taxNumber")+'", \u0627\u0644\u0647\u0627\u062a\u0641: "'+s.G("hotline")+'", \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0631\u0623\u0633: '+B.b.D(A.bk(s.a.j(0,k)),"/"):""
return'  * \u0641\u0631\u0639 "'+a.G("branchName")+'" ('+a.G("retailChainName")+"): ["+r+q+p+n+"]"},
$S:53}
A.jL.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.jM.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.F.prototype={
gar(){return new A.bI(this.dA(),t.el)},
dA(){var s=this
return function(){var r=0,q=2,p=[],o,n,m,l,k
return function $async$gar(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:k=s.f
if(k==null)k=s.b
k=A.mz([k,s.b],t.i)
k=A.bv(k,k.r,k.$ti.c)
o=k.$ti.c
case 3:if(!k.l()){r=4
break}n=k.d
if(n==null)n=o.a(n)
if(n<=0){r=3
break}m=B.c.aP(n,2).split(".")
n=m.length
if(0>=n){A.b(m,0)
r=1
break}l=m[0]
if(1>=n){A.b(m,1)
r=1
break}r=5
return a.b=new A.b4(l,m[1]),1
case 5:r=3
break
case 4:case 1:return 0
case 2:return a.c=p.at(-1),3}}}},
gbQ(){var s,r,q,p,o,n,m,l=B.a.k(this.e),k=$.pn().H(l)
if(k==null){s=$.po()
return s.b.test(l)?this.cl(l):null}s=k.b
if(1>=s.length)return A.b(s,1)
r=s[1]
r.toString
for(q=this.gar(),p=q.$ti,q=new A.aZ(q.a(),p.i("aZ<1>")),p=p.c;q.l();){o=q.b
if(o==null)o=p.a(o)
n=o.a
m=o.b
if(2>=s.length)return A.b(s,2)
if(s[2]===m&&B.a.a8(r,n))return B.a.K(r,0,r.length-n.length)}return null},
cl(a){var s,r,q,p,o
for(s=this.gar(),r=s.$ti,s=new A.aZ(s.a(),r.i("aZ<1>")),r=r.c,q=a.length;s.l();){p=s.b
if(p==null)p=r.a(p)
o=p.a
if(p.b==="00"&&q>o.length&&B.a.a8(a,o))return B.a.K(a,0,q-o.length)}return null},
gcN(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=null,c=$.pm().H(B.a.k(A.bR(e.a)))
if(c==null)return d
s=c.b
r=s.length
if(1>=r)return A.b(s,1)
q=s[1]
q.toString
if(2>=r)return A.b(s,2)
p=s[2]
p.toString
if(3>=r)return A.b(s,3)
o=s[3]
n=A.dP(q)
m=n+2>17
if(o!=null){if(m){if(!e.gar().h(0,new A.b4(p,o)))l=o==="00"&&A.lK(p)>=e.b
else l=!0
return l?new A.bw(q,""):d}for(s=e.gar(),r=s.$ti,s=new A.aZ(s.a(),r.i("aZ<1>")),r=r.c,k=p.length;s.l();){j=s.b
if(j==null)j=r.a(j)
i=j.a
if(o===j.b&&k>i.length&&B.a.a8(p,i))return new A.bw(q,B.a.K(p,0,k-i.length))}return d}if(m)return e.gar().h(0,new A.b4(p,"00"))?new A.bw(q,""):d
s=p.length
if(s>=4){h=e.cl(p)
if(h!=null)return new A.bw(q,h)}g=17-n-1
if(g>=2&&s>g){f=B.a.J(p,g)
if(e.gar().u(0,new A.fL(f)))return new A.bw(q,B.a.K(p,0,g))}return d},
ga7(){var s=this.b,r=this.c,q=s*r
if(q>0)return q
r=r>0?r:1
if(!(s>0)){q=this.f
s=q==null?0:q}return s*r},
gbH(){var s,r,q,p,o=this,n=o.c
n=n>0?n:1
s=o.ga7()
r=o.r
if(r<=0)return s
q=o.f
if(q!=null){p=o.b
p=q>p&&Math.abs(p+r-q)<1.5}else p=!1
if(p)return s
p=o.b
if(r>=p&&r<s)return B.c.ae(s-r,0,1/0)
if(r<p)return B.c.ae((p-r)*n,0,1/0)
return s},
an(){var s,r,q,p=this,o=A.K(t.N,t.z)
o.m(0,"name",p.a)
s=p.b
o.m(0,"price",s)
r=p.c
o.m(0,"quantity",r)
o.m(0,"isTargetCompany",p.d)
o.m(0,"barcode",p.e)
q=p.f
if(q!=null)o.m(0,"originalPrice",q)
o.m(0,"discountAmount",p.r)
o.m(0,"discountPercent",p.w)
o.m(0,"totalPrice",s*r)
o.m(0,"isUnitNormalized",!0)
s=p.x
if(s.length!==0)o.m(0,"barcodeSource",s)
s=p.y
if(s.length!==0)o.m(0,"barcodeRead",s)
s=p.z
if(s.length!==0)o.m(0,"nameRead",s)
return o},
aH(a,b,c,d,e,f){var s=this,r=e==null?s.a:e,q=d==null?s.d:d,p=a==null?s.e:a,o=c==null?s.x:c,n=b==null?s.y:b,m=f==null?s.z:f
return new A.F(r,s.b,s.c,q,p,s.f,s.r,s.w,o,n,m)},
al(a){var s=null
return this.aH(s,s,s,a,s,s)},
dT(a,b){var s=null
return this.aH(s,s,s,a,b,s)},
bA(a){var s=null
return this.aH(s,s,s,s,a,s)},
e_(a,b,c,d,e){return this.aH(a,null,b,c,d,e)},
dX(a,b,c,d){return this.aH(a,b,c,d,null,null)},
dY(a,b,c,d){return this.aH(a,b,c,null,d,null)},
gaw(){return this.a},
gb5(){return this.e}}
A.fL.prototype={
$1(a){return B.a.E(t.fz.a(a).a,this.a)},
$S:54}
A.bl.prototype={
an(){var s,r=this,q=A.K(t.N,t.z)
q.m(0,"isValid",r.a)
q.m(0,"receiptNumber",r.b)
q.m(0,"targetCompanyTotal",r.c)
q.m(0,"receiptDate",r.d)
q.m(0,"receiptTime",r.e)
s=J.aa(r.f,new A.f4(),t.b)
s=A.p(s,s.$ti.i("u.E"))
q.m(0,"extractedProducts",s)
q.m(0,"storeChainDetected",r.r)
q.m(0,"branchDetected",r.w)
q.m(0,"isBranchMatched",r.x)
q.m(0,"message",r.y)
q.m(0,"unfulfilledConditions",r.z)
q.m(0,"durationMs",r.Q)
q.m(0,"durationSeconds",r.as)
q.m(0,"kpiRating",r.at)
q.m(0,"kpiColorHex",r.ax)
q.m(0,"chancesEarned",r.ay)
q.m(0,"matchedRuleId",r.ch)
q.m(0,"matchedRuleIds",r.CW)
q.m(0,"matchedRuleTitle",r.cx)
q.m(0,"matchedRewardValue",r.cy)
q.m(0,"matchedRewardAmount",r.db)
q.m(0,"matchedRewardType",r.dx)
q.m(0,"isHandwritten",r.dy)
q.m(0,"isThermalPosReceipt",r.fr)
q.m(0,"isTampered",r.fx)
q.m(0,"isScreenCapture",r.fy)
q.m(0,"fraudRiskScore",r.go)
q.m(0,"fraudReasons",r.id)
q.m(0,"storeId",r.k1)
q.m(0,"posNumber",r.k2)
q.m(0,"taxNumber",r.k3)
q.m(0,"commercialReg",r.k4)
q.m(0,"hotline",r.ok)
q.m(0,"branchAddress",r.p1)
q.m(0,"pipelineTierUsed",r.p2)
q.m(0,"aiDurationMs",r.p3)
q.m(0,"dartDurationMs",r.p4)
s=r.R8
if(s.length!==0)q.m(0,"readingRepair",s)
return q},
N(a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4=this
t.b6.a(b1)
s=t.bk
s.a(c5)
s.a(b8)
s=b0==null
r=s?a4.as:b0
q=b3==null?a4.a:b3
p=c4==null?a4.c:c4
o=c2==null?a4.d:c2
n=b1==null?a4.f:b1
m=c3==null?a4.r:c3
l=a6==null?a4.w:a6
k=b2==null?a4.x:b2
j=c0==null?a4.y:c0
i=c5==null?a4.z:c5
h=a9==null?a4.Q:a9
g=!s?A.np(r):a4.at
s=!s?A.no(r):a4.ax
f=a7==null?a4.ay:a7
e=b7==null?a4.ch:b7
d=b8==null?a4.CW:b8
c=b9==null?a4.cx:b9
b=b6==null?a4.cy:b6
a=b4==null?a4.db:b4
a0=b5==null?a4.dx:b5
a1=c1==null?a4.p2:c1
a2=a5==null?a4.p3:a5
a3=a8==null?a4.p4:a8
return A.nn(a2,a4.p1,l,f,a4.k4,a3,h,r,n,a4.id,a4.go,a4.ok,k,a4.dy,a4.fy,a4.fx,a4.fr,q,s,g,a,a0,b,e,d,c,j,a1,a4.k2,a4.R8,o,a4.b,a4.e,m,a4.k1,p,a4.k3,i)},
cz(a){var s=null
return this.N(s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
cB(a,b,c,d){var s=null
return this.N(s,s,a,s,s,s,s,s,b,s,s,s,s,s,s,c,s,s,s,s,d)},
aG(a){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
e2(a,b,c,d,e,f){var s=null
return this.N(s,s,s,s,s,s,s,s,s,a,s,b,c,d,e,s,s,s,s,f,s)},
e1(a,b,c,d,e){var s=null
return this.N(s,s,a,s,s,s,b,s,c,s,s,s,s,s,s,s,s,s,s,d,e)},
dR(a,b){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,b,s)},
bB(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s)},
dN(a){var s=null
return this.N(s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dQ(a,b){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,b,s,s,s,s,s)},
e0(a,b,c,d,e){var s=null
return this.N(s,a,s,s,s,s,s,b,c,s,s,s,s,s,s,d,s,s,e,s,s)},
dV(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,c,s,s)},
cA(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,c)},
dP(a,b){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dS(a,b){var s=null
return this.N(s,s,s,s,s,s,s,a,b,s,s,s,s,s,s,s,s,s,s,s,s)},
dM(a){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dW(a,b,c){var s=null
return this.N(s,s,s,s,s,s,s,s,a,s,s,s,s,s,s,b,s,s,s,s,c)},
e4(a,b,c,d,e,f,g,h){var s=null
return this.N(s,s,s,s,s,s,s,s,a,b,c,d,e,s,f,g,s,s,s,s,h)},
e3(a,b,c,d,e,f,g,h){var s=null
return this.N(a,s,s,b,c,d,s,e,f,s,s,s,s,s,s,g,h,s,s,s,s)},
cC(a,b,c,d,e,f,g){var s=null
return this.N(a,s,s,b,c,d,s,s,e,s,s,s,s,s,s,f,g,s,s,s,s)},
dO(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s)},
dZ(a,b,c,d,e){var s=null
return this.N(a,s,s,b,c,d,s,s,s,s,s,s,s,s,s,s,e,s,s,s,s)},
dU(a,b){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s,s,b)}}
A.eX.prototype={
$1(a){return A.fK(A.U(t.f.a(a),t.N,t.z),this.b,this.a)},
$S:55}
A.eY.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.eZ.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.f_.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.f0.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.f1.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u064a\u062f\u0648\u064a\u0627\u064b")||B.a.h(a,"\u062e\u0637 \u0627\u0644\u064a\u062f")},
$S:0}
A.f2.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.f3.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.f4.prototype={
$1(a){return t.O.a(a).an()},
$S:56}
A.ci.prototype={}
A.jS.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a")||B.a.h(a,"\u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629")||B.a.h(a,"\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629")},
$S:0}
A.jT.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.jU.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.k4.prototype={
$1(a){var s,r
t.O.a(a)
s=a.a.toLowerCase()
if(B.a.h(s,"\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643")||B.a.h(s,"\u0645\u0627\u0644\u062a\u0649 \u0628\u0627\u0643"))r=B.a.h(s,"\u0634\u0648\u0643\u0648\u0644")||B.a.h(s,"\u0634\u0643\u0648\u0644")||B.a.h(s,"choc")
else r=!1
if(r&&a.d&&!this.a.h(0,B.a.k(a.e)))if(!B.b.u(B.aj,new A.jQ(s)))return a.al(!1)
return a},
$S:9}
A.jQ.prototype={
$1(a){return B.a.h(this.a,A.h(a))},
$S:0}
A.kb.prototype={
$1(a){var s
t.O.a(a)
s=a.a.toLowerCase()
if((B.a.h(s,"\u0643\u0644\u0648\u0631\u0643\u0633")||B.a.h(s,"clorox"))&&a.d)return a.al(!1)
return a},
$S:9}
A.kc.prototype={
$1(a){var s,r,q,p,o,n,m,l
t.O.a(a)
s=a.a.toLowerCase()
r=A.f(u.i,!1,!1)
q=r.b.test(s)
p=B.a.h(s,"\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648")||B.a.h(s,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648")||B.a.h(s,"\u0627\u0648\u063a\u0644\u0648")||B.a.h(s,"seyidoglu")
o=B.a.h(s,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(s,"shoman")||B.a.h(s,"shouman")||q||p
n=B.a.h(s,"\u0647\u0627\u064a\u0646\u0632")||B.a.h(s,"heinz")||B.a.h(s,"\u0642\u0648\u062f\u064a")||B.a.h(s,"goody")||B.a.h(s,"\u0647\u0627\u0631\u0641\u0633\u062a")||B.a.h(s,"harvest")||B.a.h(s,"\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632")||B.a.h(s,"\u0643\u0646\u0648\u0631")||B.a.h(s,"\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627")||B.a.h(s,"\u0623\u0645\u0631\u064a\u0643\u0627\u0646\u0627")
m=!0
if(!B.a.h(s,"\u0634\u0648\u0634\u0629"))if(!B.a.h(s,"\u0634\u0648\u0634\u0647")){if(!B.a.h(s,"\u0641\u0634\u0627\u0631"))if(!B.a.h(s,"\u062d\u0628\u0648\u0628"))if(!B.a.h(s,"\u0639\u0637\u0627\u0631\u0629"))if(!B.a.h(s,"\u0639\u0637\u0627\u0631\u0647"))if(!B.a.h(s,"\u0628\u0647\u0627\u0631\u0627\u062a"))if(!B.a.h(s,"\u0628\u0630\u0648\u0631"))if(!B.a.h(s,"\u0641\u0644\u0641\u0644 \u0635"))if(!B.a.h(s,"\u0628\u0627\u0648\u062f\u0631"))if(!B.a.h(s,"\u0643\u0645\u0648\u0646"))if(!B.a.h(s,"\u0641\u0627\u0646\u064a\u0644\u064a\u0627"))if(!B.a.h(s,"\u062f\u0631\u064a\u0645"))if(!B.a.h(s,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629"))if(!B.a.h(s,"\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0647"))if(!B.a.h(s,"\u0643\u0627\u0643\u0627\u0648"))r=B.a.h(s,"\u0630\u0631\u0629")&&!B.a.h(s,"\u0635\u0644\u0635\u0629")&&!B.a.h(s,"\u0643\u0627\u062a\u0634\u0628")&&!B.a.h(s,"\u0635\u0648\u0635")&&!B.a.h(s,"\u0645\u0631\u0628\u0649")&&!B.a.h(s,"\u0645\u0639\u062c\u0648\u0646")&&!B.a.h(s,"\u062e\u0644")&&!B.a.h(s,"\u0645\u0627\u064a\u0648\u0646\u064a\u0632")&&!B.a.h(s,"\u0637\u062d\u064a\u0646\u0629")&&!B.a.h(s,"\u062d\u0644\u0627\u0648\u0629")
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
else r=m
m=r}l=B.a.h(s,"\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(s,"\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629")||B.a.h(s,"\u0627\u0644\u0633\u0627\u0639\u0629")||B.a.h(s,"\u0627\u0644\u0633\u0627\u0639\u0647")||B.a.h(s,"\u0631\u064a\u062d\u0627\u0646\u0629")||B.a.h(s,"\u0631\u064a\u062d\u0627\u0646\u0647")||B.a.h(s,"\u0627\u0631\u0632")||B.a.h(s,"\u0623\u0631\u0632")
if(n||m||l)return a.al(!1)
if(o)return a.al(!0)
return a},
$S:9}
A.kd.prototype={
$1(a){return t.O.a(a).d},
$S:5}
A.ke.prototype={
$0(){var s,r,q,p,o=this.a.c
if(o==null){o=A.d([],t.s)
for(s=this.b,r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=s[q]
if(B.a.k(p.b).length!==0)o.push(p.a)}o=A.nE(o)}return o},
$S:117}
A.kf.prototype={
$1(a){return t.E.a(a).a.gL()},
$S:59}
A.kg.prototype={
$2(a,b){var s
A.aq(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.kh.prototype={
$2(a,b){var s
A.aq(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.jV.prototype={
$1(a){return t.O.a(a).d},
$S:5}
A.jW.prototype={
$2(a,b){return A.aq(a)+A.cr(t.O.a(b))},
$S:60}
A.jX.prototype={
$1(a){var s,r,q,p,o
t.O.a(a)
s=B.a.k(a.e)
if(s.length!==0){r=A.o5(s,this.a.a)
if(r==null)return a
return a.dT(!0,A.rb(a.a,r))}if(!a.d){q=this.c
p=q.b
if(p===q){o=q.c.$0()
if(q.b!==q)A.bd(new A.cU("Local '' has been assigned during initialization."))
q.b=o
q=o}else q=p
q=A.fo(a.a,this.b,!1,!1,q).length!==0}else q=!1
if(q)return a.al(!0)
return a},
$S:9}
A.jY.prototype={
$1(a){return t.O.a(a).d},
$S:5}
A.jZ.prototype={
$2(a,b){A.aO(a)
t.O.a(b)
return a+b.b*b.c},
$S:21}
A.jR.prototype={
$0(){var s,r,q=this,p=q.b
if(p.length===0)p=null
else{s=q.c
r=A.oh(A.og(A.ok(q.a.b.b),p),s)
p=r==null?A.oh(A.og(A.ol(q.d),p),s):r}return p},
$S:61}
A.k_.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.k0.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.k1.prototype={
$1(a){return B.a.k(A.h(a)).toLowerCase()},
$S:2}
A.k2.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.k3.prototype={
$1(a){var s,r
A.h(a)
s=this.a
r=!0
if(!B.a.h(s,a))if(!B.a.h(a,s))if(!(B.a.h(s,"\u062c\u0645\u0644\u0629")&&B.a.h(a,"\u062c\u0645\u0644\u0629")))if(!(B.a.h(s,"\u0641\u062a\u062d")&&B.a.h(a,"\u0641\u062a\u062d")))if(!(B.a.h(s,"\u0643\u0627\u0631\u0641\u0648\u0631")&&B.a.h(a,"\u0643\u0627\u0631\u0641\u0648\u0631")))if(!(B.a.h(s,"\u0633\u0628\u064a\u0646\u0633")&&B.a.h(a,"\u0633\u0628\u064a\u0646\u0633")))if(!(B.a.h(s,"\u062e\u064a\u0631")&&B.a.h(a,"\u062e\u064a\u0631")))s=B.a.h(s,"\u0628\u064a\u062a")&&B.a.h(a,"\u0628\u064a\u062a")
else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
else s=r
return s},
$S:0}
A.k5.prototype={
$1(a){var s,r=A.h(a).toLowerCase(),q=!0
if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629"))if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0647 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647")){if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636"))if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647 \u0628\u0627\u0644\u0639\u0631\u0636"))s=B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")&&!B.a.h(r,"\u0623\u0642\u0644 \u0645\u0646")||B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f")
else s=q
else s=q
q=s}return!q},
$S:0}
A.k6.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.k7.prototype={
$1(a){return t.p.a(a).gT()},
$S:20}
A.k8.prototype={
$2(a,b){var s
A.aO(a)
A.aO(b)
if(b>0)s=a<=0||b<a
else s=!1
return s?b:a},
$S:13}
A.k9.prototype={
$1(a){return t.E.a(a).e},
$S:62}
A.ka.prototype={
$2(a,b){return A.aO(a)+t.E.a(b).d},
$S:34}
A.kj.prototype={
$1(a){return a===B.c.aM(a)?B.d.t(B.c.A(a)):B.c.aP(a,2)},
$S:63}
A.ki.prototype={
$1(a){var s
A.h(a)
if(!(B.a.h(a,"\u0634\u0631\u0637 \u0639\u0631\u0636")||B.a.h(a,"\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0633\u062a\u0648\u0641\u0649")||B.a.h(a,"\u0642\u0637\u0639\u0629 \u0641\u0642\u0637")||B.a.h(a,"\u0642\u0637\u0639\u062a\u064a\u0646")||B.a.h(a,"\u0634\u0631\u0627\u0621 2")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")))s=!(this.a&&A.ry(a))
else s=!1
return s},
$S:0}
A.jO.prototype={
$2(a,b){A.aO(a)
t.O.a(b)
return a+b.b*b.c},
$S:21}
A.jP.prototype={
$1(a){t.O.a(a)
return a.b>0&&a.c>0},
$S:5}
A.d9.prototype={}
A.kk.prototype={
ai(){return this.ej()},
ej(){var s=0,r=A.au(t.aj),q,p=2,o=[],n=this,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0
var $async$ai=A.av(function(b1,b2){if(b1===1){o.push(b2)
s=p}for(;;)switch(s){case 0:a8={}
a9=new A.bE()
$.cd()
a9.aC()
d=n.a
s=3
return A.Y(d.$0(),$async$ai)
case 3:m=b2
if(a9.b==null)a9.b=$.cq.$0()
a8.a=!1
l=new A.kr(a8,n)
s=4
return A.Y(l.$1(m.f),$async$ai)
case 4:k=b2
c=J.bB(k)&&a8.a?B.b6:B.P
s=J.a9(k)&&A.fJ(0,a9.gcE(),0).a>=25e6?5:7
break
case 5:d=A.d([],t.Y)
for(b=J.nm(k,5),a=b.$ti,b=new A.a7(b,b.gq(0),a.i("a7<u.E>")),a0=t.N,a1=t.z,a=a.i("u.E");b.l();){a2=b.d
if(a2==null)a2=a.a(a2)
d.push(A.a2(["name",a2.a,"price",a2.b,"ref",A.lK(B.c.aP(a2.c,2)),"by",a2.d],a0,a1))}c=A.a2(["flags",d,"reread",!1,"used","skipped_slow","first_scan_ms",a9.gaI()],a0,a1)
s=6
break
case 7:s=J.a9(k)?8:9
break
case 8:a3=new A.bE()
a3.aC()
j="original"
i=B.t
h=""
p=11
s=14
return A.Y(d.$1$extraPrompt(A.qJ(k)),$async$ai)
case 14:g=b2
s=15
return A.Y(l.$1(g.f),$async$ai)
case 15:i=b2
if(A.qI(i,k,g)){j="reread"
m=g.cz(m.Q+g.Q)}p=2
s=13
break
case 11:p=10
b0=o.pop()
f=A.b0(b0)
e=J.q(f)
h=J.W(e)>150?J.mh(e,0,150):e
s=13
break
case 10:s=2
break
case 13:d=t.N
b=t.z
a=A.K(d,b)
a0=A.d([],t.Y)
for(a1=J.nm(k,5),a2=a1.$ti,a1=new A.a7(a1,a1.gq(0),a2.i("a7<u.E>")),a2=a2.i("u.E");a1.l();){a5=a1.d
if(a5==null)a5=a2.a(a5)
a0.push(A.a2(["name",a5.a,"price",a5.b,"ref",A.lK(B.c.aP(a5.c,2)),"by",a5.d],d,b))}a.m(0,"flags",a0)
a.m(0,"reread",!0)
a.m(0,"used",j)
a.m(0,"flags_after",J.W(i))
a.m(0,"ms",a3.gaI())
if(J.W(h)!==0)a.m(0,"error",h)
c=a
case 9:case 6:d=n.c
s=16
return A.Y(d.$1(m.f),$async$ai)
case 16:b=m
a=n.d
a0=a.$0()
a1=n.e
a2=!1
if(A.ob(m,a1)!==!1)if(A.oc(m,a1)!==!1)a1=m.a||A.v5(m.z)
else a1=a2
else a1=a2
a2=n.f.$0()
a6=A.rN(J.a9(k),a0,a2,A.fJ(0,a9.gcE(),0),a1,b)
if(a6==null){q=new A.d9(m,c,B.P)
s=1
break}s=17
return A.Y(A.cs(a,m,new A.kp(l),d,new A.kq(n),a6),$async$ai)
case 17:a7=b2
q=new A.d9(a7.a,c,a7.b)
s=1
break
case 1:return A.as(q,r)
case 2:return A.ar(o.at(-1),r)}})
return A.at($async$ai,r)}}
A.kr.prototype={
cZ(a){var s=0,r=A.au(t.ev),q,p=this,o,n
var $async$$1=A.av(function(b,c){if(b===1)return A.ar(c,r)
for(;;)switch(s){case 0:s=3
return A.Y(p.b.b.$1(a),$async$$1)
case 3:o=c
n=o==null
if(n)p.a.a=!0
q=n?B.t:o
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$1,r)},
$1(a){return this.cZ(t.a.a(a))},
$S:64}
A.kq.prototype={
$0(){return this.a.a.$2$extraPrompt$second("\u0642\u0631\u0627\u064a\u0629 \u062a\u0627\u0646\u064a\u0629 \u0645\u0633\u062a\u0642\u0644\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629: \u0627\u0642\u0631\u0627 \u062c\u062f\u0648\u0644 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0645\u0646 \u0623\u0648\u0644 \u0633\u0637\u0631 \u0644\u0622\u062e\u0631 \u0633\u0637\u0631.",!0)},
$S:16}
A.kp.prototype={
$1(a){return this.cY(t.a.a(a))},
cY(a){var s=0,r=A.au(t.y),q,p=this,o
var $async$$1=A.av(function(b,c){if(b===1)return A.ar(c,r)
for(;;)switch(s){case 0:o=J
s=3
return A.Y(p.a.$1(a),$async$$1)
case 3:q=o.a9(c)
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$1,r)},
$S:66}
A.ko.prototype={
$1(a){var s=A.f("[\\s\u0640]",!0,!1)
s=A.n(a,s,"")
s=A.n(s,"\u0623","\u0627")
s=A.n(s,"\u0625","\u0627")
s=A.n(s,"\u0629","\u0647")
return A.n(s,"\u0649","\u064a")},
$S:2}
A.kl.prototype={
$1(a){return this.a.$1(A.h(a))},
$S:2}
A.km.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.kn.prototype={
$1(a){var s
A.h(a)
s=this.a
return B.a.h(s,a)||B.a.h(a,s)},
$S:0}
A.ep.prototype={
c2(){return"ReceiptIssueAction."+this.b}}
A.aG.prototype={}
A.lY.prototype={
$1(a){return t.O.a(a).d},
$S:5}
A.ks.prototype={
ef(a,b){var s=A.d([],t.s)
if(!this.b)s.push(a)
s.push(b)
return new A.v(s,t.Q.a(new A.kz()),t.U).D(0,"\n\n")}}
A.kt.prototype={
$1(a){var s,r,q,p
t.cs.a(a)
for(s=a.length,r=this.a,q=0;q<a.length;a.length===s||(0,A.r)(a),++q){p=B.a.k(a[q])
if(p.length!==0)r.n(0,p)}},
$S:67}
A.ku.prototype={
$1(a){var s=t.h2.a(a).b.j(0,"isAllBranches")
return A.cD(s==null?!0:s)},
$S:15}
A.kv.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.kw.prototype={
$1(a){return t.p.a(a).gT()},
$S:20}
A.kx.prototype={
$2(a,b){var s
A.aO(a)
A.aO(b)
if(b>0)s=a<=0||b<a
else s=!1
return s?b:a},
$S:13}
A.kz.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.ky.prototype={
$0(){var s=this.a,r=this.b.gbx()
return s<r.length?r[s]:""},
$S:18}
A.ba.prototype={
gcR(){var s=this.b.j(0,"targetCompany")
return A.h(s==null?"":s)},
gaL(){var s=A.E(this.b.j(0,"minimumSpend"))
if(s==null)s=null
return s==null?0:s},
gbK(){var s=this.b.j(0,"retailChainName")
return A.j(s==null?"":s)},
gdJ(){var s,r=this,q=r.d
if(q===$){s=A.oe(r.b.j(0,"branchIds"))
r.d!==$&&A.mc()
r.d=s
q=s}return q},
gbx(){var s,r=this,q=r.e
if(q===$){s=A.oe(r.b.j(0,"branchNames"))
r.e!==$&&A.mc()
r.e=s
q=s}return q},
gcM(){var s=this.b.j(0,"multiplierBasis")
return A.j(s==null?"both":s)},
gbF(){var s=A.E(this.b.j(0,"maxChancesPerReceipt"))
s=s==null?null:B.c.A(s)
return s==null?0:s},
gbR(){var s=this.b,r=s.j(0,"spendLadderMode")
return A.dJ(r==null?s.j(0,"spend_ladder_mode"):r)},
gcq(){var s=this.b
return J.I(s.j(0,"allowComplementaryReceipts"),!0)||J.I(s.j(0,"allow_complementary_receipts"),!0)},
$ikA:1}
A.kE.prototype={
$1(a){return A.rK(this.a,t.h2.a(a))},
$S:15}
A.kB.prototype={
$1(a){return t.p.a(a).gL()},
$S:1}
A.kC.prototype={
$1(a){var s
t.O.a(a)
s=a.f
if(s==null)s=0
return s>a.b+0.01},
$S:5}
A.kD.prototype={
$1(a){return A.rL(this.a,t.O.a(a))},
$S:5}
A.ch.prototype={}
A.f8.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.f9.prototype={
$1(a){return J.bB(t.L.a(a))},
$S:69}
A.fa.prototype={
$0(){var s=this.a.as,r=this.b
if(!(r<s.length))return A.b(s,r)
return new A.aJ(B.a.k(s[r]),this.c)},
$S:70}
A.aJ.prototype={
gaw(){return this.a},
gb5(){return this.b}}
A.bS.prototype={}
A.fn.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fB.prototype={
$1(a){var s=t.v.a(a).b
if(0>=s.length)return A.b(s,0)
s=s[0]
s.toString
return B.a.E(s,this.a)},
$S:71}
A.fh.prototype={
$1(a){var s
A.h(a)
if(a!==this.a){s=this.b
s=A.fC(s,a)||A.fH(s,a)}else s=!1
return s},
$S:0}
A.fk.prototype={
$1(a){var s
A.h(a)
s=$.a6()
return!s.b.test(a)},
$S:0}
A.fl.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.b(s,r)
return a===s[r]},
$S:0}
A.fm.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a6()
r=!s.b.test(a)&&B.a.E(a,r)}else r=!1
return r},
$S:0}
A.fi.prototype={
$1(a){var s
A.h(a)
s=$.a6()
return!s.b.test(a)},
$S:0}
A.fA.prototype={
$2(a,b){var s,r,q
t.u.a(a)
for(s=0;s<a.length;++s){r=!1
if(s!==b){q=a[s]
if(q.length>=3){r=$.a6()
r=!r.b.test(q)}}if(r)return!0}return!1},
$S:72}
A.fw.prototype={
$1(a){var s
A.h(a)
s=$.a6()
return!s.b.test(a)},
$S:0}
A.fx.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.b(s,r)
return a===s[r]},
$S:0}
A.fz.prototype={
$1(a){var s
if(a.length>=5){s=$.a6()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.fy.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a6()
r=!s.b.test(a)&&B.a.E(a,r)}else r=!1
return r},
$S:0}
A.fj.prototype={
$1(a){var s
if(this.a)s=a==="\u0642\u0637\u0639\u0647"||a==="\u0642\u0637\u0639"
else s=a==="\u0642"
return s},
$S:0}
A.fD.prototype={
$1(a){return B.a.a8(A.h(a),"#")},
$S:0}
A.fE.prototype={
$1(a){var s
A.h(a)
if(a.length>=3){s=$.a6()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.fF.prototype={
$1(a){return a===this.a},
$S:0}
A.fv.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j
t.Q.a(a)
s=A.J(t.N)
for(r=this.a,q=r.length,p=!this.b,o=0;o<r.length;r.length===q||(0,A.r)(r),++o){n=r[o]
m=B.a.k(n.b)
l=n.a
k=B.a.k(l)
if(k.length===0)continue
j=m.length===0
if(j&&p)continue
if(a.$1(l))s.n(0,!j?m:"name:"+k)}r=A.p(s,s.$ti.c)
B.b.ap(r)
return r},
$S:73}
A.fp.prototype={
$1(a){return A.mp(this.a,a,!1,this.b)},
$S:0}
A.fq.prototype={
$1(a){return A.mp(this.a,a,!0,this.b)},
$S:0}
A.fr.prototype={
$1(a){return A.qd(this.a,a)},
$S:0}
A.fs.prototype={
$1(a){return A.qc(this.a,a)},
$S:0}
A.ft.prototype={
$1(a){return A.qj(this.a,a)},
$S:0}
A.fu.prototype={
$1(a){return A.qh(this.a,a)},
$S:0}
A.fI.prototype={}
A.lr.prototype={
$1(a){A.aq(a)
return!$.cJ().h(0,a)},
$S:17}
A.md.prototype={
$1(a){var s=a.b
if(1>=s.length)return A.b(s,1)
s=s[1]
s.toString
return s},
$S:3}
A.lF.prototype={
$1(a){var s,r,q
for(s=this.a,r=s.length,q=0;q<r;++q)if(s[q]!==q<a)return!1
return!0},
$S:17}
A.lG.prototype={
$5(c7,c8,c9,d0,d1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6=this
if(!(c8>2.25)){s=c6.a.a
s=s!=null&&c8>=s}else s=!0
if(s)return
s=c6.b
r=s.length
if(c7===r){if(c9>=c6.c&&d0>=2)c6.a.a=c8
return}if(!(c7<r))return A.b(s,c7)
q=s[c7]
p=c7===r-1
o=c6.d
n=new A.lH(o,c6,c7,c8,c9,d0,d1)
m=c7===0
if(m&&r>3){l=A.oL(s)
k=A.oL(c6.e)
if(l!=null&&k!=null&&l.length===k.length){j=A.dF(l,k,!1)
if(j<=1){r=j===0
n.$6$isOwn$lineWords$nameWords$sameButVowels(0,r?0:j+0.25,!0,3,3,r)}}}if(A.dC(q)){for(s=c6.e,r=o.length,m=q+"#",i=c6.f.b,h=c7>=2,g=q.length,f=g>=2,e=c6.r>=16,++g,d=0;d<s.length;++d){if(!(d<r))return A.b(o,d)
if(o[d])continue
c=s[d]
if(c===q||c===m)n.$3$sameButVowels(d,0,!0)
else if(p&&i&&h&&f&&e&&c.length===g&&!B.a.a8(c,"#")&&B.a.E(c,q))n.$2(d,0.5)}return}if(!p){r=c7+1
if(!(r<s.length))return A.b(s,r)
r=A.dC(s[r])}else r=!0
if(r)b=null
else{r=c7+1
if(!(r<s.length))return A.b(s,r)
b=s[r]}for(r=c6.e,i=b!=null,h=c7>0,g=q.length,f=g>4,e=o.length,c=c6.w,a=c6.x,a0=c9>=1,a1=d0>=2,a2=c6.r,a3=a2>=16,a4=c6.y,a5=g===3,a6=g===1,a7=c9>=2,a2=a2>=17,a8=g>=6,a9=c7+2,d=0;d<r.length;++d){if(!(d<e))return A.b(o,d)
if(o[d]||A.dC(r[d]))continue
b0=!1
if(m)if(d!==0)b0=!(c&&d===1)
if(b0)continue
if(!(d<r.length))return A.b(r,d)
b1=r[d]
b0=b1.length
b2=b0>=3&&!a.h(0,b1)
b3=q===b1
if(b3)n.$4$isOwn$sameButVowels(d,0,b2,!0)
else{l=f&&B.a.E(q,"\u0627\u0644")?B.a.J(q,2):q
k=b0>4&&B.a.E(b1,"\u0627\u0644")?B.a.J(b1,2):b1
b4=A.dF(l,k,!1)
b5=l.length
b6=k.length
b7=b5<b6
b8=b7?b5:b6
if(b8<=3)b8=0
else if(b8===4)b8=0.5
else if(b8<=7)b8=1
else b8=b8<=9?1.5:2
if(b4<=b8)n.$4$isOwn$sameButVowels(d,b4,b2,l===k||A.oH(l)===A.oH(k))
if(p&&a0&&a1&&a3&&b0>3&&a4.$1(d)){if(0>=g)return A.b(q,0)
b9=q.charCodeAt(0)
if(a6&&d1&&!B.bN.h(0,b1)&&B.a.E(b1,q)&&!$.cJ().h(0,b9))n.$2(d,0.5)
if(a5){if(0>=b0)return A.b(b1,0)
b8=b9!==b1.charCodeAt(0)&&!$.cJ().h(0,b9)&&B.a.K(b1,1,3)===B.a.J(q,1)}else b8=!1
if(b8)n.$2(d,1)}b8=!1
if(p)if(a7)b6=(b5===2||b5===3)&&a2&&b6>b5&&B.a.E(k,B.a.K(l,0,b5-1))&&!B.a.E(k,l)
else b6=b8
else b6=b8
if(b6)n.$2(d,1)
if(h&&b7)if(b5>=3){c0=A.dF(l,k,!0)
if(b5>=6)b6=1
else b6=b5===5?0.5:0
if(c0<=b6){b5=b2&&b5>=4
n.$3$isOwn(d,c0+0.1,b5)}}else if(p&&b5===2&&a2&&B.a.E(k,l))n.$2(d,0.5)}b5=d+1
if(b5<r.length){if(!(b5<e))return A.b(o,b5)
b6=!o[b5]&&!A.dC(r[b5])}else b6=!1
if(b6){if(!(b5<r.length))return A.b(r,b5)
c1=b1+r[b5]
if(a8){c2=A.dF(q,c1,!1)
if(c2<=1)n.$4$isOwn$nameWords(d,c2+0.25,!0,2)}if(i&&c1.length>=6&&g+b.length>=6){c3=A.dF(q+b,c1,!1)
if(c3>0&&c3<=1)n.$5$isOwn$lineWords$nameWords(d,c3+0.25,!0,2,2)}}if(i&&!b3&&b0>=5&&g+b.length>=5){c4=q+b
c5=A.dF(c4,b1,!1)
if(c5<=(c4.length>=8?1:0.5))n.$4$isOwn$lineWords(d,c5+0.25,b2,2)
else if(a9===s.length&&B.a.E(b1,c4))n.$3$lineWords(d,0.5,2)}}},
$S:74}
A.lH.prototype={
$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,f){var s,r,q=this,p=q.a,o=a+e
B.b.cH(p,a,o,!0)
s=c?1:0
r=q.r&&f
q.b.$5(q.c+d,q.d+b,q.e+s,q.f+e,r)
B.b.cH(p,a,o,!1)},
$2(a,b){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,!1)},
$3$sameButVowels(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,c)},
$4$isOwn$sameButVowels(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,d)},
$3$isOwn(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,!1)},
$4$isOwn$nameWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,d,!1)},
$5$isOwn$lineWords$nameWords(a,b,c,d,e){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,!1)},
$4$isOwn$lineWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,1,!1)},
$3$lineWords(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,c,1,!1)},
$S:75}
A.jF.prototype={
gbP(){var s=this
return!s.c&&s.a.length<=120||s.b.length<=300?s.b.length:40},
em(a){var s,r,q,p,o
t.cs.a(a)
s=this.b
r=A.cV(s,A.x(s).c)
s=A.d([],t.s)
for(q=a.length,p=0;p<a.length;a.length===q||(0,A.r)(a),++p){o=a[p]
if(r.h(0,o))s.push(o)}return s},
dK(a){var s=this,r=s.b,q=r.length
if(q===0)return'\u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629\u060c \u0648\u0642\u0645 \u0628\u062a\u0635\u0641\u064a\u062a\u0647\u0627 \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+a+'" \u0641\u0642\u0637 \u0648\u062c\u0645\u0639 \u0623\u0633\u0639\u0627\u0631\u0647\u0627.'
if(!s.c&&s.a.length<=120)return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0641\u064a \u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636 \u0647\u064a: ["+B.b.D(r,"\u060c ")+']. \u064a\u062c\u0628 \u0623\u0646 \u062a\u062d\u062a\u0648\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0648\u0627\u062d\u062f \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u062d\u062f\u062f\u0629\u060c \u0648\u064a\u062a\u0645 \u0627\u062d\u062a\u0633\u0627\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0623\u0633\u0639\u0627\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636.'
return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 "+q+' \u0635\u0646\u0641\u0627\u064b \u0645\u0639\u062a\u0645\u062f\u0627\u064b \u0644\u0634\u0631\u0643\u0629 "'+a+'" (\u0645\u062b\u0644: '+A.ev(r,0,A.by(s.gbP(),"count",t.S),A.x(r).c).D(0,"\u060c ")+'... \u0625\u0644\u062e). \u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0644\u0634\u0631\u0643\u0629.'}}
A.jH.prototype={
$1(a){return B.a.k(A.h(a)).length===0},
$S:0}
A.jG.prototype={
$1(a){return t.eM.a(a).a.length===0},
$S:76}
A.f6.prototype={
$0(){return A.q1(this.a)},
$S:18}
A.f5.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.bJ.h(0,a)},
$S:0}
A.fb.prototype={
$1(a){return t.k.a(a).b===this.a},
$S:11}
A.fc.prototype={
$1(a){return B.a.h(this.a,t.k.a(a).b)},
$S:11}
A.fd.prototype={
$2(a,b){var s=t.k
s.a(a)
return B.d.P(s.a(b).b.length,a.b.length)},
$S:78}
A.fe.prototype={
$1(a){return t.k.a(a).b.length===this.a},
$S:11}
A.ff.prototype={
$1(a){var s
A.h(a)
s=this.a
return a.length>s.length&&A.q4(s,a)&&!B.a.h(this.b,a)},
$S:0}
A.lT.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.aj(a,b,c),m=this.a
if(m!=null&&n.a9(m)){s=A.ak(m)
if(a!==s){r=A.aj(s,b,c)
q=A.aj(A.ak(m),A.aX(m),A.aW(m))
m=this.b
p=m!=null?A.aj(A.ak(m),A.aX(m),A.aW(m)):A.aj(2100,1,1)
o=new A.al(Date.now(),0,!1).ak(864e8)
if(!r.a9(q)&&!r.Z(p)&&!r.Z(o))return r}}return n},
$S:27}
A.lU.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.aj(a,b,c),m=this.a
if(m!=null&&n.a9(m)){s=A.ak(m)
if(a!==s){r=A.aj(s,b,c)
q=A.aj(A.ak(m),A.aX(m),A.aW(m))
m=this.b
p=m!=null?A.aj(A.ak(m),A.aX(m),A.aW(m)):A.aj(2100,1,1)
o=new A.al(Date.now(),0,!1).ak(864e8)
if(!r.a9(q)&&!r.Z(p)&&!r.Z(o))return r}}return n},
$S:27}
A.jN.prototype={
$1(a){return A.j(a.j(0,1))+A.j(a.j(0,2))},
$S:3}
A.lV.prototype={
$1(a){return B.a.bb(B.d.t(a),2,"0")},
$S:80}
A.kL.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.kJ.prototype={
$1(a){var s,r=this,q=A.b1(B.a.k(a),!0).toUpperCase()
if(A.oi(q)&&!B.b.h(r.a,q))B.b.n(r.a,q)
s=A.rU(q)
if(A.oi(s)&&!B.b.h(r.a,s))B.b.n(r.a,s)},
$S:81}
A.kI.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:2}
A.kK.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:2}
A.a0.prototype={
gcL(){var s,r=this.e
if(r==="voucher")return!0
if(r==="product")return!1
s=this.b.toLowerCase()
if(this.d>0)r=B.a.h(s,"\u0641\u0648\u0627\u062a\u0634\u0631")||B.a.h(s,"\u0641\u0648\u062a\u0634\u0631")||B.a.h(s,"\u0642\u0633\u064a\u0645\u0629")||B.a.h(s,"\u0642\u0633\u0627\u0626\u0645")||B.a.h(s,"\u0643\u0627\u0631\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a")||B.a.h(s,"\u0643\u0648\u0628\u0648\u0646")||B.a.h(s,"voucher")||B.a.h(s,"coupon")
else r=!1
return r},
aS(a){var s=this
return new A.a0(s.a,s.b,a,s.d,s.e,s.f)}}
A.bi.prototype={
gbG(){var s,r=this
if(r.b==="voucher"){s=r.d
return s>0?s:r.w}return r.r==="voucher"?r.w:0}}
A.hg.prototype={}
A.hh.prototype={
$1(a){var s
t.g.a(a)
if(a==null)s=null
else{s=J.aa(a,new A.hi(),t.N)
s=s.O(0,s.$ti.i("i(u.E)").a(new A.hj()))
s=A.p(s,s.$ti.i("e.E"))}return s==null?B.i:s},
$S:28}
A.hi.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.hj.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.h8.prototype={}
A.h9.prototype={
$1(a){var s=a==null?null:B.a.k(J.q(a))
return s==null?"":s},
$S:6}
A.ha.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.f7.prototype={}
A.M.prototype={
gav(){var s,r=this.dy
r=r==null?null:r.c
if(r==null){r=this.Q
s=A.x(r)
s=new A.v(r,s.i("i(1)").a(new A.hy()),s.i("v<1>")).gq(0)
r=s}return r},
gba(){var s,r=this.dy
r=r==null?null:r.d
if(r==null){r=this.as
s=A.x(r)
s=new A.v(r,s.i("i(1)").a(new A.hz()),s.i("v<1>")).gq(0)
r=s}return r},
gaf(){return this.gav()>0||this.gba()>0},
gL(){var s=this.e,r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&this.f>0
else s=r
else s=r
return s},
ge9(){if(this.gL()){var s=this.r
s=s!=null&&s>this.f}else s=!1
return s},
gT(){return this.gL()?B.c.ae(this.f-this.w,0,1/0):0},
gaa(){if(this.e!=="combo_spend")var s=this.x==="AND"&&this.y.length>1
else s=!0
return s},
gX(){var s,r=this.cy
if(r.length!==0){s=A.x(r)
return new A.v(r,s.i("i(1)").a(new A.hA()),s.i("v<1>")).U(0,0,new A.hB(),t.i)}return this.ay}}
A.hy.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.hz.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.hA.prototype={
$1(a){return t.G.a(a).gcL()},
$S:25}
A.hB.prototype={
$2(a,b){A.aO(a)
t.G.a(b)
return a+(b.gcL()?b.d*b.c:0)},
$S:30}
A.hm.prototype={
$1(a){var s,r,q,p,o,n=null,m="imageUrl",l=A.U(t.f.a(a),t.N,t.z),k=l.j(0,"giftId")
k=k==null?n:J.q(k)
if(k==null)k=""
s=l.j(0,"giftName")
s=s==null?n:J.q(s)
if(s==null)s=""
r=A.E(l.j(0,"quantity"))
r=r==null?n:B.c.A(r)
if(r==null)r=1
q=A.E(l.j(0,"unitValue"))
if(q==null)q=n
if(q==null)q=0
p=l.j(0,"giftType")
p=p==null?n:J.q(p)
if(p==null)p="product"
o=A.mY(l.j(0,m))
return new A.a0(k,s,r,q,p,(o==null?n:o.length!==0)===!0?A.h(l.j(0,m)):n)},
$S:83}
A.hn.prototype={
$1(a){return t.G.a(a).a.length!==0},
$S:25}
A.ho.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.hq.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hr.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.hs.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.ht.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.hu.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hv.prototype={
$1(a){return B.a.k(J.q(a))},
$S:6}
A.hw.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hx.prototype={
$1(a){var s,r,q,p,o,n,m=null,l=A.U(t.f.a(a),t.N,t.z),k=l.j(0,"kind"),j=(k==null?m:J.q(k))==="gift"?"gift":"voucher"
k=l.j(0,"imageUrl")
if(k!=null)J.q(k)
k=l.j(0,"id")
k=k==null?m:J.q(k)
if(k==null)k=""
s=l.j(0,"label")
s=s==null?m:J.q(s)
if(s==null)s=""
r=A.E(l.j(0,"voucherAmount"))
if(r==null)r=m
if(r==null)r=0
q=l.j(0,"giftId")
q=q==null?m:J.q(q)
if(q==null)q=""
p=l.j(0,"giftName")
p=p==null?m:J.q(p)
if(p==null)p=""
o=l.j(0,"giftType")
o=o==null?m:J.q(o)
if(o==null)o=j==="voucher"?"voucher":"product"
n=A.E(l.j(0,"unitValue"))
if(n==null)n=m
if(n==null)n=0
l=A.E(l.j(0,"quantity"))
if(l!=null)B.c.A(l)
return new A.bi(k,j,s,r,q,p,o,n)},
$S:84}
A.hp.prototype={
$1(a){var s
t.bG.a(a)
if(a.b==="gift")s=a.e.length!==0||a.f.length!==0
else s=a.gbG()>0||a.c.length!==0
return s},
$S:85}
A.lC.prototype={
$1(a){return this.a.$1(A.h(a))},
$S:2}
A.ln.prototype={
$1(a){var s=t.N
return A.nK(this.a.$1(A.h(a)).cS(new A.lm(),s),s)},
$S:86}
A.lm.prototype={
$1(a){return A.h(a)},
$S:2}
A.lA.prototype={
$2(a,b){return this.d_(a,t.x.a(b))},
d_(a,b){var s=0,r=A.au(t.I),q,p=this,o,n
var $async$$2=A.av(function(c,d){if(c===1)return A.ar(d,r)
for(;;)switch(s){case 0:o=A
n=B.e
s=3
return A.Y(A.pb(A.ll(p.a.call(null,a,B.e.W(b,null))),t.N),$async$$2)
case 3:q=o.qX(n.a4(d,null))
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$2,r)},
$S:24}
A.ly.prototype={
$2(a,b){var s=0,r=A.au(t.N),q,p=this
var $async$$2=A.av(function(c,d){if(c===1)return A.ar(d,r)
for(;;)switch(s){case 0:s=3
return A.Y(A.pb(A.ll(p.a.call(null,a,b)),t.N),$async$$2)
case 3:q=d
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$2,r)},
$S:88}
A.lz.prototype={
$1(a){return A.h(a)},
$S:2}
A.bH.prototype={
G(a){var s=this.a.j(0,a)
return B.a.k(A.j(s==null?"":s))},
gbI(){var s="receiptSignature",r=this.a
return r.j(0,s)==null?null:new A.bH(A.U(t.f.a(r.j(0,s)),t.N,t.z))},
$ieo:1}
A.eD.prototype={
be(a,b){var s=this.a.j(0,a)
return A.j(s==null?b:s)},
aV(a){return this.be(a,"")},
bO(a){var s=A.E(this.a.j(0,a))
s=s==null?null:B.c.A(s)
return s==null?0:s},
gaL(){var s=A.E(this.a.j(0,"minimumSpend"))
if(s==null)s=null
return s==null?0:s},
gbL(){var s,r,q,p,o,n=this,m=n.b
if(m===$){s=A.d([],t.n)
for(r=J.C(A.b6(n.a.j(0,"promotionalRules"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(A.mG(A.U(q.a(r.gp()),p,o),""))
n.b!==$&&A.mc()
n.b=s
m=s}return m},
gct(){var s,r,q,p,o,n=this,m=n.c
if(m===$){s=A.d([],t.ft)
for(r=J.C(A.b6(n.a.j(0,"registeredBranches"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(new A.bH(A.U(q.a(r.gp()),p,o)))
n.c!==$&&A.mc()
n.c=s
m=s}return m}}
A.lQ.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=null,a4=this.a,a5=A.j(a4.j(0,"reading"))
a4=A.E(a4.j(0,"imageCount"))
a4=a4==null?a3:B.c.A(a4)
if(a4==null)a4=1
s=new A.bE()
$.cd()
s.aC()
r=this.b
q=r.aV("targetCompany")
p=r.gaL()
o=r.a
n=A.bk(o.j(0,"requiredProducts"))
m=this.c
l=t.N
l=A.K(l,l)
for(k=m.length,j=0;j<m.length;m.length===k||(0,A.r)(m),++j){i=m[j]
l.m(0,i.a,i.b)}k=r.aV("retailChainName")
h=A.bk(o.j(0,"allowedBranches"))
g=J.I(o.j(0,"isAllBranches"),!1)
f=r.gct()
e=A.bk(o.j(0,"campaignBranchIds"))
d=A.bk(o.j(0,"campaignBranchNames"))
c=o.j(0,"startMs")
c=c==null?a3:A.cL(B.c.A(A.dB(c)))
b=o.j(0,"endMs")
b=b==null?a3:A.cL(B.c.A(A.dB(b)))
a=J.I(o.j(0,"allowMultipleChances"),!0)
a0=r.be("multiplierBasis","both")
a1=r.bO("maxChancesPerReceipt")
a2=r.gbL()
r=r.be("spendLadderMode","exclusive")
return A.c0(a5,0,J.I(o.j(0,"allowComplementaryReceipts"),!0),a,h,e,d,l,a3,m,b,a4,!g,a1,p,a0,"server",a2,f,n,k,r,c,s,q)},
$S:16}
A.m_.prototype={
$1(a){var s
t.W.a(a)
s=t.N
return A.a2(["name",a.a,"barcode",a.b],s,s)},
$S:89}
A.lR.prototype={
$2(a,b){return A.aq(a)+t.E.a(b).b},
$S:10}
A.m3.prototype={
$1(a){return t.gg.a(a).a===A.j(this.a.j(0,"primaryId"))},
$S:23}
A.m1.prototype={
$2(a,b){var s=0,r=A.au(t.c9),q,p=this,o,n
var $async$$2=A.av(function(c,d){if(c===1)return A.ar(d,r)
for(;;)switch(s){case 0:n=B.e
s=3
return A.Y(p.a.$2(a,B.e.W(b,null)),$async$$2)
case 3:o=n.a4(d,null)
q=o==null?null:A.U(t.f.a(o),t.N,t.z)
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$2,r)},
$S:91}
A.m2.prototype={
d0(a){var s=0,r=A.au(t.gh),q,p=this,o,n,m,l,k,j,i
var $async$$1=A.av(function(b,c){if(b===1)return A.ar(c,r)
for(;;)switch(s){case 0:l=t.N
s=3
return A.Y(p.b.$2("catalog",A.a2(["lines",A.p1(a)],l,t.x)),$async$$1)
case 3:k=c
j=k==null
i=j?null:k.j(0,"setLookupLines")
$.nY=typeof i=="number"?B.d.ae(B.c.A(i),80,320):80
p.a.a=j
if(j){q=null
s=1
break}j=A.d([],t.d)
for(i=A.lq(k.j(0,"items")),o=i.length,n=0;n<i.length;i.length===o||(0,A.r)(i),++n){m=i[n]
if(m.a.length!==0)j.push(m)}l=A.K(l,l)
for(i=j.length,n=0;n<j.length;j.length===i||(0,A.r)(j),++n){m=j[n]
o=m.b
if(o.length!==0)l.m(0,m.a,o)}i=A.oZ(k.j(0,"vocabulary"))
q=new A.ci(j,l,i==null?B.N:i)
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$1,r)},
$1(a){return this.d0(t.a.a(a))},
$S:92}
A.m9.prototype={
d3(a2,a3){var s=0,r=A.au(t.r),q,p=this,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
var $async$$2$extraPrompt$second=A.av(function(a4,a5){if(a4===1)return A.ar(a5,r)
for(;;)switch(s){case 0:a=new A.bE()
$.cd()
a.aC()
o=p.b
n=p.c
m=n.a
l=m.gcR()
k=A.d([],t.s)
for(j=p.d,i=j.length,h=0;h<j.length;j.length===i||(0,A.r)(j),++h){g=j[h]
k.push(g.a+" ("+g.b+")")}j=p.e
j=A.E(j==null?null:j.j(0,"count"))
j=j==null?null:B.c.A(j)
if(j==null)j=0
i=m.gbK()
f=p.f
e=p.r.b.j(0,"customPrompt")
e=n.ef(A.h(e==null?"":e),a2)
d=n.b
c=d||J.I(m.b.j(0,"allowMultipleChances"),!0)
b=d?"both":m.gcM()
d=d?0:m.gbF()
a0=A
a1=A
s=3
return A.Y(p.a.$2("read",A.a2(["second",a3,"instructions",A.oa(m.gcq(),c,n.e,e,o,n.f,d,n.r,b,n.c,k,f,j,n.d,i,l)],t.N,t.K)),$async$$2$extraPrompt$second)
case 3:q=a0.o1(new a1.ma(a5,o,a,n,p.w,p.x,p.y,f,p.z),t.r)
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$2$extraPrompt$second,r)},
$2$extraPrompt$second(a,b){return this.d3(A.h(a),A.cD(b))},
$0(){return this.$2$extraPrompt$second("",!1)},
$1$extraPrompt(a){return this.$2$extraPrompt$second(a,!1)},
$S:93}
A.ma.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=this,b=null,a=c.a,a0=A.j(a.j(0,"text"))
a=A.E(a.j(0,"ms"))
a=a==null?b:B.c.A(a)
if(a==null)a=0
s=c.d
r=s.a
q=r.gcR()
p=c.e
o=t.N
o=A.K(o,o)
for(n=p.length,m=0;m<n;++m){l=p[m]
o.m(0,l.a,l.b)}n=c.f.a!=null?b:c.r
k=r.gbK()
j=c.x
i=s.b
if(i)h=b
else{h=r.b.j(0,"startDate")
h=typeof h=="number"?A.cL(B.c.A(h)):b}if(i)g=b
else{g=r.b.j(0,"endDate")
g=typeof g=="number"?A.cL(B.c.A(g)):b}f=i||J.I(r.b.j(0,"allowMultipleChances"),!0)
e=i?"both":r.gcM()
d=i?0:r.gbF()
i=i?"exclusive":r.gbR()
return A.c0(a0,a,r.gcq(),f,s.e,j.a,j.b,o,n,p,g,c.b,s.f,d,s.r,e,"fast_tier",s.c,c.w,s.d,k,i,h,c.c,q)},
$S:16}
A.m4.prototype={
$1(a){return this.d2(t.a.a(a))},
d2(a){var s=0,r=A.au(t.f9),q,p=this,o,n,m,l,k,j,i,h,g,f,e
var $async$$1=A.av(function(b,c){if(b===1)return A.ar(c,r)
for(;;)switch(s){case 0:if(p.a.a!=null){q=B.t
s=1
break}o=A.d([],t.ez)
for(i=J.C(a),h=t.N,g=t.K;i.l();){n=i.gp()
if(n.d&&n.b>0)J.dL(o,A.a2(["name",n.a,"barcode",B.a.k(n.e),"price",n.b],h,g))}m=o
if(J.W(m)===0){q=B.t
s=1
break}s=3
return A.Y(p.b.$2("prices",A.a2(["lines",m],h,t.d3)),$async$$1)
case 3:l=c
if(l==null){q=null
s=1
break}k=A.d([],t.dX)
for(o=J.aa(A.b6(l.j(0,"flags")),A.mb(),t.b),i=o.$ti,o=new A.a7(o,o.gq(0),i.i("a7<u.E>")),i=i.i("u.E");o.l();){h=o.d
j=h==null?i.a(h):h
h=J.ac(j,"name")
h=A.j(h==null?"":h)
g=A.E(J.ac(j,"price"))
if(g==null)g=null
if(g==null)g=0
f=A.E(J.ac(j,"ref"))
if(f==null)f=null
if(f==null)f=0
e=J.ac(j,"by")
J.dL(k,new A.aV(h,g,f,A.j(e==null?"name":e)))}q=k
s=1
break
case 1:return A.as(q,r)}})
return A.at($async$$1,r)},
$S:94}
A.m5.prototype={
$1(a){return this.d1(t.a.a(a))},
d1(a){var s=0,r=A.au(t.H),q,p=this,o,n,m,l,k,j,i,h,g
var $async$$1=A.av(function(b,c){if(b===1)return A.ar(c,r)
for(;;)switch(s){case 0:if(J.bB(a)){s=1
break}o=A.d([],t.gb)
m=p.b,l=m.length,k=t.L,j=0
case 3:if(!(j<m.length)){s=5
break}n=m[j]
i=n
g=k
s=6
return A.Y(A.bY(n.c,a),$async$$1)
case 6:h=g.a(c)
J.dL(o,new A.ba(i.a,i.b,h))
case 4:m.length===l||(0,A.r)(m),++j
s=3
break
case 5:p.a.b=o
case 1:return A.as(q,r)}})
return A.at($async$$1,r)},
$S:95}
A.m6.prototype={
$0(){return this.a.b},
$S:96}
A.m7.prototype={
$0(){return this.a.a},
$S:97}
A.m8.prototype={
$1(a){return t.gg.a(a).a===this.a.a},
$S:23};(function aliases(){var s=J.bC.prototype
s.d6=s.t
s=A.e.prototype
s.O=s.Y})();(function installTearOffs(){var s=hunkHelpers._static_2,r=hunkHelpers.installInstanceTearOff,q=hunkHelpers._static_0,p=hunkHelpers._static_1,o=hunkHelpers.installStaticTearOff,n=hunkHelpers._instance_0u
s(J,"tJ","qE",98)
r(J.bo.prototype,"gcv",1,1,null,["$2","$1"],["cw","h"],39,0,0)
q(A,"tW","qK",33)
p(A,"uh","t1",14)
p(A,"ui","t2",14)
p(A,"uj","t3",14)
q(A,"p0","uc",4)
o(A,"uo",5,null,["$5"],["u4"],100,0)
o(A,"ut",4,null,["$1$4","$4"],["lx",function(a,b,c,d){return A.lx(a,b,c,d,t.z)}],101,0)
o(A,"uv",5,null,["$2$5","$5"],["n1",function(a,b,c,d,e){var m=t.z
return A.n1(a,b,c,d,e,m,m)}],102,0)
o(A,"uu",6,null,["$3$6"],["oU"],103,0)
o(A,"ur",4,null,["$1$4","$4"],["oS",function(a,b,c,d){return A.oS(a,b,c,d,t.z)}],104,0)
o(A,"us",4,null,["$2$4","$4"],["oT",function(a,b,c,d){var m=t.z
return A.oT(a,b,c,d,m,m)}],105,0)
o(A,"uq",4,null,["$3$4","$4"],["oR",function(a,b,c,d){var m=t.z
return A.oR(a,b,c,d,m,m,m)}],106,0)
o(A,"um",5,null,["$5"],["u3"],107,0)
o(A,"uw",4,null,["$4"],["oV"],108,0)
o(A,"ul",5,null,["$5"],["u2"],109,0)
o(A,"uk",5,null,["$5"],["u1"],110,0)
o(A,"up",4,null,["$4"],["u5"],111,0)
o(A,"un",5,null,["$5"],["oQ"],112,0)
p(A,"uG","ty",26)
p(A,"vb","r2",1)
p(A,"vd","o8",1)
p(A,"pc","ri",1)
p(A,"nd","d5",2)
s(A,"vc","o6",7)
n(A.d4.prototype,"gdg","dh",4)
p(A,"vs","rI",15)
p(A,"v2","u9",113)
s(A,"v1","u7",114)
p(A,"mb","tX",115)
p(A,"vm","uy",2)
p(A,"vn","lP",31)
p(A,"vp","uZ",2)
p(A,"vr","vj",2)
p(A,"vq","v7",2)
p(A,"vo","eW",31)
o(A,"v4",2,null,["$1$2","$2"],["p8",function(a,b){return A.p8(a,b,t.o)}],77,0)
s(A,"va","n6",24)})();(function inheritance(){var s=hunkHelpers.mixin,r=hunkHelpers.inherit,q=hunkHelpers.inheritMany
r(A.l,null)
q(A.l,[A.mv,J.e_,A.d8,J.bQ,A.X,A.B,A.kF,A.e,A.a7,A.cX,A.c5,A.dc,A.da,A.df,A.a3,A.bG,A.P,A.aN,A.cj,A.c7,A.bj,A.aD,A.kN,A.h2,A.cM,A.dt,A.fY,A.bq,A.aL,A.bp,A.bU,A.cy,A.cw,A.eu,A.eP,A.l7,A.b9,A.eH,A.eR,A.du,A.eB,A.aZ,A.aC,A.eE,A.bt,A.ag,A.eC,A.eN,A.V,A.cB,A.cC,A.eT,A.dj,A.eK,A.aY,A.dz,A.eS,A.dS,A.dU,A.la,A.al,A.aK,A.kW,A.ee,A.db,A.kX,A.fM,A.a1,A.am,A.eQ,A.bE,A.eq,A.c2,A.h1,A.aV,A.bX,A.d3,A.N,A.d4,A.c9,A.F,A.bl,A.ci,A.d9,A.kk,A.aG,A.ks,A.ba,A.ch,A.aJ,A.bS,A.fI,A.jF,A.a0,A.bi,A.hg,A.h8,A.f7,A.M,A.bH,A.eD])
q(J.e_,[J.e1,J.cQ,J.a4,J.cR,J.cS,J.cm,J.bo])
q(J.a4,[J.bC,J.G,A.cn,A.d_])
q(J.bC,[J.ef,J.c4,J.ax])
r(J.e0,A.d8)
r(J.fT,J.G)
q(J.cm,[J.cP,J.e2])
q(A.X,[A.cU,A.br,A.e3,A.ey,A.er,A.eG,A.cT,A.dM,A.bf,A.de,A.ex,A.ct,A.dT])
r(A.cu,A.B)
r(A.bT,A.cu)
q(A.e,[A.y,A.aU,A.v,A.kM,A.kG,A.c6,A.eA,A.eO,A.bI])
q(A.y,[A.u,A.aT,A.ai,A.ae,A.di])
q(A.u,[A.c3,A.D,A.eL,A.eJ])
r(A.bm,A.aU)
q(A.P,[A.cv,A.b8,A.dh,A.eI])
r(A.cW,A.cv)
r(A.b3,A.aN)
q(A.b3,[A.b4,A.dp,A.az,A.cz,A.dq,A.dr,A.bw])
q(A.cj,[A.L,A.cN])
q(A.bj,[A.ck,A.ds,A.dA])
q(A.ck,[A.aE,A.b7])
q(A.aD,[A.dZ,A.dQ,A.dR,A.ew,A.lL,A.lN,A.kQ,A.kP,A.lo,A.l5,A.kV,A.lg,A.h_,A.fO,A.lW,A.lX,A.lZ,A.lE,A.h4,A.h3,A.hd,A.he,A.hf,A.hc,A.jg,A.jh,A.ji,A.jj,A.jl,A.jf,A.hX,A.hZ,A.i0,A.je,A.ja,A.jd,A.jb,A.jc,A.jB,A.jz,A.jA,A.jy,A.j6,A.js,A.j1,A.j2,A.j3,A.jD,A.iM,A.iN,A.iL,A.hP,A.hR,A.hT,A.hU,A.hW,A.iX,A.iY,A.iZ,A.j_,A.hK,A.hL,A.hM,A.hH,A.hI,A.hJ,A.j4,A.j5,A.hC,A.hD,A.hE,A.j7,A.j8,A.j9,A.iO,A.iQ,A.iR,A.iU,A.iV,A.iS,A.jv,A.jw,A.ju,A.iH,A.iI,A.jo,A.jq,A.jr,A.jp,A.iA,A.i2,A.i3,A.i4,A.ib,A.ic,A.id,A.ie,A.ig,A.ih,A.ii,A.ij,A.i5,A.i6,A.i7,A.i8,A.i9,A.ia,A.i1,A.iC,A.iD,A.il,A.im,A.io,A.is,A.it,A.iu,A.iv,A.iw,A.ix,A.iy,A.iz,A.ip,A.iq,A.ir,A.hF,A.j0,A.iF,A.iG,A.jI,A.jJ,A.jK,A.jL,A.jM,A.fL,A.eX,A.eY,A.eZ,A.f_,A.f0,A.f1,A.f2,A.f3,A.f4,A.jS,A.jT,A.jU,A.k4,A.jQ,A.kb,A.kc,A.kd,A.kf,A.jV,A.jX,A.jY,A.k_,A.k0,A.k1,A.k2,A.k3,A.k5,A.k6,A.k7,A.k9,A.kj,A.ki,A.jP,A.kr,A.kp,A.ko,A.kl,A.km,A.kn,A.lY,A.kt,A.ku,A.kv,A.kw,A.kz,A.kE,A.kB,A.kC,A.kD,A.f8,A.f9,A.fn,A.fB,A.fh,A.fk,A.fl,A.fm,A.fi,A.fw,A.fx,A.fz,A.fy,A.fj,A.fD,A.fE,A.fF,A.fv,A.fp,A.fq,A.fr,A.fs,A.ft,A.fu,A.lr,A.md,A.lF,A.lG,A.lH,A.jH,A.jG,A.f5,A.fb,A.fc,A.fe,A.ff,A.lT,A.lU,A.jN,A.lV,A.kL,A.kJ,A.kI,A.kK,A.hh,A.hi,A.hj,A.h9,A.ha,A.hy,A.hz,A.hA,A.hm,A.hn,A.ho,A.hq,A.hr,A.hs,A.ht,A.hu,A.hv,A.hw,A.hx,A.hp,A.lC,A.ln,A.lm,A.lz,A.m_,A.m3,A.m2,A.m9,A.m4,A.m5,A.m8])
r(A.cl,A.dZ)
q(A.dQ,[A.h5,A.kR,A.kS,A.li,A.lh,A.kY,A.l1,A.l0,A.l_,A.kZ,A.l4,A.l3,A.l2,A.kU,A.kT,A.lf,A.le,A.lw,A.dV,A.hN,A.hO,A.iP,A.iW,A.hl,A.hk,A.ke,A.jR,A.kq,A.ky,A.fa,A.f6,A.lQ,A.ma,A.m6,A.m7])
r(A.d1,A.br)
q(A.ew,[A.et,A.cg])
q(A.dR,[A.fU,A.lM,A.lp,A.lD,A.l6,A.fR,A.fZ,A.h0,A.lb,A.fQ,A.fP,A.jk,A.jm,A.hY,A.i_,A.jn,A.jC,A.iJ,A.iK,A.hQ,A.hS,A.hV,A.iT,A.jx,A.kg,A.kh,A.jW,A.jZ,A.k8,A.ka,A.jO,A.kx,A.fA,A.fd,A.hB,A.lA,A.ly,A.lR,A.m1])
r(A.bV,A.b8)
q(A.d_,[A.e5,A.co])
q(A.co,[A.dk,A.dm])
r(A.dl,A.dk)
r(A.cY,A.dl)
r(A.dn,A.dm)
r(A.cZ,A.dn)
q(A.cY,[A.e6,A.e7])
q(A.cZ,[A.e8,A.e9,A.ea,A.eb,A.ec,A.d0,A.ed])
r(A.cA,A.eG)
r(A.dg,A.eE)
q(A.cB,[A.eF,A.eM])
r(A.bu,A.ds)
r(A.dd,A.dA)
r(A.e4,A.cT)
r(A.fV,A.dS)
q(A.dU,[A.fX,A.fW])
r(A.l9,A.la)
q(A.bf,[A.d6,A.dY])
q(A.kW,[A.ao,A.ep])
s(A.cu,A.bG)
s(A.dk,A.B)
s(A.dl,A.a3)
s(A.dm,A.B)
s(A.dn,A.a3)
s(A.cv,A.dz)
s(A.dA,A.eS)})()
var v={G:typeof self!="undefined"?self:globalThis,typeUniverse:{eC:new Map(),tR:{},eT:{},tPV:{},sEA:[]},mangledGlobalNames:{c:"int",t:"double",aB:"num",a:"String",i:"bool",am:"Null",m:"List",l:"Object",A:"Map",a_:"JSObject"},mangledNames:{},types:["i(a)","i(M)","a(a)","a(bh)","~()","i(F)","a(@)","c(M,M)","a0(a0)","F(F)","c(c,N)","i(a1<c,a>)","am()","t(t,t)","~(~())","i(kA)","Q<bl>()","i(c)","a()","~(@)","t(M)","t(t,F)","~(l?,l?)","i(ba)","Q<A<a,bX>>(a,m<A<a,a>>)","i(a0)","@(@)","al(c,c,c)","m<a>(l?)","am(@)","t(t,a0)","Q<a>(a)","~(@,@)","c()","t(t,N)","~(m<N>)","m<N>(m<N>)","c(N,N)","m<N>()","i(cp[c])","m<N>(m<M>{generalAcceptedLines:aH<a>?})","am(~())","c(a1<M,c>,a1<M,c>)","i(aJ)","F(a)","aH<a>(a)","aH<a>()","i(F,F)","am(@,ap)","a(A<a,a>)","@(a)","m<c9>()","a(a1<c,M>)","a(eo)","i(+(a,a))","F(@)","A<a,@>(F)","~(c,@)","m<M>()","i(N)","c(c,F)","a?()","a(N)","a(t)","Q<m<aV>>(m<F>)","@(@,a)","Q<i>(m<F>)","~(e<a>)","a(aV)","i(m<M>)","aJ()","i(c1)","i(m<a>,c)","m<a>(i(a))","~(c,t,c,c,i)","~(c,t{isOwn:i,lineWords:c,nameWords:c,sameButVowels:i})","i(+barcode,name(a,a))","0^(0^,0^)<aB>","c(a1<c,a>,a1<c,a>)","i(m<a>)","a(c)","~(a)","a_(l,ap)","a0(@)","bi(A<@,@>)","i(bi)","a_(a)","l?(l?)","Q<a>(a,a)","A<a,a>(aJ)","am(ax,ax)","Q<A<a,@>?>(a,l?)","Q<ci?>(m<F>)","Q<bl>({extraPrompt:a,second:i})","Q<m<aV>?>(m<F>)","Q<~>(m<F>)","m<ba>()","i()","c(@,@)","0&()","~(o?,H?,o,l,ap)","0^(o?,H?,o,0^())<l?>","0^(o?,H?,o,0^(1^),1^)<l?,l?>","0^(o?,H?,o,0^(1^,2^),1^,2^)<l?,l?,l?>","0^()(o,H,o,0^())<l?>","0^(1^)(o,H,o,0^(1^))<l?,l?>","0^(1^,2^)(o,H,o,0^(1^,2^))<l?,l?,l?>","aC?(o,H,o,l,ap?)","~(o?,H?,o,~())","bb(o,H,o,aK,~())","bb(o,H,o,aK,~(bb))","~(o,H,o,a)","o(o?,H?,o,ez?,A<l?,l?>?)","~(ax)","a_(a,ax)","A<a,@>(l?)","am(l,ap)","bS()"],interceptorsByTag:null,leafTags:null,arrayRti:Symbol("$ti"),rttc:{"2;":(a,b)=>c=>c instanceof A.b4&&a.b(c.a)&&b.b(c.b),"2;barcode,name":(a,b)=>c=>c instanceof A.dp&&a.b(c.a)&&b.b(c.b),"2;brands,company":(a,b)=>c=>c instanceof A.az&&a.b(c.a)&&b.b(c.b),"2;eligibleNet,invoiceNet":(a,b)=>c=>c instanceof A.cz&&a.b(c.a)&&b.b(c.b),"2;ids,names":(a,b)=>c=>c instanceof A.dq&&a.b(c.a)&&b.b(c.b),"2;indices,results":(a,b)=>c=>c instanceof A.dr&&a.b(c.a)&&b.b(c.b),"2;name,size":(a,b)=>c=>c instanceof A.bw&&a.b(c.a)&&b.b(c.b)}}
A.tm(v.typeUniverse,JSON.parse('{"ax":"bC","ef":"bC","c4":"bC","vL":"cn","e1":{"i":[],"R":[]},"cQ":{"R":[]},"a4":{"a_":[]},"bC":{"a4":[],"a_":[]},"G":{"m":["1"],"a4":[],"y":["1"],"a_":[],"e":["1"]},"e0":{"d8":[]},"fT":{"G":["1"],"m":["1"],"a4":[],"y":["1"],"a_":[],"e":["1"]},"bQ":{"O":["1"]},"cm":{"t":[],"aB":[],"aR":["aB"]},"cP":{"t":[],"c":[],"aB":[],"aR":["aB"],"R":[]},"e2":{"t":[],"aB":[],"aR":["aB"],"R":[]},"bo":{"a":[],"aR":["a"],"cp":[],"R":[]},"cU":{"X":[]},"bT":{"B":["c"],"bG":["c"],"m":["c"],"y":["c"],"e":["c"],"B.E":"c","bG.E":"c"},"y":{"e":["1"]},"u":{"y":["1"],"e":["1"]},"c3":{"u":["1"],"y":["1"],"e":["1"],"u.E":"1","e.E":"1"},"a7":{"O":["1"]},"aU":{"e":["2"],"e.E":"2"},"bm":{"aU":["1","2"],"y":["2"],"e":["2"],"e.E":"2"},"cX":{"O":["2"]},"D":{"u":["2"],"y":["2"],"e":["2"],"u.E":"2","e.E":"2"},"v":{"e":["1"],"e.E":"1"},"c5":{"O":["1"]},"kM":{"e":["1"],"e.E":"1"},"dc":{"O":["1"]},"kG":{"e":["1"],"e.E":"1"},"da":{"O":["1"]},"c6":{"e":["1"],"e.E":"1"},"df":{"O":["1"]},"cu":{"B":["1"],"bG":["1"],"m":["1"],"y":["1"],"e":["1"]},"eL":{"u":["c"],"y":["c"],"e":["c"],"u.E":"c","e.E":"c"},"cW":{"P":["c","1"],"dz":["c","1"],"A":["c","1"],"P.K":"c","P.V":"1"},"b4":{"b3":[],"aN":[]},"dp":{"b3":[],"aN":[]},"az":{"b3":[],"aN":[]},"cz":{"b3":[],"aN":[]},"dq":{"b3":[],"aN":[]},"dr":{"b3":[],"aN":[]},"bw":{"b3":[],"aN":[]},"cj":{"A":["1","2"]},"L":{"cj":["1","2"],"A":["1","2"]},"c7":{"O":["1"]},"cN":{"cj":["1","2"],"A":["1","2"]},"ck":{"bj":["1"],"aH":["1"],"y":["1"],"e":["1"]},"aE":{"ck":["1"],"bj":["1"],"aH":["1"],"y":["1"],"e":["1"]},"b7":{"ck":["1"],"bj":["1"],"aH":["1"],"y":["1"],"e":["1"]},"dZ":{"aD":[],"bn":[]},"cl":{"aD":[],"bn":[]},"d1":{"br":[],"X":[]},"e3":{"X":[]},"ey":{"X":[]},"dt":{"ap":[]},"aD":{"bn":[]},"dQ":{"aD":[],"bn":[]},"dR":{"aD":[],"bn":[]},"ew":{"aD":[],"bn":[]},"et":{"aD":[],"bn":[]},"cg":{"aD":[],"bn":[]},"er":{"X":[]},"b8":{"P":["1","2"],"mx":["1","2"],"A":["1","2"],"P.K":"1","P.V":"2"},"aT":{"y":["1"],"e":["1"],"e.E":"1"},"bq":{"O":["1"]},"ai":{"y":["1"],"e":["1"],"e.E":"1"},"aL":{"O":["1"]},"ae":{"y":["a1<1,2>"],"e":["a1<1,2>"],"e.E":"a1<1,2>"},"bp":{"O":["a1<1,2>"]},"bV":{"b8":["1","2"],"P":["1","2"],"mx":["1","2"],"A":["1","2"],"P.K":"1","P.V":"2"},"b3":{"aN":[]},"bU":{"rC":[],"cp":[]},"cy":{"c1":[],"bh":[]},"eA":{"e":["c1"],"e.E":"c1"},"cw":{"O":["c1"]},"eu":{"bh":[]},"eO":{"e":["bh"],"e.E":"bh"},"eP":{"O":["bh"]},"cn":{"a4":[],"a_":[],"R":[]},"d_":{"a4":[],"a_":[]},"e5":{"a4":[],"a_":[],"R":[]},"co":{"aS":["1"],"a4":[],"a_":[]},"cY":{"B":["t"],"m":["t"],"aS":["t"],"a4":[],"y":["t"],"a_":[],"e":["t"],"a3":["t"]},"cZ":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"]},"e6":{"B":["t"],"m":["t"],"aS":["t"],"a4":[],"y":["t"],"a_":[],"e":["t"],"a3":["t"],"R":[],"B.E":"t","a3.E":"t"},"e7":{"B":["t"],"m":["t"],"aS":["t"],"a4":[],"y":["t"],"a_":[],"e":["t"],"a3":["t"],"R":[],"B.E":"t","a3.E":"t"},"e8":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"],"R":[],"B.E":"c","a3.E":"c"},"e9":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"],"R":[],"B.E":"c","a3.E":"c"},"ea":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"],"R":[],"B.E":"c","a3.E":"c"},"eb":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"],"R":[],"B.E":"c","a3.E":"c"},"ec":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"],"R":[],"B.E":"c","a3.E":"c"},"d0":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"],"R":[],"B.E":"c","a3.E":"c"},"ed":{"B":["c"],"m":["c"],"aS":["c"],"a4":[],"y":["c"],"a_":[],"e":["c"],"a3":["c"],"R":[],"B.E":"c","a3.E":"c"},"eG":{"X":[]},"cA":{"br":[],"X":[]},"aC":{"X":[]},"du":{"bb":[]},"aZ":{"O":["1"]},"bI":{"e":["1"],"e.E":"1"},"dg":{"eE":["1"]},"ag":{"Q":["1"]},"cB":{"o":[]},"eF":{"cB":[],"o":[]},"eM":{"cB":[],"o":[]},"cC":{"H":[]},"eT":{"ez":[]},"dh":{"P":["1","2"],"A":["1","2"],"P.K":"1","P.V":"2"},"di":{"y":["1"],"e":["1"],"e.E":"1"},"dj":{"O":["1"]},"bu":{"bj":["1"],"nR":["1"],"aH":["1"],"y":["1"],"e":["1"]},"aY":{"O":["1"]},"B":{"m":["1"],"y":["1"],"e":["1"]},"P":{"A":["1","2"]},"cv":{"P":["1","2"],"dz":["1","2"],"A":["1","2"]},"bj":{"aH":["1"],"y":["1"],"e":["1"]},"ds":{"bj":["1"],"aH":["1"],"y":["1"],"e":["1"]},"dd":{"bj":["1"],"eS":["1"],"aH":["1"],"y":["1"],"e":["1"]},"eI":{"P":["a","@"],"A":["a","@"],"P.K":"a","P.V":"@"},"eJ":{"u":["a"],"y":["a"],"e":["a"],"u.E":"a","e.E":"a"},"cT":{"X":[]},"e4":{"X":[]},"al":{"aR":["al"]},"t":{"aB":[],"aR":["aB"]},"aK":{"aR":["aK"]},"c":{"aB":[],"aR":["aB"]},"m":{"y":["1"],"e":["1"]},"aB":{"aR":["aB"]},"c1":{"bh":[]},"aH":{"y":["1"],"e":["1"]},"a":{"aR":["a"],"cp":[]},"dM":{"X":[]},"br":{"X":[]},"bf":{"X":[]},"d6":{"X":[]},"dY":{"X":[]},"de":{"X":[]},"ex":{"X":[]},"ct":{"X":[]},"dT":{"X":[]},"ee":{"X":[]},"db":{"X":[]},"eQ":{"ap":[]},"eq":{"O":["c"]},"c2":{"rV":[]},"ba":{"kA":[]},"bH":{"eo":[]},"qz":{"m":["c"],"y":["c"],"e":["c"]},"t_":{"m":["c"],"y":["c"],"e":["c"]},"rZ":{"m":["c"],"y":["c"],"e":["c"]},"qx":{"m":["c"],"y":["c"],"e":["c"]},"rX":{"m":["c"],"y":["c"],"e":["c"]},"qy":{"m":["c"],"y":["c"],"e":["c"]},"rY":{"m":["c"],"y":["c"],"e":["c"]},"qu":{"m":["t"],"y":["t"],"e":["t"]},"qv":{"m":["t"],"y":["t"],"e":["t"]}}'))
A.tl(v.typeUniverse,JSON.parse('{"y":1,"cu":1,"co":1,"cv":2,"ds":1,"dA":1,"dS":2,"dU":2}'))
var u={i:"(^|\\s)(\u0627\u0644\u062f\u0631\u0629|\u0627\u0644\u062f\u0631\u0647|\u062f\u0631\u0629|\u062f\u0631\u0647|\u062f\\s*\u0631\\s*[\u0647\u0629]|dorra|durra)(\\s|$)",c:"Error handler must accept one Object or one Object and a StackTrace as arguments, and return a value of the returned future's type",b:"\u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0639\u062a\u0645\u062f",l:"\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b \u0648\u063a\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631",d:"\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."}
var t=(function rtii(){var s=A.a8
return{r:s("bl"),t:s("aC"),W:s("aJ"),e8:s("bT"),gc:s("aR<@>"),w:s("L<a,a>"),ff:s("L<a,@>"),P:s("aE<a>"),dy:s("al"),A:s("aK"),gw:s("y<@>"),C:s("X"),O:s("F"),Z:s("bn"),B:s("b7<a>"),cs:s("e<a>"),hf:s("e<@>"),d:s("G<aJ>"),c:s("G<F>"),ce:s("G<a0>"),J:s("G<m<M>>"),ez:s("G<A<a,l>>"),gE:s("G<A<a,a>>"),Y:s("G<A<a,@>>"),q:s("G<N>"),dX:s("G<aV>"),n:s("G<M>"),cg:s("G<+barcode,name(a,a)>"),dM:s("G<bi>"),gb:s("G<ba>"),s:s("G<a>"),ft:s("G<bH>"),fs:s("G<c9>"),D:s("G<@>"),h:s("G<c>"),bM:s("G<A<a,@>?>"),T:s("cQ"),m:s("a_"),R:s("ax"),aU:s("aS<@>"),aX:s("a4"),G:s("a0"),a:s("m<F>"),d3:s("m<A<a,l>>"),x:s("m<A<a,a>>"),bz:s("m<N>"),gP:s("m<N>()"),ev:s("m<aV>"),L:s("m<M>"),u:s("m<a>"),cl:s("m<c9>"),j:s("m<@>"),bW:s("m<c>"),d7:s("m<A<a,@>?>"),bg:s("a1<M,c>"),fn:s("a1<c,M>"),k:s("a1<c,a>"),I:s("A<a,bX>"),ck:s("A<a,a>"),b:s("A<a,@>"),f:s("A<@,@>"),gq:s("aU<M,t>"),dv:s("D<a,a>"),E:s("N"),e:s("am"),K:s("l"),eh:s("cp"),cN:s("aV"),gI:s("bX"),p:s("M"),dj:s("eo"),gT:s("vS"),bQ:s("+()"),h0:s("+(bl,A<a,@>)"),fz:s("+(a,a)"),eM:s("+barcode,name(a,a)"),v:s("c1"),bG:s("bi"),aj:s("d9"),h2:s("kA"),gg:s("ba"),cq:s("aH<a>"),l:s("ap"),N:s("a"),gQ:s("a(bh)"),dG:s("a(a)"),aF:s("bb"),dm:s("R"),eK:s("br"),ak:s("c4"),am:s("dd<a>"),gY:s("v<M>"),U:s("v<a>"),ay:s("o"),_:s("ag<@>"),el:s("bI<+(a,a)>"),c3:s("bI<a>"),ek:s("V<~(o,H,o,l,ap)>"),y:s("i"),al:s("i(l)"),dK:s("i(M)"),Q:s("i(a)"),i:s("t"),by:s("t(M)"),z:s("@"),fO:s("@()"),bI:s("@(l)"),ag:s("@(l,ap)"),S:s("c"),gh:s("ci?"),eH:s("Q<am>?"),an:s("a_?"),b6:s("m<F>?"),f9:s("m<aV>?"),bk:s("m<a>?"),g:s("m<@>?"),c9:s("A<a,@>?"),fF:s("A<@,@>?"),aK:s("A<l?,l?>?"),X:s("l?"),g5:s("aH<a>?"),gO:s("ap?"),dk:s("a?"),ey:s("a(bh)?"),ea:s("o?"),di:s("H?"),fr:s("ez?"),F:s("bt<@,@>?"),V:s("eK?"),fQ:s("i?"),cD:s("t?"),h6:s("c?"),e6:s("aB?"),o:s("aB"),H:s("~"),M:s("~()"),cA:s("~(a,@)"),cB:s("~(bb)")}})();(function constants(){var s=hunkHelpers.makeConstList
B.a6=J.e_.prototype
B.b=J.G.prototype
B.d=J.cP.prototype
B.c=J.cm.prototype
B.a=J.bo.prototype
B.a7=J.ax.prototype
B.a8=J.a4.prototype
B.Q=J.ef.prototype
B.J=J.c4.prototype
B.X=new A.cl(A.v4(),A.a8("cl<t>"))
B.K=function getTagFallback(o) {
  var s = Object.prototype.toString.call(o);
  return s.substring(8, s.length - 1);
}
B.Y=function() {
  var toStringFunction = Object.prototype.toString;
  function getTag(o) {
    var s = toStringFunction.call(o);
    return s.substring(8, s.length - 1);
  }
  function getUnknownTag(object, tag) {
    if (/^HTML[A-Z].*Element$/.test(tag)) {
      var name = toStringFunction.call(object);
      if (name == "[object Object]") return null;
      return "HTMLElement";
    }
  }
  function getUnknownTagGenericBrowser(object, tag) {
    if (object instanceof HTMLElement) return "HTMLElement";
    return getUnknownTag(object, tag);
  }
  function prototypeForTag(tag) {
    if (typeof window == "undefined") return null;
    if (typeof window[tag] == "undefined") return null;
    var constructor = window[tag];
    if (typeof constructor != "function") return null;
    return constructor.prototype;
  }
  function discriminator(tag) { return null; }
  var isBrowser = typeof HTMLElement == "function";
  return {
    getTag: getTag,
    getUnknownTag: isBrowser ? getUnknownTagGenericBrowser : getUnknownTag,
    prototypeForTag: prototypeForTag,
    discriminator: discriminator };
}
B.a2=function(getTagFallback) {
  return function(hooks) {
    if (typeof navigator != "object") return hooks;
    var userAgent = navigator.userAgent;
    if (typeof userAgent != "string") return hooks;
    if (userAgent.indexOf("DumpRenderTree") >= 0) return hooks;
    if (userAgent.indexOf("Chrome") >= 0) {
      function confirm(p) {
        return typeof window == "object" && window[p] && window[p].name == p;
      }
      if (confirm("Window") && confirm("HTMLElement")) return hooks;
    }
    hooks.getTag = getTagFallback;
  };
}
B.Z=function(hooks) {
  if (typeof dartExperimentalFixupGetTag != "function") return hooks;
  hooks.getTag = dartExperimentalFixupGetTag(hooks.getTag);
}
B.a1=function(hooks) {
  if (typeof navigator != "object") return hooks;
  var userAgent = navigator.userAgent;
  if (typeof userAgent != "string") return hooks;
  if (userAgent.indexOf("Firefox") == -1) return hooks;
  var getTag = hooks.getTag;
  var quickMap = {
    "BeforeUnloadEvent": "Event",
    "DataTransfer": "Clipboard",
    "GeoGeolocation": "Geolocation",
    "Location": "!Location",
    "WorkerMessageEvent": "MessageEvent",
    "XMLDocument": "!Document"};
  function getTagFirefox(o) {
    var tag = getTag(o);
    return quickMap[tag] || tag;
  }
  hooks.getTag = getTagFirefox;
}
B.a0=function(hooks) {
  if (typeof navigator != "object") return hooks;
  var userAgent = navigator.userAgent;
  if (typeof userAgent != "string") return hooks;
  if (userAgent.indexOf("Trident/") == -1) return hooks;
  var getTag = hooks.getTag;
  var quickMap = {
    "BeforeUnloadEvent": "Event",
    "DataTransfer": "Clipboard",
    "HTMLDDElement": "HTMLElement",
    "HTMLDTElement": "HTMLElement",
    "HTMLPhraseElement": "HTMLElement",
    "Position": "Geoposition"
  };
  function getTagIE(o) {
    var tag = getTag(o);
    var newTag = quickMap[tag];
    if (newTag) return newTag;
    if (tag == "Object") {
      if (window.DataView && (o instanceof window.DataView)) return "DataView";
    }
    return tag;
  }
  function prototypeForTagIE(tag) {
    var constructor = window[tag];
    if (constructor == null) return null;
    return constructor.prototype;
  }
  hooks.getTag = getTagIE;
  hooks.prototypeForTag = prototypeForTagIE;
}
B.a_=function(hooks) {
  var getTag = hooks.getTag;
  var prototypeForTag = hooks.prototypeForTag;
  function getTagFixed(o) {
    var tag = getTag(o);
    if (tag == "Document") {
      if (!!o.xmlVersion) return "!Document";
      return "!HTMLDocument";
    }
    return tag;
  }
  function prototypeForTagFixed(tag) {
    if (tag == "Document") return null;
    return prototypeForTag(tag);
  }
  hooks.getTag = getTagFixed;
  hooks.prototypeForTag = prototypeForTagFixed;
}
B.L=function(hooks) { return hooks; }

B.e=new A.fV()
B.a3=new A.ee()
B.y=new A.d3()
B.j=new A.kF()
B.f=new A.eM()
B.r=new A.eQ()
B.a4=new A.ch(null,"campaign_without_rules","")
B.M=new A.ch(null,"no_rules","")
B.v={}
B.q=new A.aE(B.v,0,t.P)
B.N=new A.bS(B.q,B.q)
B.a5=new A.aK(0)
B.a9=new A.fW(null)
B.aa=new A.fX(null)
B.ab=s(["\u06f0","\u06f1","\u06f2","\u06f3","\u06f4","\u06f5","\u06f6","\u06f7","\u06f8","\u06f9"],t.s)
B.O=s(["0","1","2","3","4","5","6","7","8","9"],t.s)
B.aj=s(["\u0643\u0627\u062f\u0628\u0648\u0631\u064a","\u0643\u062f\u0628\u0648\u0631\u064a","cadbury","\u062f\u064a\u0631\u064a \u0645\u064a\u0644\u0643","\u062f\u064a\u0631\u0649 \u0645\u064a\u0644\u0643","dairy milk","\u0645\u0648\u0631\u0648","moro","\u0628\u0627\u0628\u0644\u064a","\u0628\u0627\u0628\u0644\u0649","bubbly","\u0627\u0648\u0631\u064a\u0648","\u0623\u0648\u0631\u064a\u0648","oreo","\u0628\u0648\u0631\u064a\u0648","\u0645\u0627\u0646\u062f\u0648\u0644\u064a\u0646","\u0645\u0646\u062f\u0648\u0644\u064a\u0646","mandolin","\u0641\u0644\u064a\u0643","flake","\u0633\u064a \u062f\u064a \u0627\u0645","\u0633\u0649 \u062f\u0649 \u0627\u0645","cdm","\u062a\u0648\u0643","tuc","\u062a\u0631\u0627\u064a\u062f\u0646\u062a","trident","\u0643\u0644\u0648\u0631\u062a\u0633","clorets","\u0647\u0648\u0644\u0632","halls","\u062a\u0627\u0646\u062c","tang"],t.s)
B.al=s(["\u0634\u0631\u0643\u0647","\u0634\u0631\u0643\u0629","company","\u0643\u0644 \u0645\u0646\u062a\u062c\u0627\u062a","\u062c\u0645\u064a\u0639 \u0645\u0646\u062a\u062c\u0627\u062a","all products"],t.s)
B.ap=s(["\u0660","\u0661","\u0662","\u0663","\u0664","\u0665","\u0666","\u0667","\u0668","\u0669"],t.s)
B.au=s(["\u0635\u0648\u0631","\u0634\u0627\u0634","\u0648\u0627\u0636\u062d","\u0645\u0642\u0644\u0648\u0628","\u062a\u0627\u0631\u064a\u062e","\u0641\u0631\u0639","\u0641\u0631\u0648\u0639","\u0633\u0644\u0633\u0644","\u062a\u0644\u0627\u0639\u0628","\u0634\u0637\u0628","\u062e\u0637 \u0627\u0644\u064a\u062f","\u064a\u062f\u0648\u064a","\u0628\u0648\u0646","\u0645\u0643\u0631\u0631","\u0643\u0645\u064a","\u0642\u0637\u0639"],t.s)
B.aw=s(["\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u062c\u0645\u0644\u0647 \u0645\u0627\u0631\u0643\u062a","\u0628\u064a\u062a \u0627\u0644\u062c\u0645\u0644\u0647","\u062e\u064a\u0631 \u0632\u0645\u0627\u0646","\u0647\u0627\u064a\u0628\u0631 \u0648\u0627\u0646","\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a","fatha..a","fathalla"],t.s)
B.az=s([],t.d)
B.l=s([],t.c)
B.cd=s([],t.ce)
B.t=s([],t.dX)
B.ce=s([],t.n)
B.cf=s([],A.a8("G<eo>"))
B.cg=s([],t.dM)
B.i=s([],t.s)
B.u=s([],t.D)
B.aA=s([],A.a8("G<l?>"))
B.aF=s(["\u0639\u0628\u0648\u0631","\u0631\u062d\u0627\u0628","\u0633\u0645\u0648\u062d\u0647","\u0633\u062a\u0627\u0646\u0644\u064a","\u062c\u0627\u0631\u062f\u064a\u0646\u064a\u0627","\u0639\u062c\u0645\u064a","\u0645\u062d\u0644\u0647","\u062a\u062c\u0645\u0639","\u0627\u0643\u062a\u0648\u0628\u0631","\u0645\u0646\u0635\u0648\u0631\u0647","\u0634\u0628\u064a\u0646","\u0645\u0646\u062a\u0632\u0647","\u0645\u064a\u0627\u0645\u064a","\u062c\u0646\u0627\u0643\u0644\u064a\u0633"],t.s)
B.ao=s(["\u062f\u064a\u0641\u0627","diva","\u062f\u064a\u0641\u0627\u062a\u0648\u0644","divatol","\u0641\u064a\u0628\u0627","feba","\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643","maxel magic","\u0641\u0644\u0641\u064a\u062a\u0627","velveta","\u0643\u0644\u0648\u0631\u064a\u0644","clorel","\u0633\u0628\u064a\u062f","speed","\u062c\u0644\u0627\u0633\u064a","glassy","\u0631\u0627\u0628\u064a\u062f\u0648","rapido","\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633","super max"],t.s)
B.af=s(["\u0627\u062f\u0643\u0648","adco"],t.s)
B.bp=new A.az(B.ao,B.af)
B.aC=s(["\u0643\u064a\u062a \u0643\u0627\u062a","kitkat","\u0646\u0633\u0643\u0627\u0641\u064a\u0647","\u0646\u0633\u0643\u0627\u0641\u064a\u0629","nescafe","\u0633\u064a\u0631\u064a\u0644\u0627\u0643","cerelac","\u0627\u0633 26","s 26","\u0646\u0633\u0643\u0648\u064a\u0643","nesquik","\u0645\u0627\u062c\u064a","maggi","\u0646\u064a\u062f\u0648","nido"],t.s)
B.aD=s(["\u0646\u0633\u062a\u0644\u0647","\u0646\u0633\u062a\u0644\u0629","nestle"],t.s)
B.bn=new A.az(B.aC,B.aD)
B.am=s(["\u0633\u064a\u062c\u0646\u0627\u0644","signal","\u0643\u0644\u0648\u0633 \u0627\u0628","\u0643\u0644\u0648\u0633\u0627\u0628","closeup","\u0631\u064a\u0643\u0633\u0648\u0646\u0627","rexona","axe","\u062f\u0648\u0641","dove","\u0644\u0648\u0643\u0633","lux","\u0635\u0627\u0646\u0633\u064a\u0644\u0643","\u0635\u0646\u0633\u064a\u0644\u0643","sunsilk","\u0643\u0644\u064a\u0631","clear","\u062a\u0631\u064a\u0632\u064a\u0645\u064a","tresemme","\u0644\u0627\u064a\u0641 \u0628\u0648\u064a","\u0644\u0627\u064a\u0641\u0628\u0648\u064a","lifebuoy","\u0643\u0646\u0648\u0631","knorr","\u0644\u064a\u0628\u062a\u0648\u0646","lipton","\u0641\u0627\u0632\u0644\u064a\u0646","vaseline"],t.s)
B.an=s(["\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631","unilever"],t.s)
B.br=new A.az(B.am,B.an)
B.aB=s(["\u0645\u0648\u0644\u062a\u0648","molto","\u0647\u0648\u0647\u0648\u0632","hohos","\u062a\u0648\u064a\u0646\u0643\u064a\u0632","twinkies","\u0641\u0631\u064a\u0633\u0643\u0627","freska","\u0628\u064a\u0643 \u0631\u0648\u0644\u0632","\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633","\u0645\u064a\u0645\u064a\u0643\u0633","mimix","\u0627\u0648\u0646\u064a\u0631\u0648","oniro"],t.s)
B.av=s(["\u0627\u064a\u062f\u064a\u062a\u0627","edita"],t.s)
B.bq=new A.az(B.aB,B.av)
B.ad=s(["\u0627\u0631\u064a\u0627\u0644","ariel","\u062a\u0627\u064a\u062f","tide","\u0628\u0648\u0646\u0643\u0633","bonux","\u062f\u0627\u0648\u0646\u064a","downy","\u0641\u064a\u0631\u064a","fairy","\u0628\u0627\u0645\u0628\u0631\u0632","pampers","\u0628\u0627\u0646\u062a\u064a\u0646","pantene","\u0647\u064a\u062f \u0627\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632","head shoulders","\u0627\u0648\u0644\u0648\u064a\u0632","always","\u062c\u064a\u0644\u064a\u062a","gillette"],t.s)
B.ak=s(["\u0628\u0631\u0648\u0643\u062a\u0631","p g"],t.s)
B.bo=new A.az(B.ad,B.ak)
B.ae=s(["\u0639\u0627\u0641\u064a\u0647","afia","\u0647\u0646\u0627\u062f\u064a","hanadi","\u0645\u0643\u0631\u0648\u0646\u062a\u0648","macaronto"],t.s)
B.at=s(["\u0635\u0627\u0641\u0648\u0644\u0627","savola"],t.s)
B.bt=new A.az(B.ae,B.at)
B.ax=s(["\u0641\u0644\u0627\u0641\u064a","fluffy","\u0641\u0627\u064a\u0646 \u0643\u064a\u0631","fine care"],t.s)
B.ac=s(["\u0641\u0627\u064a\u0646","fine"],t.s)
B.bu=new A.az(B.ax,B.ac)
B.aq=s(["\u0628\u064a\u062a\u064a","beyti","\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627","tropicana"],t.s)
B.ag=s(["\u0627\u0644\u0645\u0631\u0627\u0639\u064a","almarai"],t.s)
B.bs=new A.az(B.aq,B.ag)
B.ah=s(["\u062f\u0648\u0645\u062a\u064a","domty"],t.s)
B.bm=new A.az(B.i,B.ah)
B.aE=s(["\u0643\u0631\u0627\u0641\u062a","kraft"],t.s)
B.ar=s(["\u0647\u0627\u064a\u0646\u0632","heinz"],t.s)
B.bv=new A.az(B.aE,B.ar)
B.ai=s(["\u0627\u0644\u062f\u0631\u0647","\u062f\u0631\u0647","dorra","durra","\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648","seyidoglu"],t.s)
B.as=s(["\u0634\u0648\u0645\u0627\u0646","shoman","shouman"],t.s)
B.bk=new A.az(B.ai,B.as)
B.ay=s(["\u0643\u0644\u0648\u0631\u0643\u0633","clorox","\u0642\u0648\u062f\u064a","goody","\u0647\u0627\u0631\u0641\u0633\u062a","harvest","\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632","\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627","americana","\u062c\u0647\u064a\u0646\u0647","juhayna","\u0644\u0645\u0627\u0631","lamar","\u0627\u0644\u0636\u062d\u064a","\u0643\u0627\u062f\u0628\u0648\u0631\u064a","cadbury","\u0627\u0648\u0631\u064a\u0648","oreo"],t.s)
B.bl=new A.az(B.ay,B.i)
B.aG=s([B.bp,B.bn,B.br,B.bq,B.bo,B.bt,B.bu,B.bs,B.bm,B.bv,B.bk,B.bl],A.a8("G<+brands,company(m<a>,m<a>)>"))
B.aH=s(["\u0628\u062a\u062b\u0646\u064a","\u062c\u062d\u062e","\u062f\u0630","\u0631\u0632","\u0633\u0634","\u0635\u0636","\u0637\u0638","\u0639\u063a","\u0641\u0642"],t.s)
B.w=new A.ao(5,"notReceipt")
B.E=new A.ao(6,"unreadable")
B.F=new A.ao(7,"incomplete")
B.G=new A.ao(8,"handwritten")
B.H=new A.ao(9,"tampered")
B.z=new A.ao(10,"screenCapture")
B.A=new A.ao(11,"wrongChain")
B.B=new A.ao(12,"wrongBranch")
B.C=new A.ao(13,"outOfDate")
B.n=new A.ao(14,"noProducts")
B.o=new A.ao(15,"belowMinimum")
B.D=new A.ao(18,"promoNotMet")
B.h={ar:0,en:1,hi:2}
B.aI=new A.L(B.h,["\u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u064a\u0633\u062a \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631","Not a cashier receipt","\u092f\u0939 \u0915\u0948\u0936\u093f\u092f\u0930 \u0915\u0940 \u0930\u0938\u0940\u0926 \u0928\u0939\u0940\u0902 \u0939\u0948"],t.w)
B.aQ=new A.L(B.h,["\u0635\u0648\u0651\u0631 \u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0645\u0646 \u0627\u0644\u0645\u0627\u0643\u064a\u0646\u0629.","Photograph the printed cashier (POS) receipt.","\u0915\u0948\u0936\u093f\u092f\u0930 \u092e\u0936\u0940\u0928 \u0938\u0947 \u091b\u092a\u0940 \u0930\u0938\u0940\u0926 \u0915\u0940 \u092b\u094b\u091f\u094b \u0916\u0940\u0902\u091a\u0947\u0902\u0964"],t.w)
B.k=new A.ep(0,"retake")
B.bC=new A.aG(B.aI,B.aQ,B.k)
B.b1=new A.L(B.h,["\u0627\u0644\u0635\u0648\u0631\u0629 \u063a\u064a\u0631 \u0648\u0627\u0636\u062d\u0629","Photo is not clear","\u092b\u094b\u091f\u094b \u0938\u093e\u092b\u093c \u0928\u0939\u0940\u0902 \u0939\u0948"],t.w)
B.b_=new A.L(B.h,["\u0635\u0648\u0651\u0631 \u0645\u0631\u0629 \u0623\u062e\u0631\u0649 \u0641\u064a \u0625\u0636\u0627\u0621\u0629 \u062c\u064a\u062f\u0629 \u0648\u0628\u062f\u0648\u0646 \u0627\u0647\u062a\u0632\u0627\u0632.","Retake in good light and hold the phone steady.","\u0905\u091a\u094d\u091b\u0940 \u0930\u094b\u0936\u0928\u0940 \u092e\u0947\u0902, \u092b\u094b\u0928 \u0915\u094b \u0938\u094d\u0925\u093f\u0930 \u0930\u0916\u0915\u0930 \u092b\u093f\u0930 \u0938\u0947 \u092b\u094b\u091f\u094b \u0916\u0940\u0902\u091a\u0947\u0902\u0964"],t.w)
B.bG=new A.aG(B.b1,B.b_,B.k)
B.aY=new A.L(B.h,["\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u063a\u064a\u0631 \u0643\u0627\u0645\u0644\u0629 \u0641\u064a \u0627\u0644\u0635\u0648\u0631\u0629","Receipt is cut off","\u092b\u094b\u091f\u094b \u092e\u0947\u0902 \u0930\u0938\u0940\u0926 \u092a\u0942\u0930\u0940 \u0928\u0939\u0940\u0902 \u0939\u0948"],t.w)
B.aW=new A.L(B.h,["\u0627\u0638\u0647\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0643\u0627\u0645\u0644\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0644\u0644\u0623\u0633\u0641\u0644 (\u0623\u0648 \u0635\u0648\u0651\u0631\u0647\u0627 \u0639\u0644\u0649 \u062c\u0632\u0623\u064a\u0646).","Show the whole receipt top to bottom (or shoot it in two parts).","\u090a\u092a\u0930 \u0938\u0947 \u0928\u0940\u091a\u0947 \u0924\u0915 \u092a\u0942\u0930\u0940 \u0930\u0938\u0940\u0926 \u0926\u093f\u0916\u093e\u090f\u0901 (\u092f\u093e \u0926\u094b \u0939\u093f\u0938\u094d\u0938\u094b\u0902 \u092e\u0947\u0902 \u092b\u094b\u091f\u094b \u0916\u0940\u0902\u091a\u0947\u0902)\u0964"],t.w)
B.bD=new A.aG(B.aY,B.aW,B.k)
B.aP=new A.L(B.h,["\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f","Handwritten receipt","\u0939\u093e\u0925 \u0938\u0947 \u0932\u093f\u0916\u0940 \u0930\u0938\u0940\u0926"],t.w)
B.aR=new A.L(B.h,["\u0627\u0644\u0645\u0642\u0628\u0648\u0644 \u0641\u0642\u0637 \u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639.","Only printed cashier receipts are accepted.","\u0915\u0947\u0935\u0932 \u0915\u0948\u0936\u093f\u092f\u0930 \u092e\u0936\u0940\u0928 \u0938\u0947 \u091b\u092a\u0940 \u0930\u0938\u0940\u0926 \u0938\u094d\u0935\u0940\u0915\u093e\u0930 \u0939\u094b\u0924\u0940 \u0939\u0948\u0964"],t.w)
B.bH=new A.aG(B.aP,B.aR,B.k)
B.aN=new A.L(B.h,["\u064a\u0648\u062c\u062f \u062a\u0639\u062f\u064a\u0644 \u0623\u0648 \u0634\u0637\u0628 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629","Receipt looks edited","\u0930\u0938\u0940\u0926 \u092e\u0947\u0902 \u092c\u0926\u0932\u093e\u0935 \u092f\u093e \u0915\u093e\u091f-\u091b\u093e\u0901\u091f \u0939\u0948"],t.w)
B.b3=new A.L(B.h,["\u0627\u0633\u062a\u062e\u062f\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0623\u0635\u0644\u064a\u0629 \u0628\u062f\u0648\u0646 \u0623\u064a \u062a\u0639\u062f\u064a\u0644.","Use the original receipt without any edits.","\u092c\u093f\u0928\u093e \u0915\u093f\u0938\u0940 \u092c\u0926\u0932\u093e\u0935 \u0935\u093e\u0932\u0940 \u0905\u0938\u0932\u0940 \u0930\u0938\u0940\u0926 \u0915\u093e \u0907\u0938\u094d\u0924\u0947\u092e\u093e\u0932 \u0915\u0930\u0947\u0902\u0964"],t.w)
B.bz=new A.aG(B.aN,B.b3,B.k)
B.aO=new A.L(B.h,["\u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629","Photo taken of a screen","\u092b\u094b\u091f\u094b \u0915\u093f\u0938\u0940 \u0938\u094d\u0915\u094d\u0930\u0940\u0928 \u0938\u0947 \u0932\u0940 \u0917\u0908 \u0939\u0948"],t.w)
B.aX=new A.L(B.h,["\u0635\u0648\u0651\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0631\u0642\u064a\u0629 \u0627\u0644\u0623\u0635\u0644\u064a\u0629 \u0645\u0628\u0627\u0634\u0631\u0629.","Photograph the original paper receipt.","\u0905\u0938\u0932\u0940 \u0915\u093e\u0917\u091c\u093c\u0940 \u0930\u0938\u0940\u0926 \u0915\u0940 \u0938\u0940\u0927\u0947 \u092b\u094b\u091f\u094b \u0916\u0940\u0902\u091a\u0947\u0902\u0964"],t.w)
B.bA=new A.aG(B.aO,B.aX,B.k)
B.aK=new A.L(B.h,["\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0646 \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0627\u0631\u0643\u0629","Store chain not in this offer","\u092f\u0939 \u0938\u094d\u091f\u094b\u0930 \u091a\u0947\u0928 \u0911\u092b\u093c\u0930 \u092e\u0947\u0902 \u0936\u093e\u092e\u093f\u0932 \u0928\u0939\u0940\u0902 \u0939\u0948"],t.w)
B.aU=new A.L(B.h,["\u0627\u0644\u0639\u0631\u0636 \u0635\u0627\u0644\u062d \u0641\u0642\u0637 \u0641\u064a \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u062d\u062f\u062f\u0629 \u0628\u0627\u0644\u062d\u0645\u0644\u0629.","The offer is valid only at the campaign's store chains.","\u0911\u092b\u093c\u0930 \u0915\u0947\u0935\u0932 \u0905\u092d\u093f\u092f\u093e\u0928 \u0915\u0940 \u0924\u092f \u0938\u094d\u091f\u094b\u0930 \u091a\u0947\u0928 \u092e\u0947\u0902 \u092e\u093e\u0928\u094d\u092f \u0939\u0948\u0964"],t.w)
B.m=new A.ep(2,"close")
B.bE=new A.aG(B.aK,B.aU,B.m)
B.b2=new A.L(B.h,["\u0627\u0644\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0627\u0631\u0643 \u0641\u064a \u0627\u0644\u0639\u0631\u0636","Branch not in this offer","\u092f\u0939 \u0936\u093e\u0916\u093e \u0911\u092b\u093c\u0930 \u092e\u0947\u0902 \u0936\u093e\u092e\u093f\u0932 \u0928\u0939\u0940\u0902 \u0939\u0948"],t.w)
B.aJ=new A.L(B.h,["\u062a\u0623\u0643\u062f \u0623\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0646 \u0623\u062d\u062f \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629.","Make sure the receipt is from an approved branch.","\u091c\u093e\u0901\u091a \u0932\u0947\u0902 \u0915\u093f \u0930\u0938\u0940\u0926 \u0915\u093f\u0938\u0940 \u0936\u093e\u092e\u093f\u0932 \u0936\u093e\u0916\u093e \u0915\u0940 \u0939\u0948\u0964"],t.w)
B.bx=new A.aG(B.b2,B.aJ,B.m)
B.b0=new A.L(B.h,["\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u062e\u0627\u0631\u062c \u0641\u062a\u0631\u0629 \u0627\u0644\u0639\u0631\u0636","Receipt date is outside the offer","\u0930\u0938\u0940\u0926 \u0915\u0940 \u0924\u093e\u0930\u0940\u0916 \u0911\u092b\u093c\u0930 \u0915\u0940 \u0905\u0935\u0927\u093f \u0938\u0947 \u092c\u093e\u0939\u0930 \u0939\u0948"],t.w)
B.aT=new A.L(B.h,["\u0627\u0644\u0645\u0642\u0628\u0648\u0644 \u0641\u0642\u0637 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u062e\u0644\u0627\u0644 \u0641\u062a\u0631\u0629 \u0627\u0644\u062d\u0645\u0644\u0629.","Only receipts dated within the campaign are accepted.","\u0915\u0947\u0935\u0932 \u0905\u092d\u093f\u092f\u093e\u0928 \u0915\u0940 \u0905\u0935\u0927\u093f \u0915\u0940 \u0930\u0938\u0940\u0926\u0947\u0902 \u0938\u094d\u0935\u0940\u0915\u093e\u0930 \u0939\u094b\u0924\u0940 \u0939\u0948\u0902\u0964"],t.w)
B.bF=new A.aG(B.b0,B.aT,B.m)
B.aZ=new A.L(B.h,["\u0644\u0627 \u062a\u0648\u062c\u062f \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629","No offer products on the receipt","\u0930\u0938\u0940\u0926 \u092e\u0947\u0902 \u0911\u092b\u093c\u0930 \u0915\u0947 \u0909\u0924\u094d\u092a\u093e\u0926 \u0928\u0939\u0940\u0902 \u0939\u0948\u0902"],t.w)
B.aM=new A.L(B.h,["\u062a\u0623\u0643\u062f \u0623\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u062a\u062d\u062a\u0648\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0634\u0627\u0631\u0643\u0629.","Check the receipt contains the brand's products.","\u091c\u093e\u0901\u091a \u0932\u0947\u0902 \u0915\u093f \u0930\u0938\u0940\u0926 \u092e\u0947\u0902 \u0915\u0902\u092a\u0928\u0940 \u0915\u0947 \u0936\u093e\u092e\u093f\u0932 \u0909\u0924\u094d\u092a\u093e\u0926 \u0939\u0948\u0902\u0964"],t.w)
B.bB=new A.aG(B.aZ,B.aM,B.k)
B.b4=new A.L(B.h,["\u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0623\u0642\u0644 \u0645\u0646 \u0627\u0644\u0645\u0637\u0644\u0648\u0628","Purchase is below the minimum","\u0916\u0930\u0940\u0926\u093e\u0930\u0940 \u0928\u094d\u092f\u0942\u0928\u0924\u092e \u0930\u093e\u0936\u093f \u0938\u0947 \u0915\u092e \u0939\u0948"],t.w)
B.aS=new A.L(B.h,["\u064a\u062d\u062a\u0627\u062c \u0627\u0644\u0639\u0645\u064a\u0644 \u0644\u0625\u0636\u0627\u0641\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u062d\u062a\u0649 \u064a\u0635\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649.","The customer needs to buy more to reach the minimum.","\u0928\u094d\u092f\u0942\u0928\u0924\u092e \u0930\u093e\u0936\u093f \u0924\u0915 \u092a\u0939\u0941\u0901\u091a\u0928\u0947 \u0915\u0947 \u0932\u093f\u090f \u0917\u094d\u0930\u093e\u0939\u0915 \u0915\u094b \u0914\u0930 \u0909\u0924\u094d\u092a\u093e\u0926 \u0932\u0947\u0928\u0947 \u0939\u094b\u0902\u0917\u0947\u0964"],t.w)
B.by=new A.aG(B.b4,B.aS,B.m)
B.aL=new A.L(B.h,["\u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u063a\u064a\u0631 \u0645\u0643\u062a\u0645\u0644\u0629","Offer conditions not met","\u0911\u092b\u093c\u0930 \u0915\u0940 \u0936\u0930\u094d\u0924\u0947\u0902 \u092a\u0942\u0930\u0940 \u0928\u0939\u0940\u0902 \u0939\u0941\u0908\u0902"],t.w)
B.aV=new A.L(B.h,["\u0631\u0627\u062c\u0639 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0645\u0637\u0644\u0648\u0628\u0629 \u0644\u0644\u0639\u0631\u0636.","Check the required items and quantities.","\u0911\u092b\u093c\u0930 \u0915\u0947 \u0932\u093f\u090f \u091c\u093c\u0930\u0942\u0930\u0940 \u0909\u0924\u094d\u092a\u093e\u0926 \u0914\u0930 \u092e\u093e\u0924\u094d\u0930\u093e \u091c\u093e\u0901\u091a\u0947\u0902\u0964"],t.w)
B.bw=new A.aG(B.aL,B.aV,B.m)
B.b5=new A.cN([B.w,B.bC,B.E,B.bG,B.F,B.bD,B.G,B.bH,B.H,B.bz,B.z,B.bA,B.A,B.bE,B.B,B.bx,B.C,B.bF,B.n,B.bB,B.o,B.by,B.D,B.bw],A.a8("cN<ao,aG>"))
B.bi={server_failed:0}
B.b6=new A.L(B.bi,[!0],t.ff)
B.ch=new A.L(B.v,[],t.w)
B.P=new A.L(B.v,[],t.ff)
B.b7=new A.L(B.v,[],A.a8("L<@,@>"))
B.bI=new A.b7([8,12,13,14],A.a8("b7<c>"))
B.b8={"\u0634\u0631\u0627\u0621":0,"\u0639\u0631\u0636":1,"\u0645\u0646":2,"\u0642\u0637\u0639\u0629":3,"\u0642\u0637\u0639":4,"\u0639\u0644\u0628\u0629":5,"\u0639\u0628\u0648\u0629":6,"\u0639\u062f\u062f":7,"\u0645\u0639":8,"\u0639\u0644\u0649":9,"\u0641\u064a":10,"\u0627\u0648":11,or:12,and:13,"\u0645\u0644":14,ml:15,"\u062c\u0631\u0627\u0645":16,"\u062c\u0645":17,g:18,gm:19,"\u0643\u064a\u0644\u0648":20,"\u0643\u062c\u0645":21,kg:22,"\u0627\u0633\u0646\u0627\u0646":23,"\u0623\u0633\u0646\u0627\u0646":24,"\u0633\u0646\u0627\u0646":25,"\u0645\u0639\u062c\u0648\u0646":26,"\u0641\u0631\u0634\u0627\u0629":27,"\u0639\u0646\u0627\u064a\u0629":28,"\u062d\u0631\u064a\u0645\u064a":29,"\u062d\u0631\u064a\u0645\u0649":30,"\u0631\u062c\u0627\u0644\u064a":31,"\u0631\u062c\u0627\u0644":32,"\u0646\u0633\u0627\u0626\u064a":33,"\u0646\u0633\u0627\u0626\u0649":34,"\u0628\u0646\u0627\u062a\u064a":35,"\u0627\u0637\u0641\u0627\u0644":36,"\u0623\u0637\u0641\u0627\u0644":37,"\u062c\u062f\u064a\u062f":38,"\u0642\u062f\u064a\u0645":39,"\u0634\u0643\u0644":40,"\u0627\u0648\u0646":41,"\u0623\u0648\u0646":42,on:43,"\u0645\u0632\u064a\u0644":44,"\u0639\u0631\u0642":45,"\u0645\u0646\u062a\u062c\u0627\u062a":46,"\u0645\u0646\u062a\u062c":47,"\u0635\u0646\u0641":48,"\u0627\u0635\u0646\u0627\u0641":49,"\u0623\u0635\u0646\u0627\u0641":50,"\u0628\u0627\u0631\u0643\u0648\u062f":51,"\u0628\u0627\u0631":52}
B.p=new A.aE(B.b8,53,t.P)
B.b9={"\u0627\u0633\u0648\u0627\u0642":0,"\u0633\u0648\u0642":1,"\u0641\u062a\u062d":2,"\u0627\u0644\u0644\u0647":3,"\u0644\u0644\u062c\u0645\u0644\u0647":4,"\u0643\u0627\u0631\u0641\u0648\u0631":5,"\u0633\u0628\u064a\u0646\u0633":6,"\u0632\u0647\u0631\u0627\u0646":7,"\u0643\u0627\u0632\u064a\u0648\u0646":8,"\u0628\u064a\u0645":9,"\u0647\u0627\u064a\u0628\u0631":10,"\u0633\u0648\u0628\u0631":11,"\u0645\u0627\u0631\u0643\u062a":12,"\u0633\u0644\u0633\u0644\u0647":13,"\u0641\u0631\u0639":14,"\u0645\u0641\u0631\u0639":15,fathalla:16,fatha:17,gomla:18,carrefour:19,spinneys:20,store:21,branch:22,pos:23}
B.bJ=new A.aE(B.b9,24,t.P)
B.bd={"\u0627":0,"\u0648":1,"\u064a":2}
B.bK=new A.aE(B.bd,3,t.P)
B.ba={"\u062a\u0631\u064a\u0632\u064a\u0645\u064a":0,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627":1,"\u0627\u0643\u0633":2,"\u0643\u0644\u064a\u0631":3,"\u0635\u0646\u0633\u064a\u0644\u0643":4,"\u062f\u0648\u0641":5,"\u0644\u0648\u0643\u0633":6,"\u0644\u0627\u064a\u0641\u0628\u0648\u064a":7,"\u0633\u064a\u062c\u0646\u0627\u0644":8,"\u0641\u0627\u0632\u0644\u064a\u0646":9,"\u0643\u0644\u0648\u0633 \u0627\u0628":10,"\u0643\u0644\u0648\u0633\u0627\u0628":11,"\u0627\u0644\u0636\u062d\u0649":12,"\u0627\u0644\u0636\u062d\u064a":13,"\u0627\u0644\u0635\u062d\u064a":14,"\u0627\u0644\u0635\u062d\u0649":15,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":16,"\u0627\u0644\u0645\u0631\u0627\u0639\u0649":17,almarai:18,"\u0634\u0648\u0645\u0627\u0646":19,shoman:20,shouman:21,"\u0627\u0644\u062f\u0631\u0647":22,"\u0627\u0644\u062f\u0631\u0629":23,"\u062f\u0631\u0647":24,"\u062f\u0631\u0629":25,dorra:26,"\u0647\u0627\u064a\u0646\u0632":27,heinz:28,"\u0642\u0648\u062f\u064a":29,"\u0642\u0648\u062f\u0649":30,goody:31,"\u0647\u0627\u0631\u0641\u0633\u062a":32,harvest:33,"\u0643\u064a\u062a \u0643\u0627\u062a":34,"\u0643\u064a\u062a":35,kitkat:36,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f":37,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f":38,"nescafe gold":39,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647":40,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629":41,nescafe:42,"\u062c\u0648\u0644\u062f":43,gold:44,"\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648":45,cappuccino:46,"\u0627\u0633\u0628\u0631\u0633\u0648":47,espresso:48,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643":49,cerelac:50,"\u0627\u063326":51,"\u0627\u0633-26":52,s26:53,"s-26":54,"\u0628\u0631\u0648\u062c\u0631\u0633":55,"\u0628\u0631\u0648\u0645\u064a\u0644":56,"\u0646\u0633\u0643\u0648\u064a\u0643":57,nesquik:58,"\u0646\u0633\u062a\u0644\u0647":59,"\u0646\u0633\u062a\u0644\u0629":60,"\u0646\u0633\u0644\u0647":61,nestle:62}
B.x=new A.aE(B.ba,63,t.P)
B.bc={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631":3,"\u062c":4,g:5,gm:6,gr:7,grm:8,"\u0645\u0644":9,ml:10,"\u0644\u062a\u0631":11,l:12}
B.R=new A.aE(B.bc,13,t.P)
B.bb={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631\u0627":3,"\u062c\u0631":4,"\u062c":5,g:6,gm:7,gr:8,grm:9,"\u0645\u0644":10,ml:11,"\u0644\u062a\u0631":12,l:13}
B.S=new A.aE(B.bb,14,t.P)
B.bg={"\u0642":0,"\u0642\u0637\u0639":1,"\u0642\u0637\u0639\u0647":2}
B.I=new A.aE(B.bg,3,t.P)
B.bj=new A.ao(31,"generic")
B.bL=new A.b7([B.o,B.n,B.D,B.bj],A.a8("b7<ao>"))
B.T=new A.b7(["6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.B)
B.U=new A.b7(["6221155611154","6221155611093"],t.B)
B.bh={"\u0646\u0633\u062a\u0644\u0647":0,"\u0646\u0633\u062a\u0644\u0629":1,"\u0646\u0633\u0644\u0647":2,nestle:3,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631":4,unilever:5,"\u0627\u0644\u0636\u062d\u0649":6,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":7,almarai:8,"\u0647\u0627\u064a\u0646\u0632":9,heinz:10}
B.V=new A.aE(B.bh,11,t.P)
B.be={"\u0645\u0635\u0631\u064a":0,"\u0645\u0635\u0631\u0649":1,"\u0641\u0627\u062e\u0631":2,"\u0645\u0645\u062a\u0627\u0632":3,"\u0633\u0627\u062f\u0629":4,"\u0633\u0627\u062f\u0647":5,"\u0637\u0628\u064a\u0639\u064a":6,"\u0637\u0628\u064a\u0639\u0649":7,"\u0627\u0635\u0644\u064a":8,"\u0627\u0635\u0644\u0649":9,"\u0646\u0642\u064a":10,"\u0646\u0642\u0649":11,"\u0639\u0627\u062f\u064a":12,"\u0639\u0627\u062f\u0649":13,"\u0627\u0628\u064a\u0636":14,"\u0628\u0644\u062f\u064a":15,"\u0628\u0644\u062f\u0649":16}
B.W=new A.aE(B.be,17,t.P)
B.bM=new A.b7(["6221155611154","6221155611093","6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.B)
B.bf={"\u0645\u064a\u0646\u064a":0,"\u0645\u064a\u0646\u064a\u0632":1}
B.bN=new A.aE(B.bf,2,t.P)
B.bO=A.be("vz")
B.bP=A.be("vA")
B.bQ=A.be("qu")
B.bR=A.be("qv")
B.bS=A.be("qx")
B.bT=A.be("qy")
B.bU=A.be("qz")
B.bV=A.be("l")
B.bW=A.be("rX")
B.bX=A.be("rY")
B.bY=A.be("rZ")
B.bZ=A.be("t_")
B.c_=new A.V(B.f,A.uo(),t.ek)
B.c0=new A.V(B.f,A.uk(),A.a8("V<bb(o,H,o,aK,~(bb))>"))
B.c1=new A.V(B.f,A.us(),A.a8("V<0^(1^)(o,H,o,0^(1^))<l?,l?>>"))
B.c2=new A.V(B.f,A.ul(),A.a8("V<bb(o,H,o,aK,~())>"))
B.c3=new A.V(B.f,A.um(),A.a8("V<aC?(o,H,o,l,ap?)>"))
B.c4=new A.V(B.f,A.un(),A.a8("V<o(o,H,o,ez?,A<l?,l?>?)>"))
B.c5=new A.V(B.f,A.up(),A.a8("V<~(o,H,o,a)>"))
B.c6=new A.V(B.f,A.ur(),A.a8("V<0^()(o,H,o,0^())<l?>>"))
B.c7=new A.V(B.f,A.ut(),A.a8("V<0^(o,H,o,0^())<l?>>"))
B.c8=new A.V(B.f,A.uu(),A.a8("V<0^(o,H,o,0^(1^,2^),1^,2^)<l?,l?,l?>>"))
B.c9=new A.V(B.f,A.uv(),A.a8("V<0^(o,H,o,0^(1^),1^)<l?,l?>>"))
B.ca=new A.V(B.f,A.uw(),A.a8("V<~(o,H,o,~())>"))
B.cb=new A.V(B.f,A.uq(),A.a8("V<0^(1^,2^)(o,H,o,0^(1^,2^))<l?,l?,l?>>"))
B.cc=new A.eT(null,null,null,null,null,null,null,null,null,null,null,null,null)})();(function staticFields(){$.l8=null
$.b_=A.d([],A.a8("G<l>"))
$.nV=null
$.h7=0
$.cq=A.tW()
$.ns=null
$.nr=null
$.p5=null
$.p_=null
$.pd=null
$.lJ=null
$.lO=null
$.n9=null
$.lc=A.d([],A.a8("G<m<l>?>"))
$.cE=null
$.dD=null
$.dE=null
$.n0=!1
$.S=B.f
$.ld=null
$.o_=A.va()
$.nY=80
$.hb=A.K(t.N,t.I)
$.hG=null
$.ik=function(){var s=t.N
return A.K(s,s)}()
$.iB=A.K(t.N,t.cq)
$.mk=function(){var s=t.N
return A.K(s,s)}()})();(function lazyInitializers(){var s=hunkHelpers.lazyFinal
s($,"vH","pl",()=>A.p4("_$dart_dartClosure"))
s($,"vG","me",()=>A.p4("_$dart_dartClosure_dartJSInterop"))
s($,"wa","pI",()=>A.d([new J.e0()],A.a8("G<d8>")))
s($,"vV","pu",()=>A.bs(A.kO({
toString:function(){return"$receiver$"}})))
s($,"vW","pv",()=>A.bs(A.kO({$method$:null,
toString:function(){return"$receiver$"}})))
s($,"vX","pw",()=>A.bs(A.kO(null)))
s($,"vY","px",()=>A.bs(function(){var $argumentsExpr$="$arguments$"
try{null.$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"w0","pA",()=>A.bs(A.kO(void 0)))
s($,"w1","pB",()=>A.bs(function(){var $argumentsExpr$="$arguments$"
try{(void 0).$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"w_","pz",()=>A.bs(A.oo(null)))
s($,"vZ","py",()=>A.bs(function(){try{null.$method$}catch(r){return r.message}}()))
s($,"w3","pD",()=>A.bs(A.oo(void 0)))
s($,"w2","pC",()=>A.bs(function(){try{(void 0).$method$}catch(r){return r.message}}()))
s($,"w4","ng",()=>A.t0())
s($,"w5","pE",()=>{var r=t.z
return A.nL(r,r)})
s($,"w7","mf",()=>A.nc(B.bV))
s($,"vT","cd",()=>{A.qR()
return $.h7})
s($,"w8","pG",()=>Symbol("jsBoxedDartObjectProperty"))
s($,"wg","pN",()=>{var r="\u0643\u064a\u062a \u0643\u0627\u062a (KitKat)",q="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f (Nescafe Gold)",p="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 (Nescafe)",o="\u0633\u064a\u0631\u064a\u0644\u0627\u0643 (Cerelac)",n="\u0646\u0633\u0643\u0648\u064a\u0643 (Nesquik)",m="\u062f\u064a\u0641\u0627\u062a\u0648\u0644 (Divatol)",l="\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643 (Maxel Magic)",k="\u0641\u0644\u0641\u064a\u062a\u0627 (Velveta)",j="\u0633\u064a\u062f \u0645\u0646\u0638\u0641 (Speed / Sayed)",i="\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633 (Super Max)",h="\u0643\u0644\u0648\u0633 \u0627\u0628 (Closeup)",g="\u0631\u064a\u0643\u0633\u0648\u0646\u0627 (Rexona)",f="\u0635\u0627\u0646\u0633\u064a\u0644\u0643 (Sunsilk)",e="\u062a\u0631\u064a\u0632\u064a\u0645\u064a (Tresemme)",d="\u0644\u0627\u064a\u0641 \u0628\u0648\u064a (Lifebuoy)",c="\u062a\u0648\u064a\u0646\u0643\u064a\u0632 (Twinkies)",b="\u0628\u064a\u0643 \u0631\u0648\u0644\u0632 (Bake Rolz)",a="\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633 (Bake Stix)",a0="\u0628\u0627\u0645\u0628\u0631\u0632 (Pampers)",a1="\u0628\u0627\u0646\u062a\u064a\u0646 (Pantene)",a2="\u0647\u064a\u062f \u0622\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632 (Head & Shoulders)",a3="\u062c\u064a\u0644\u064a\u062a (Gillette)",a4="\u0623\u0648\u0631\u0627\u0644 \u0628\u064a (Oral-B)",a5="\u0627\u0644\u0645\u0644\u0643\u0629 (El Maleka)",a6="\u0627\u0644\u0645\u0637\u0628\u062e (El Matbakh)",a7="\u0645\u0643\u0631\u0648\u0646\u062a\u0648 (Macaronto)",a8="\u0628\u064a\u0628\u064a \u0641\u0627\u064a\u0646 (Baby Fine)",a9="\u0641\u0627\u064a\u0646 \u0643\u064a\u0631 (Fine Care)",b0="\u0627\u0644\u0645\u0631\u0627\u0639\u064a (Almarai)",b1="\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627 (Tropicana)",b2="\u062f\u0648\u0645\u062a\u064a \u0628\u0644\u0633 (Domty Plus)",b3="\u062f\u0648\u0645\u062a\u064a \u0633\u0627\u0646\u062f\u0648\u062a\u0634 (Domty Sandwich)",b4="\u0627\u0644\u062f\u0631\u0629 (Al-Durra)",b5="\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648 (Seyidoglu)",b6=t.s
return A.a2(["\u0646\u0633\u062a\u0644\u0647",A.d([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"nestle",A.d([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"\u0627\u062f\u0643\u0648",A.d(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"adco",A.d(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631",A.d(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"unilever",A.d(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"\u0625\u064a\u062f\u064a\u062a\u0627",A.d(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"edita",A.d(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"\u0628\u0631\u0648\u0643\u062a\u0631",A.d(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"p&g",A.d(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"\u0635\u0627\u0641\u0648\u0644\u0627",A.d(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"savola",A.d(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"\u0641\u0627\u064a\u0646",A.d(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"fine",A.d(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"\u0627\u0644\u0645\u0631\u0627\u0639\u064a",A.d([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"almarai",A.d([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"\u062f\u0648\u0645\u062a\u064a",A.d(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"domty",A.d(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"\u0647\u0627\u064a\u0646\u0632",A.d(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"heinz",A.d(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"\u0634\u0648\u0645\u0627\u0646",A.d(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"shoman",A.d(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"\u0627\u0644\u062f\u0631\u0629",A.d([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6),"dorra",A.d([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6)],t.N,t.u)})
s($,"vN","pp",()=>A.f("(\\d{2,4})\\s*(\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml|\u062c\u0631\u0627\u0645|g|\u0644\u062a\u0631|l)\\b",!0,!1))
s($,"vO","pq",()=>A.f("\\b(1000|900|750|700|650|600|550|450|400|360|350|250|220|200|190|180|150)\\b",!0,!1))
s($,"vM","nf",()=>new A.l())
s($,"vJ","pn",()=>A.f("^(\\d+)[.,](\\d{2})$",!0,!1))
s($,"vK","po",()=>A.f("^\\d{4,7}$",!0,!1))
s($,"vI","pm",()=>A.f("^(.*[^\\d.,\\s])\\s*?(\\d+)(?:[.,](\\d{2}))?$",!0,!1))
s($,"vR","pt",()=>A.f(",\\s*(?:[}\\]]|$)",!0,!1))
s($,"vE","a6",()=>A.f("\\d",!0,!1))
s($,"vB","pi",()=>A.f("\\d+(?:\\.\\d+)?",!0,!1))
s($,"vF","pk",()=>A.f("^(\\d+(?:\\.\\d+)?)([^\\d.]*)$",!0,!1))
s($,"vC","pj",()=>A.f("^\\d+$",!0,!1))
s($,"vD","ne",()=>A.f("\\d\\s*\u0642\\s*\\+",!0,!1))
s($,"wb","pJ",()=>{var r,q,p=t.S
p=A.K(p,p)
for(r=0;r<9;)for(q=A.nH(B.aH[r]),q=q.gv(q),++r;q.l();)p.m(0,q.gp(),r)
return p})
s($,"w9","pH",()=>A.f("^(\\d+)([^\\d]*)$",!0,!1))
s($,"wf","cJ",()=>{var r=A.nH("\u0627\u0648\u064a\u0647")
return r.ek(r)})
s($,"wc","pK",()=>A.f("([0-9\u0660-\u0669]\\s*(?:\u0642|\u0642\u0637\u0639|\u0642\u0637\u0639\u0629|\u0642\u0637\u0639\u0647))\\s+[1-9\u0661-\u0669]\\s*$",!0,!1))
s($,"vP","pr",()=>A.f("\\p{L}",!0,!0))
s($,"we","pM",()=>A.f("^\\d{12}$",!0,!1))
s($,"w6","pF",()=>A.f("^\\d{13}$",!0,!1))
s($,"vQ","ps",()=>A.f("(^|\\+)(\\s*)trans(?:action)?\\s*(?:no|num|number|id)?[\\s.:#-]*(?=[\\d\\u0660-\\u0669\\u06F0-\\u06F9])",!1,!1))
s($,"wd","pL",()=>A.f("(?:^|\\s)(\\d{1,2}):(\\d{2})(?::\\d{2})?\\s*(am|pm|a\\.m\\.|p\\.m\\.|\u0635|\u0645)?$",!0,!1))})();(function nativeSupport(){!function(){var s=function(a){var m={}
m[a]=1
return Object.keys(hunkHelpers.convertToFastObject(m))[0]}
v.getIsolateTag=function(a){return s("___dart_"+a+v.isolateTag)}
var r="___dart_isolate_tags_"
var q=Object[r]||(Object[r]=Object.create(null))
var p="_ZxYxX"
for(var o=0;;o++){var n=s(p+"_"+o+"_")
if(!(n in q)){q[n]=1
v.isolateTag=n
break}}v.dispatchPropertyName=v.getIsolateTag("dispatch_record")}()
hunkHelpers.setOrUpdateInterceptorsByTag({ArrayBuffer:A.cn,SharedArrayBuffer:A.cn,ArrayBufferView:A.d_,DataView:A.e5,Float32Array:A.e6,Float64Array:A.e7,Int16Array:A.e8,Int32Array:A.e9,Int8Array:A.ea,Uint16Array:A.eb,Uint32Array:A.ec,Uint8ClampedArray:A.d0,CanvasPixelArray:A.d0,Uint8Array:A.ed})
hunkHelpers.setOrUpdateLeafTags({ArrayBuffer:true,SharedArrayBuffer:true,ArrayBufferView:false,DataView:true,Float32Array:true,Float64Array:true,Int16Array:true,Int32Array:true,Int8Array:true,Uint16Array:true,Uint32Array:true,Uint8ClampedArray:true,CanvasPixelArray:true,Uint8Array:false})
A.co.$nativeSuperclassTag="ArrayBufferView"
A.dk.$nativeSuperclassTag="ArrayBufferView"
A.dl.$nativeSuperclassTag="ArrayBufferView"
A.cY.$nativeSuperclassTag="ArrayBufferView"
A.dm.$nativeSuperclassTag="ArrayBufferView"
A.dn.$nativeSuperclassTag="ArrayBufferView"
A.cZ.$nativeSuperclassTag="ArrayBufferView"})()
Function.prototype.$1$1=function(a){return this(a)}
Function.prototype.$0=function(){return this()}
Function.prototype.$1=function(a){return this(a)}
Function.prototype.$2=function(a,b){return this(a,b)}
Function.prototype.$2$1=function(a){return this(a)}
Function.prototype.$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$3$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$2$2=function(a,b){return this(a,b)}
Function.prototype.$3$1=function(a){return this(a)}
Function.prototype.$1$2=function(a,b){return this(a,b)}
Function.prototype.$3$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$2$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$3$6=function(a,b,c,d,e,f){return this(a,b,c,d,e,f)}
Function.prototype.$2$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$1$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$1$0=function(){return this()}
convertAllToFastObject(w)
convertToFastObject($);(function(a){if(typeof document==="undefined"){a(null)
return}if(typeof document.currentScript!="undefined"){a(document.currentScript)
return}var s=document.scripts
function onLoad(b){for(var q=0;q<s.length;++q){s[q].removeEventListener("load",onLoad,false)}a(b.target)}for(var r=0;r<s.length;++r){s[r].addEventListener("load",onLoad,false)}})(function(a){v.currentScript=a
var s=A.v0
if(typeof dartMainRunner==="function"){dartMainRunner(s,[])}else{s([])}})})()