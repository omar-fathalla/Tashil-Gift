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
if(a[b]!==s){A.v4(b)}a[b]=r}var q=a[b]
a[c]=function(){return q}
return q}}function makeConstList(a,b){if(b!=null)A.d(a,b)
a.$flags=7
return a}function convertToFastObject(a){function t(){}t.prototype=a
new t()
return a}function convertAllToFastObject(a){for(var s=0;s<a.length;++s){convertToFastObject(a[s])}}var y=0
function instanceTearOffGetter(a,b){var s=null
return a?function(c){if(s===null)s=A.mQ(b)
return new s(c,this)}:function(){if(s===null)s=A.mQ(b)
return new s(this,null)}}function staticTearOffGetter(a){var s=null
return function(){if(s===null)s=A.mQ(a).prototype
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
mV(a,b,c,d){return{i:a,p:b,e:c,x:d}},
mS(a){var s,r,q,p,o,n=a[v.dispatchPropertyName]
if(n==null)if($.mT==null){A.uv()
n=a[v.dispatchPropertyName]}if(n!=null){s=n.p
if(!1===s)return n.i
if(!0===s)return a
r=Object.getPrototypeOf(a)
if(s===r)return n.i
if(n.e===r)throw A.k(A.o7("Return interceptor for "+A.j(s(a,n))))}q=a.constructor
if(q==null)p=null
else{o=$.kX
if(o==null)o=$.kX=v.getIsolateTag("_$dart_js")
p=q[o]}if(p!=null)return p
p=A.uB(a)
if(p!=null)return p
if(typeof a=="function")return B.V
s=Object.getPrototypeOf(a)
if(s==null)return B.B
if(s===Object.prototype)return B.B
if(typeof q=="function"){o=$.kX
if(o==null)o=$.kX=v.getIsolateTag("_$dart_js")
Object.defineProperty(q,o,{value:B.u,enumerable:false,writable:true,configurable:true})
return B.u}return B.u},
qh(a,b){if(a<0||a>4294967295)throw A.k(A.am(a,0,4294967295,"length",null))
return J.qi(new Array(a),b)},
nw(a,b){if(a<0)throw A.k(A.bL("Length must be a non-negative integer: "+a,null))
return A.d(new Array(a),b.i("G<0>"))},
nv(a,b){if(a<0)throw A.k(A.bL("Length must be a non-negative integer: "+a,null))
return A.d(new Array(a),b.i("G<0>"))},
qi(a,b){var s=A.d(a,b.i("G<0>"))
s.$flags=1
return s},
qj(a,b){var s=t.gc
return J.pu(s.a(a),s.a(b))},
nx(a){if(a<256)switch(a){case 9:case 10:case 11:case 12:case 13:case 32:case 133:case 160:return!0
default:return!1}switch(a){case 5760:case 8192:case 8193:case 8194:case 8195:case 8196:case 8197:case 8198:case 8199:case 8200:case 8201:case 8202:case 8232:case 8233:case 8239:case 8287:case 12288:case 65279:return!0
default:return!1}},
qk(a,b){var s,r
for(s=a.length;b<s;){r=a.charCodeAt(b)
if(r!==32&&r!==13&&!J.nx(r))break;++b}return b},
ql(a,b){var s,r,q
for(s=a.length;b>0;b=r){r=b-1
if(!(r<s))return A.b(a,r)
q=a.charCodeAt(r)
if(q!==32&&q!==13&&!J.nx(q))break}return b},
c9(a){if(typeof a=="number"){if(Math.floor(a)==a)return J.cI.prototype
return J.dX.prototype}if(typeof a=="string")return J.bl.prototype
if(a==null)return J.cJ.prototype
if(typeof a=="boolean")return J.dW.prototype
if(Array.isArray(a))return J.G.prototype
if(typeof a!="object"){if(typeof a=="function")return J.av.prototype
if(typeof a=="symbol")return J.cL.prototype
if(typeof a=="bigint")return J.cK.prototype
return a}if(a instanceof A.l)return a
return J.mS(a)},
a1(a){if(typeof a=="string")return J.bl.prototype
if(a==null)return a
if(Array.isArray(a))return J.G.prototype
if(typeof a!="object"){if(typeof a=="function")return J.av.prototype
if(typeof a=="symbol")return J.cL.prototype
if(typeof a=="bigint")return J.cK.prototype
return a}if(a instanceof A.l)return a
return J.mS(a)},
a8(a){if(a==null)return a
if(Array.isArray(a))return J.G.prototype
if(typeof a!="object"){if(typeof a=="function")return J.av.prototype
if(typeof a=="symbol")return J.cL.prototype
if(typeof a=="bigint")return J.cK.prototype
return a}if(a instanceof A.l)return a
return J.mS(a)},
up(a){if(typeof a=="number")return J.ch.prototype
if(typeof a=="string")return J.bl.prototype
if(a==null)return a
if(!(a instanceof A.l))return J.c0.prototype
return a},
cA(a){if(typeof a=="string")return J.bl.prototype
if(a==null)return a
if(!(a instanceof A.l))return J.c0.prototype
return a},
I(a,b){if(a==null)return b==null
if(typeof a!="object")return b!=null&&a===b
return J.c9(a).al(a,b)},
a9(a,b){if(typeof b==="number")if(Array.isArray(a)||typeof a=="string"||A.uy(a,a[v.dispatchPropertyName]))if(b>>>0===b&&b<a.length)return a[b]
return J.a1(a).j(a,b)},
eM(a,b){return J.a8(a).n(a,b)},
pt(a,b){return J.a8(a).C(a,b)},
m1(a,b){return J.cA(a).ab(a,b)},
bK(a,b){return J.a8(a).u(a,b)},
pu(a,b){return J.up(a).R(a,b)},
n0(a,b){return J.a1(a).h(a,b)},
n1(a,b){return J.a8(a).a_(a,b)},
pv(a,b){return J.cA(a).a7(a,b)},
pw(a,b){return J.a8(a).e7(a,b)},
px(a,b,c,d){return J.a8(a).W(a,b,c,d)},
bb(a){return J.c9(a).gO(a)},
bw(a){return J.a1(a).gJ(a)},
aa(a){return J.a1(a).gS(a)},
C(a){return J.a8(a).gv(a)},
V(a){return J.a1(a).gq(a)},
py(a){return J.c9(a).gT(a)},
pz(a,b){return J.a1(a).bC(a,b)},
pA(a,b){return J.a1(a).b8(a,b)},
a6(a,b,c){return J.a8(a).ae(a,b,c)},
n2(a,b){return J.cA(a).a6(a,b)},
n3(a,b){return J.cA(a).D(a,b)},
n4(a,b){return J.cA(a).I(a,b)},
m2(a,b,c){return J.cA(a).K(a,b,c)},
n5(a,b){return J.a8(a).cN(a,b)},
pB(a){return J.a8(a).cQ(a)},
q(a){return J.c9(a).t(a)},
pC(a){return J.cA(a).k(a)},
cc(a,b){return J.a8(a).Y(a,b)},
pD(a,b){return J.a8(a).cS(a,b)},
dU:function dU(){},
dW:function dW(){},
cJ:function cJ(){},
a3:function a3(){},
by:function by(){},
e9:function e9(){},
c0:function c0(){},
av:function av(){},
cK:function cK(){},
cL:function cL(){},
G:function G(a){this.$ti=a},
dV:function dV(){},
fJ:function fJ(a){this.$ti=a},
bM:function bM(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
ch:function ch(){},
cI:function cI(){},
dX:function dX(){},
bl:function bl(){}},A={mg:function mg(){},
nz(a){return new A.cO("Field '"+a+"' has been assigned during initialization.")},
nq(a){return new A.bP(a)},
bB(a,b){a=a+b&536870911
a=a+((a&524287)<<10)&536870911
return a^a>>>6},
mC(a){a=a+((a&67108863)<<3)&536870911
a^=a>>>11
return a+((a&16383)<<15)&536870911},
bv(a,b,c){return a},
mU(a){var s,r
for(s=$.aU.length,r=0;r<s;++r)if(a===$.aU[r])return!0
return!1},
ek(a,b,c,d){A.d2(b,"start")
if(c!=null){A.d2(c,"end")
if(b>c)A.b9(A.am(b,0,c,"start",null))}return new A.c_(a,b,c,d.i("c_<0>"))},
mm(a,b,c,d){if(t.gw.b(a))return new A.bk(a,b,c.i("@<0>").A(d).i("bk<1,2>"))
return new A.b4(a,b,c.i("@<0>").A(d).i("b4<1,2>"))},
cH(){return new A.cn("No element")},
qf(){return new A.cn("Too many elements")},
cO:function cO(a){this.a=a},
bP:function bP(a){this.a=a},
kt:function kt(){},
y:function y(){},
t:function t(){},
c_:function c_(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
a5:function a5(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
b4:function b4(a,b,c){this.a=a
this.b=b
this.$ti=c},
bk:function bk(a,b,c){this.a=a
this.b=b
this.$ti=c},
cR:function cR(a,b,c){var _=this
_.a=null
_.b=a
_.c=b
_.$ti=c},
D:function D(a,b,c){this.a=a
this.b=b
this.$ti=c},
w:function w(a,b,c){this.a=a
this.b=b
this.$ti=c},
c1:function c1(a,b,c){this.a=a
this.b=b
this.$ti=c},
kA:function kA(a,b,c){this.a=a
this.b=b
this.$ti=c},
d7:function d7(a,b,c){this.a=a
this.b=b
this.$ti=c},
ku:function ku(a,b,c){this.a=a
this.b=b
this.$ti=c},
d5:function d5(a,b,c){this.a=a
this.b=b
this.$ti=c},
c2:function c2(a,b){this.a=a
this.$ti=b},
da:function da(a,b){this.a=a
this.$ti=b},
a2:function a2(){},
bC:function bC(){},
co:function co(){},
eA:function eA(a){this.a=a},
cQ:function cQ(a,b){this.a=a
this.$ti=b},
nr(){throw A.k(A.aY("Cannot modify constant Set"))},
oY(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
uy(a,b){var s
if(b!=null){s=b.x
if(s!=null)return s}return t.aU.b(a)},
j(a){var s
if(typeof a=="string")return a
if(typeof a=="number"){if(a!==0)return""+a}else if(!0===a)return"true"
else if(!1===a)return"false"
else if(a==null)return"null"
s=J.q(a)
return s},
cX(a){var s,r=$.nF
if(r==null)r=$.nF=Symbol("identityHashCode")
s=a[r]
if(s==null){s=Math.random()*0x3fffffff|0
a[r]=s}return s},
fX(a,b){var s,r=/^\s*[+-]?((0x[a-f0-9]+)|(\d+)|([a-z0-9]+))\s*$/i.exec(a)
if(r==null)return null
if(3>=r.length)return A.b(r,3)
s=r[3]
if(s!=null)return parseInt(a,10)
if(r[2]!=null)return parseInt(a,16)
return null},
mn(a){var s,r
if(!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(a))return null
s=parseFloat(a)
if(isNaN(s)){r=B.a.k(a)
if(r==="NaN"||r==="+NaN"||r==="-NaN")return s
return null}return s},
ea(a){var s,r,q,p
if(a instanceof A.l)return A.aT(A.aC(a),null)
s=J.c9(a)
if(s===B.U||s===B.W||t.ak.b(a)){r=B.v(a)
if(r!=="Object"&&r!=="")return r
q=a.constructor
if(typeof q=="function"){p=q.name
if(typeof p=="string"&&p!=="Object"&&p!=="")return p}}return A.aT(A.aC(a),null)},
nG(a){var s,r,q
if(a==null||typeof a=="number"||A.lh(a))return J.q(a)
if(typeof a=="string")return JSON.stringify(a)
if(a instanceof A.bx)return a.t(0)
if(a instanceof A.aH)return a.cm(!0)
s=$.pn()
for(r=0;r<1;++r){q=s[r].el(a)
if(q!=null)return q}return"Instance of '"+A.ea(a)+"'"},
qp(){return Date.now()},
qw(){var s,r
if($.fY!==0)return
$.fY=1000
if(typeof window=="undefined")return
s=window
if(s==null)return
if(!!s.dartUseDateNowForTicks)return
r=s.performance
if(r==null)return
if(typeof r.now!="function")return
$.fY=1e6
$.cl=new A.fW(r)},
nE(a){var s,r,q,p,o=a.length
if(o<=500)return String.fromCharCode.apply(null,a)
for(s="",r=0;r<o;r=q){q=r+500
p=q<o?q:o
s+=String.fromCharCode.apply(null,a.slice(r,p))}return s},
qy(a){var s,r,q,p=A.d([],t.h)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=a[r]
if(!A.eJ(q))throw A.k(A.dC(q))
if(q<=65535)B.b.n(p,q)
else if(q<=1114111){B.b.n(p,55296+(B.d.bu(q-65536,10)&1023))
B.b.n(p,56320+(q&1023))}else throw A.k(A.dC(q))}return A.nE(p)},
qx(a){var s,r,q
for(s=a.length,r=0;r<s;++r){q=a[r]
if(!A.eJ(q))throw A.k(A.dC(q))
if(q<0)throw A.k(A.dC(q))
if(q>65535)return A.qy(a)}return A.nE(a)},
ad(a){var s
if(0<=a){if(a<=65535)return String.fromCharCode(a)
if(a<=1114111){s=a-65536
return String.fromCharCode((B.d.bu(s,10)|55296)>>>0,s&1023|56320)}}throw A.k(A.am(a,0,1114111,null,null))},
nH(a,b,c,d,e,f,g,h,i){var s,r,q,p=b-1
if(0<=a&&a<100){a+=400
p-=4800}s=B.d.am(h,1000)
g+=B.d.a1(h-s,1000)
r=i?Date.UTC(a,p,c,d,e,f,g):new Date(a,p,c,d,e,f,g).valueOf()
q=!0
if(!isNaN(r))if(!(r<-864e13))if(!(r>864e13))q=r===864e13&&s!==0
if(q)return null
return r},
aA(a){if(a.date===void 0)a.date=new Date(a.a)
return a.date},
aj(a){return a.c?A.aA(a).getUTCFullYear()+0:A.aA(a).getFullYear()+0},
aP(a){return a.c?A.aA(a).getUTCMonth()+1:A.aA(a).getMonth()+1},
aO(a){return a.c?A.aA(a).getUTCDate()+0:A.aA(a).getDate()+0},
qr(a){return a.c?A.aA(a).getUTCHours()+0:A.aA(a).getHours()+0},
qt(a){return a.c?A.aA(a).getUTCMinutes()+0:A.aA(a).getMinutes()+0},
qu(a){return a.c?A.aA(a).getUTCSeconds()+0:A.aA(a).getSeconds()+0},
qs(a){return a.c?A.aA(a).getUTCMilliseconds()+0:A.aA(a).getMilliseconds()+0},
qv(a){return B.d.am((a.c?A.aA(a).getUTCDay()+0:A.aA(a).getDay()+0)+6,7)+1},
qq(a){var s=a.$thrownJsError
if(s==null)return null
return A.bG(s)},
mo(a,b){var s
if(a.$thrownJsError==null){s=new Error()
A.ag(a,s)
a.$thrownJsError=s
s.stack=b.t(0)}},
ut(a){throw A.k(A.dC(a))},
b(a,b){if(a==null)J.V(a)
throw A.k(A.eK(a,b))},
eK(a,b){var s,r="index"
if(!A.eJ(b))return new A.bc(!0,b,r,null)
s=J.V(a)
if(b<0||b>=s)return A.fI(b,s,a,null,r)
return A.js(b,r)},
dC(a){return new A.bc(!0,a,null,null)},
k(a){return A.ag(a,new Error())},
ag(a,b){var s
if(a==null)a=new A.bo()
b.dartException=a
s=A.v5
if("defineProperty" in Object){Object.defineProperty(b,"message",{get:s})
b.name=""}else b.toString=s
return b},
v5(){return J.q(this.dartException)},
b9(a,b){throw A.ag(a,b==null?new Error():b)},
bJ(a,b,c){var s
if(b==null)b=0
if(c==null)c=0
s=Error()
A.b9(A.tc(a,b,c),s)},
tc(a,b,c){var s,r,q,p,o,n,m,l,k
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
return new A.d9("'"+s+"': Cannot "+o+" "+l+k+n)},
r(a){throw A.k(A.ab(a))},
bp(a){var s,r,q,p,o,n
a=A.dG(a.replace(String({}),"$receiver$"))
s=a.match(/\\\$[a-zA-Z]+\\\$/g)
if(s==null)s=A.d([],t.s)
r=s.indexOf("\\$arguments\\$")
q=s.indexOf("\\$argumentsExpr\\$")
p=s.indexOf("\\$expr\\$")
o=s.indexOf("\\$method\\$")
n=s.indexOf("\\$receiver\\$")
return new A.kB(a.replace(new RegExp("\\\\\\$arguments\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$argumentsExpr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$expr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$method\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$receiver\\\\\\$","g"),"((?:x|[^x])*)"),r,q,p,o,n)},
kC(a){return function($expr$){var $argumentsExpr$="$arguments$"
try{$expr$.$method$($argumentsExpr$)}catch(s){return s.message}}(a)},
o6(a){return function($expr$){try{$expr$.$method$}catch(s){return s.message}}(a)},
mh(a,b){var s=b==null,r=s?null:b.method
return new A.dY(a,r,s?null:b.receiver)},
aW(a){var s
if(a==null)return new A.fT(a)
if(a instanceof A.cG){s=a.a
return A.bI(a,s==null?A.b8(s):s)}if(typeof a!=="object")return a
if("dartException" in a)return A.bI(a,a.dartException)
return A.tU(a)},
bI(a,b){if(t.C.b(b))if(b.$thrownJsError==null)b.$thrownJsError=a
return b},
tU(a){var s,r,q,p,o,n,m,l,k,j,i,h,g
if(!("message" in a))return a
s=a.message
if("number" in a&&typeof a.number=="number"){r=a.number
q=r&65535
if((B.d.bu(r,16)&8191)===10)switch(q){case 438:return A.bI(a,A.mh(A.j(s)+" (Error "+q+")",null))
case 445:case 5007:A.j(s)
return A.bI(a,new A.cW())}}if(a instanceof TypeError){p=$.p9()
o=$.pa()
n=$.pb()
m=$.pc()
l=$.pf()
k=$.pg()
j=$.pe()
$.pd()
i=$.pi()
h=$.ph()
g=p.aa(s)
if(g!=null)return A.bI(a,A.mh(A.h(s),g))
else{g=o.aa(s)
if(g!=null){g.method="call"
return A.bI(a,A.mh(A.h(s),g))}else if(n.aa(s)!=null||m.aa(s)!=null||l.aa(s)!=null||k.aa(s)!=null||j.aa(s)!=null||m.aa(s)!=null||i.aa(s)!=null||h.aa(s)!=null){A.h(s)
return A.bI(a,new A.cW())}}return A.bI(a,new A.en(typeof s=="string"?s:""))}if(a instanceof RangeError){if(typeof s=="string"&&s.indexOf("call stack")!==-1)return new A.d6()
s=function(b){try{return String(b)}catch(f){}return null}(a)
return A.bI(a,new A.bc(!1,null,null,typeof s=="string"?s.replace(/^RangeError:\s*/,""):s))}if(typeof InternalError=="function"&&a instanceof InternalError)if(typeof s=="string"&&s==="too much recursion")return new A.d6()
return a},
bG(a){var s
if(a instanceof A.cG)return a.b
if(a==null)return new A.dn(a)
s=a.$cachedTrace
if(s!=null)return s
s=new A.dn(a)
if(typeof a==="object")a.$cachedTrace=s
return s},
mW(a){if(a==null)return J.bb(a)
if(typeof a=="object")return A.cX(a)
return J.bb(a)},
uh(a){if(typeof a=="number")return B.c.gO(a)
if(a instanceof A.eG)return A.cX(a)
if(a instanceof A.aH)return a.gO(a)
return A.mW(a)},
un(a,b){var s,r,q,p=a.length
for(s=0;s<p;s=q){r=s+1
q=r+1
b.m(0,a[s],a[r])}return b},
uo(a,b){var s,r=a.length
for(s=0;s<r;++s)b.n(0,a[s])
return b},
tn(a,b,c,d,e,f){t.Z.a(a)
switch(A.ao(b)){case 0:return a.$0()
case 1:return a.$1(c)
case 2:return a.$2(c,d)
case 3:return a.$3(c,d,e)
case 4:return a.$4(c,d,e,f)}throw A.k(new A.kL("Unsupported number of arguments for wrapped closure"))},
c7(a,b){var s=a.$identity
if(!!s)return s
s=A.ui(a,b)
a.$identity=s
return s},
ui(a,b){var s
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
return function(c,d,e){return function(f,g,h,i){return e(c,d,f,g,h,i)}}(a,b,A.tn)},
q3(a2){var s,r,q,p,o,n,m,l,k,j,i=a2.co,h=a2.iS,g=a2.iI,f=a2.nDA,e=a2.aI,d=a2.fs,c=a2.cs,b=d[0],a=c[0],a0=i[b],a1=a2.fT
a1.toString
s=h?Object.create(new A.ei().constructor.prototype):Object.create(new A.cd(null,null).constructor.prototype)
s.$initialize=s.constructor
r=h?function static_tear_off(){this.$initialize()}:function tear_off(a3,a4){this.$initialize(a3,a4)}
s.constructor=r
r.prototype=s
s.$_name=b
s.$_target=a0
q=!h
if(q)p=A.np(b,a0,g,f)
else{s.$static_name=b
p=a0}s.$S=A.q_(a1,h,g)
s[a]=p
for(o=p,n=1;n<d.length;++n){m=d[n]
if(typeof m=="string"){l=i[m]
k=m
m=l}else k=""
j=c[n]
if(j!=null){if(q)m=A.np(k,m,g,f)
s[j]=m}if(n===e)o=m}s.$C=o
s.$R=a2.rC
s.$D=a2.dV
return r},
q_(a,b,c){if(typeof a=="number")return a
if(typeof a=="string"){if(b)throw A.k("Cannot compute signature for static tearoff.")
return function(d,e){return function(){return e(this,d)}}(a,A.pF)}throw A.k("Error in functionType of tearoff")},
q0(a,b,c,d){var s=A.nc
switch(b?-1:a){case 0:return function(e,f){return function(){return f(this)[e]()}}(c,s)
case 1:return function(e,f){return function(g){return f(this)[e](g)}}(c,s)
case 2:return function(e,f){return function(g,h){return f(this)[e](g,h)}}(c,s)
case 3:return function(e,f){return function(g,h,i){return f(this)[e](g,h,i)}}(c,s)
case 4:return function(e,f){return function(g,h,i,j){return f(this)[e](g,h,i,j)}}(c,s)
case 5:return function(e,f){return function(g,h,i,j,k){return f(this)[e](g,h,i,j,k)}}(c,s)
default:return function(e,f){return function(){return e.apply(f(this),arguments)}}(d,s)}},
np(a,b,c,d){if(c)return A.q2(a,b,d)
return A.q0(b.length,d,a,b)},
q1(a,b,c,d){var s=A.nc,r=A.pG
switch(b?-1:a){case 0:throw A.k(new A.eg("Intercepted function with no arguments."))
case 1:return function(e,f,g){return function(){return f(this)[e](g(this))}}(c,r,s)
case 2:return function(e,f,g){return function(h){return f(this)[e](g(this),h)}}(c,r,s)
case 3:return function(e,f,g){return function(h,i){return f(this)[e](g(this),h,i)}}(c,r,s)
case 4:return function(e,f,g){return function(h,i,j){return f(this)[e](g(this),h,i,j)}}(c,r,s)
case 5:return function(e,f,g){return function(h,i,j,k){return f(this)[e](g(this),h,i,j,k)}}(c,r,s)
case 6:return function(e,f,g){return function(h,i,j,k,l){return f(this)[e](g(this),h,i,j,k,l)}}(c,r,s)
default:return function(e,f,g){return function(){var q=[g(this)]
Array.prototype.push.apply(q,arguments)
return e.apply(f(this),q)}}(d,r,s)}},
q2(a,b,c){var s,r
if($.na==null)$.na=A.n9("interceptor")
if($.nb==null)$.nb=A.n9("receiver")
s=b.length
r=A.q1(s,c,a,b)
return r},
mQ(a){return A.q3(a)},
pF(a,b){return A.du(v.typeUniverse,A.aC(a.a),b)},
nc(a){return a.a},
pG(a){return a.b},
n9(a){var s,r,q,p=new A.cd("receiver","interceptor"),o=Object.getOwnPropertyNames(p)
o.$flags=1
s=o
for(o=s.length,r=0;r<o;++r){q=s[r]
if(p[q]===a)return q}throw A.k(A.bL("Field name "+a+" not found.",null))},
oN(a){return v.getIsolateTag(a)},
uB(a){var s,r,q,p,o,n=A.h($.oO.$1(a)),m=$.lw[n]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.lB[n]
if(s!=null)return s
r=v.interceptorsByTag[n]
if(r==null){q=A.mJ($.oI.$2(a,n))
if(q!=null){m=$.lw[q]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.lB[q]
if(s!=null)return s
r=v.interceptorsByTag[q]
n=q}}if(r==null)return null
s=r.prototype
p=n[0]
if(p==="!"){m=A.lF(s)
$.lw[n]=m
Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}if(p==="~"){$.lB[n]=s
return s}if(p==="-"){o=A.lF(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}if(p==="+")return A.oR(a,s)
if(p==="*")throw A.k(A.o7(n))
if(v.leafTags[n]===true){o=A.lF(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}else return A.oR(a,s)},
oR(a,b){var s=Object.getPrototypeOf(a)
Object.defineProperty(s,v.dispatchPropertyName,{value:J.mV(b,s,null,null),enumerable:false,writable:true,configurable:true})
return b},
lF(a){return J.mV(a,!1,null,!!a.$iaL)},
uF(a,b,c){var s=b.prototype
if(v.leafTags[a]===true)return A.lF(s)
else return J.mV(s,c,null,null)},
uv(){if(!0===$.mT)return
$.mT=!0
A.uw()},
uw(){var s,r,q,p,o,n,m,l
$.lw=Object.create(null)
$.lB=Object.create(null)
A.uu()
s=v.interceptorsByTag
r=Object.getOwnPropertyNames(s)
if(typeof window!="undefined"){window
q=function(){}
for(p=0;p<r.length;++p){o=r[p]
n=$.oU.$1(o)
if(n!=null){m=A.uF(o,s[o],n)
if(m!=null){Object.defineProperty(n,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
q.prototype=n}}}}for(p=0;p<r.length;++p){o=r[p]
if(/^[A-Za-z_]/.test(o)){l=s[o]
s["!"+o]=l
s["~"+o]=l
s["-"+o]=l
s["+"+o]=l
s["*"+o]=l}}},
uu(){var s,r,q,p,o,n,m=B.L()
m=A.cz(B.M,A.cz(B.N,A.cz(B.w,A.cz(B.w,A.cz(B.O,A.cz(B.P,A.cz(B.Q(B.v),m)))))))
if(typeof dartNativeDispatchHooksTransformer!="undefined"){s=dartNativeDispatchHooksTransformer
if(typeof s=="function")s=[s]
if(Array.isArray(s))for(r=0;r<s.length;++r){q=s[r]
if(typeof q=="function")m=q(m)||m}}p=m.getTag
o=m.getUnknownTag
n=m.prototypeForTag
$.oO=new A.ly(p)
$.oI=new A.lz(o)
$.oU=new A.lA(n)},
cz(a,b){return a(b)||b},
uk(a,b){var s=b.length,r=v.rttc[""+s+";"+a]
if(r==null)return null
if(s===0)return r
if(s===r.length)return r.apply(null,b)
return r(b)},
mf(a,b,c,d,e,f){var s=b?"m":"",r=c?"":"i",q=d?"u":"",p=e?"s":"",o=function(g,h){try{return new RegExp(g,h)}catch(n){return n}}(a,s+r+q+p+f)
if(o instanceof RegExp)return o
throw A.k(A.fD("Illegal RegExp pattern ("+String(o)+")",a))},
S(a,b,c){var s
if(typeof b=="string")return a.indexOf(b,c)>=0
else if(b instanceof A.bR){s=B.a.I(a,c)
return b.b.test(s)}else return!J.m1(b,B.a.I(a,c)).gJ(0)},
oM(a){if(a.indexOf("$",0)>=0)return a.replace(/\$/g,"$$$$")
return a},
dG(a){if(/[[\]{}()*+?.\\^$|]/.test(a))return a.replace(/[[\]{}()*+?.\\^$|]/g,"\\$&")
return a},
n(a,b,c){var s
if(typeof b=="string")return A.v2(a,b,c)
if(b instanceof A.bR){s=b.gc6()
s.lastIndex=0
return a.replace(s,A.oM(c))}return A.v1(a,b,c)},
v1(a,b,c){var s,r,q,p
for(s=J.m1(b,a),s=s.gv(s),r=0,q="";s.l();){p=s.gp()
q=q+a.substring(r,p.gbh())+c
r=p.gaS()}s=q+a.substring(r)
return s.charCodeAt(0)==0?s:s},
v2(a,b,c){var s,r,q
if(b===""){if(a==="")return c
s=a.length
for(r=c,q=0;q<s;++q)r=r+a[q]+c
return r.charCodeAt(0)==0?r:r}if(a.indexOf(b,0)<0)return a
if(a.length<500||c.indexOf("$",0)>=0)return a.split(b).join(c)
return a.replace(new RegExp(A.dG(b),"g"),A.oM(c))},
oG(a){return a},
aV(a,b,c,d){var s,r,q,p,o,n,m
for(s=b.ab(0,a),s=new A.cq(s.a,s.b,s.c),r=t.u,q=0,p="";s.l();){o=s.d
if(o==null)o=r.a(o)
n=o.b
m=n.index
p=p+A.j(A.oG(B.a.K(a,q,m)))+A.j(c.$1(o))
q=m+n[0].length}s=p+A.j(A.oG(B.a.I(a,q)))
return s.charCodeAt(0)==0?s:s},
v3(a,b,c,d){var s,r,q=b.b3(0,a,d),p=new A.cq(q.a,q.b,q.c)
if(!p.l())return a
s=p.d
if(s==null)s=t.u.a(s)
r=A.j(c.$1(s))
return B.a.eh(a,s.b.index,s.gaS(),r)},
b_:function b_(a,b){this.a=a
this.b=b},
dj:function dj(a,b){this.a=a
this.b=b},
ax:function ax(a,b){this.a=a
this.b=b},
ct:function ct(a,b){this.a=a
this.b=b},
dk:function dk(a,b){this.a=a
this.b=b},
dl:function dl(a,b){this.a=a
this.b=b},
bt:function bt(a,b){this.a=a
this.b=b},
cE:function cE(){},
bd:function bd(a,b,c){this.a=a
this.b=b
this.$ti=c},
c3:function c3(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
cg:function cg(){},
az:function az(a,b,c){this.a=a
this.b=b
this.$ti=c},
b2:function b2(a,b){this.a=a
this.$ti=b},
fW:function fW(a){this.a=a},
d3:function d3(){},
kB:function kB(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
cW:function cW(){},
dY:function dY(a,b,c){this.a=a
this.b=b
this.c=c},
en:function en(a){this.a=a},
fT:function fT(a){this.a=a},
cG:function cG(a,b){this.a=a
this.b=b},
dn:function dn(a){this.a=a
this.b=null},
bx:function bx(){},
dL:function dL(){},
dM:function dM(){},
el:function el(){},
ei:function ei(){},
cd:function cd(a,b){this.a=a
this.b=b},
eg:function eg(a){this.a=a},
b3:function b3(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
fK:function fK(a){this.a=a},
fO:function fO(a,b){var _=this
_.a=a
_.b=b
_.d=_.c=null},
aM:function aM(a,b){this.a=a
this.$ti=b},
bn:function bn(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
ah:function ah(a,b){this.a=a
this.$ti=b},
aF:function aF(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
ac:function ac(a,b){this.a=a
this.$ti=b},
bm:function bm(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
cM:function cM(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
ly:function ly(a){this.a=a},
lz:function lz(a){this.a=a},
lA:function lA(a){this.a=a},
aH:function aH(){},
aZ:function aZ(){},
bR:function bR(a,b){var _=this
_.a=a
_.b=b
_.e=_.d=_.c=null},
cs:function cs(a){this.b=a},
ep:function ep(a,b,c){this.a=a
this.b=b
this.c=c},
cq:function cq(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
ej:function ej(a,b){this.a=a
this.c=b},
eD:function eD(a,b,c){this.a=a
this.b=b
this.c=c},
eE:function eE(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
v4(a){throw A.ag(A.nz(a),new Error())},
lY(){throw A.ag(A.nz(""),new Error())},
rJ(a){var s=new A.kW(a)
return s.b=s},
kW:function kW(a){this.b=null
this.c=a},
bu(a,b,c){if(a>>>0!==a||a>=c)throw A.k(A.eK(b,a))},
ci:function ci(){},
cU:function cU(){},
e_:function e_(){},
cj:function cj(){},
cS:function cS(){},
cT:function cT(){},
e0:function e0(){},
e1:function e1(){},
e2:function e2(){},
e3:function e3(){},
e4:function e4(){},
e5:function e5(){},
e6:function e6(){},
cV:function cV(){},
e7:function e7(){},
df:function df(){},
dg:function dg(){},
dh:function dh(){},
di:function di(){},
mA(a,b){var s=b.c
return s==null?b.c=A.ds(a,"P",[b.x]):s},
nW(a){var s=a.w
if(s===6||s===7)return A.nW(a.x)
return s===11||s===12},
rh(a){return a.as},
a7(a){return A.l7(v.typeUniverse,a,!1)},
c6(a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=a2.w
switch(a0){case 5:case 1:case 2:case 3:case 4:return a2
case 6:s=a2.x
r=A.c6(a1,s,a3,a4)
if(r===s)return a2
return A.oi(a1,r,!0)
case 7:s=a2.x
r=A.c6(a1,s,a3,a4)
if(r===s)return a2
return A.oh(a1,r,!0)
case 8:q=a2.y
p=A.cy(a1,q,a3,a4)
if(p===q)return a2
return A.ds(a1,a2.x,p)
case 9:o=a2.x
n=A.c6(a1,o,a3,a4)
m=a2.y
l=A.cy(a1,m,a3,a4)
if(n===o&&l===m)return a2
return A.mH(a1,n,l)
case 10:k=a2.x
j=a2.y
i=A.cy(a1,j,a3,a4)
if(i===j)return a2
return A.oj(a1,k,i)
case 11:h=a2.x
g=A.c6(a1,h,a3,a4)
f=a2.y
e=A.tR(a1,f,a3,a4)
if(g===h&&e===f)return a2
return A.og(a1,g,e)
case 12:d=a2.y
a4+=d.length
c=A.cy(a1,d,a3,a4)
o=a2.x
n=A.c6(a1,o,a3,a4)
if(c===d&&n===o)return a2
return A.mI(a1,n,c,!0)
case 13:b=a2.x
if(b<a4)return a2
a=a3[b-a4]
if(a==null)return a2
return a
default:throw A.k(A.dI("Attempted to substitute unexpected RTI kind "+a0))}},
cy(a,b,c,d){var s,r,q,p,o=b.length,n=A.l8(o)
for(s=!1,r=0;r<o;++r){q=b[r]
p=A.c6(a,q,c,d)
if(p!==q)s=!0
n[r]=p}return s?n:b},
tS(a,b,c,d){var s,r,q,p,o,n,m=b.length,l=A.l8(m)
for(s=!1,r=0;r<m;r+=3){q=b[r]
p=b[r+1]
o=b[r+2]
n=A.c6(a,o,c,d)
if(n!==o)s=!0
l.splice(r,3,q,p,n)}return s?l:b},
tR(a,b,c,d){var s,r=b.a,q=A.cy(a,r,c,d),p=b.b,o=A.cy(a,p,c,d),n=b.c,m=A.tS(a,n,c,d)
if(q===r&&o===p&&m===n)return b
s=new A.ew()
s.a=q
s.b=o
s.c=m
return s},
d(a,b){a[v.arrayRti]=b
return a},
oL(a){var s=a.$S
if(s!=null){if(typeof s=="number")return A.ur(s)
return a.$S()}return null},
ux(a,b){var s
if(A.nW(b))if(a instanceof A.bx){s=A.oL(a)
if(s!=null)return s}return A.aC(a)},
aC(a){if(a instanceof A.l)return A.u(a)
if(Array.isArray(a))return A.x(a)
return A.mL(J.c9(a))},
x(a){var s=a[v.arrayRti],r=t.A
if(s==null)return r
if(s.constructor!==r.constructor)return r
return s},
u(a){var s=a.$ti
return s!=null?s:A.mL(a)},
mL(a){var s=a.constructor,r=s.$ccache
if(r!=null)return r
return A.tj(a,s)},
tj(a,b){var s=a instanceof A.bx?Object.getPrototypeOf(Object.getPrototypeOf(a)).constructor:b,r=A.t0(v.typeUniverse,s.name)
b.$ccache=r
return r},
ur(a){var s,r=v.types,q=r[a]
if(typeof q=="string"){s=A.l7(v.typeUniverse,q,!1)
r[a]=s
return s}return q},
uq(a){return A.c8(A.u(a))},
mP(a){var s
if(a instanceof A.aH)return A.um(a.$r,a.c4())
s=a instanceof A.bx?A.oL(a):null
if(s!=null)return s
if(t.dm.b(a))return J.py(a).a
if(Array.isArray(a))return A.x(a)
return A.aC(a)},
c8(a){var s=a.r
return s==null?a.r=new A.eG(a):s},
um(a,b){var s,r,q=b,p=q.length
if(p===0)return t.bQ
if(0>=p)return A.b(q,0)
s=A.du(v.typeUniverse,A.mP(q[0]),"@<0>")
for(r=1;r<p;++r){if(!(r<q.length))return A.b(q,r)
s=A.ok(v.typeUniverse,s,A.mP(q[r]))}return A.du(v.typeUniverse,s,a)},
ba(a){return A.c8(A.l7(v.typeUniverse,a,!1))},
ti(a){var s=this
s.b=A.tP(s)
return s.b(a)},
tP(a){var s,r,q,p,o
if(a===t.K)return A.tt
if(A.ca(a))return A.tx
s=a.w
if(s===6)return A.tg
if(s===1)return A.ow
if(s===7)return A.to
r=A.tO(a)
if(r!=null)return r
if(s===8){q=a.x
if(a.y.every(A.ca)){a.f="$i"+q
if(q==="m")return A.tr
if(a===t.m)return A.tq
return A.tw}}else if(s===10){p=A.uk(a.x,a.y)
o=p==null?A.ow:p
return o==null?A.b8(o):o}return A.te},
tO(a){if(a.w===8){if(a===t.S)return A.eJ
if(a===t.i||a===t.bZ)return A.ts
if(a===t.N)return A.tv
if(a===t.y)return A.lh}return null},
th(a){var s=this,r=A.td
if(A.ca(s))r=A.t6
else if(s===t.K)r=A.b8
else if(A.cB(s)){r=A.tf
if(s===t.h6)r=A.t4
else if(s===t.dk)r=A.mJ
else if(s===t.fQ)r=A.t2
else if(s===t.e6)r=A.E
else if(s===t.cD)r=A.t3
else if(s===t.an)r=A.t5}else if(s===t.S)r=A.ao
else if(s===t.N)r=A.h
else if(s===t.y)r=A.cw
else if(s===t.bZ)r=A.dx
else if(s===t.i)r=A.aI
else if(s===t.m)r=A.l9
s.a=r
return s.a(a)},
te(a){var s=this
if(a==null)return A.cB(s)
return A.uz(v.typeUniverse,A.ux(a,s),s)},
tg(a){if(a==null)return!0
return this.x.b(a)},
tw(a){var s,r=this
if(a==null)return A.cB(r)
s=r.f
if(a instanceof A.l)return!!a[s]
return!!J.c9(a)[s]},
tr(a){var s,r=this
if(a==null)return A.cB(r)
if(typeof a!="object")return!1
if(Array.isArray(a))return!0
s=r.f
if(a instanceof A.l)return!!a[s]
return!!J.c9(a)[s]},
tq(a){var s=this
if(a==null)return!1
if(typeof a=="object"){if(a instanceof A.l)return!!a[s.f]
return!0}if(typeof a=="function")return!0
return!1},
ov(a){if(typeof a=="object"){if(a instanceof A.l)return t.m.b(a)
return!0}if(typeof a=="function")return!0
return!1},
td(a){var s=this
if(a==null){if(A.cB(s))return a}else if(s.b(a))return a
throw A.ag(A.oq(a,s),new Error())},
tf(a){var s=this
if(a==null||s.b(a))return a
throw A.ag(A.oq(a,s),new Error())},
oq(a,b){return new A.dq("TypeError: "+A.o8(a,A.aT(b,null)))},
o8(a,b){return A.dS(a)+": type '"+A.aT(A.mP(a),null)+"' is not a subtype of type '"+b+"'"},
b0(a,b){return new A.dq("TypeError: "+A.o8(a,b))},
to(a){var s=this
return s.x.b(a)||A.mA(v.typeUniverse,s).b(a)},
tt(a){return a!=null},
b8(a){if(a!=null)return a
throw A.ag(A.b0(a,"Object"),new Error())},
tx(a){return!0},
t6(a){return a},
ow(a){return!1},
lh(a){return!0===a||!1===a},
cw(a){if(!0===a)return!0
if(!1===a)return!1
throw A.ag(A.b0(a,"bool"),new Error())},
t2(a){if(!0===a)return!0
if(!1===a)return!1
if(a==null)return a
throw A.ag(A.b0(a,"bool?"),new Error())},
aI(a){if(typeof a=="number")return a
throw A.ag(A.b0(a,"double"),new Error())},
t3(a){if(typeof a=="number")return a
if(a==null)return a
throw A.ag(A.b0(a,"double?"),new Error())},
eJ(a){return typeof a=="number"&&Math.floor(a)===a},
ao(a){if(typeof a=="number"&&Math.floor(a)===a)return a
throw A.ag(A.b0(a,"int"),new Error())},
t4(a){if(typeof a=="number"&&Math.floor(a)===a)return a
if(a==null)return a
throw A.ag(A.b0(a,"int?"),new Error())},
ts(a){return typeof a=="number"},
dx(a){if(typeof a=="number")return a
throw A.ag(A.b0(a,"num"),new Error())},
E(a){if(typeof a=="number")return a
if(a==null)return a
throw A.ag(A.b0(a,"num?"),new Error())},
tv(a){return typeof a=="string"},
h(a){if(typeof a=="string")return a
throw A.ag(A.b0(a,"String"),new Error())},
mJ(a){if(typeof a=="string")return a
if(a==null)return a
throw A.ag(A.b0(a,"String?"),new Error())},
l9(a){if(A.ov(a))return a
throw A.ag(A.b0(a,"JSObject"),new Error())},
t5(a){if(a==null)return a
if(A.ov(a))return a
throw A.ag(A.b0(a,"JSObject?"),new Error())},
oE(a,b){var s,r,q
for(s="",r="",q=0;q<a.length;++q,r=", ")s+=r+A.aT(a[q],b)
return s},
tD(a,b){var s,r,q,p,o,n,m=a.x,l=a.y
if(""===m)return"("+A.oE(l,b)+")"
s=l.length
r=m.split(",")
q=r.length-s
for(p="(",o="",n=0;n<s;++n,o=", "){p+=o
if(q===0)p+="{"
p+=A.aT(l[n],b)
if(q>=0)p+=" "+r[q];++q}return p+"})"},
or(a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1=", ",a2=null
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
if(!(j===2||j===3||j===4||j===5||k===p))o+=" extends "+A.aT(k,a4)}o+=">"}else o=""
p=a3.x
i=a3.y
h=i.a
g=h.length
f=i.b
e=f.length
d=i.c
c=d.length
b=A.aT(p,a4)
for(a="",a0="",q=0;q<g;++q,a0=a1)a+=a0+A.aT(h[q],a4)
if(e>0){a+=a0+"["
for(a0="",q=0;q<e;++q,a0=a1)a+=a0+A.aT(f[q],a4)
a+="]"}if(c>0){a+=a0+"{"
for(a0="",q=0;q<c;q+=3,a0=a1){a+=a0
if(d[q+1])a+="required "
a+=A.aT(d[q+2],a4)+" "+d[q]}a+="}"}if(a2!=null){a4.toString
a4.length=a2}return o+"("+a+") => "+b},
aT(a,b){var s,r,q,p,o,n,m,l=a.w
if(l===5)return"erased"
if(l===2)return"dynamic"
if(l===3)return"void"
if(l===1)return"Never"
if(l===4)return"any"
if(l===6){s=a.x
r=A.aT(s,b)
q=s.w
return(q===11||q===12?"("+r+")":r)+"?"}if(l===7)return"FutureOr<"+A.aT(a.x,b)+">"
if(l===8){p=A.tT(a.x)
o=a.y
return o.length>0?p+("<"+A.oE(o,b)+">"):p}if(l===10)return A.tD(a,b)
if(l===11)return A.or(a,b,null)
if(l===12)return A.or(a.x,b,a.y)
if(l===13){n=a.x
m=b.length
n=m-1-n
if(!(n>=0&&n<m))return A.b(b,n)
return b[n]}return"?"},
tT(a){var s=v.mangledGlobalNames[a]
if(s!=null)return s
return"minified:"+a},
t1(a,b){var s=a.tR[b]
while(typeof s=="string")s=a.tR[s]
return s},
t0(a,b){var s,r,q,p,o,n=a.eT,m=n[b]
if(m==null)return A.l7(a,b,!1)
else if(typeof m=="number"){s=m
r=A.dt(a,5,"#")
q=A.l8(s)
for(p=0;p<s;++p)q[p]=r
o=A.ds(a,b,q)
n[b]=o
return o}else return m},
t_(a,b){return A.om(a.tR,b)},
rZ(a,b){return A.om(a.eT,b)},
l7(a,b,c){var s,r=a.eC,q=r.get(b)
if(q!=null)return q
s=A.od(A.ob(a,null,b,!1))
r.set(b,s)
return s},
du(a,b,c){var s,r,q=b.z
if(q==null)q=b.z=new Map()
s=q.get(c)
if(s!=null)return s
r=A.od(A.ob(a,b,c,!0))
q.set(c,r)
return r},
ok(a,b,c){var s,r,q,p=b.Q
if(p==null)p=b.Q=new Map()
s=c.as
r=p.get(s)
if(r!=null)return r
q=A.mH(a,b,c.w===9?c.y:[c])
p.set(s,q)
return q},
bF(a,b){b.a=A.th
b.b=A.ti
return b},
dt(a,b,c){var s,r,q=a.eC.get(c)
if(q!=null)return q
s=new A.b5(null,null)
s.w=b
s.as=c
r=A.bF(a,s)
a.eC.set(c,r)
return r},
oi(a,b,c){var s,r=b.as+"?",q=a.eC.get(r)
if(q!=null)return q
s=A.rX(a,b,r,c)
a.eC.set(r,s)
return s},
rX(a,b,c,d){var s,r,q
if(d){s=b.w
r=!0
if(!A.ca(b))if(!(b===t.e||b===t.T))if(s!==6)r=s===7&&A.cB(b.x)
if(r)return b
else if(s===1)return t.e}q=new A.b5(null,null)
q.w=6
q.x=b
q.as=c
return A.bF(a,q)},
oh(a,b,c){var s,r=b.as+"/",q=a.eC.get(r)
if(q!=null)return q
s=A.rV(a,b,r,c)
a.eC.set(r,s)
return s},
rV(a,b,c,d){var s,r
if(d){s=b.w
if(A.ca(b)||b===t.K)return b
else if(s===1)return A.ds(a,"P",[b])
else if(b===t.e||b===t.T)return t.eH}r=new A.b5(null,null)
r.w=7
r.x=b
r.as=c
return A.bF(a,r)},
rY(a,b){var s,r,q=""+b+"^",p=a.eC.get(q)
if(p!=null)return p
s=new A.b5(null,null)
s.w=13
s.x=b
s.as=q
r=A.bF(a,s)
a.eC.set(q,r)
return r},
dr(a){var s,r,q,p=a.length
for(s="",r="",q=0;q<p;++q,r=",")s+=r+a[q].as
return s},
rU(a){var s,r,q,p,o,n=a.length
for(s="",r="",q=0;q<n;q+=3,r=","){p=a[q]
o=a[q+1]?"!":":"
s+=r+p+o+a[q+2].as}return s},
ds(a,b,c){var s,r,q,p=b
if(c.length>0)p+="<"+A.dr(c)+">"
s=a.eC.get(p)
if(s!=null)return s
r=new A.b5(null,null)
r.w=8
r.x=b
r.y=c
if(c.length>0)r.c=c[0]
r.as=p
q=A.bF(a,r)
a.eC.set(p,q)
return q},
mH(a,b,c){var s,r,q,p,o,n
if(b.w===9){s=b.x
r=b.y.concat(c)}else{r=c
s=b}q=s.as+(";<"+A.dr(r)+">")
p=a.eC.get(q)
if(p!=null)return p
o=new A.b5(null,null)
o.w=9
o.x=s
o.y=r
o.as=q
n=A.bF(a,o)
a.eC.set(q,n)
return n},
oj(a,b,c){var s,r,q="+"+(b+"("+A.dr(c)+")"),p=a.eC.get(q)
if(p!=null)return p
s=new A.b5(null,null)
s.w=10
s.x=b
s.y=c
s.as=q
r=A.bF(a,s)
a.eC.set(q,r)
return r},
og(a,b,c){var s,r,q,p,o,n=b.as,m=c.a,l=m.length,k=c.b,j=k.length,i=c.c,h=i.length,g="("+A.dr(m)
if(j>0){s=l>0?",":""
g+=s+"["+A.dr(k)+"]"}if(h>0){s=l>0?",":""
g+=s+"{"+A.rU(i)+"}"}r=n+(g+")")
q=a.eC.get(r)
if(q!=null)return q
p=new A.b5(null,null)
p.w=11
p.x=b
p.y=c
p.as=r
o=A.bF(a,p)
a.eC.set(r,o)
return o},
mI(a,b,c,d){var s,r=b.as+("<"+A.dr(c)+">"),q=a.eC.get(r)
if(q!=null)return q
s=A.rW(a,b,c,r,d)
a.eC.set(r,s)
return s},
rW(a,b,c,d,e){var s,r,q,p,o,n,m,l
if(e){s=c.length
r=A.l8(s)
for(q=0,p=0;p<s;++p){o=c[p]
if(o.w===1){r[p]=o;++q}}if(q>0){n=A.c6(a,b,r,0)
m=A.cy(a,c,r,0)
return A.mI(a,n,m,c!==m)}}l=new A.b5(null,null)
l.w=12
l.x=b
l.y=c
l.as=d
return A.bF(a,l)},
ob(a,b,c,d){return{u:a,e:b,r:c,s:[],p:0,n:d}},
od(a){var s,r,q,p,o,n,m,l=a.r,k=a.s
for(s=l.length,r=0;r<s;){q=l.charCodeAt(r)
if(q>=48&&q<=57)r=A.rN(r+1,q,l,k)
else if((((q|32)>>>0)-97&65535)<26||q===95||q===36||q===124)r=A.oc(a,r,l,k,!1)
else if(q===46)r=A.oc(a,r,l,k,!0)
else{++r
switch(q){case 44:break
case 58:k.push(!1)
break
case 33:k.push(!0)
break
case 59:k.push(A.c4(a.u,a.e,k.pop()))
break
case 94:k.push(A.rY(a.u,k.pop()))
break
case 35:k.push(A.dt(a.u,5,"#"))
break
case 64:k.push(A.dt(a.u,2,"@"))
break
case 126:k.push(A.dt(a.u,3,"~"))
break
case 60:k.push(a.p)
a.p=k.length
break
case 62:A.rP(a,k)
break
case 38:A.rO(a,k)
break
case 63:p=a.u
k.push(A.oi(p,A.c4(p,a.e,k.pop()),a.n))
break
case 47:p=a.u
k.push(A.oh(p,A.c4(p,a.e,k.pop()),a.n))
break
case 40:k.push(-3)
k.push(a.p)
a.p=k.length
break
case 41:A.rM(a,k)
break
case 91:k.push(a.p)
a.p=k.length
break
case 93:o=k.splice(a.p)
A.oe(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-1)
break
case 123:k.push(a.p)
a.p=k.length
break
case 125:o=k.splice(a.p)
A.rR(a.u,a.e,o)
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
return A.c4(a.u,a.e,m)},
rN(a,b,c,d){var s,r,q=b-48
for(s=c.length;a<s;++a){r=c.charCodeAt(a)
if(!(r>=48&&r<=57))break
q=q*10+(r-48)}d.push(q)
return a},
oc(a,b,c,d,e){var s,r,q,p,o,n,m=b+1
for(s=c.length;m<s;++m){r=c.charCodeAt(m)
if(r===46){if(e)break
e=!0}else{if(!((((r|32)>>>0)-97&65535)<26||r===95||r===36||r===124))q=r>=48&&r<=57
else q=!0
if(!q)break}}p=c.substring(b,m)
if(e){s=a.u
o=a.e
if(o.w===9)o=o.x
n=A.t1(s,o.x)[p]
if(n==null)A.b9('No "'+p+'" in "'+A.rh(o)+'"')
d.push(A.du(s,o,n))}else d.push(p)
return m},
rP(a,b){var s,r=a.u,q=A.oa(a,b),p=b.pop()
if(typeof p=="string")b.push(A.ds(r,p,q))
else{s=A.c4(r,a.e,p)
switch(s.w){case 11:b.push(A.mI(r,s,q,a.n))
break
default:b.push(A.mH(r,s,q))
break}}},
rM(a,b){var s,r,q,p=a.u,o=b.pop(),n=null,m=null
if(typeof o=="number")switch(o){case-1:n=b.pop()
break
case-2:m=b.pop()
break
default:b.push(o)
break}else b.push(o)
s=A.oa(a,b)
o=b.pop()
switch(o){case-3:o=b.pop()
if(n==null)n=p.sEA
if(m==null)m=p.sEA
r=A.c4(p,a.e,o)
q=new A.ew()
q.a=s
q.b=n
q.c=m
b.push(A.og(p,r,q))
return
case-4:b.push(A.oj(p,b.pop(),s))
return
default:throw A.k(A.dI("Unexpected state under `()`: "+A.j(o)))}},
rO(a,b){var s=b.pop()
if(0===s){b.push(A.dt(a.u,1,"0&"))
return}if(1===s){b.push(A.dt(a.u,4,"1&"))
return}throw A.k(A.dI("Unexpected extended operation "+A.j(s)))},
oa(a,b){var s=b.splice(a.p)
A.oe(a.u,a.e,s)
a.p=b.pop()
return s},
c4(a,b,c){if(typeof c=="string")return A.ds(a,c,a.sEA)
else if(typeof c=="number"){b.toString
return A.rQ(a,b,c)}else return c},
oe(a,b,c){var s,r=c.length
for(s=0;s<r;++s)c[s]=A.c4(a,b,c[s])},
rR(a,b,c){var s,r=c.length
for(s=2;s<r;s+=3)c[s]=A.c4(a,b,c[s])},
rQ(a,b,c){var s,r,q=b.w
if(q===9){if(c===0)return b.x
s=b.y
r=s.length
if(c<=r)return s[c-1]
c-=r
b=b.x
q=b.w}else if(c===0)return b
if(q!==8)throw A.k(A.dI("Indexed base must be an interface type"))
s=b.y
if(c<=s.length)return s[c-1]
throw A.k(A.dI("Bad index "+c+" for "+b.t(0)))},
uz(a,b,c){var s,r=b.d
if(r==null)r=b.d=new Map()
s=r.get(c)
if(s==null){s=A.af(a,b,null,c,null)
r.set(c,s)}return s},
af(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j,i
if(b===d)return!0
if(A.ca(d))return!0
s=b.w
if(s===4)return!0
if(A.ca(b))return!1
if(b.w===1)return!0
r=s===13
if(r)if(A.af(a,c[b.x],c,d,e))return!0
q=d.w
p=t.e
if(b===p||b===t.T){if(q===7)return A.af(a,b,c,d.x,e)
return d===p||d===t.T||q===6}if(d===t.K){if(s===7)return A.af(a,b.x,c,d,e)
return s!==6}if(s===7){if(!A.af(a,b.x,c,d,e))return!1
return A.af(a,A.mA(a,b),c,d,e)}if(s===6)return A.af(a,p,c,d,e)&&A.af(a,b.x,c,d,e)
if(q===7){if(A.af(a,b,c,d.x,e))return!0
return A.af(a,b,c,A.mA(a,d),e)}if(q===6)return A.af(a,b,c,p,e)||A.af(a,b,c,d.x,e)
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
if(!A.af(a,j,c,i,e)||!A.af(a,i,e,j,c))return!1}return A.ou(a,b.x,c,d.x,e)}if(q===11){if(b===t.R)return!0
if(p)return!1
return A.ou(a,b,c,d,e)}if(s===8){if(q!==8)return!1
return A.tp(a,b,c,d,e)}if(o&&q===10)return A.tu(a,b,c,d,e)
return!1},
ou(a3,a4,a5,a6,a7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2
if(!A.af(a3,a4.x,a5,a6.x,a7))return!1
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
if(!A.af(a3,p[h],a7,g,a5))return!1}for(h=0;h<m;++h){g=l[h]
if(!A.af(a3,p[o+h],a7,g,a5))return!1}for(h=0;h<i;++h){g=l[m+h]
if(!A.af(a3,k[h],a7,g,a5))return!1}f=s.c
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
if(!A.af(a3,e[a+2],a7,g,a5))return!1
break}}while(b<d){if(f[b+1])return!1
b+=3}return!0},
tp(a,b,c,d,e){var s,r,q,p,o,n=b.x,m=d.x
while(n!==m){s=a.tR[n]
if(s==null)return!1
if(typeof s=="string"){n=s
continue}r=s[m]
if(r==null)return!1
q=r.length
p=q>0?new Array(q):v.typeUniverse.sEA
for(o=0;o<q;++o)p[o]=A.du(a,b,r[o])
return A.on(a,p,null,c,d.y,e)}return A.on(a,b.y,null,c,d.y,e)},
on(a,b,c,d,e,f){var s,r=b.length
for(s=0;s<r;++s)if(!A.af(a,b[s],d,e[s],f))return!1
return!0},
tu(a,b,c,d,e){var s,r=b.y,q=d.y,p=r.length
if(p!==q.length)return!1
if(b.x!==d.x)return!1
for(s=0;s<p;++s)if(!A.af(a,r[s],c,q[s],e))return!1
return!0},
cB(a){var s=a.w,r=!0
if(!(a===t.e||a===t.T))if(!A.ca(a))if(s!==6)r=s===7&&A.cB(a.x)
return r},
ca(a){var s=a.w
return s===2||s===3||s===4||s===5||a===t.X},
om(a,b){var s,r,q=Object.keys(b),p=q.length
for(s=0;s<p;++s){r=q[s]
a[r]=b[r]}},
l8(a){return a>0?new Array(a):v.typeUniverse.sEA},
b5:function b5(a,b){var _=this
_.a=a
_.b=b
_.r=_.f=_.d=_.c=null
_.w=0
_.as=_.Q=_.z=_.y=_.x=null},
ew:function ew(){this.c=this.b=this.a=null},
eG:function eG(a){this.a=a},
ev:function ev(){},
dq:function dq(a){this.a=a},
rF(){var s,r,q
if(self.scheduleImmediate!=null)return A.tV()
if(self.MutationObserver!=null&&self.document!=null){s={}
r=self.document.createElement("div")
q=self.document.createElement("span")
s.a=null
new self.MutationObserver(A.c7(new A.kE(s),1)).observe(r,{childList:true})
return new A.kD(s,r,q)}else if(self.setImmediate!=null)return A.tW()
return A.tX()},
rG(a){self.scheduleImmediate(A.c7(new A.kF(t.M.a(a)),0))},
rH(a){self.setImmediate(A.c7(new A.kG(t.M.a(a)),0))},
rI(a){A.o5(B.T,t.M.a(a))},
o5(a,b){var s=B.d.a1(a.a,1000)
return A.rS(s<0?0:s,b)},
rS(a,b){var s=new A.dp()
s.d5(a,b)
return s},
rT(a,b){var s=new A.dp()
s.d6(a,b)
return s},
as(a){return new A.eq(new A.ae($.R,a.i("ae<0>")),a.i("eq<0>"))},
ar(a,b){a.$2(0,null)
b.b=!0
return b.a},
X(a,b){A.t7(a,b)},
aq(a,b){b.bx(a)},
ap(a,b){b.by(A.aW(a),A.bG(a))},
t7(a,b){var s,r,q=new A.lc(b),p=new A.ld(b)
if(a instanceof A.ae)a.cl(q,p,t.z)
else{s=t.z
if(a instanceof A.ae)a.be(q,p,s)
else{r=new A.ae($.R,t._)
r.a=8
r.c=a
r.cl(q,p,s)}}},
at(a){var s=function(b,c){return function(d,e){while(true){try{b(d,e)
break}catch(r){e=r
d=c}}}}(a,1)
return $.R.bI(new A.lr(s),t.H,t.S,t.z)},
of(a,b,c){return 0},
m4(a){var s
if(t.C.b(a)){s=a.gaQ()
if(s!=null)return s}return B.m},
tk(a,b){var s,r,q,p=$.R
if(p===B.f)return null
s=p.cE(a,b)
if(s==null)return null
r=s.a
q=s.b
if(t.C.b(r))A.mo(r,q)
return s},
tl(a,b){var s
if($.R!==B.f){s=A.tk(a,b)
if(s!=null)return s}if(b==null)if(t.C.b(a)){b=a.gaQ()
if(b==null){A.mo(a,B.m)
b=B.m}}else b=B.m
else if(t.C.b(a))A.mo(a,b)
return new A.ay(a,b)},
mD(a,b,c){var s,r,q,p,o={},n=o.a=a
for(s=t._;r=n.a,(r&4)!==0;n=a){a=s.a(n.c)
o.a=a}if(n===b){s=A.ru()
b.bj(new A.ay(new A.bc(!0,n,null,"Cannot complete a future with itself"),s))
return}q=b.a&1
s=n.a=r|q
if((s&24)===0){p=t.F.a(b.c)
b.a=b.a&1|4
b.c=n
n.c8(p)
return}if(!c)if(b.c==null)n=(s&16)===0||q!==0
else n=!1
else n=!0
if(n){p=b.b1()
b.b_(o.a)
A.cr(b,p)
return}b.a^=2
b.b.aA(new A.kP(o,b))},
cr(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=d.a=a
for(s=t.t,r=t.F;;){q={}
p=c.a
o=(p&16)===0
n=!o
if(b==null){if(n&&(p&1)===0){m=s.a(c.c)
c.b.bB(m.a,m.b)}return}q.a=b
l=b.a
for(c=b;l!=null;c=l,l=k){c.a=null
A.cr(d.a,c)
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
c.b.bB(m.a,m.b)
return}g=$.R
if(g!==h)$.R=h
else g=null
c=q.a.c
if((c&15)===8)new A.kT(q,d,n).$0()
else if(o){if((c&1)!==0)new A.kS(q,j).$0()}else if((c&2)!==0)new A.kR(d,q).$0()
if(g!=null)$.R=g
c=q.c
if(c instanceof A.ae){p=q.a.$ti
p=p.i("P<2>").b(c)||!p.y[1].b(c)}else p=!1
if(p){f=q.a.b
if((c.a&24)!==0){e=r.a(f.c)
f.c=null
b=f.b2(e)
f.a=c.a&30|f.a&1
f.c=c.c
d.a=c
continue}else A.mD(c,f,!0)
return}}f=q.a.b
e=r.a(f.c)
f.c=null
b=f.b2(e)
c=q.b
p=q.c
if(!c){f.$ti.c.a(p)
f.a=8
f.c=p}else{s.a(p)
f.a=f.a&1|16
f.c=p}d.a=f
c=f}},
tE(a,b){if(t.ag.b(a))return b.bI(a,t.z,t.K,t.l)
if(t.bI.b(a))return b.bc(a,t.z,t.K)
throw A.k(A.m3(a,"onError",u.c))},
tB(){var s,r
for(s=$.cx;s!=null;s=$.cx){$.dA=null
r=s.b
$.cx=r
if(r==null)$.dz=null
s.a.$0()}},
tQ(){$.mM=!0
try{A.tB()}finally{$.dA=null
$.mM=!1
if($.cx!=null)$.n_().$1(A.oJ())}},
oF(a){var s=new A.er(a),r=$.dz
if(r==null){$.cx=$.dz=s
if(!$.mM)$.n_().$1(A.oJ())}else $.dz=r.b=s},
tM(a){var s,r,q,p=$.cx
if(p==null){A.oF(a)
$.dA=$.dz
return}s=new A.er(a)
r=$.dA
if(r==null){s.b=p
$.cx=$.dA=s}else{q=r.b
s.b=q
$.dA=r.b=s
if(q==null)$.dz=s}},
vr(a,b){A.bv(a,"stream",t.K)
return new A.eC(b.i("eC<0>"))},
uT(a,b,c){return A.tK(a,b,null,c)},
tK(a,b,c,d){return $.R.cH(c,b).aN(a,d)},
tI(a,b,c,d,e){A.lj(A.b8(d),t.l.a(e))},
lj(a,b){A.tM(new A.lk(a,b))},
ll(a,b,c,d,e){var s,r
t.ea.a(a)
t.di.a(b)
t.J.a(c)
e.i("0()").a(d)
r=$.R
if(r===c)return d.$0()
$.R=c
s=r
try{r=d.$0()
return r}finally{$.R=s}},
mN(a,b,c,d,e,f,g){var s,r
t.ea.a(a)
t.di.a(b)
t.J.a(c)
f.i("@<0>").A(g).i("1(2)").a(d)
g.a(e)
r=$.R
if(r===c)return d.$1(e)
$.R=c
s=r
try{r=d.$1(e)
return r}finally{$.R=s}},
oC(a,b,c,d,e,f,g,h,i){var s,r
t.ea.a(a)
t.di.a(b)
t.J.a(c)
g.i("@<0>").A(h).A(i).i("1(2,3)").a(d)
h.a(e)
i.a(f)
r=$.R
if(r===c)return d.$2(e,f)
$.R=c
s=r
try{r=d.$2(e,f)
return r}finally{$.R=s}},
oA(a,b,c,d,e){return e.i("0()").a(d)},
oB(a,b,c,d,e,f){return e.i("@<0>").A(f).i("1(2)").a(d)},
oz(a,b,c,d,e,f,g){return e.i("@<0>").A(f).A(g).i("1(2,3)").a(d)},
tH(a,b,c,d,e){A.b8(d)
t.gO.a(e)
return null},
oD(a,b,c,d){var s,r
t.M.a(d)
if(B.f!==c){s=B.f.gau()
r=c.gau()
d=s!==r?c.cp(d):c.bv(d,t.H)}A.oF(d)},
tG(a,b,c,d,e){t.w.a(d)
t.M.a(e)
return A.o5(d,B.f!==c?c.bv(e,t.H):e)},
tF(a,b,c,d,e){var s
t.w.a(d)
t.cB.a(e)
if(B.f!==c)e=c.cq(e,t.H,t.aF)
s=B.d.a1(d.a,1000)
return A.rT(s<0?0:s,e)},
tJ(a,b,c,d){A.uJ(A.j(A.h(d)))},
oy(a,b,c,d,e){var s,r,q
t.fr.a(d)
t.aK.a(e)
if(d==null)d=B.by
if(e==null)s=c.gc5()
else{r=t.X
s=A.qb(e,r,r)}r=new A.eu(c.gce(),c.gcg(),c.gcf(),c.gcb(),c.gcc(),c.gca(),c.gc1(),c.gci(),c.gc_(),c.gbZ(),c.gc9(),c.gc2(),c.gbp(),c,s)
q=d.a
if(q!=null)r.as=new A.U(r,q,t.ek)
return r},
kE:function kE(a){this.a=a},
kD:function kD(a,b,c){this.a=a
this.b=b
this.c=c},
kF:function kF(a){this.a=a},
kG:function kG(a){this.a=a},
dp:function dp(){this.c=0},
l6:function l6(a,b){this.a=a
this.b=b},
l5:function l5(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
eq:function eq(a,b){this.a=a
this.b=!1
this.$ti=b},
lc:function lc(a){this.a=a},
ld:function ld(a){this.a=a},
lr:function lr(a){this.a=a},
aS:function aS(a,b){var _=this
_.a=a
_.e=_.d=_.c=_.b=null
_.$ti=b},
bE:function bE(a,b){this.a=a
this.$ti=b},
ay:function ay(a,b){this.a=a
this.b=b},
et:function et(){},
db:function db(a,b){this.a=a
this.$ti=b},
bq:function bq(a,b,c,d,e){var _=this
_.a=null
_.b=a
_.c=b
_.d=c
_.e=d
_.$ti=e},
ae:function ae(a,b){var _=this
_.a=0
_.b=a
_.c=null
_.$ti=b},
kM:function kM(a,b){this.a=a
this.b=b},
kQ:function kQ(a,b){this.a=a
this.b=b},
kP:function kP(a,b){this.a=a
this.b=b},
kO:function kO(a,b){this.a=a
this.b=b},
kN:function kN(a,b){this.a=a
this.b=b},
kT:function kT(a,b,c){this.a=a
this.b=b
this.c=c},
kU:function kU(a,b){this.a=a
this.b=b},
kV:function kV(a){this.a=a},
kS:function kS(a,b){this.a=a
this.b=b},
kR:function kR(a,b){this.a=a
this.b=b},
er:function er(a){this.a=a
this.b=null},
eC:function eC(a){this.$ti=a},
U:function U(a,b,c){this.a=a
this.b=b
this.$ti=c},
cu:function cu(){},
eu:function eu(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o){var _=this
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
kI:function kI(a,b,c){this.a=a
this.b=b
this.c=c},
kJ:function kJ(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
kH:function kH(a,b){this.a=a
this.b=b},
eB:function eB(){},
l3:function l3(a,b,c){this.a=a
this.b=b
this.c=c},
l4:function l4(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
l2:function l2(a,b){this.a=a
this.b=b},
cv:function cv(a){this.a=a},
lk:function lk(a,b){this.a=a
this.b=b},
eI:function eI(a,b,c,d,e,f,g,h,i,j,k,l,m){var _=this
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
nu(a,b){return new A.dc(a.i("@<0>").A(b).i("dc<1,2>"))},
o9(a,b){var s=a[b]
return s===a?null:s},
mF(a,b,c){if(c==null)a[b]=a
else a[b]=c},
mE(){var s=Object.create(null)
A.mF(s,"<non-identifier-key>",s)
delete s["<non-identifier-key>"]
return s},
qm(a,b){return new A.b3(a.i("@<0>").A(b).i("b3<1,2>"))},
a0(a,b,c){return b.i("@<0>").A(c).i("mi<1,2>").a(A.un(a,new A.b3(b.i("@<0>").A(c).i("b3<1,2>"))))},
K(a,b){return new A.b3(a.i("@<0>").A(b).i("b3<1,2>"))},
mj(a){return new A.br(a.i("br<0>"))},
J(a){return new A.br(a.i("br<0>"))},
mk(a,b){return b.i("nA<0>").a(A.uo(a,new A.br(b.i("br<0>"))))},
mG(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
bs(a,b,c){var s=new A.aR(a,b,c.i("aR<0>"))
s.c=a.e
return s},
qb(a,b,c){var s=A.nu(b,c)
a.a4(0,new A.fH(s,b,c))
return s},
md(a,b){var s=J.C(a.a)
if(new A.c1(s,a.b,a.$ti.i("c1<1>")).l())return s.gp()
return null},
T(a,b,c){var s=A.qm(b,c)
a.a4(0,new A.fP(s,b,c))
return s},
cP(a,b){var s,r,q=A.mj(b)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r)q.n(0,b.a(a[r]))
return q},
bS(a,b){var s=A.mj(b)
s.C(0,a)
return s},
ml(a){var s,r
if(A.mU(a))return"{...}"
s=new A.bZ("")
try{r={}
B.b.n($.aU,a)
s.a+="{"
r.a=!0
a.a4(0,new A.fR(r,s))
s.a+="}"}finally{if(0>=$.aU.length)return A.b($.aU,-1)
$.aU.pop()}r=s.a
return r.charCodeAt(0)==0?r:r},
ol(){throw A.k(A.aY("Cannot change an unmodifiable set"))},
dc:function dc(a){var _=this
_.a=0
_.e=_.d=_.c=_.b=null
_.$ti=a},
dd:function dd(a,b){this.a=a
this.$ti=b},
de:function de(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
br:function br(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
ez:function ez(a){this.a=a
this.c=this.b=null},
aR:function aR(a,b,c){var _=this
_.a=a
_.b=b
_.d=_.c=null
_.$ti=c},
fH:function fH(a,b,c){this.a=a
this.b=b
this.c=c},
fP:function fP(a,b,c){this.a=a
this.b=b
this.c=c},
B:function B(){},
O:function O(){},
fQ:function fQ(a){this.a=a},
fR:function fR(a,b){this.a=a
this.b=b},
cp:function cp(){},
dv:function dv(){},
bh:function bh(){},
dm:function dm(){},
eH:function eH(){},
d8:function d8(a,b){this.a=a
this.$ti=b},
dw:function dw(){},
tC(a,b){var s,r,q,p=null
try{p=JSON.parse(a)}catch(r){s=A.aW(r)
q=A.fD(String(s),null)
throw A.k(q)}q=A.lg(p)
return q},
lg(a){var s
if(a==null)return null
if(typeof a!="object")return a
if(!Array.isArray(a))return new A.ex(a,Object.create(null))
for(s=0;s<a.length;++s)a[s]=A.lg(a[s])
return a},
ny(a,b,c){return new A.cN(a,b)},
tb(a){return a.ak()},
rK(a,b){return new A.kY(a,[],A.uj())},
rL(a,b,c){var s,r=new A.bZ(""),q=A.rK(r,b)
q.bf(a)
s=r.a
return s.charCodeAt(0)==0?s:s},
ex:function ex(a,b){this.a=a
this.b=b
this.c=null},
ey:function ey(a){this.a=a},
dN:function dN(){},
dP:function dP(){},
cN:function cN(a,b){this.a=a
this.b=b},
dZ:function dZ(a,b){this.a=a
this.b=b},
fL:function fL(){},
fN:function fN(a){this.b=a},
fM:function fM(a){this.a=a},
kZ:function kZ(){},
l_:function l_(a,b){this.a=a
this.b=b},
kY:function kY(a,b,c){this.c=a
this.a=b
this.b=c},
bH(a){var s=A.fX(a,null)
if(s!=null)return s
throw A.k(A.fD(a,null))},
lx(a){var s=A.mn(a)
if(s!=null)return s
throw A.k(A.fD("Invalid double",a))},
q7(a,b){a=A.ag(a,new Error())
if(a==null)a=A.b8(a)
a.stack=b.t(0)
throw a},
aG(a,b,c,d){var s,r=c?J.nw(a,d):J.qh(a,d)
if(a!==0&&b!=null)for(s=0;s<r.length;++s)r[s]=b
return r},
be(a,b,c){var s,r=A.d([],c.i("G<0>"))
for(s=J.C(a);s.l();)B.b.n(r,c.a(s.gp()))
if(b)return r
r.$flags=1
return r},
p(a,b){var s,r
if(Array.isArray(a))return A.d(a.slice(0),b.i("G<0>"))
s=A.d([],b.i("G<0>"))
for(r=J.C(a);r.l();)B.b.n(s,r.gp())
return s},
nB(a,b){var s=A.be(a,!1,b)
s.$flags=3
return s},
rA(a){var s
A.d2(0,"start")
s=A.p(a,t.S)
return A.qx(s)},
f(a,b,c){return new A.bR(a,A.mf(a,!1,b,c,!1,""))},
o4(a,b,c){var s=J.C(b)
if(!s.l())return a
if(c.length===0){do a+=A.j(s.gp())
while(s.l())}else{a+=A.j(s.gp())
while(s.l())a=a+c+A.j(s.gp())}return a},
ru(){return A.bG(new Error())},
cF(a){if(a<-864e13||a>864e13)A.b9(A.am(a,-864e13,864e13,"millisecondsSinceEpoch",null))
A.bv(!1,"isUtc",t.y)
return new A.ak(a,0,!1)},
ai(a,b,c){var s=A.nH(a,b,c,0,0,0,0,0,!1)
return new A.ak(s==null?new A.dQ(a,b,c,0,0,0,0,0).$0():s,0,!1)},
q4(a,b,c){var s=A.nH(a,b,c,0,0,0,0,0,!0)
return new A.ak(s==null?new A.dQ(a,b,c,0,0,0,0,0).$0():s,0,!0)},
q6(a,b,c){var s="microsecond"
if(b<0||b>999)throw A.k(A.am(b,0,999,s,null))
if(a<-864e13||a>864e13)throw A.k(A.am(a,-864e13,864e13,"millisecondsSinceEpoch",null))
if(a===864e13&&b!==0)throw A.k(A.m3(b,s,"Time including microseconds is outside valid range"))
A.bv(c,"isUtc",t.y)
return a},
q5(a){var s=Math.abs(a),r=a<0?"-":""
if(s>=1000)return""+a
if(s>=100)return r+"0"+s
if(s>=10)return r+"00"+s
return r+"000"+s},
ns(a){if(a>=100)return""+a
if(a>=10)return"0"+a
return"00"+a},
dR(a){if(a>=10)return""+a
return"0"+a},
fz(a,b,c){return new A.aE(b+1000*c+36e8*a)},
dS(a){if(typeof a=="number"||A.lh(a)||a==null)return J.q(a)
if(typeof a=="string")return JSON.stringify(a)
return A.nG(a)},
q8(a,b){A.bv(a,"error",t.K)
A.bv(b,"stackTrace",t.l)
A.q7(a,b)},
dI(a){return new A.dH(a)},
bL(a,b){return new A.bc(!1,null,b,a)},
m3(a,b,c){return new A.bc(!0,a,b,c)},
js(a,b){return new A.d1(null,null,!0,a,b,"Value not in range")},
am(a,b,c,d,e){return new A.d1(b,c,!0,a,d,"Invalid value")},
r5(a,b,c,d){if(a<b||a>c)throw A.k(A.am(a,b,c,d,null))
return a},
jt(a,b,c){if(0>a||a>c)throw A.k(A.am(a,0,c,"start",null))
if(b!=null){if(a>b||b>c)throw A.k(A.am(b,a,c,"end",null))
return b}return c},
d2(a,b){if(a<0)throw A.k(A.am(a,0,null,b,null))
return a},
fI(a,b,c,d,e){return new A.dT(b,!0,a,e,"Index out of range")},
aY(a){return new A.d9(a)},
o7(a){return new A.em(a)},
kv(a){return new A.cn(a)},
ab(a){return new A.dO(a)},
fD(a,b){return new A.fC(a,b)},
qg(a,b,c){var s,r
if(A.mU(a)){if(b==="("&&c===")")return"(...)"
return b+"..."+c}s=A.d([],t.s)
B.b.n($.aU,a)
try{A.ty(a,s)}finally{if(0>=$.aU.length)return A.b($.aU,-1)
$.aU.pop()}r=A.o4(b,t.hf.a(s),", ")+c
return r.charCodeAt(0)==0?r:r},
me(a,b,c){var s,r
if(A.mU(a))return b+"..."+c
s=new A.bZ(b)
B.b.n($.aU,a)
try{r=s
r.a=A.o4(r.a,a,", ")}finally{if(0>=$.aU.length)return A.b($.aU,-1)
$.aU.pop()}s.a+=c
r=s.a
return r.charCodeAt(0)==0?r:r},
ty(a,b){var s,r,q,p,o,n,m,l=a.gv(a),k=0,j=0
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
nC(a,b,c,d){var s
if(B.i===c){s=B.d.gO(a)
b=J.bb(b)
return A.mC(A.bB(A.bB($.m0(),s),b))}if(B.i===d){s=B.d.gO(a)
b=J.bb(b)
c=J.bb(c)
return A.mC(A.bB(A.bB(A.bB($.m0(),s),b),c))}s=B.d.gO(a)
b=J.bb(b)
c=J.bb(c)
d=J.bb(d)
d=A.mC(A.bB(A.bB(A.bB(A.bB($.m0(),s),b),c),d))
return d},
dQ:function dQ(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
ak:function ak(a,b,c){this.a=a
this.b=b
this.c=c},
aE:function aE(a){this.a=a},
kK:function kK(){},
W:function W(){},
dH:function dH(a){this.a=a},
bo:function bo(){},
bc:function bc(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
d1:function d1(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.a=c
_.b=d
_.c=e
_.d=f},
dT:function dT(a,b,c,d,e){var _=this
_.f=a
_.a=b
_.b=c
_.c=d
_.d=e},
d9:function d9(a){this.a=a},
em:function em(a){this.a=a},
cn:function cn(a){this.a=a},
dO:function dO(a){this.a=a},
e8:function e8(){},
d6:function d6(){},
kL:function kL(a){this.a=a},
fC:function fC(a,b){this.a=a
this.b=b},
e:function e(){},
a_:function a_(a,b,c){this.a=a
this.b=b
this.$ti=c},
al:function al(){},
l:function l(){},
eF:function eF(){},
bA:function bA(){this.b=this.a=0},
ef:function ef(a){var _=this
_.a=a
_.c=_.b=0
_.d=-1},
bZ:function bZ(a){this.a=a},
nt(a,b){return A.l9(new v.G.Promise(A.os(new A.fG(a))))},
fS:function fS(a){this.a=a},
fG:function fG(a){this.a=a},
fE:function fE(a){this.a=a},
fF:function fF(a){this.a=a},
mK(a){var s
if(typeof a=="function")throw A.k(A.bL("Attempting to rewrap a JS function.",null))
s=function(b,c){return function(d){return b(c,d,arguments.length)}}(A.t8,a)
s[$.m_()]=a
return s},
os(a){var s
if(typeof a=="function")throw A.k(A.bL("Attempting to rewrap a JS function.",null))
s=function(b,c){return function(d,e){return b(c,d,e,arguments.length)}}(A.t9,a)
s[$.m_()]=a
return s},
t8(a,b,c){t.Z.a(a)
if(A.ao(c)>=1)return a.$1(b)
return a.$0()},
t9(a,b,c,d){t.Z.a(a)
A.ao(d)
if(d>=2)return a.$2(b,c)
if(d===1)return a.$1(b)
return a.$0()},
ud(a,b,c){var s,r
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
oS(a,b){var s=new A.ae($.R,b.i("ae<0>")),r=new A.db(s,b.i("db<0>"))
a.then(A.c7(new A.lJ(r,b),1),A.c7(new A.lK(r),1))
return s},
lJ:function lJ(a,b){this.a=a
this.b=b},
lK:function lK(a){this.a=a},
uR(a,b){var s,r,q,p,o,n,m,l,k=A.J(t.N),j=B.a.k(a).toLowerCase()
for(s=$.ps(),s=new A.ac(s,A.u(s).i("ac<1,2>")).gv(0);s.l();){r=s.d
q=r.a
if(!A.S(j,q,0))q=A.S(q,j,0)
else q=!0
if(q){k.C(0,r.b)
break}}for(s=b.length,q=t.s,p=0;p<b.length;b.length===s||(0,A.r)(b),++p){o=B.a.k(b[p])
if(o.length===0)continue
n=B.a.a6(o,A.f("\\s+",!0,!1))
m=n.length
if(m!==0){if(0>=m)return A.b(n,0)
l=B.a.k(n[0])
if(!B.b.h(A.d(["\u0639\u0631\u0636","\u0643\u064a\u0633","\u0639\u0644\u0628\u0629","\u0628\u0627\u0643\u064a\u062a","\u0643\u0631\u062a\u0648\u0646\u0629","\u0632\u062c\u0627\u062c\u0629","\u0628\u0631\u0637\u0645\u0627\u0646","\u0639\u0628\u0648\u0629","\u0642\u0637\u0639\u0629","\u0645\u0646\u062a\u062c","\u0645\u0646\u062a\u062c\u0627\u062a"],q),l))if(l.length>=3&&!k.u(0,new A.lL(l)))k.n(0,l)}}s=A.p(k,k.$ti.c)
return s},
lL:function lL(a){this.a=a},
uf(a){var s=new A.ls(a.toLowerCase()),r=t.s
if(s.$1(A.d(["\u062e\u0637 \u0627\u0644\u064a\u062f","\u064a\u062f\u0648\u064a","handwritten"],r)))return B.aQ
if(s.$1(A.d(["\u0634\u0637\u0628","\u062a\u0644\u0627\u0639\u0628","tamper"],r)))return B.aR
if(s.$1(A.d(["\u0634\u0627\u0634\u0629","screen"],r)))return B.aI
if(s.$1(A.d(["\u0644\u064a\u0633 \u0628\u0648\u0646","\u0644\u064a\u0633\u062a \u0641\u0627\u062a\u0648\u0631\u0629","\u0646\u0648\u0639 \u0627\u0644\u0625\u064a\u0635\u0627\u0644 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f","not a receipt"],r)))return B.aN
if(s.$1(A.d(["\u063a\u064a\u0631 \u0648\u0627\u0636\u062d","\u0645\u0637\u0645\u0648\u0633","\u063a\u064a\u0631 \u0645\u0642\u0631\u0648\u0621","\u0628\u0627\u0647\u062a","blurry","unreadable"],r)))return B.aO
if(s.$1(A.d(["\u063a\u064a\u0631 \u0643\u0627\u0645\u0644","\u0645\u0642\u0637\u0648\u0639","\u0646\u0627\u0642\u0635","\u0643\u0639\u0628","incomplete"],r)))return B.aP
if(s.$1(A.d(["\u062a\u0627\u0631\u064a\u062e","\u0641\u062a\u0631\u0629","date"],r)))return B.aL
if(s.$1(A.d(["\u0641\u0631\u0639","branch"],r)))return B.aK
if(s.$1(A.d(["\u0633\u0644\u0633\u0644\u0629","\u0645\u062a\u062c\u0631","chain","store"],r)))return B.aJ
if(s.$1(A.d(["\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649","\u062d\u062f \u0623\u062f\u0646\u0649","\u0623\u0642\u0644 \u0645\u0646","minimum","\u0625\u0646\u0641\u0627\u0642"],r)))return B.D
if(s.$1(A.d(["\u0645\u0646\u062a\u062c\u0627\u062a","\u0645\u0646\u062a\u062c","\u0623\u0635\u0646\u0627\u0641","products"],r)))return B.C
return B.E},
uG(a){var s,r,q
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=a[r]
if(B.a.k(q).length===0)continue
if(!B.b6.h(0,A.uf(q)))return!1}return!0},
aw:function aw(a,b){this.a=a
this.b=b},
ls:function ls(a){this.a=a},
nD(a){var s,r=A.f("[\u0623\u0625\u0622]",!0,!1)
r=A.n(a.toLowerCase(),r,"\u0627")
r=A.n(r,"\u0629","\u0647")
r=A.n(r,"\u0649","\u064a")
s=A.f("[\u0640\\u064B-\\u0652]",!0,!1)
r=A.n(r,s,"")
s=A.f("[^\\p{L}\\s]",!0,!0)
r=A.n(r,s," ")
s=A.f("\\s+",!0,!1)
return B.a.k(A.n(r,s," "))},
qo(a){return"\u062a\u0646\u0628\u064a\u0647 \u062a\u062f\u0642\u064a\u0642 \u0623\u0633\u0639\u0627\u0631: \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0644\u064a\u0629 \u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0627\u0644\u0645\u0642\u0631\u0648\u0621\u0629 \u0628\u0639\u064a\u062f\u0629 \u062c\u062f\u0627\u064b \u0639\u0646 \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0639\u062a\u0627\u062f\u060c \u0631\u0628\u0645\u0627 \u0623\u064f\u062e\u0630 \u0627\u0644\u0633\u0639\u0631 \u0645\u0646 \u0633\u0637\u0631 \u0645\u062c\u0627\u0648\u0631. \u0623\u0639\u062f \u0642\u0631\u0627\u0621\u0629 \u0643\u0644 \u0635\u0646\u0641 \u0645\u0646\u0647\u0627 \u0628\u062f\u0642\u0629: \u062e\u0630 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0646 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641 \u0646\u0641\u0633\u0647 \u0641\u0642\u0637 (\u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u0641\u0642\u064a \u0644\u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641\u060c \u0623\u0648 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0628\u0648\u0646 \u0628\u064a\u0637\u0628\u0639 \u0627\u0644\u0627\u0633\u0645 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 \u0641\u0648\u0642 \u0627\u0644\u0623\u0631\u0642\u0627\u0645\u060c \u0632\u064a \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a)\u060c \u0648\u062a\u0623\u0643\u062f \u0623\u0646 \u0627\u0644\u0643\u0645\u064a\u0629 \xd7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631. \u0644\u0627 \u062a\u063a\u064a\u0651\u0631 \u0627\u0644\u0633\u0639\u0631 \u0625\u0644\u0627 \u0644\u0648 \u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u0639\u0644\u0627\u064b \u0645\u062e\u062a\u0644\u0641\u0627\u064b\u060c \u0648\u0644\u0627 \u062a\u062e\u062a\u0631\u0639 \u0623\u0631\u0642\u0627\u0645\u0627\u064b:\n"+J.a6(a,new A.fV(),t.N).F(0,"\n")},
qn(a,b,c){return(J.bK(c.f,new A.fU())||c.c>0)&&J.V(a)<J.V(b)},
aN:function aN(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
fV:function fV(){},
fU:function fU(){},
eb(a){return J.bK(a,new A.h3())},
nJ(a){var s,r,q,p,o,n=A.d([],t.gE)
for(s=J.C(a),r=t.N;s.l();){q=s.gp()
p=B.a.k(q.gb4())
o=q.gaw()
o=o==null?null:B.a.k(o)
n.push(A.a0(["barcode",p,"name",o==null?"":o],r,r))}return n},
qC(a){var s,r,q,p,o,n=new A.h4(),m=t.N,l=A.K(m,t.gI)
t.fF.a(a)
s=a==null?B.aw:a
m=A.T(s,m,t.z)
m=new A.ac(m,A.u(m).i("ac<1,2>")).gv(0)
s=t.f
while(m.l()){r=m.d
q=r.a
p=s.a(r.b)
o=p.j(0,"productSetVersion")
o=o==null?null:J.q(o)
if(o==null)o=""
l.m(0,q+"|"+o,new A.bT(n.$1(p.j(0,"selectedBarcodes")),n.$1(p.j(0,"selectedProductNames"))))}return l},
bU(a,b){var s=0,r=A.as(t.L),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d
var $async$bU=A.at(function(c,a0){if(c===1){o.push(a0)
s=p}for(;;)switch(s){case 0:if(!A.eb(a)){q=a
s=1
break}n=A.nJ(b)
k=t.N
j=A.J(k)
for(i=J.C(a);i.l();){h=i.gp().dy
if(h!=null)j.n(0,h.y)}if(j.h(0,""))throw A.k(B.r)
g=A.K(k,t.gI)
k=A.bs(j,j.r,j.$ti.c),j=k.$ti.c
case 3:if(!k.l()){s=4
break}i=k.d
m=i==null?j.a(i):i
f=A.qA(m,a,n)
l=$.h1.j(0,f)
s=l==null?5:6
break
case 5:p=8
s=11
return A.X($.nK.$2(m,n),$async$bU)
case 11:l=a0
p=2
s=10
break
case 8:p=7
d=o.pop()
throw A.k(B.r)
s=10
break
case 7:s=2
break
case 10:i=l
if($.h1.a>20)$.h1.aF(0)
$.h1.m(0,f,i)
case 6:g.C(0,l)
s=3
break
case 4:q=A.qB(a,g)
s=1
break
case 1:return A.aq(q,r)
case 2:return A.ap(o.at(-1),r)}})
return A.ar($async$bU,r)},
qA(a,b,c){var s,r,q,p=A.J(t.N)
for(s=J.C(b);s.l();){r=s.gp().dy
if(r!=null&&r.y===a)p.n(0,r.a)}s=A.x(c)
q=new A.D(c,s.i("a(1)").a(new A.h2()),s.i("D<1,a>")).F(0,"\x02")
return a+"\x03"+p.F(0,",")+"\x03"+q},
qB(b0,b1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8=null,a9=A.d([],t.n)
for(s=J.C(b0),r=t.bk;s.l();){q=s.gp()
p=q.dy
if(p==null)a9.push(q)
else{o=q.a
n=o+"|"+p.a
m=b1.j(0,n)
m=m==null?a8:m.a
if(m==null)m=B.h
n=b1.j(0,n)
n=n==null?a8:n.b
if(n==null)n=B.h
r.a(m)
r.a(B.h)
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
a9.push(new A.L(o,l,k,j,i,h,g,f,e,d,B.h,m,n,c,b,a,a0,a1,a2,a3,a4,a5,p,a6,a7,q))}}return a9},
bT:function bT(a,b){this.a=a
this.b=b},
cY:function cY(){},
h3:function h3(){},
h4:function h4(){},
h5:function h5(){},
h2:function h2(){},
hv(a){var s,r,q,p,o,n,m,l,k=A.J(t.N)
for(s=J.C(a);s.l();){r=s.gp()
for(q=r.y,p=q.length,o=0;o<q.length;q.length===p||(0,A.r)(q),++o){n=B.a.k(q[o])
if(n.length!==0)k.n(0,n)}q=B.a.k(r.c)
if(q.length!==0)k.n(0,q)
q=B.a.k(r.b)
if(q.length!==0)k.n(0,q)
q=r.dy
m=q!=null?q.r:r.as
for(r=m.length,o=0;o<m.length;m.length===r||(0,A.r)(m),++o){l=B.a.k(m[o]).split(" ")
if(l.length!==0&&B.b.gE(l).length>=3)k.n(0,B.b.gE(l))}}return k},
qZ(a7,a8,a9,b0,b1,b2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=J.a1(b1)
if(a6.gJ(b1))return null
s=b2!=null
r=s&&b2.ch.length!==0?b2.ch:a9
q=s&&b2.cx.length!==0?b2.cx:b0
p=s&&b2.cy.length!==0?b2.cy:a8
o=s&&J.aa(b2.f)?b2.f:a7
n=B.a.k(r)
if(n.length!==0){m=A.md(a6.Y(b1,new A.j5(n.toLowerCase())),t.p)
if(m!=null)return m}if(B.a.k(q).length!==0){m=A.md(a6.Y(b1,new A.j6(A.z(q))),t.p)
if(m!=null)return m}if(B.a.k(p).length!==0){m=A.md(a6.Y(b1,new A.j7(A.z(p))),t.p)
if(m!=null)return m}n=J.a1(o)
if(n.gS(o)){l=A.K(t.p,t.S)
k=A.hv(b1)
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
if(A.S(d,a0,0))e.n(0,a)}}if(!B.b.aj(f,new A.j8(e)))continue}for(g=n.gv(o),f=h.c,a1=0,a2=0;g.l();){c=g.gp()
if(A.aQ(c,f,h,k,b1,!0)){a1+=c.gaq();++a2}}if(a2>0){g=h.f
g=g>0&&a1>=g}else g=!1
if(g)l.m(0,h,B.c.B(h.f)*100+a2)}else{for(g=n.gv(o),f=h.c,a3=0,a2=0;g.l();){c=g.gp()
if(A.aQ(c,f,h,k,b1,!0)){a3+=A.d_(c);++a2}}if(a2>0&&a3>=h.d)l.m(0,h,h.d*100+a2)}}if(l.a!==0){a6=l.$ti.i("ac<1,2>")
a4=A.p(new A.ac(l,a6),a6.i("e.E"))
B.b.a5(a4,new A.j9())
return B.b.gE(a4).a}}if(s&&b2.c>0){a6=a6.Y(b1,new A.ja(b2))
a5=A.p(a6,a6.$ti.i("e.E"))
B.b.a5(a5,new A.jb())
if(a5.length!==0)return B.b.gE(a5)}return null},
r0(a,b,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d={},c=A.qZ(B.j,"","","",b,a0)
if(c==null)return null
s=a0==null
r=!s
q=r&&J.aa(a0.f)?a0.f:B.j
p=A.hv(b)
o=J.a1(q)
n=0
if(o.gS(q))for(r=o.gv(q),o=c.c,m=0;r.l();){l=r.gp()
if(A.aQ(l,o,c,p,b,!0)){n+=A.d_(l)
m+=l.gaq()}}else m=r&&a0.c>0&&c.gM()?a0.c:0
d.a=1
if(c.gM()){k=c.gU()>0?c.gU():c.f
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
o=r.i("D<1,Z>")
A.p(new A.D(s,r.i("Z(1)").a(new A.j4(d)),o),o.i("t.E"))
s=d.a
if(s>1)if(c.at==="voucher"||h>0){f=g===B.c.aM(g)?B.c.B(g):g
s=d.a
e=""+s+" \xd7 "+c.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f)+" \u062c\u0646\u064a\u0647)"}else e=""+s+" \xd7 "+c.ax
else e=c.ax
return new A.M(c,s,n>0?n:c.d,g,e,B.h,0)},
qM(b5,b6,b7,b8,b9,c0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=J.cc(b7,new A.hO()),b4=A.p(b3,b3.$ti.i("e.E"))
B.b.a5(b4,new A.hP())
b3=t.S
s=A.J(b3)
r=A.d([],t.s)
q=t.i
p=A.K(b3,q)
for(b3=J.a1(b8),o=0;o<b3.gq(b8);++o){n=c0.j(0,o)
if(n==null)n=0
if(n<=0)continue
m=b3.j(b8,o)
if(!B.b.u(b4,new A.hQ(m,b6,b9)))continue
l=A.d_(m)
k=m.gbG()
p.m(0,o,l>0?k*(n/l):k)
s.n(0,o)
B.b.n(r,m.a)}j=A.d([],t.q)
i=p.$ti
h=new A.ah(p,i.i("ah<2>")).W(0,0,new A.hR(),q)
for(q=b4.length,g=!b5,i=i.i("bm<1,2>"),f=t.h,e=0;e<b4.length;b4.length===q||(0,A.r)(b4),++e){d=b4[e]
c={}
b=d.f
if(!(b>0)){a=d.e
if(a!=="by_spend")a=a==="combo_spend"
else a=!0
b=a?B.c.ar(b-d.w,0,1/0):0}if(b<=0)continue
a0=A.d([],f)
for(a=new A.bm(p,p.r,p.e,i),a1=d.c,a2=0;a.l();){a3=a.d
a4=a3.b
if(a4<=0)continue
a5=a3.a
m=b3.j(b8,a5)
if(!(A.iP(m,d)&&A.aQ(m,a1,d,b6,b9,!1)))continue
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
a4=a1.i("D<1,Z>")
A.p(new A.D(a,a1.i("Z(1)").a(new A.hS(c)),a4),a4.i("t.E"))
a=c.a
B.b.n(j,new A.M(d,a,a,b2*a,A.nP(d,a,b2),r,h))
if(g)break}return new A.dl(s,j)},
iZ(a,b,c,d,e,f,g){var s,r,q,p,o,n,m,l={},k=new A.j3(f,c,a,b,g)
l.a=null
if(d==null)l.a=0
else{if(A.dF(g)!=="consuming"&&A.mw(e))s=d>1?d:0
else s=a&&d>0?d:0
l.a=s}r=new A.j_(l)
l.b=r.$1(k.$1(e))
r=new A.j2(l,r)
if(A.dF(g)!=="consuming"){q=f!=null&&J.aa(f.f)?f.f:c
p=A.r3(q,e)
if(p.gS(p)){o=J.cc(e,new A.j0(p))
o=A.p(o,o.$ti.i("e.E"))
r.$1(k.$1(o))}n=A.qY(q,e)
if(n.gS(n)){m=A.r2(q,e,n)
if(m.a!==0){r.$1(k.$2$generalAcceptedLines(e,n))
o=J.cc(e,new A.j1(m))
o=A.p(o,o.$ti.i("e.E"))
r.$1(k.$1(o))}}}return l.b},
r3(a,b){var s,r,q=new A.jp(),p=J.a8(b),o=p.Y(b,new A.jn(q)),n=A.p(o,o.$ti.i("e.E"))
if(n.length===0)return B.l
s=A.J(t.N)
for(p=p.gv(b),o=J.a8(a);p.l();){r=p.gp()
if(!q.$1(r)||B.b.h(n,r))continue
if(o.u(a,new A.jo(r,b,n)))s.n(0,r.a)}return s},
qI(a){var s
t.p.a(a)
s=!1
if(!a.ga9())if(a.gM()||a.e==="by_spend")if(A.bV(a))s=!(a.fx==null&&a.fr===!1&&a.gac())
return s},
nT(a){var s
t.p.a(a)
if(!a.ga9())s=(a.gM()||a.e==="by_spend")&&a.gac()&&!A.bV(a)
else s=!1
return s},
nS(a){var s=a.d?1:0
return""+s+"|"+B.a.k(a.e)+"|"+A.z(a.a)},
qY(a,b){var s,r,q=J.a8(b),p=q.Y(b,A.uM()),o=A.p(p,p.$ti.i("e.E"))
if(o.length===0||!q.u(b,A.uO()))return B.l
s=A.J(t.N)
for(q=J.C(a);q.l();){p=q.gp()
if(!p.d)continue
r="1|"+B.a.k(p.e)+"|"+A.z(p.a)
if(s.h(0,r))continue
if(B.b.u(o,new A.iV(p,b)))s.n(0,r)}return s},
r2(a,b,c){var s,r,q,p,o,n,m,l,k=A.J(t.N)
for(s=J.C(b),r=J.a8(a);s.l();){q=s.gp()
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
if(p||n)p=(q.gav()>0||q.gb9()>0)&&!A.bV(q)
else p=m}else p=m
if(!p)continue
if(r.u(a,new A.jh(c,q,b)))k.n(0,q.a)}return k},
mx(a){return J.px(a,0,new A.jc(),t.i)},
mu(a){var s,r,q,p,o,n,m
for(s=a.a,r=s.cy,q=r.length,p=0,o=0;o<q;++o){n=r[o].d
if(n>p)p=n}for(r=s.dx,q=r.length,o=0;o<q;++o){m=r[o]
if(m.gbF()>p)p=m.gbF()}if(p>0)return p
r=s.ay
if(r>0)return r
return s.gX()>0?s.gX():0},
iP(a,b){var s,r,q,p,o,n,m=B.a.k(a.e)
if(m.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.u(s,new A.iQ(m)))return!0
if(B.b.u(s,new A.iR(m)))return!0}r=A.z(a.a)
if(r.length===0)return!1
if(B.b.u(b.as,new A.iS(r)))return!0
if(A.mv(a,b,null))return!0
if(b.fx==null&&b.fr===!1&&b.gac())return!1
s=A.p(b.y,t.N)
q=B.a.k(b.c)
if(q.length!==0&&B.a.a6(q,A.f("\\s+",!0,!1)).length<=3)s.push(q)
for(q=s.length,p=0;p<s.length;s.length===q||(0,A.r)(s),++p){o=A.z(s[p])
if(o.length>=3)n=A.S(r,o,0)
else n=!1
if(n)return!0}return!1},
qX(a){t.p.a(a)
return a.e!=="by_quantity"&&a.f>0},
r4(a,b,c){var s,r,q=J.a8(a),p=q.W(a,0,new A.jq(),t.i),o=J.cc(b,A.oT()),n=A.p(o,o.$ti.i("e.E"))
o=c==="consuming"
if(o&&n.length===0)return new A.ct(0,p)
for(q=q.gv(a),s=0;q.l();){r=q.gp()
if(o?B.b.u(n,new A.jr(r)):r.d)s+=r.gbG()}return new A.ct(s,p)},
qS(a,b){var s,r,q=J.cc(b,new A.iD()),p=A.p(q,q.$ti.i("e.E"))
if(p.length===0)return a
q=A.d([],t.c)
for(s=J.C(a);s.l();){r=s.gp()
if(r.d&&!B.b.u(p,new A.iE(r)))q.push(r.ai(!1))
else q.push(r)}return q},
nP(a,b,c){var s,r
if(b<=1)return a.ax
if(a.at==="voucher"||c>0){s=c*b
r=s===B.c.aM(s)?B.c.B(s):s
return""+b+" \xd7 "+a.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(r)+" \u062c\u0646\u064a\u0647)"}return""+b+" \xd7 "+a.ax},
qQ(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g=J.a1(a)
if(g.gJ(a))return a
s=c>0?c:0
if(s<=0)return a
if(g.W(a,0,new A.iA(),t.S)<=s)return a
r=A.be(a,!0,t.E)
B.b.a5(r,new A.iB())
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
h=i.i("D<1,Z>")
A.p(new A.D(j,i.i("Z(1)").a(new A.iC(p)),h),h.i("t.E"))
B.b.n(q,new A.M(l,p,n.c,k*p,A.nP(l,p,k),n.r,n.w))
p-=p}return q},
qL(a,b,c,d,e,f,g){var s,r=new A.hE(d,f,c,e,a,b,g),q=A.nL()
if(q==null||J.bw(e))return r.$0()
s=f!=null&&J.aa(f.f)?f.f:c
if(J.bw(s))return r.$0()
return q.dv(A.r_(a,b,s,d,f,g),e,r)},
r_(a,b,c,d,e,f){var s,r,q,p,o,n,m=null,l=a?"M1":"M0"
l=l+(b?"C1":"C0")+"|"+f
if(d!=null){s=A.p(d,A.u(d).c)
B.b.an(s)
l=l+"|G"+B.e.V(s,m)}l=e==null?l+"|R-":l+"|R"+A.j(e.c)+"|"+B.e.V(e.ch,m)+B.e.V(e.CW,m)
for(s=J.C(c);s.l();l=r){r=s.gp()
q=B.e.V(r.a,m)
p=r.b
o=r.c
n=r.d?1:0
r=l+"|P"+q+","+A.j(p)+","+o+","+n+","+B.e.V(r.e,m)+","+A.j(r.f)+","+A.j(r.r)+","+A.j(r.w)}return l.charCodeAt(0)==0?l:l},
qK(g7,g8,g9,h0,h1,h2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6=J.a1(h0)
if(g6.gJ(h0))return A.d([],t.q)
s=h1!=null
r=s&&J.aa(h1.f)?h1.f:g9
q=t.N
p=A.J(q)
if(s){o=h1.CW
if(o.length!==0)p.C(0,o)
o=B.a.k(h1.ch)
if(o.length!==0)p.n(0,o)}o=J.a1(r)
if(o.gJ(r)){n=A.r0(g7,h0,h1)
g6=t.q
return n!=null?A.d([n],g6):A.d([],g6)}m=A.K(q,t.L)
l=t.S
k=A.K(q,l)
for(j=g6.gv(h0);j.l();){i=A.iv(j.gp())
if(i!=null){h=k.j(0,i)
k.m(0,i,(h==null?0:h)+1)}}for(g6=g6.gv(h0);g6.l();){j=g6.gp()
g=A.nN(j)
f=A.iv(j)
h=f==null
if(!h){e=k.j(0,f)
d=(e==null?0:e)>1}else d=!1
if(d)c=f
else if(A.S(g,"_family",0))c=g
else{h=h?g:f
c=h}J.eM(m.az(c,new A.hF()),j)}b=A.d([],t.q)
a=A.J(q)
a0=A.hv(h0)
a1=A.K(l,l)
for(a2=0;a2<o.gq(r);++a2)a1.m(0,a2,A.d_(o.j(r,a2)))
for(g6=new A.aF(m,m.r,m.e,m.$ti.i("aF<2>")),j=t.h,h=t.s,e=t.p;g6.l();){a3=g6.d
a4=J.a8(a3)
a5=a4.u(a3,new A.hG())
if(a5&&A.dF(h2)==="consuming"){a6=A.qM(g7,a0,a3,r,h0,a1)
B.b.C(b,a6.b)
for(a3=a6.a,a4=A.u(a3),a7=new A.aR(a3,a3.r,a4.i("aR<1>")),a7.c=a3.e,a4=a4.c;a7.l();){a3=a7.d
a1.m(0,a3==null?a4.a(a3):a3,0)}continue}if(a5){a8=A.be(a3,!0,e)
B.b.a5(a8,new A.hH())
a9=a4.Y(a3,new A.hI()).gq(0)>1
if(a9){b0=A.be(a3,!0,e)
B.b.a5(b0,new A.hJ())}else{b0=A.be(a3,!0,e)
B.b.a5(b0,A.uN())}b1=A.J(l)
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
if(A.S(c7,d3,0)||d4)if(A.S(c7,d3,0)||A.bz(c7,b9).h(0,d3))c0.n(0,d2)
else if(d4){if(c4){d5=B.b.h(c3.x,d2)
if(d5)c0.n(0,d2)}else{d6=c2.length
d7=0
for(;;){if(!(d7<c2.length)){d5=!1
break}d8=A.z(c2[d7])
if(A.S(d8,d3,0)){c0.n(0,d2)
d5=!0
break}c2.length===d6||(0,A.r)(c2);++d7}}if(!d5)if(!A.S(c7,"\u0633\u064a\u062c",0))d6=A.S(c7,"\u0643\u0644\u0648\u0633",0)||d3.length<=4
else d6=!0
else d6=!1
if(d6)c0.n(0,d2)}}}}if(!B.b.aj(b9,new A.hK(c0)))continue}d9=A.d([],j)
for(b9=b5.c,e0=0,e1=0,a2=0;a2<o.gq(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.aQ(c5,b9,b5,a0,h0,!0)){e3=A.d_(c5)
e4=c5.gaq()
e0+=e3>0?e4*(e2/e3):e4
e1+=e2
B.b.n(d9,a2)}}b9=!1
if(g8)if(s){b9=h1.c
b9=b9>0&&e0>b9}if(b9)e0=h1.c
if(b2!=null&&e0>b2)e0=b2
b9=b5.a
c1=B.b.gE(a8).a!==b9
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
e6=b7?B.c.ar(b5.f-b5.w,0,1/0):0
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
b2=B.c.ar(e0-(e5&&a4?e0:f3*a7),0,1/0)
b1.C(0,d9)
if(b5.gX()>0)f4=b5.gX()
else{b7=b5.ay
f4=b7>0?b7:0}f5=f4*a7
a7=b5.cy
b7=A.x(a7)
b8=b7.i("D<1,Z>")
A.p(new A.D(a7,b7.i("Z(1)").a(new A.hL(e9)),b8),b8.i("t.E"))
a7=e9.a
if(a7>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aM(f5)?B.c.B(f5):f5
f7=""+e9.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a7+" \xd7 "+b5.ax
else f7=b5.ax
a.n(0,b9)
f8=A.d([],h)
for(a7=d9.length,d1=0;d1<d9.length;d9.length===a7||(0,A.r)(d9),++d1)B.b.n(f8,o.j(r,d9[d1]).a)
B.b.n(b,new A.M(b5,e9.a,e1,f5,f7,f8,e0))
if(a9){if(b6)break
b3=f2}if(b2<=0)break}}for(a3=b1.$ti,a4=new A.aR(b1,b1.r,a3.i("aR<1>")),a4.c=b1.e,a3=a3.c;a4.l();){a7=a4.d
a1.m(0,a7==null?a3.a(a7):a7,0)}}else{b0=A.be(a3,!0,e)
B.b.a5(b0,new A.hM())
for(a3=b0.length,b4=0;b4<b0.length;b0.length===a3||(0,A.r)(b0),++b4){b5=b0[b4]
d9=A.d([],j)
for(a4=b5.c,f9=0,a2=0;a2<o.gq(r);++a2){c5=o.j(r,a2)
e2=a1.j(0,a2)
if(e2==null)e2=0
if(e2>0&&A.aQ(c5,a4,b5,a0,h0,!0)){f9+=e2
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
b7=a7.i("D<1,Z>")
A.p(new A.D(a4,a7.i("Z(1)").a(new A.hN(g0)),b7),b7.i("t.E"))
a4=g0.a
if(a4>1)if(b5.at==="voucher"||f4>0){f6=f5===B.c.aM(f5)?B.c.B(f5):f5
f7=""+g0.a+" \xd7 "+b5.ax+" (\u0625\u062c\u0645\u0627\u0644\u064a "+A.j(f6)+" \u062c\u0646\u064a\u0647)"}else f7=""+a4+" \xd7 "+b5.ax
else f7=b5.ax
a.n(0,b5.a)
f8=A.d([],h)
for(a4=d9.length,d1=0;d1<d9.length;d9.length===a4||(0,A.r)(d9),++d1)B.b.n(f8,o.j(r,d9[d1]).a)
B.b.n(b,new A.M(b5,g0.a,g1,f5,f7,f8,0))}}}}return b},
d_(a){var s,r,q,p,o,n,m,l,k,j,i=a.c
i=i>0?i:1
s=A.z(a.a)
r=B.a.k(a.e)
if(r.length!==0&&B.b7.h(0,r))return i*2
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
nO(a){var s,r=A.u(a),q=r.i("bk<1,a>"),p=q.i("w<e.E>"),o=A.bS(new A.w(new A.bk(a,r.i("a(1)").a(new A.hB()),q),q.i("i(e.E)").a(new A.hC()),p),p.i("e.E"))
p=A.u(o)
q=p.i("w<1>")
s=A.bS(new A.w(o,p.i("i(1)").a(new A.hD()),q),q.i("e.E"))
return s.a!==0?s:o},
ec(a){var s,r,q=A.z(a),p=A.f("(?:\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0643\u0648\u0628\u0648\u0646|\u062e\u0635\u0645|\u0645\u0628\u0644\u063a|voucher|\u0643\u0627\u0634 \u0628\u0627\u0643|\u0643\u0627\u0634)\\s*\\d+",!0,!1)
q=A.n(q,p,"")
p=A.f("\\d+\\s*(?:\u062c\\.\u0645|\u062c\\s*\\.\\s*\u0645|\u062c\u0646\u064a\u0647|\u062c\u0646\u064a\u0647\u0627|\u062c|egp|le)\\b",!0,!1)
q=A.n(q,p,"")
s=$.p5().H(q)
if(s!=null){p=s.b
if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
return A.fX(p,null)}r=$.p6().H(q)
if(r!=null){p=r.b
if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
return A.fX(p,null)}return null},
ms(a,b){var s,r,q,p=a!=null
if(p)s=a.e==="by_spend"||a.f>0
else s=!1
if(s)return null
s=A.f("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)[^\\)]*\\)",!0,!1)
r=A.ec(A.n(b,s,""))
if(r!=null)return r
if(p&&a.b.length!==0){q=A.z(B.b.gE(B.a.a6(a.b,A.f("(?:->|=>|\u2192|\u0627\u062d\u0635\u0644|\u0648\u0627\u062d\u0635\u0644|\u0627\u0643\u0633\u0628|\u0648\u0627\u0643\u0633\u0628|\u0647\u062f\u064a\u0647|\u0647\u062f\u064a\u0629|\u0645\u062c\u0627\u0646\u0627|\u0645\u062c\u0627\u0646\u0627\u064b|\u0642\u0633\u064a\u0645\u0629|\u0642\u0633\u064a\u0645\u0647|\u0641\u0648\u062a\u0634\u0631|\u0641\u0627\u0648\u062a\u0634\u0631|\u0641\u0648\u0627\u062a\u0634\u0631|\u0641\u0627\u0648\u0634\u0631|\u0643\u0648\u0628\u0648\u0646|voucher)",!0,!1))))
p=A.f("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*\\d{2,4}\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1)
return A.ec(A.n(q,p,""))}return null},
qF(a,b){var s=a==null?null:a.b,r=A.z((s==null?"":s)+" "+b),q=A.f("(?:\u0645\u0627\u0639\u062f\u0627|\u0645\u0627\\s*\u0639\u062f\u0627|\u0645\u0639\u0627\u062f\u0627|\u0645\u0639\\s*\u0639\u062f\u0627|\u0628\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0627\u0633\u062a\u062b\u0646\u0627\u0621|\u0628\u062f\u0648\u0646|\u063a\u064a\u0631|except|excluding)\\s*(?:\u0627\u0644\u0640|\u0627\u0644)?\\s*(\\d{2,4})\\s*(?:\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml)?",!0,!1).H(r)
if(q!=null){s=q.b
if(1>=s.length)return A.b(s,1)
s=s[1]
s.toString
return A.fX(s,null)}return null},
bz(a,b){var s,r,q=A.z(a),p=t.N,o=A.J(p),n=J.a1(b),m=n.gS(b)
if(m){m=A.bS(B.q,p)
m.C(0,n.ae(b,new A.hy(),p).Y(0,new A.hz()))
s=m}else s=B.q
for(p=s.gv(s),n=t.s;p.l();){r=A.z(p.gp())
if(r.length===0)continue
if(r==="\u0627\u0643\u0633"||r==="axe"){if(B.b.u(A.d(q.split(" "),n),new A.hA()))o.n(0,r)}else if(A.S(q,r,0))o.n(0,r)}return o},
bV(a){var s
if(a.fx!=null)return!0
if(!A.mt(a))return!0
s=A.z(a.b)+" "+A.z(a.c)
if(B.b.u(B.a8,new A.iT(s)))return!0
return B.J.u(0,new A.iU(s))},
qW(a){if(!A.bV(a))return!1
return Math.max(a.gav(),a.gb9())>=20},
qV(a){if(a.ga9())return!1
if(!(a.gM()||a.e==="by_spend"))return!1
if(a.gav()===0)return!1
return!A.bV(a)},
mr(a,b){var s,r,q,p,o=B.a.k(a.e)
if(o.length===0)return!1
s=b.Q
r=A.x(s)
q=r.i("D<1,a>")
q=new A.D(s,r.i("a(1)").a(new A.hs()),q).P(0,q.i("i(t.E)").a(new A.ht()))
p=A.p(q,q.$ti.i("e.E"))
if(b.gav()===0)return!1
if(B.b.h(p,o))return!1
if(B.b.u(p,new A.hu(o)))return!1
return!0},
bW(a,b){var s,r,q=B.a.k(a.e)
if(q.length!==0&&b.Q.length!==0){s=b.Q
if(B.b.u(s,new A.iW(q)))return!0
if(B.b.u(s,new A.iX(q)))return!0}r=A.z(a.a)
return r.length!==0&&B.b.u(b.as,new A.iY(r))},
ed(a,b,c,d,e){return A.qU(a,b,c,d,e)},
qU(c6,c7,c8,c9,d0){var s=0,r=A.as(t.a),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5
var $async$ed=A.at(function(d1,d2){if(d1===1){o.push(d2)
s=p}for(;;)A:switch(s){case 0:c3={}
if(c6.length===0||J.bw(c7)){q=c7
s=1
break}if(!B.b.u(c8,new A.iF())){q=c7
s=1
break}m=t.S
l=t.r
k=A.K(m,l)
j=A.K(m,l)
if(d0==null){l=A.d([],t.s)
for(i=c6.length,h=0;h<c6.length;c6.length===i||(0,A.r)(c6),++h){g=c6[h]
if(B.a.k(g.b).length!==0)l.push(g.a)}d0=A.nn(l)}f=A.J(m)
e=A.J(m)
d=A.J(m)
l=t.N
c=A.K(l,l)
for(i=c6.length,h=0;b=c6.length,h<b;c6.length===i||(0,A.r)(c6),++h){g=c6[h]
b=B.a.k(g.b)
if(b.length!==0)c.az(b,new A.iG(g))}i=A.J(l)
for(h=0;h<c6.length;c6.length===b||(0,A.r)(c6),++h){a=B.a.k(c6[h].b)
if(a.length!==0)i.n(0,a)}for(b=J.a1(c7),a=t.s,a0=0;a0<b.gq(c7);++a0){a1=b.j(c7,a0)
a2=B.a.k(a1.e)
a3=i.h(0,a2)?null:a1.gbP()
a4=a3==null
a5=!a4
if(a5)d.n(0,a0)
a6=a1.a
if(B.a.k(a6).length===0)continue
if(a5)a2=""
if(a2.length!==0){if(i.h(0,a2))continue
a7=A.fe(a6,c6,!1,!1,B.y)
a4=!1
if(a7.length===1)if(!A.nl(a2))if(A.nl(B.b.gaB(a7)))if(!A.pW(a2,B.b.gaB(a7)))a4=A.pV(a2,B.b.gaB(a7))&&B.b.u(c6,new A.iH(a7,a1))
else a4=!0
if(a4){k.m(0,a0,a7)
f.n(0,a0)}continue}a7=A.fe(a6,c6,!0,!0,d0)
if(a7.length===0){a7=A.nk(a6,c6,d0)
if(a7.length!==0)e.n(0,a0)}a8=a7.length===0?a1.gcK():null
a5=a8==null
if(!a5){a6=a8.a
a7=A.fe(a6,c6,!0,!0,d0)
if(a7.length===0){a7=A.nk(a6,c6,d0)
if(a7.length!==0)e.n(0,a0)}a9=A.d([],a)
for(b0=a7.length,h=0;h<a7.length;a7.length===b0||(0,A.r)(a7),++h){g=a7[h]
b1=B.a.D(g,"name:")?B.a.I(g,5):null
if(b1==null)b1=c.j(0,g)
if(A.nm(a6,b1==null?"":b1))a9.push(g)}a7=a9}a4=a4?"":a3
a5=a5?null:a8.b
a4=A.mk([a4,a5==null?"":a5],l)
a5=a4.$ti
a6=new A.aR(a4,a4.r,a5.i("aR<1>"))
a6.c=a4.e
a5=a5.c
while(a6.l()){a4=a6.d
if(a4==null)a4=a5.a(a4)
if(a4.length===0)continue
a9=A.d([],a)
for(b0=a7.length,h=0;h<a7.length;a7.length===b0||(0,A.r)(a7),++h){g=a7[h]
b1=B.a.D(g,"name:")?B.a.I(g,5):null
if(b1==null)b1=c.j(0,g)
if(A.pU(a4,b1==null?"":b1))a9.push(g)}a7=a9}if(!e.h(0,a0)&&B.b.aj(a7,new A.iI(a8,a1,c)))continue
a4=A.d([],a)
for(a5=a7.length,h=0;h<a7.length;a7.length===a5||(0,A.r)(a7),++h){g=a7[h]
if((B.a.D(g,"name:")?B.a.I(g,5):null)==null)a4.push(g)}a5=a4.length
if(a5!==0&&a5<=30)k.m(0,a0,a4)
a5=a7.length
if(a5!==a4.length&&a5<=30)j.m(0,a0,a7)}if(k.a===0&&j.a===0){q=c7
s=1
break}b2=new A.iL(c)
i=t.c
a=A.d([],i)
a4=A.J(l)
for(a5=k.$ti,a6=a5.i("aF<2>"),a9=new A.aF(k,k.r,k.e,a6);a9.l();)for(b0=J.C(a9.d);b0.l();)a4.n(0,A.h(b0.gp()))
a4=A.bs(a4,a4.r,a4.$ti.c)
a9=a4.$ti.c
while(a4.l()){b0=a4.d
a.push(b2.$1(b0==null?a9.a(b0):b0))}c3.a=c8
s=A.eb(c8)?3:4
break
case 3:a4=A.p(a,t.O)
for(a9=new A.bn(k,k.r,k.e,a5.i("bn<1>"));a9.l();)a4.push(b.j(c7,a9.d))
n=a4
b3=c9==null?$.nI:c9
if(J.V(n)>b3){q=c7
s=1
break}a4=A.J(l)
for(a9=a.length,h=0;h<a.length;a.length===a9||(0,A.r)(a),++h){a1=a[h]
b0=a1.e
a4.n(0,b0.length!==0?b0:"name:"+a1.a)}i=A.d([],i)
a=A.J(l)
for(a9=j.$ti,b0=new A.aF(j,j.r,j.e,a9.i("aF<2>"));b0.l();)for(b1=J.C(b0.d);b1.l();)a.n(0,A.h(b1.gp()))
a=A.bs(a,a.r,a.$ti.c)
b0=a.$ti.c
while(a.l()){b1=a.d
if(b1==null)b1=b0.a(b1)
if(!a4.h(0,b1))i.push(b2.$1(b1))}for(a=new A.bn(j,j.r,j.e,a9.i("bn<1>"));a.l();){a4=a.d
if(!k.a2(a4))i.push(b.j(c7,a4))}if(J.V(n)+i.length>b3)j.aF(0)
else J.pt(n,i)
if(k.a===0&&j.a===0){q=c7
s=1
break}p=6
c5=c3
s=9
return A.X(A.bU(c8,n),$async$ed)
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
if(a.gav()>0||a.gb9()>0)i.push(a)}b=t.O
a=A.K(l,b)
a4=A.J(l)
for(a6=new A.aF(k,k.r,k.e,a6);a6.l();)for(a9=J.C(a6.d);a9.l();)a4.n(0,A.h(a9.gp()))
for(a6=j.$ti,a9=new A.aF(j,j.r,j.e,a6.i("aF<2>"));a9.l();)for(b0=J.C(a9.d);b0.l();)a4.n(0,A.h(b0.gp()))
a4=A.bs(a4,a4.r,a4.$ti.c)
a9=a4.$ti.c
while(a4.l()){b0=a4.d
if(b0==null)b0=a9.a(b0)
a.m(0,b0,b2.$1(b0))}b5=new A.iM(A.K(l,t.I),a,i)
b6=new A.iK(c3,A.hv(c3.a))
b7=A.p(c7,b)
m=A.bS(new A.aM(k,a5.i("aM<1>")),m)
m.C(0,new A.aM(j,a6.i("aM<1>")))
m=A.p(m,A.u(m).c)
B.b.an(m)
l=m.length
b8=!1
h=0
for(;h<m.length;m.length===l||(0,A.r)(m),++h){a0=m[h]
a7=k.j(0,a0)
b9=a7==null?null:A.nj(a7,b5)
c0=f.h(0,a0)
if(b9==null&&!c0&&j.a2(a0)){b=j.j(0,a0)
b.toString
b9=A.nj(b,b5)}if(b9==null)continue
if(c0){if(!(a0>=0&&a0<b7.length)){q=A.b(b7,a0)
s=1
break A}if(B.b.u(i,new A.iJ(b7[a0].bz(""))))continue}c1=B.a.D(b9,"name:")?B.a.I(b9,5):null
b=b7.length
if(c1!=null){if(!(a0>=0&&a0<b)){q=A.b(b7,a0)
s=1
break A}b=b7[a0]
a=d.h(0,a0)?"":null
a4=e.h(0,a0)?"catalog_guess":"catalog_name_fill"
if(!(a0<b7.length)){q=A.b(b7,a0)
s=1
break A}c2=b.dZ(a,a4,!0,c1,b7[a0].a)}else{if(!(a0>=0&&a0<b)){q=A.b(b7,a0)
s=1
break A}b=b7[a0]
if(c0)a="catalog_digit_fix"
else a=e.h(0,a0)?"catalog_guess":"catalog_fill"
if(c0||d.h(0,a0)){if(!(a0<b7.length)){q=A.b(b7,a0)
s=1
break A}a4=B.a.k(b7[a0].e)}else a4=null
c2=b.dW(b9,a4,a,!0)}if(!(a0>=0&&a0<b7.length)){q=A.b(b7,a0)
s=1
break A}if(b6.$2(b7[a0],c2))continue
B.b.m(b7,a0,c2)
b8=!0}q=b8?b7:c7
s=1
break
case 1:return A.aq(q,r)
case 2:return A.ap(o.at(-1),r)}})
return A.ar($async$ed,r)},
qT(a,b){if(!A.bV(b))return!1
return!A.mr(a,b)},
my(a,b,c){var s,r,q,p,o,n,m,l,k=b.fx
if(k==null||k.a!=="all_company_except"||c==null)return!1
s=A.d([],t.n)
for(r=k.b,r=A.cP(r,A.x(r).c),r=A.bs(r,r.r,A.u(r).c),q=J.a8(c),p=r.$ti.c;r.l();){o=r.d
o=q.Y(c,new A.jj(o==null?p.a(o):o))
n=A.p(o,o.$ti.i("e.E"))
if(n.length===0||B.b.gE(n)===b)return!1
B.b.n(s,B.b.gE(n))}if(s.length===0)return!1
r=A.f("[\\p{L}\\p{N}]",!0,!0)
q=A.z(a.a)
m=r.b.test(q)
if(!A.bW(a,b))l=a.d&&m
else l=!0
if(!l)return!1
return!B.b.u(s,new A.jk(a,B.a.k(a.e)))},
mv(a,b,c){var s,r,q,p,o,n=b.fy
if(n==null||!a.d)return!1
s=a.a
r=A.d0(s)
if(r.length===0)return!1
q=n.a
p=A.x(q)
o=p.i("D<1,a>")
if(!new A.D(q,p.i("a(1)").a(A.mX()),o).P(0,o.i("i(t.E)").a(new A.iy())).u(0,new A.iz(r)))return!1
return!A.r1(s,A.qP(c==null?A.d([b],t.n):c))},
qP(a){var s,r,q,p,o=A.d([],t.s)
for(s=J.C(a);s.l();){r=s.gp()
B.b.C(o,r.y)
q=r.dy
B.b.C(o,q!=null?q.f:r.as)
p=B.a.k(r.c)
if(p.length!==0)B.b.n(o,p)
p=r.fx
p=p==null?null:p.c
B.b.C(o,p==null?B.h:p)
r=r.fy
r=r==null?null:r.a
B.b.C(o,r==null?B.h:r)}return o},
r1(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.d0(a)
if(g.length===0)return!1
s=A.x(b)
r=s.i("D<1,a>")
r=new A.D(b,s.i("a(1)").a(A.mX()),r).P(0,r.i("i(t.E)").a(new A.jd()))
q=A.p(r,r.$ti.i("e.E"))
p=new A.jf(q)
for(s=" "+g+" ",r=t.N,o=0;o<12;++o){n=B.at[o]
m=n.b
l=J.a6(m,A.mX(),r)
k=l.P(0,l.$ti.i("i(t.E)").a(new A.je())).u(0,p)
m=A.p(m,r)
B.b.C(m,n.a)
l=m.length
j=!k
i=0
for(;i<m.length;m.length===l||(0,A.r)(m),++i){h=A.d0(m[i])
if(h.length===0)continue
if(A.S(s," "+h+" ",0)&&j&&!p.$1(h))return!0}}return!1},
mt(a){var s
if(a!=null)s=a.fx!=null||a.gac()||B.b.u(a.y,new A.ir())
else s=!1
return s},
aQ(g6,g7,g8,g9,h0,h1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8="tresemme",e9="\u0633\u062a\u064a\u0643",f0="\u0627\u0633\u0628\u0631\u0627\u064a",f1="\u0628\u062e\u0627\u062e",f2="spray",f3="150 \u0645\u0644",f4="toothpaste",f5="nescafe",f6="\u062c\u0648\u0644\u062f",f7="\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648",f8="\u0634\u064a\u0643\u0648\u0644\u0627\u062a\u0629",f9="\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629",g0="\u0627\u063326",g1="\u0627\u0633-26",g2="\u0633\u064a\u0631\u064a\u0644\u0627\u0643",g3="\u062d\u0644\u064a\u0628 \u0627\u0637\u0641\u0627\u0644",g4=g8==null,g5=!g4
if(g5&&g8.fx!=null)return A.my(g6,g8,h0)
if(g5&&g8.fx==null&&g8.fr===!1&&g8.gac())return A.bW(g6,g8)||A.mv(g6,g8,h0)
if(g5&&A.mv(g6,g8,h0))return!0
s=$.hx
if(s!=null&&g5&&A.nT(g8)&&s.h(0,A.nS(g6))&&!A.bW(g6,g8))return!1
r=!1
if(h1)if(g5){q=(g8.gM()||g8.e==="by_spend")&&g6.d&&A.qT(g6,g8)
r=q}if(r&&A.mt(g8)&&h0!=null&&J.V(h0)>1)if(J.bK(h0,new A.hU(g8,g6,g9,h0))&&!A.aQ(g6,g7,g8,g9,null,!1))r=!1
q=!1
if(!r)if(B.a.k(g7).length===0)if(g5)q=!g8.gac()&&g8.y.length===0
else q=!0
if(q)return!1
if(!g6.d){p=B.a.k(g6.e)
o=!1
if(p.length!==0)if(g5){q=g8.Q
if(q.length!==0)q=B.b.h(q,p)||B.b.u(q,new A.hV(p))
else q=o
o=q}if(g5){q=g8.as
n=q.length!==0&&B.b.u(q,new A.hW(g6))}else n=!1
if(!o&&!n)return!1}q=t.N
m=A.J(q)
if(g9!=null)m.C(0,g9)
if(g5)for(l=g8.y,k=l.length,j=0;j<l.length;l.length===k||(0,A.r)(l),++j)m.n(0,l[j])
i=g5&&h0!=null&&A.qV(g8)&&A.mr(g6,g8)&&J.bK(h0,new A.i2(g8,g6,h0))
if(!i&&g5&&g8.as.length!==0){h=A.z(g6.a)
if(h.length!==0&&B.b.u(g8.as,new A.i3(h)))return!0}l=g6.e
p=B.a.k(l)
k=p.length
if(k!==0){if(g5&&g8.Q.length!==0){g=g8.Q
if(B.b.h(g,p))return!0
if(B.b.u(g,new A.i4(p)))return!0}if(k>=6&&B.a.h(g7,p))return!0
if(B.I.h(0,p))k=B.a.h(A.z(g7),"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.z(g7),"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(A.z(g7),"sunsilk")
else k=!1
if(k)return!0
if(B.H.h(0,p))k=B.a.h(A.z(g7),"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(A.z(g7),e8)
else k=!1
if(k)return!0}if(i)return!1
f=A.z(g6.a)
e=A.z(g7)
d=g5?A.z(g8.b):""
c=e+" "+d
b=A.J(q)
if(g5&&g8.y.length!==0)for(k=g8.y,g=k.length,j=0;j<k.length;k.length===g||(0,A.r)(k),++j){a=A.z(k[j])
if(a.length!==0)b.n(0,a)
b.C(0,A.bz(a,m))}else{b.C(0,A.bz(g7,m))
if(g5&&b.a===0)b.C(0,A.bz(g8.b,m))}a0=A.nO(b)
if(a0.a!==0){a1=a0.u(0,new A.i5(A.bz(f,a0),f))
if(r)a2=(g4?null:g8.e)==="by_spend"
else a2=!1
if(!a1&&!a2)return!1}a3=A.ec(f)
a4=A.qF(g8,g7)
k=a4!=null
if(k&&a3!=null&&a4===a3)return!1
a5=A.ms(g8,g7)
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
b5=b6}if(g5)b7=(g8.gM()||g8.e==="by_spend")&&!g8.ga9()&&A.qW(g8)
else b7=!1
if(!b4)b8=b7&&b5
else b8=!0
if(!b5)b9=b7&&b4
else b9=!0
c0=!0
if(!B.a.h(c,"\u0634\u0627\u0645\u0628\u0648"))if(!B.a.h(c,"shampoo")){b6=A.f("\\b(sh|shmp|shamp)\\b",!0,!1)
b6=b6.b.test(c)
c0=b6}c1=!0
if(!B.a.h(c,"\u0645\u0639\u062c\u0648\u0646"))if(!B.a.h(c,f4)){if(!B.a.h(c,"\u0641\u0645"))if(!B.a.h(c,"oral"))b6=g5&&B.b.u(g8.y,new A.i6())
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
if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f"))if(!B.a.h(c,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")){if(!B.a.h(c,"nescafe gold"))c5=g5&&B.b.u(g8.y,new A.i7())
else c5=c6
c6=c5}if(!a8||B.a.h(f,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629")||B.a.h(f,f5)||B.a.h(f,"\u0646\u0633\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0647")||B.a.h(f,"\u0646\u0633\u062a\u0644\u0629"))c7=B.a.h(f,f6)||B.a.h(f,"gold")
else c7=!1
if(c6&&!c7)return!1
if(g5&&g8.as.length!==0){a8=t.U
c8=A.p(new A.w(A.d(f.split(" "),t.s),t.Q.a(new A.i8()),a8),a8.i("e.E"))
a8=A.x(c8)
c5=a8.i("w<1>")
c9=A.p(new A.w(c8,a8.i("i(1)").a(new A.i9()),c5),c5.i("e.E"))
d0=c8.length>=2&&c9.length>=2
for(a8=g8.as,c5=a8.length,j=0;j<a8.length;a8.length===c5||(0,A.r)(a8),++j){d1=A.z(a8[j])
d2=!0
if(f!==d1)if(!A.S(f,d1,0))d2=A.S(d1,f,0)
if(d2)return!0
if(c8.length>=2){d3=A.qO(d1)
if(d0&&B.b.aj(c9,new A.hX(d3)))return!0
if(d3.a.a>=2&&d3.aj(0,new A.hY(c9)))return!0}}}d4=A.J(q)
if(g5&&g8.y.length!==0)for(g5=g8.y,q=g5.length,j=0;j<g5.length;g5.length===q||(0,A.r)(g5),++j){a=A.z(g5[j])
if(a.length!==0)d4.n(0,a)
d4.C(0,A.bz(a,m))}else if(g5){d4.C(0,A.bz(g8.b,m))
d4.C(0,A.bz(g7,m))}d5=A.nO(d4)
if(r)d6=(g4?null:g8.e)==="by_spend"
else d6=!1
if(d5.a!==0||d6){d7=A.bz(f,d5)
if(d5.a===0||d5.u(0,new A.hZ(d7,f))||d6){d8=c1||b9||b8||c0||c2||c3||c4
d9=!0
if(!(c1&&b0))if(!(b9&&a7)){if(!(b8&&a6))if(!(c0&&a9))if(!(c2&&b1))if(!(c3&&b2))g4=c4&&b3
else g4=d9
else g4=d9
else g4=d9
else g4=d9
d9=g4}if(!(d8&&!d9))if(!(k&&a3!=null&&a4===a3))if(!(g&&a3!=null&&a5!==a3))return!0}}if(l.length!==0){if(B.a.h(g7,p))return!0
if(B.I.h(0,p))g4=B.a.h(e,"\u0635\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"\u0635\u0627\u0646\u0633\u064a\u0644\u0643")||B.a.h(e,"sunsilk")
else g4=!1
if(g4)return!0
if(B.H.h(0,p))g4=B.a.h(e,"\u062a\u0631\u064a\u0632\u064a\u0645")||B.a.h(e,e8)
else g4=!1
if(g4)return!0}e0=A.ec(f)
g4=A.f("\\(\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a)\\s*(?:-\\s*\\d+\\s*(?:\u0635\u0646\u0641|\u0623\u0635\u0646\u0627\u0641|\u0627\u0635\u0646\u0627\u0641|\u0628\u0627\u0631\u0643\u0648\u062f|\u0645\u0646\u062a\u062c|\u0645\u0646\u062a\u062c\u0627\u062a))?\\s*\\)",!0,!1)
e1=B.a.a6(A.n(g7,g4,""),A.f("[|\u061b,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)|(\\s+\u0648\\s+)",!1,!1))
for(g4=e1.length,g5=t.s,q=t.Q,l=t.U,k=l.i("e.E"),g=!a6,j=0;j<e1.length;e1.length===g4||(0,A.r)(e1),++j){e2=A.z(e1[j])
if(e2.length===0)continue
e3=!0
if(!A.S(e2,"\u0631\u0648\u0644",0))if(!A.S(e2,"roll",0)){a8=A.S(e2,e9,0)
e3=a8}e4=!0
if(!A.S(e2,f0,0))if(!A.S(e2,f1,0)){if(!A.S(e2,f2,0))a8=A.S(e2,f3,0)
else a8=e4
e4=a8}if(a6&&b6&&e4&&!e3)continue
if(a7&&g&&e3&&!e4)continue
e5=A.ec(e2)
a8=e5==null
if(!a8&&e0!=null&&e5!==e0)continue
if(a8&&e0!=null){e6=A.ms(g8,g7)
if(e6!=null&&e6!==e0)continue}if(A.S(f,e2,0))return!0
e7=A.p(new A.w(A.d(e2.split(" "),g5),q.a(new A.i_()),l),k)
if(e7.length!==0){c8=A.p(new A.w(A.d(f.split(" "),g5),q.a(new A.i0()),l),k)
if(B.b.aj(e7,new A.i1(c8,f,m)))return!0}}return!1},
qH(a,b,c){var s,r,q,p,o,n
if(a===b)return!0
s=a.length
if(s===0||b.length===0)return!1
if(B.q.h(0,a)||B.q.h(0,b))return!1
for(r=A.bs(c,c.r,A.u(c).c),q=r.$ti.c;r.l();){p=r.d
o=A.z(p==null?q.a(p):p)
if(o.length!==0)p=a===o||b===o
else p=!1
if(p)return!1}if(0>=s)return A.b(a,0)
r=a[0]
q=b.length
if(0>=q)return A.b(b,0)
if(r!==b[0])return!1
if(s>=4&&q>=4)if(B.a.D(a,b)||B.a.D(b,a))return!0
n=A.qJ(a,b)
if(Math.max(s,q)>=5&&n<=1)return!0
return!1},
qJ(a,b){var s,r,q,p,o,n,m,l,k,j,i
if(a===b)return 0
s=a.length
if(s===0)return b.length
r=b.length
if(r===0)return s
q=r+1
p=t.S
o=A.aG(q,0,!1,p)
n=A.aG(q,0,!1,p)
for(m=0;m<=r;++m)B.b.m(o,m,m)
for(m=0;m<s;m=l){l=m+1
B.b.m(n,0,l)
for(k=0;k<r;k=i){j=a[m]===b[k]?0:1
i=k+1
B.b.m(n,i,Math.min(n[k]+1,Math.min(o[i]+1,o[k]+j)))}for(k=0;k<=r;++k)B.b.m(o,k,n[k])}return n[r]},
z(a){var s,r=$.ia.j(0,a)
if(r!=null)return r
s=A.qN(a)
if($.ia.a>=2e4)$.ia.aF(0)
$.ia.m(0,a,s)
return s},
qO(a){var s,r,q=$.is.j(0,a)
if(q!=null)return q
s=t.U
r=new A.d8(A.bS(new A.w(new A.w(A.d(a.split(" "),t.s),t.Q.a(new A.it()),s),s.i("i(e.E)").a(new A.iu()),s.i("w<e.E>")),t.N),t.am)
if($.is.a>=2e4)$.is.aF(0)
$.is.m(0,a,r)
return r},
qN(a){var s,r,q=null,p=B.a.k(A.aX(a,!1).toLowerCase()),o=A.f("[\\u064B-\\u0652\\u0640]",!0,!1)
p=A.n(p,o,"")
o=A.f("[\u0623\u0625\u0622]",!0,!1)
p=A.n(p,o,"\u0627")
p=A.n(p,"\u0649","\u064a")
p=A.n(p,"\u0629","\u0647")
p=A.n(p,"\u0624","\u0648")
o=t.gQ
s=t.ey
p=A.aV(A.aV(A.aV(A.aV(A.aV(A.aV(A.aV(A.aV(A.aV(A.n(p,"\u0626","\u064a"),A.f("(\\d+)\\s*(\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644\u0644|\u0645\u0644|\u062c\u0631\u0627\u0645|\u062c\u0645|\u0644\u062a\u0631|\u0643\u062c\u0645|g|ml|kg|l)",!0,!1),s.a(o.a(new A.ib())),q),A.f("\\b(1000|900|750|700|650|600|550|500|450|400|360|350|300|250|220|200|180|150|120|100|90|75|50)(\\d{2,4}\\.\\d{2})\\b",!0,!1),s.a(o.a(new A.ic())),q),A.f("(^|\\s)\u062f\\s+\u0631\\s+[\u0647\u0629]($|\\s)",!0,!1),s.a(o.a(new A.id())),q),A.f("(^|\\s)\u0643\u0633\\s+(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e|\u0627\u064a\u0633|\u0628\u0644\u0627\u0643|\u062f\u0627\u0631\u0643|\u0627\u0641\u0631\u064a\u0643\u0627\u0646|\u0645\u0627\u0631\u064a\u0646|\u0627\u0628\u0648\u0644\u0648|\u0634\u064a\u0644|\u0634\u0627\u0631\u062c|\u062c\u0648\u0644\u062f|\u0643\u0648\u0644\u062f|\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646)",!0,!1),s.a(o.a(new A.ii())),q),A.f("(^|\\s)(\u0627\u0633\u0628\u0631\u0627\u064a|\u0627\u0633\u0628\u0631\u0649|\u0627\u0633\u0628\u0631\u064a|\u0627\u0633\u0628\u0631\u0627\u0649|\u0633\u0628\u0631\u0627\u064a|\u0633\u0628\u0631\u0627\u0649|\u0631\u0648\u0644|\u0628\u062e\u0627\u062e)\\s+\u0643\u0633($|\\s)",!0,!1),s.a(o.a(new A.ij())),q),A.f("(^|\\s)(\u0627\u064a\u0633\\s*\u0634\u064a\u0644|\u0627\u064a\u0633\\s*\u062a\u0634\u064a\u0644|ice\\s*chill|\u0628\u0644\u0627\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|black\\s*temptation|\u062f\u0627\u0631\u0643\\s*\u062a\u064a\u0645\u0628\u062a\u064a\u0634\u0646|dark\\s*temptation|\u0627\u0641\u0631\u064a\u0643\u0627\u0646\\s*\u0643\u0648\u0644)",!0,!1),s.a(o.a(new A.ik())),q),A.f("(^|\\s)\u0632\\s+(\u0645\u0635\u0631\u064a|\u0645\u0635\u0631\u0649|\u0628\u0633\u0645\u062a\u064a|\u0628\u0633\u0645\u062a\u0649|\u0627\u0628\u064a\u0636|\u0623\u0628\u064a\u0636|\u062d\u0628\u0629|\u062d\u0628\u0647|\u0641\u0627\u062e\u0631|\u0627\u0635\u0641\u0631|\u0623\u0635\u0641\u0631|\u0637\u0628\u064a\u0639\u064a|\u0637\u0628\u064a\u0639\u0649|\u0627\u0644\u0636\u062d\u0649|\u0627\u0644\u0636\u062d\u064a|1|2|5)",!0,!1),s.a(o.a(new A.il())),q),A.f("\\b\u0627\u0631\u0632\\b",!0,!1),s.a(o.a(new A.im())),q),A.f("(^|\\s)\u0633\u064a\u062f\\s+(\u0645\u0646\u0638\u0641|\u0628\u0627\u0648\u062f\u0631|\u0628\u0648\u062f\u0631|\u0627\u0631\u0636\u064a\u0627\u062a|\u062d\u0645\u0627\u0645|\u0633\u0627\u0626\u0644|\u062a\u0648\u0627\u0644\u064a\u062a)",!0,!1),s.a(o.a(new A.io())),q)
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
p=A.aV(A.aV(A.aV(A.aV(A.n(p,r,"\u0645\u064a\u0646\u064a \u0634\u064a\u0641"),A.f("(\\d+)\\s*(?:\u0643\u062c\u0645|\u0643\u064a\u0644\u0648|\u0643\u064a\u0644\u0648\u062c\u0631\u0627\u0645|\u0643|kg)(?!\\S)",!1,!1),s.a(o.a(new A.ip())),q),A.f("(\\d+)\\s*(?:\u062c\u0631\u0627\u0645|\u062c\u0645|g)(?!\\S)",!1,!1),s.a(o.a(new A.iq())),q),A.f("(\\d+)\\s*(?:\u0645\u0644\u0649|\u0645\u0644|ml)(?!\\S)",!1,!1),s.a(o.a(new A.ie())),q),A.f("(\\d+)\\s*(?:\u0644\u062a\u0631|liter|l)(?!\\S)",!1,!1),s.a(o.a(new A.ig())),q)
p=A.n(p,"\u0627\u0644\u0635\u062d\u064a","\u0627\u0644\u0636\u062d\u064a")
p=A.n(p,"\u0627\u0644\u0635\u062d\u0649","\u0627\u0644\u0636\u062d\u064a")
if(B.a.h(p,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627")||B.a.h(p,"\u0627\u0643\u0633"))r=(B.a.h(p,"150 \u0645\u0644")||B.a.h(p,"150ml")||B.a.h(p,"150"))&&!B.a.h(p,"\u0627\u0633\u0628\u0631\u0627\u064a")&&!B.a.h(p,"\u0631\u0648\u0644")&&!B.a.h(p,"\u0633\u062a\u064a\u0643")
else r=!1
if(r)p=A.aV(p,A.f("(\u0631\u064a\u0643\u0633\u0648\u0646\u0627|\u0627\u0643\u0633)",!0,!1),s.a(o.a(new A.ih())),q)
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
nQ(a,b){var s,r,q=B.a.k(a),p=A.f("^0\\d{13}$",!0,!1),o=p.b.test(q)?B.a.I(q,1):q
for(p=new A.ac(b,A.u(b).i("ac<1,2>")).gv(0);p.l();){s=p.d
r=s.b
if(B.a.k(r)===q||A.ua(o,r))return B.a.k(s.a)}return null},
qR(a,b){var s,r,q=B.a.k(b)
if(q.length===0)return a
s=A.d0(a)
r=A.d0(q)
if(r.length!==0&&B.a.h(" "+s+" "," "+r+" "))return a
return a+" "+q},
d0(a){var s,r
A.h(a)
s=A.f("[\u0623\u0625\u0622]",!0,!1)
s=A.n(a,s,"\u0627")
s=A.n(s,"\u0629","\u0647")
s=A.n(s,"\u0649","\u064a")
r=A.f("[^\\u0600-\\u06FFa-zA-Z0-9]+",!0,!1)
s=A.n(s,r," ")
r=A.f("\\s+",!0,!1)
return B.a.k(A.n(s,r," ")).toLowerCase()},
qG(a){var s,r,q,p,o,n,m=B.a.a6(a,A.f("[,\u060c/\\+\\n]|(\\s+\u0623\u0648\\s+)|(\\s+or\\s+)",!1,!1)),l=t.s,k=A.d([],l)
for(s=m.length,r=t.Q,q=t.U,p=q.i("e.E"),o=0;o<m.length;m.length===s||(0,A.r)(m),++o){n=A.p(new A.w(A.d(A.z(m[o]).split(" "),l),r.a(new A.hw()),q),p)
B.b.C(k,n)}l=A.cP(k,t.N)
l=A.p(l,A.u(l).c)
return l},
nU(a){var s
if(a.gX()>0)return a.gX()
s=a.ay
if(s>0)return s
return B.b.W(a.cy,0,new A.jl(),t.i)},
nR(a,b){var s,r,q=t.p
q.a(a)
q.a(b)
s=A.nU(a)
r=A.nU(b)
q=s>0
if(q!==r>0)return q?-1:1
if(s!==r)return B.c.R(r,s)
return B.c.R(b.gU(),a.gU())},
mw(a){var s,r,q,p,o,n,m,l,k=t.N,j=t.S,i=A.K(k,j)
for(s=J.a8(a),r=s.gv(a);r.l();){q=A.iv(r.gp())
if(q!=null){p=i.j(0,q)
i.m(0,q,(p==null?0:p)+1)}}o=A.K(k,j)
for(k=s.gv(a);k.l();){j=k.gp()
s=j.e
r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&j.f>0
else s=r
else s=r
if(!s)continue
n=A.nN(j)
q=A.iv(j)
j=q==null
if(!j){s=i.j(0,q)
m=(s==null?0:s)>1}else m=!1
if(m)l=q
else if(A.S(n,"_family",0))l=n
else{j=j?n:q
l=j}j=o.j(0,l)
o.m(0,l,(j==null?0:j)+1)}return new A.ah(o,o.$ti.i("ah<2>")).u(0,new A.iO())},
iv(a){var s,r,q,p,o,n,m=null
if(!a.gM()||a.ga9())return m
s=a.fx
if(s!=null){r=s.b
r=A.cP(r,A.x(r).c)
q=A.p(r,A.u(r).c)
B.b.an(q)
return"spend_pool_scope:"+s.a+":"+B.b.F(q,",")}r=a.dy
if(r!=null)return r.c>0&&r.e.length!==0?"spend_pool_#"+r.e:m
r=a.Q
if(r.length===0)return m
p=A.x(r)
o=p.i("D<1,a>")
o=new A.D(r,p.i("a(1)").a(new A.iw()),o).P(0,o.i("i(t.E)").a(new A.ix()))
o=A.bS(o,o.$ti.i("e.E"))
n=A.p(o,A.u(o).c)
B.b.an(n)
if(n.length===0)return m
return"spend_pool_"+B.b.F(n,",")},
nN(a){var s,r,q,p,o="\u0633\u064a\u062c\u0646\u0627\u0644",n="\u0627\u0633\u0628\u0631\u0627\u064a",m=A.z(a.b),l=a.c,k=A.z(l),j=m+" "+k,i=!0
if(!a.ga9()){s=a.y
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
else r=B.a.h(j,"\u0646\u0633\u0643\u0648\u064a\u0643")||B.a.h(j,"nesquik")?"nesquik_family":null}if(r!=null){q=A.ms(a,l)
if(q!=null)return r+"_size_"+A.j(q)
return r}l=k.length!==0
p=A.qG(l?k:m)
B.b.an(p)
if(p.length!==0)return B.b.F(p,"_")
return l?k:m},
oP(a){var s=a.toLowerCase()
return B.a.h(s,"\u0643\u0627\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u062f\u0628\u0631\u064a")||B.a.h(s,"\u0643\u0627\u062f\u0628\u0648\u0631\u064a")||B.a.h(s,"cadbury")||B.a.h(s,"\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632")||B.a.h(s,"mondelez")},
uP(a){var s,r,q,p,o,n
for(s=J.C(a),r=0;s.l();){q=s.gp()
p=q.a
o=p.e
n=!0
if(o!=="by_spend")if(o!=="combo_spend")p=o!=="by_quantity"&&p.f>0
else p=n
else p=n
if(p&&q.w>r)r=q.w}return r},
oX(a,b,c,d){if(a<=0)return a
if(c){if(d>1&&a>d)return d
return a}return A.ue(a,b,d)},
ue(a,b,c){if(a<=0)return a
if(!b)return 1
if(c>0&&a>c)return c
return a},
nL(){var s=$.R.j(0,$.mZ())
return s instanceof A.cZ&&s.b?s:null},
nM(a,b){var s,r
if(A.nL()!=null)return a.$0()
s=new A.cZ(A.K(t.N,t.cl))
r=t.X
return A.uT(new A.hb(a,s,b),A.a0([$.mZ(),s],r,r),b.i("P<0>"))},
j5:function j5(a){this.a=a},
j6:function j6(a){this.a=a},
j7:function j7(a){this.a=a},
j8:function j8(a){this.a=a},
j9:function j9(){},
ja:function ja(a){this.a=a},
jb:function jb(){},
j4:function j4(a){this.a=a},
hO:function hO(){},
hP:function hP(){},
hQ:function hQ(a,b,c){this.a=a
this.b=b
this.c=c},
hR:function hR(){},
hS:function hS(a){this.a=a},
j3:function j3(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
j_:function j_(a){this.a=a},
j2:function j2(a,b){this.a=a
this.b=b},
j0:function j0(a){this.a=a},
j1:function j1(a){this.a=a},
jp:function jp(){},
jn:function jn(a){this.a=a},
jo:function jo(a,b,c){this.a=a
this.b=b
this.c=c},
jm:function jm(a,b){this.a=a
this.b=b},
iV:function iV(a,b){this.a=a
this.b=b},
jh:function jh(a,b,c){this.a=a
this.b=b
this.c=c},
jc:function jc(){},
iQ:function iQ(a){this.a=a},
iR:function iR(a){this.a=a},
iS:function iS(a){this.a=a},
jq:function jq(){},
jr:function jr(a){this.a=a},
iD:function iD(){},
iE:function iE(a){this.a=a},
iA:function iA(){},
iB:function iB(){},
iC:function iC(a){this.a=a},
hE:function hE(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
hF:function hF(){},
hG:function hG(){},
hH:function hH(){},
hI:function hI(){},
hJ:function hJ(){},
hK:function hK(a){this.a=a},
hL:function hL(a){this.a=a},
hM:function hM(){},
hN:function hN(a){this.a=a},
hB:function hB(){},
hC:function hC(){},
hD:function hD(){},
hy:function hy(){},
hz:function hz(){},
hA:function hA(){},
iT:function iT(a){this.a=a},
iU:function iU(a){this.a=a},
hs:function hs(){},
ht:function ht(){},
hu:function hu(a){this.a=a},
iW:function iW(a){this.a=a},
iX:function iX(a){this.a=a},
iY:function iY(a){this.a=a},
iF:function iF(){},
iG:function iG(a){this.a=a},
iH:function iH(a,b){this.a=a
this.b=b},
iI:function iI(a,b,c){this.a=a
this.b=b
this.c=c},
iL:function iL(a){this.a=a},
iM:function iM(a,b,c){this.a=a
this.b=b
this.c=c},
iN:function iN(a,b,c){this.a=a
this.b=b
this.c=c},
iK:function iK(a,b){this.a=a
this.b=b},
iJ:function iJ(a){this.a=a},
jj:function jj(a){this.a=a},
jk:function jk(a,b){this.a=a
this.b=b},
ji:function ji(a){this.a=a},
iy:function iy(){},
iz:function iz(a){this.a=a},
jd:function jd(){},
jf:function jf(a){this.a=a},
jg:function jg(a){this.a=a},
je:function je(){},
ir:function ir(){},
hU:function hU(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
hV:function hV(a){this.a=a},
hW:function hW(a){this.a=a},
i2:function i2(a,b,c){this.a=a
this.b=b
this.c=c},
i3:function i3(a){this.a=a},
i4:function i4(a){this.a=a},
i5:function i5(a,b){this.a=a
this.b=b},
i6:function i6(){},
i7:function i7(){},
i8:function i8(){},
i9:function i9(){},
hX:function hX(a){this.a=a},
hY:function hY(a){this.a=a},
hZ:function hZ(a,b){this.a=a
this.b=b},
i_:function i_(){},
i0:function i0(){},
i1:function i1(a,b,c){this.a=a
this.b=b
this.c=c},
hT:function hT(a,b){this.a=a
this.b=b},
it:function it(){},
iu:function iu(){},
ib:function ib(){},
ic:function ic(){},
id:function id(){},
ii:function ii(){},
ij:function ij(){},
ik:function ik(){},
il:function il(){},
im:function im(){},
io:function io(){},
ip:function ip(){},
iq:function iq(){},
ie:function ie(){},
ig:function ig(){},
ih:function ih(){},
hw:function hw(){},
jl:function jl(){},
iO:function iO(){},
iw:function iw(){},
ix:function ix(){},
M:function M(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.r=f
_.w=g},
cZ:function cZ(a){var _=this
_.a=a
_.b=!0
_.d=_.c=0},
hb:function hb(a,b,c){this.a=a
this.b=b
this.c=c},
ha:function ha(){},
c5:function c5(a,b){this.a=a
this.b=b},
nV(a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4="{MIN_SPEND}",a5=b4===B.c.aM(b4)?""+B.c.B(b4):A.j(b4),a6=A.mz(c0,b6)
if(b1>1){s=""+b1
r=!a7?"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u0645\u062a\u0639\u062f\u062f\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 (Strict Single Long Receipt Stitching & Anti-Merging Policy - AIR-61):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0645\u0639\u064a\u0627\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629 \u062d\u0635\u0631\u0627\u064b]: \u064a\u064f\u0633\u0645\u062d \u0628\u062a\u0639\u062f\u062f \u0627\u0644\u0635\u0648\u0631 \u062d\u0635\u0631\u0627\u064b \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0645\u062b\u0644 \u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629 (Single Continuous Receipt) \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644 \u0646\u0638\u0631\u0627\u064b \u0644\u0637\u0648\u0644\u0647\u0627 (\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u0648\u0644 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u062a\u0631\u0648\u064a\u0633\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u062a\u0627\u0644\u064a \u0644\u0628\u0627\u0642\u064a \u0627\u0644\u0623\u0635\u0646\u0627\u0641\u060c \u0648\u0627\u0644\u062c\u0632\u0621 \u0627\u0644\u0623\u062e\u064a\u0631 \u064a\u062d\u062a\u0648\u064a \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0646\u0647\u0627\u0626\u064a \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f).\n  * [\u0645\u0637\u0627\u0628\u0642\u0629 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629]: \u064a\u062c\u0628 \u0623\u0646 \u062a\u062a\u0637\u0627\u0628\u0642 \u0641\u064a \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0647\u0648\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0646\u0641\u0633 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0646\u0641\u0633 \u0627\u0644\u0641\u0631\u0639\u060c \u0646\u0641\u0633 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0640 POS\u060c \u0646\u0641\u0633 \u0627\u0644\u062a\u0627\u0631\u064a\u062e \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a\u060c \u0646\u0641\u0633 \u0646\u0648\u0639 \u0648\u0631\u0642 \u0627\u0644\u0643\u0627\u0634\u064a\u0631).\n  * [\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication)]: \u0639\u0646\u062f \u0627\u0644\u062a\u0642\u0627\u0637 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629\u060c \u0642\u062f \u064a\u0638\u0647\u0631 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u062e\u064a\u0631 \u0645\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u0623\u0648\u0644\u0649 \u0641\u064a \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u062b\u0627\u0646\u064a\u0629 \u0646\u062a\u064a\u062c\u0629 \u062a\u062f\u0627\u062e\u0644 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u061b \u064a\u062c\u0628 \u062d\u062a\u0645\u0627\u064b \u0639\u062f \u0627\u0644\u0635\u0646\u0641 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 \u0648\u0639\u062f\u0645 \u062a\u0643\u0631\u0627\u0631 \u0643\u0645\u064a\u062a\u0647 \u0623\u0648 \u0642\u064a\u0645\u062a\u0647 \u0645\u0637\u0644\u0642\u0627\u064b.\n  * [\u062d\u0638\u0631 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 (Zero Tolerance for Multi-Receipt Splicing)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0641\u0648\u0627\u062a\u064a\u0631 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0628\u0623\u0631\u0642\u0627\u0645 \u0628\u0648\u0646\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0631\u0648\u064a\u0633\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629\u060c \u0641\u0647\u0630\u0647 \u0645\u062e\u0627\u0644\u0641\u0629 \u062c\u0633\u064a\u0645\u0629 \u0648\u062a\u0632\u0648\u064a\u0631\u061b \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b:\n    isValid = false\n    status = "rejected"\n    \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n    \u0648\u0644\u0627 \u062a\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0628\u0631\u0627\u0628\u0637 "+" \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a\u0627\u062a \u0628\u0648\u0646\u0627\u062a \u0645\u0646\u0641\u0635\u0644\u0629 \u0645\u0637\u0644\u0642\u0627\u064b.\n':"\n\ud83e\udde9 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u062f\u0645\u062c \u0648\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0633\u0645\u0629 \u0623\u0648 \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 (Multi-Part & Complementary Receipts Stitching):\n- \u0627\u0644\u0645\u0631\u0641\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 ("+s+') \u0635\u0648\u0631 \u0645\u062a\u062a\u0627\u0644\u064a\u0629:\n  * [\u0627\u0644\u0646\u0645\u0637 1: \u0623\u062c\u0632\u0627\u0621 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0637\u0648\u064a\u0644\u0629]: \u062a\u0645 \u0627\u0644\u062a\u0642\u0627\u0637\u0647\u0627 \u0639\u0644\u0649 \u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0645\u0646 \u0627\u0644\u0623\u0639\u0644\u0649 \u0625\u0644\u0649 \u0627\u0644\u0623\u0633\u0641\u0644. \u0642\u0645 \u0628\u062f\u0645\u062c \u0627\u0644\u0623\u062c\u0632\u0627\u0621 \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 \u0639\u0646\u062f \u0641\u0648\u0627\u0635\u0644 \u0627\u0644\u0635\u0648\u0631 (Cross-Seam Deduplication).\n  * [\u0627\u0644\u0646\u0645\u0637 2: \u0628\u0648\u0646\u0627\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0645\u062a\u0639\u062f\u062f\u0629 / \u0628\u0648\u0646 \u0645\u0643\u0645\u0644 \u0644\u0646\u0641\u0633 \u0627\u0644\u0639\u0645\u064a\u0644 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (Complementary Receipts)]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631 \u062a\u0645\u062b\u0644 \u0628\u0648\u0646\u0627\u062a \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u064a\u0648\u0645 (\u0623\u062d\u062f\u0647\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0644\u0632\u064a\u0627\u062f\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 \u0648\u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0639\u0631\u0636):\n    - \u0627\u062f\u0645\u062c \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0641\u064a (receiptNumber) \u0628\u0631\u0627\u0628\u0637 " + " (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926").\n    - \u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0648\u0632\u0639\u0629 \u0639\u0628\u0631 \u062c\u0645\u064a\u0639 \u0627\u0644\u0623\u062c\u0632\u0627\u0621 ('+s+' \u0635\u0648\u0631) \u0641\u064a \u0633\u0644\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u062c\u0645\u0639\u0629 \u0645\u062a\u0643\u0627\u0645\u0644\u0629 \u0641\u064a (extractedProducts).\n    - \u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0644\u0643\u0627\u0641\u0629 \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0628\u062f\u0642\u0629\u060c \u0648\u0637\u0628\u0651\u0642 \u0639\u0644\u064a\u0647 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635.\n    - \u0627\u0644\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0627\u0644\u064a\u062f\u0648\u064a\u0629 \u0645\u062b\u0644 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0647\u064a \u0647\u0648\u0627\u0645\u0634 \u062a\u0648\u0636\u064a\u062d\u064a\u0629 \u062a\u0646\u0638\u064a\u0645\u064a\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631 \u0648\u0644\u064a\u0633\u062a \u062a\u0632\u0648\u064a\u0631\u0627\u064b.\n'}else r=""
q=a6.dJ(c2)
p=b7.length
s=p!==0
o=s?p:b9
if(o>0)n=s&&p<=25?"\u0642\u0627\u0626\u0645\u0629 \u0643\u0631\u0648\u062a \u0645\u0646\u062a\u062c\u0627\u062a/\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629: "+B.b.F(b7,", ")+".":'\u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 \u0643\u0627\u0641\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0625\u062c\u0645\u0627\u0644\u064a '+o+" \u0635\u0646\u0641 \u0645\u0633\u062c\u0644 \u0628\u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c). \u0627\u0628\u062d\u062b \u0639\u0646 \u0623\u064a \u0645\u0646\u062a\u062c \u062a\u0627\u0628\u0639 \u0644\u0644\u0639\u0644\u0627\u0645\u0629 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629."
else n=""
m=A.uR(c2,a6.a)
l=A.oP(c2)?'- \ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0648\u0627\u0644\u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629 \u0627\u0644\u0639\u0627\u0645\u0629 (AIR-71 - \u062e\u0627\u0635\u0629 \u0628\u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632): \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a" \u0623\u0648 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a\u0629" \u062f\u0648\u0646 \u0630\u0643\u0631 \u0635\u0631\u064a\u062d \u0644\u0645\u0627\u0631\u0643\u0629 \u0645\u0639\u062a\u0645\u062f\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" \u0648\u0644\u0645 \u064a\u0643\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629\u060c \u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647 \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false. \u0623\u064a \u0633\u0637\u0631 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0647\u0627 (isTargetCompany = true).':'- \ud83d\uded1 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 / \u0627\u0644\u0628\u0627\u0646\u062f\u0644 / \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062c\u0645\u0639\u0629: \u0647\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0639\u0627\u062f\u064a\u0629. \u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c \u0643\u0644 \u0633\u0637\u0631 \u0645\u0646\u062a\u062c \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u064a extractedProducts \u062f\u0648\u0646 \u062d\u0630\u0641 \u0623\u0648 \u062f\u0645\u062c. \u0623\u064a \u0633\u0637\u0631 \u064a\u0643\u0648\u0646 \u0628\u0627\u0631\u0643\u0648\u062f\u0647 \u0623\u0648 \u0627\u0633\u0645\u0647 \u0636\u0645\u0646 \u0642\u0627\u0626\u0645\u0629 \u0645\u0646\u062a\u062c\u0627\u062a "'+c2+'" \u0627\u0644\u0645\u0633\u062c\u0644\u0629 \u064a\u064f\u0639\u062f \u062a\u0627\u0628\u0639\u0627\u064b \u0644\u0644\u0634\u0631\u0643\u0629 (isTargetCompany = true) \u0648\u064a\u064f\u062d\u062a\u0633\u0628 \u0633\u0639\u0631\u0647 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 \u0636\u0645\u0646 targetCompanyTotal\u060c \u062d\u062a\u0649 \u0644\u0648 \u0643\u0627\u0646 \u0627\u0633\u0645\u0647 \u0639\u0627\u0645\u0627\u064b \u0645\u062b\u0644 "\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643 \u0634\u0648\u0643\u0648\u0644\u0627\u062a". \u0642\u0627\u0639\u062f\u0629 AIR-71 \u062e\u0627\u0635\u0629 \u0628\u062d\u0645\u0644\u0627\u062a \u0643\u0627\u062f\u0628\u0648\u0631\u064a/\u0645\u0648\u0646\u062f\u064a\u0644\u064a\u0632 \u0641\u0642\u0637 \u0648\u0644\u0627 \u062a\u0646\u0637\u0628\u0642 \u0647\u0646\u0627.'
k=m.length!==0?'\ud83c\udff7\ufe0f \u062d\u0648\u0643\u0645\u0629 \u062a\u0641\u0643\u064a\u0643 \u0648\u062a\u0648\u0631\u064a\u062b \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0644\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 (Umbrella Sub-Brands Inheritance - AIR-59):\n- \u0646\u0638\u0631\u0627\u064b \u0644\u0623\u0646 \u0623\u0646\u0638\u0645\u0629 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 (POS) \u0641\u064a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u062a\u0637\u0628\u0639 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0639\u064a\u0629 \u0641\u0642\u0637 \u062f\u0648\u0646 \u0627\u0633\u0645 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0642\u0627\u0628\u0636\u0629 "'+c2+'":\n- \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0648\u0627\u0644\u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0641\u064a \u0647\u0630\u0647 \u0627\u0644\u062d\u0645\u0644\u0629 \u062a\u0634\u0645\u0644 \u0635\u0631\u0627\u062d\u0629\u064b:\n  ['+B.b.F(m,"\u060c ")+"]\n- \u26a0\ufe0f \u0625\u0644\u0632\u0627\u0645 \u0642\u0637\u0639\u064a \u0644\u0646\u0645\u0648\u0630\u062c \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a: \u0623\u064a \u0635\u0646\u0641 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0623\u064a\u0627\u064b \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0627\u0644: \u0635\u0627\u0628\u0648\u0646 \u0623\u0648 \u0633\u0627\u0626\u0644 \u0623\u0648 \u0634\u0627\u0645\u0628\u0648 \u0623\u0648 \u0645\u0633\u062d\u0648\u0642 \u0623\u0648 \u0645\u0646\u0627\u062f\u064a\u0644 \u064a\u062d\u0645\u0644 \u0627\u0633\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0642\u0627\u0626\u0645\u0629 \u0623\u0639\u0644\u0627\u0647 \u0645\u062b\u0644: "+A.ek(m,0,A.bv(3,"count",t.S),A.x(m).c).F(0,"\u060c ")+') \u0647\u0648 \u0635\u0646\u0641 \u0634\u0631\u0639\u064a \u0648\u0623\u0635\u064a\u0644 \u0648\u0645\u0639\u062a\u0645\u062f \u0644\u0634\u0631\u0643\u0629 "'+c2+'" \u0628\u0646\u0633\u0628\u0629 100% (\u0639\u064a\u0651\u0646: isTargetCompany = true)\u060c \u0648\u064a\u062c\u0628 \u0625\u062f\u0631\u0627\u062c\u0647 \u0641\u0648\u0631\u0627\u064b \u0641\u064a (extractedProducts) \u0648\u062c\u0645\u0639 \u0642\u064a\u0645\u062a\u0647 \u0641\u064a (targetCompanyTotal) \u0648\u062a\u0637\u0628\u064a\u0642 \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u0641\u0631\u0635 \u0639\u0644\u064a\u0647 \u062f\u0648\u0646 \u0623\u064a \u0627\u0633\u062a\u0628\u0639\u0627\u062f.\n':""
if(b6.length!==0){j=new A.cQ(b6,A.x(b6).i("cQ<1>")).ge6().ae(0,new A.jx(),t.N).F(0,"\n")
i=B.a.h(c2.toLowerCase(),"unilever")||B.a.h(c2,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631")||B.b.u(b6,new A.jy())?'1. [\u062d\u0627\u0631\u0633 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0643\u0644 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a \u0644\u0644\u0639\u0628\u0648\u0629 (Physical Packaging & Form Guard)]:\n   - **\u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 (Roll-on / Stick \u0628\u062d\u062c\u0645 50 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0631\u0648\u0644 \u0623\u0648\u0646 / \u0631\u0648\u0648\u0644 / \u0633\u062a\u064a\u0643 (\u0645\u062b\u0644 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627 \u0631\u0648\u0644 \u0627\u0648\u0646" \u0623\u0648 "\u0627\u0643\u0633 \u0631\u0648\u0644 \u0627\u0648\u0646" 50 \u0645\u0644) \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (\u0645\u062b\u0644 \u0634\u0631\u0627\u0621 2 \u0631\u0648\u0644 \u0623\u0648\u0646 -> \u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0645\u0637\u0644\u0642\u0627\u064b \u0645\u0637\u0627\u0628\u0642\u062a\u0647 \u0645\u0639 \u0623\u064a \u0642\u0627\u0639\u062f\u0629 \u062a\u062e\u0635 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0645\u062b\u0644 \u0639\u0631\u0648\u0636 \u0627\u0644\u0640 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646) \u062d\u062a\u0649 \u0644\u0648 \u062a\u0636\u0645\u0646\u062a \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0633\u0645 "\u0631\u064a\u0643\u0633\u0648\u0646\u0627" \u0623\u0648 "\u0623\u0643\u0633" \u0623\u0648 "\u062d\u0631\u064a\u0645\u064a" \u0623\u0648 "\u0631\u062c\u0627\u0644\u064a".\n   - **\u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (Aerosol Bodyspray \u0628\u062d\u062c\u0645 150 \u0645\u0644)**: \u0623\u064a \u0635\u0646\u0641 \u0627\u0633\u0628\u0631\u0627\u064a / \u0628\u062e\u0627\u062e \u0645\u0632\u064a\u0644 \u0639\u0631\u0642 \u064a\u0637\u0627\u0628\u0642 **\u062d\u0635\u0631\u0627\u064b** \u0639\u0631\u0648\u0636 \u0627\u0644\u0627\u0633\u0628\u0631\u0627\u064a (\u0641\u0648\u0627\u062a\u0634\u0631 50 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0623\u0648 125 \u062c.\u0645 \u0644\u0644\u0642\u0637\u0639\u062a\u064a\u0646/\u0627\u0644\u0634\u0631\u0646\u0643 \u0627\u0644\u0645\u0632\u062f\u0648\u062c)\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0645\u0646 \u0645\u0637\u0627\u0628\u0642\u0629 \u0639\u0631\u0648\u0636 \u0627\u0644\u0631\u0648\u0644 \u0623\u0648\u0646.\n   - **\u0627\u0644\u0634\u0627\u0645\u0628\u0648 \u0648\u0627\u0644\u0628\u0644\u0633\u0645 (400 \u0645\u0644 \u0648 360 \u0645\u0644)**: \u0639\u0628\u0648\u0627\u062a \u062a\u0631\u064a\u0632\u064a\u0645\u064a 400 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u062a\u0631\u064a\u0632\u064a\u0645\u064a (2 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 250 \u0645\u0644). \u0639\u0628\u0648\u0627\u062a \u0643\u0644\u064a\u0631 360 \u0645\u0644 \u062a\u0637\u0627\u0628\u0642 \u062d\u0635\u0631\u0627\u064b \u0639\u0631\u0648\u0636 \u0643\u0644\u064a\u0631 (1 \u0642\u0637\u0639\u0629 -> \u0647\u062f\u064a\u0629 90 \u0645\u0644).\n   - **\u0645\u0639\u062c\u0648\u0646 \u0627\u0644\u0623\u0633\u0646\u0627\u0646 \u0648\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0628\u0639\u062f\u0629**: \u0623\u064a \u0645\u0646\u062a\u062c \u0645\u0639\u062c\u0648\u0646 \u0623\u0633\u0646\u0627\u0646 (\u0645\u062b\u0644 \u0633\u0646\u0633\u0648\u062f\u0627\u064a\u0646 \u0623\u0648 \u0633\u064a\u062c\u0646\u0627\u0644 \u063a\u064a\u0631 \u0645\u0634\u0631\u0648\u0637) \u0623\u0648 \u0645\u0646\u0638\u0641\u0627\u062a (\u0645\u062b\u0644 \u0643\u0644\u0648\u0631\u0643\u0633) \u064a\u064f\u0633\u062a\u0628\u0639\u062f \u0643\u0644\u064a\u0627\u064b \u0648\u0644\u0627 \u064a\u064f\u0645\u0646\u062d \u0623\u064a \u0647\u062f\u0627\u064a\u0627.\n   - **\u062d\u0632\u0645 \u0627\u0644\u0628\u0646\u062f\u0644 \u0627\u0644\u0645\u0632\u062f\u0648\u062c\u0629 \u0648\u0627\u0644\u0634\u0631\u0646\u0643 (Twin Bundles)**: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0635\u0646\u0641 \u062d\u0632\u0645\u0629 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0634\u0631\u0646\u0643 (\u0645\u062b\u0644 \u0639\u0628\u0648\u0629 \u0623\u0643\u0633 2 \u0642\u0637\u0639\u0629 \u0623\u0648 \u0633\u0639\u0631 335 \u062c.\u0645 \u0628\u0635\u0627\u0641\u064a 270 \u062c.\u0645\u060c \u0623\u0648 \u0631\u064a\u0643\u0633\u0648\u0646\u0627 150 \u0645\u0644 275 \u062c.\u0645\u060c \u0623\u0648 \u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 400 \u0645\u0644 \u0643\u0648\u062f 6221155612182\u060c \u0623\u0648 \u0635\u0627\u0646\u0633\u064a\u0644\u0643 \u0634\u0627\u0645\u0628\u0648+\u0628\u0644\u0633\u0645 350 \u0645\u0644 \u0643\u0648\u062f 6221155611154 \u0628\u0633\u0639\u0631 184 \u062c.\u0645\u060c \u0623\u0648 \u0623\u064a \u0635\u0646\u0641 \u064a\u062a\u0636\u0645\u0646 \u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645 \u0645\u0639\u0627\u064b \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631)\u060c \u064a\u064f\u0639\u0627\u0645\u0644 \u0627\u0644\u0635\u0646\u0641 \u0643\u0640 (2 \u0642\u0637\u0639\u0629 \u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629) \u0648\u064a\u0637\u0627\u0628\u0642 \u0641\u0648\u0631\u0627\u064b \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0640 2 \u0642\u0637\u0639\u0629 \u0648\u062a\u0645\u0646\u062d \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0642\u0631\u0631\u0629 \u0645\u0628\u0627\u0634\u0631\u0629 \u062d\u062a\u0649 \u0644\u0648 \u0637\u064f\u0628\u0639\u062a \u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0641\u064a \u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n   - **\u062d\u0638\u0631 \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (Single Large Bottle Invariant - AIR-63)**: \u0627\u0644\u0639\u0628\u0648\u0627\u062a \u0627\u0644\u0641\u0631\u062f\u064a\u0629 \u0627\u0644\u0643\u0628\u064a\u0631\u0629 (\u0628\u062d\u062c\u0645 600 \u0645\u0644\u060c 700 \u0645\u0644\u060c 900 \u0645\u0644\u060c 1 \u0644\u062a\u0631\u060c \u0645\u062b\u0644 "\u062a\u0631\u064a\u0632\u064a\u0645\u064a \u0634\u0627\u0645\u0628\u0648 600\u0645\u0644" \u0623\u0648 "\u0643\u0644\u064a\u0631 600\u0645\u0644" \u0623\u0648 "\u0635\u0627\u0646\u0633\u064a\u0644\u0643 700\u0645\u0644") \u0647\u064a \u0639\u0628\u0648\u0627\u062a \u0641\u0631\u062f\u064a\u0629 \u0639\u0627\u062f\u064a\u0629 \u062a\u0628\u0627\u0639 \u0628\u0633\u0639\u0631 \u0645\u0631\u062a\u0641\u0639 \u0628\u0637\u0628\u064a\u0639\u062a\u0647\u0627 (200-350 \u062c.\u0645 \u0644\u0644\u0639\u0628\u0648\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0645\u0639\u0627\u0645\u0644\u062a\u0647\u0627 \u0643\u062d\u0632\u0645 \u0645\u0632\u062f\u0648\u062c\u0629 \u0623\u0648 \u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u062a\u0647\u0627 (quantity) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0633\u0639\u0631\u0647\u0627 \u0627\u0644\u0645\u0631\u062a\u0641\u0639 \u0637\u0627\u0644\u0645\u0627 \u0644\u0645 \u064a\u0630\u0643\u0631 \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0635\u0631\u0627\u062d\u0629 \u0623\u0646\u0647 \u0639\u0631\u0636 \u0645\u0632\u062f\u0648\u062c (\u0645\u062b\u0644 "\u0634\u0627\u0645\u0628\u0648 + \u0628\u0644\u0633\u0645" \u0623\u0648 "\u0639\u0631\u0636 2\u0642" \u0623\u0648 "\u0628\u0627\u0646\u062f\u0644"). \u0634\u0631\u0627\u0621 1 \u0639\u0628\u0648\u0629 600 \u0645\u0644 = 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637 \u0648\u062a\u0645\u0646\u062d \u0641\u0631\u0635\u0629/\u0647\u062f\u064a\u0629 \u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637.\n':'1. [\u062d\u0648\u0643\u0645\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0633\u0644\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062a\u0627\u0645]:\n   - \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'" (\u0633\u0648\u0627\u0621 \u0623\u0644\u0628\u0627\u0646\u060c \u0632\u0628\u0627\u062f\u064a\u060c \u062d\u0644\u064a\u0628\u060c \u0623\u062c\u0628\u0627\u0646\u060c \u0639\u0635\u0627\u0626\u0631\u060c \u0628\u0642\u0648\u0644\u064a\u0627\u062a\u060c \u0625\u0644\u062e) \u0648\u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u062a\u064f\u062f\u0631\u062c \u0641\u064a (extractedProducts) \u0648\u062a\u062d\u0633\u0628 \u0641\u064a (targetCompanyTotal).\n   - \u0641\u064a \u0639\u0631\u0648\u0636 \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a (by_spend): \u064a\u064f\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0635\u0627\u0641\u064a \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0644\u0645\u0642\u0627\u0631\u0646\u062a\u0647 \u0628\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628.\n'
h="- \u0645\u062d\u0631\u0643 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0648\u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Promotional Rules Engine):\n"+j+"\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a\u0629 \u0648\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0634\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0639\u0644\u0627\u0645\u0627\u062a (Strict Dynamic Rules & Tenant Isolation):\n"+i+'\n2. \u0627\u0641\u062d\u0635 \u0628\u062f\u0642\u0629 \u0623\u0633\u0645\u0627\u0621 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u0639 \u0645\u0631\u0627\u0639\u0627\u0629 \u0643\u0627\u0641\u0629 \u0627\u0644\u0627\u062e\u062a\u0644\u0627\u0641\u0627\u062a \u0627\u0644\u0625\u0645\u0644\u0627\u0626\u064a\u0629 \u0648\u0627\u0644\u0637\u0628\u0627\u0639\u064a\u0629 \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631.\n3. [\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0639\u0631\u0648\u0636 \u0627\u0644\u0645\u062a\u0632\u0627\u0645\u0646\u0629 (Multi-Offer Bundling)]: \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0623\u0635\u0646\u0627\u0641\u0627\u064b \u062a\u062d\u0642\u0642 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a \u0645\u062e\u062a\u0644\u0641 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0642\u0645 \u0628\u062a\u0636\u0645\u064a\u0646 \u0643\u0627\u0641\u0629 \u0645\u0639\u0631\u0641\u0627\u062a \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0641\u064a \u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0644: ["rule_3", "rule_5"])\u060c \u0648\u062c\u0645\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0643\u0627\u0641\u0622\u062a \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629 \u0641\u064a (matchedRewardAmount)\u060c \u0648\u0643\u062a\u0627\u0628\u0629 \u0645\u0644\u062e\u0635 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0641\u064a (matchedRewardValue).\n4. [\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 \u0623\u0648\u0644\u0627\u064b]: \u0625\u0630\u0627 \u0627\u0646\u0637\u0628\u0642\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0623\u0648 \u0646\u0641\u0633 \u0645\u0628\u0644\u063a \u0627\u0644\u0625\u0646\u0641\u0627\u0642\u060c \u0627\u0628\u062f\u0623 \u0628\u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0630\u0627\u062a \u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629 (\u0627\u0644\u0641\u0648\u0627\u062a\u0634\u0631 \u0628\u0642\u064a\u0645\u062a\u0647 \u0627\u0644\u0646\u0642\u062f\u064a\u0629\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0627\u0644\u0639\u064a\u0646\u064a\u0629 \u0628\u0642\u064a\u0645\u062a\u0647\u0627 \u0641\u064a \u0627\u0644\u0643\u062a\u0627\u0644\u0648\u062c\u060c \u0648\u0627\u0644\u0647\u062f\u064a\u0629 \u0628\u062f\u0648\u0646 \u0642\u064a\u0645\u0629 \u062a\u0623\u062a\u064a \u0628\u0639\u062f\u0647\u0627 \u0645\u0631\u062a\u0628\u0629 \u0628\u0627\u0644\u0645\u0633\u062a\u0648\u0649 \u0627\u0644\u0623\u0639\u0644\u0649). \u0627\u0645\u0646\u062d\u0647\u0627 \u062b\u0645 \u0627\u062e\u0635\u0645 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0630\u064a \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647\u060c \u0648\u0644\u0627 \u062a\u064f\u0645\u0646\u062d \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0623\u0642\u0644 \u0625\u0644\u0627 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0627\u0644\u0645\u062a\u0628\u0642\u064a \u0641\u0642\u0637. \u0644\u0627 \u062a\u062c\u0645\u0639 \u0623\u0628\u062f\u0627\u064b \u0647\u062f\u064a\u0629 \u0623\u0642\u0644 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0645\u0628\u0644\u063a (\u0645\u062b\u0627\u0644: 627 \u062c.\u0645 \u0645\u0639 \u0642\u0648\u0627\u0639\u062f 450 \u0648350 \u0648150 = \u0641\u0648\u0627\u062a\u0634\u0631 \u0642\u0627\u0639\u062f\u0629 450 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 + \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150 \u0645\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0646 \u0627\u0644\u0628\u0627\u0642\u064a 177\u060c \u0648\u0644\u064a\u0633 4 \xd7 \u0647\u062f\u064a\u0629 \u0642\u0627\u0639\u062f\u0629 150).\n5. [\u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u062a\u062a\u064a\u062d \u0627\u0644\u0645\u0636\u0627\u0639\u0641\u0629\u060c \u0627\u062d\u0633\u0628 \u0639\u062f\u062f \u0645\u0631\u0627\u062a \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0639\u0631\u0636 \u0645\u0646 \u0627\u0644\u0645\u0628\u0644\u063a \u0623\u0648 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u062a\u0627\u062d\u0629 \u0644\u0647\u0627 \u0641\u0642\u0637 (\u0628\u0639\u062f \u062e\u0635\u0645 \u0645\u0627 \u0627\u0633\u062a\u062e\u062f\u0645\u062a\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f \u0627\u0644\u0623\u0639\u0644\u0649 \u0642\u064a\u0645\u0629) \u0648\u0627\u0636\u0631\u0628 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629 \u0628\u0639\u062f\u062f \u0627\u0644\u0645\u0631\u0627\u062a.\n6. \u0642\u0645 \u0628\u062a\u0639\u0628\u0626\u0629 \u062d\u0642\u0644 (matchedRuleId) \u0628\u0645\u0639\u0631\u0641 \u0627\u0644\u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0623\u0648\u0644\u0649\u060c \u0648(matchedRuleTitle) \u0628\u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0642\u0627\u0639\u062f\u0629\u060c \u0648(matchedRewardType) \u0628\u0646\u0648\u0639 \u0627\u0644\u0645\u0643\u0627\u0641\u0623\u0629.\n7. [\u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u0635\u0627\u0631\u0645 \u0644\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0633\u062a\u0647\u0644\u0627\u0643 \u0627\u0644\u0643\u0645\u064a\u0627\u062a]: \u0643\u0644 \u0635\u0646\u0641 \u064a\u0637\u0627\u0628\u0642 \u0642\u0627\u0639\u062f\u0629 \u0639\u0644\u0627\u0645\u062a\u0647 \u0627\u0644\u062a\u062c\u0627\u0631\u064a\u0629 \u0648\u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0641\u0642\u0637\u060c \u0648\u062a\u064f\u062e\u0635\u0645 \u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0633\u062a\u0647\u0644\u0643\u0629 \u0641\u0648\u0631\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0629 \u0644\u0645\u0646\u0639 \u0627\u062d\u062a\u0633\u0627\u0628 \u0646\u0641\u0633 \u0627\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0639\u0631\u0636.\n8. \u0625\u0630\u0627 \u0644\u0645 \u062a\u0646\u0637\u0628\u0642 \u0623\u064a \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0642\u0648\u0627\u0639\u062f\u060c \u0627\u062a\u0631\u0643 \u062d\u0642\u0644 (matchedRuleId) \u0641\u0627\u0631\u063a\u0627\u064b "" \u0648\u062d\u0642\u0644 (matchedRuleIds) \u0643\u0642\u0627\u0626\u0645\u0629 \u0641\u0627\u0631\u063a\u0629 [].\n'}else h=""
if(b8.length!==0){s=A.x(b8)
g="- \u062f\u0644\u064a\u0644 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0627\u0644\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0647\u064a\u0643\u0644\u064a\u0629 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 (Store Branches & POS Signatures):\n"+new A.D(b8,s.i("a(1)").a(new A.jz()),s.i("D<1,a>")).F(0,"\n")+'\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0648\u0642\u0648\u0627\u0639\u062f \u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f (Mandatory Branch Matching Rules):\n1. [\u0623\u0648\u0644\u0648\u064a\u0629 \u0645\u0637\u0644\u0642\u0629 \u0631\u0642\u0645 1]: \u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0648\u0631\u0642\u0645 \u0627\u0644\u0640 POS \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "Store: 224" \u0623\u0648 "Store: 243" \u0623\u0648 "POS: 224" \u0623\u0648 \u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 \u0636\u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u0639\u0627\u0645\u0644\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0645\u062b\u0644 "93/3/224/...") \u0645\u0639 \u062f\u0644\u064a\u0644 \u0623\u0643\u0648\u0627\u062f \u0648\u0628\u0635\u0645\u0627\u062a \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n2. [\u062a\u062c\u0627\u0647\u0644 \u0646\u0635\u0648\u0635 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0648\u0627\u0644\u0627\u0641\u062a\u062a\u0627\u062d\u0627\u062a \u0641\u064a \u0627\u0644\u062a\u0630\u064a\u064a\u0644]: \u0644\u0627 \u062a\u0633\u062a\u062e\u062f\u0645 \u0623\u0628\u062f\u0627\u064b \u0627\u0644\u0639\u0628\u0627\u0631\u0627\u062a \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 \u0623\u0633\u0641\u0644\u0647\u0627 (\u0645\u062b\u0644: "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 \u0645\u062f\u064a\u0646\u0629 \u0628\u062f\u0631" \u0623\u0648 "\u0632\u0648\u0631\u0648\u0627 \u0641\u0631\u0639\u0646\u0627 \u0627\u0644\u062c\u062f\u064a\u062f") \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0641\u0631\u0639\u061b \u0641\u0647\u0630\u0647 \u0625\u0639\u0644\u0627\u0646\u0627\u062a \u062a\u0633\u0648\u064a\u0642\u064a\u0629 \u0639\u0627\u0645\u0629 \u0644\u062c\u0645\u064a\u0639 \u0627\u0644\u0641\u0631\u0648\u0639 \u0648\u0644\u064a\u0633\u062a \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0630\u064a \u0623\u0635\u062f\u0631 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629. \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0627\u0644\u0645\u0635\u062f\u0631 \u0647\u0648 \u0627\u0644\u0645\u0643\u062a\u0648\u0628 \u0641\u064a \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0631\u0642\u0645 \u0627\u0644\u0645\u062a\u062c\u0631 (Store Code / POS).\n3. [\u0627\u0644\u0646\u062a\u064a\u062c\u0629]: \u0625\u0630\u0627 \u062a\u0637\u0627\u0628\u0642 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639 \u0623\u064a \u0641\u0631\u0639 \u0645\u0646 \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0641\u064a \u0627\u0644\u0642\u0627\u0626\u0645\u0629 (\u0645\u062b\u0627\u0644: Store 224 \u064a\u0637\u0627\u0628\u0642 \u0641\u0631\u0639 \u0639\u062c\u0645\u064a \u0633\u062a\u0627\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f)\u060c \u0641\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 (isBranchMatched = true) \u0648\u062a\u0639\u064a\u064a\u0646 (branchDetected = \u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f \u0627\u0644\u0645\u0637\u0627\u0628\u0642 \u0644\u0644\u0643\u0648\u062f).\n'}else g=""
if(B.a.k(c1).length!==0){s=B.a.a6(c1,A.f("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
f=A.x(s)
e=f.i("D<1,a>")
e=new A.D(s,f.i("a(1)").a(new A.jA()),e).P(0,e.i("i(t.E)").a(new A.jB()))
d=A.p(e,e.$ti.i("e.E"))
c=d.length>1?"\u062a\u0634\u0645\u0644 \u0623\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0622\u062a\u064a\u0629: ["+B.b.F(d," \u0623\u0648 ")+"] (\u0623\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u064a \u0633\u0644\u0633\u0644\u0629 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0645\u0639\u062a\u0645\u062f\u0629 \u0648\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644\u060c \u0648\u064a\u064f\u062d\u0638\u0631 \u0627\u0639\u062a\u0628\u0627\u0631\u0647\u0627 \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629)":'"'+c1+'"'
s=!b2&&a9.length!==0
f="- \u0627\u0644\u0633\u0644\u0633\u0644\u0629/\u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0644\u0644\u062d\u0645\u0644\u0629: "+c
b=s?f+".\n- \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u062d\u0635\u0631\u0627\u064b \u0644\u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636: ["+B.b.F(a9,"\u060c ")+"].\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u0633\u0644\u0633\u0644\u0629: \u0627\u0641\u062d\u0635 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 (Store ID / POS) \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0633\u0645 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646\u0647 \u0623\u0648 \u0631\u0642\u0645\u0647 \u0641\u064a (branchDetected). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0623\u062d\u062f \u0627\u0644\u0641\u0631\u0648\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 \u0623\u0648 \u062a\u062d\u0645\u0644 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0644\u0641\u0631\u0639 \u0645\u0639\u062a\u0645\u062f\u060c \u062d\u062f\u062f (isBranchMatched = true). \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0627\u0644\u0645\u0630\u0643\u0648\u0631\u0629 \u0623\u0639\u0644\u0627\u0647 ("+B.b.F(d," \u0623\u0648 ")+"), \u0641\u0644\u0627 \u062a\u0639\u062a\u0628\u0631\u0647\u0627 \u0623\u0628\u062f\u0627\u064b \u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0644 \u062d\u062f\u062f (isBranchMatched = true) \u0637\u0627\u0644\u0645\u0627 \u0627\u0644\u0641\u0631\u0639 \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0645\u0639\u062a\u0645\u062f.\n"+g+"\n":f+" (\u0643\u0627\u0641\u0629 \u0627\u0644\u0641\u0631\u0648\u0639 \u0645\u0634\u0645\u0648\u0644\u0629).\n- \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0644\u0644\u0641\u0631\u0639: \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0641\u064a (storeChainDetected) \u0648\u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected)\u060c \u0648\u062d\u062f\u062f (isBranchMatched = true) \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u062a\u0627\u0628\u0639\u0629 \u0644\u0623\u064a\u064d\u0651 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0633\u0644\u0627\u0633\u0644 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629.\n"+g+"\n"}else b=g.length!==0?g:""
b+='\n- \u0645\u0635\u062f\u0631 \u0627\u0644\u0641\u0631\u0639 (branchDetected): \u062e\u0630 \u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 (\u0636\u0645\u0646 \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Store/POS) \u0623\u0648 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0641\u0642\u0637\u060c \u0648\u0644\u0627 \u062a\u0623\u062e\u0630\u0647 \u0623\u0628\u062f\u0627\u064b \u0645\u0646 \u0627\u0644\u0625\u0639\u0644\u0627\u0646\u0627\u062a \u0623\u0648 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u062f\u0639\u0627\u0626\u064a\u0629 \u0641\u064a \u062a\u0630\u064a\u064a\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0644 "\u062a\u0645 \u0627\u0641\u062a\u062a\u0627\u062d \u0641\u0631\u0639 ...").\n'
if(a8){a=b3>0?" \u0628\u062d\u062f \u0623\u0642\u0635\u0649 "+b3+" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629":""
if(b5==="quantity")a0="- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635 \u0637\u0631\u062f\u064a\u0627\u064b \u0645\u0639 \u062a\u0643\u0631\u0627\u0631 \u0648\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0646\u062a\u062c \u0627\u0644\u0645\u0634\u0631\u0648\u0637 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (\u0645\u062b\u0627\u0644: \u0634\u0631\u0627\u0621 1 \u0642\u0637\u0639\u0629 = 1 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u0629\u060c \u0634\u0631\u0627\u0621 2 \u0642\u0637\u0639\u0629 = 2 \u0647\u062f\u064a\u0629/\u0641\u0631\u0635\u062a\u0627\u0646\u060c \u0634\u0631\u0627\u0621 3 \u0642\u0637\u0639 = 3 \u0647\u062f\u0627\u064a\u0627/\u0641\u0631\u0635)"+a+".\n"
else a0=b5==="spend"?"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0648\u0627\u0644\u0644\u0639\u0628 \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0628\u0644\u063a: \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 \u0647\u0648 "+a5+" \u062c.\u0645. \u0643\u0644 \u0645\u0636\u0627\u0639\u0641 \u0644\u0647\u0630\u0627 \u0627\u0644\u0645\u0628\u0644\u063a \u0645\u0646 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u064a\u0645\u0646\u062d \u0627\u0644\u0639\u0645\u064a\u0644 \u0641\u0631\u0635\u0629 \u0625\u0636\u0627\u0641\u064a\u0629"+a+".\n":"- \u0645\u0636\u0627\u0639\u0641\u0629 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0648\u0627\u0644\u0641\u0631\u0635: \u062a\u062a\u0636\u0627\u0639\u0641 \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0627\u0644\u0641\u0648\u0631\u064a\u0629 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0643\u0645\u064a\u0627\u062a \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062a\u0636\u0627\u0639\u0641 \u0641\u0631\u0635 \u0627\u0644\u0633\u062d\u0628 \u0628\u0645\u0636\u0627\u0639\u0641\u0629 \u0642\u064a\u0645\u0629 \u0627\u0644\u0634\u0631\u0627\u0621 ("+a5+" \u062c.\u0645)"+a+".\n"}else a0=""
a1=a7?'- [\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628]: \u0625\u0630\u0627 \u0627\u062d\u062a\u0648\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0639\u0644\u0649 \u0628\u0648\u0646\u064a\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u064a\u0646 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0644\u0646\u0641\u0633 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0648\u0627\u0644\u064a\u0648\u0645 \u0644\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0642\u064a\u0645\u0629 (\u0623\u062d\u062f\u0647\u0645\u0627 \u0628\u0648\u0646 \u0623\u0633\u0627\u0633\u064a \u0648\u0627\u0644\u0622\u062e\u0631 \u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a \u0645\u062b\u0644 \u0645\u062f\u0648\u0646 \u0639\u0644\u064a\u0647 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629"): \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645\u064a \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0645\u062f\u0645\u062c\u064a\u0646 \u0628\u0641\u0627\u0635\u0644 " + " \u0641\u064a (receiptNumber) (\u0645\u062b\u0627\u0644: "64/6/241/250926 + 109/8/241/250926")\u060c \u0648\u0627\u062c\u0645\u0639 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0624\u0647\u0644\u0629 \u0645\u0646 \u0643\u0644\u0627 \u0627\u0644\u0628\u0648\u0646\u064a\u0646 \u0641\u064a (extractedProducts)\u060c \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a \u0645\u062c\u0645\u0648\u0639 \u0642\u064a\u0645\u062a\u0647\u0645\u0627 \u0627\u0644\u0645\u0634\u062a\u0631\u0643 \u0641\u064a (targetCompanyTotal) (\u0645\u062b\u0627\u0644: 751.00 + 55.00 = 806.00 \u062c.\u0645)\u060c \u0648\u0637\u0628\u0651\u0642 \u0627\u0644\u0639\u0631\u0636 \u0648\u0645\u0636\u0627\u0639\u0641\u0627\u062a \u0627\u0644\u062c\u0648\u0627\u0626\u0632 \u0639\u0644\u0649 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u062a\u0631\u0627\u0643\u0645\u064a.':'- [\u0645\u0639\u064a\u0627\u0631 \u0646\u0632\u0627\u0647\u0629 \u0648\u0627\u0633\u062a\u0642\u0644\u0627\u0644\u064a\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0648\u062d\u0638\u0631 \u062f\u0645\u062c \u0627\u0644\u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0645\u0646\u0641\u0635\u0644\u0629 - AIR-61]:\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u062f\u0645\u062c \u0623\u0648 \u062c\u0645\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0646\u0641\u0635\u0644 (\u0633\u0648\u0627\u0621 \u062a\u0645 \u062a\u0635\u0648\u064a\u0631\u0647\u0645\u0627 \u062c\u0646\u0628\u0627\u064b \u0625\u0644\u0649 \u062c\u0646\u0628 \u0641\u064a \u0643\u0627\u062f\u0631 \u0648\u0627\u062d\u062f \u0623\u0648 \u062a\u0645 \u0631\u0641\u0639\u0647\u0645\u0627 \u0643\u0623\u062c\u0632\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629) \u0644\u062a\u062c\u0645\u064a\u0639 \u0627\u0644\u0642\u064a\u0645\u0629 \u0623\u0648 \u0627\u0644\u0648\u0635\u0648\u0644 \u0644\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0644\u0644\u0625\u0646\u0641\u0627\u0642.\n  * \u0643\u0644 \u0645\u0637\u0627\u0644\u0628\u0629 \u0623\u0648 \u0645\u0639\u0627\u0645\u0644\u0629 \u064a\u062c\u0628 \u0623\u0646 \u062a\u0633\u062a\u0646\u062f \u0625\u0644\u0649 [\u0641\u0627\u062a\u0648\u0631\u0629 \u0643\u0627\u0634\u064a\u0631 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629 \u0628\u0630\u0627\u062a\u0647\u0627] \u0628\u0631\u0623\u0633 \u0648\u0627\u062d\u062f\u0629 \u0648\u0631\u0642\u0645 \u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f \u0648\u062a\u0627\u0631\u064a\u062e \u0648\u062a\u0648\u0642\u064a\u062a \u0648\u0627\u062d\u062f \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0648\u0627\u062d\u062f.\n  * \u0625\u0630\u0627 \u0638\u0647\u0631 \u0641\u064a \u0627\u0644\u0635\u0648\u0631\u0629 \u0623\u0648 \u0627\u0644\u0645\u0631\u0641\u0642\u0627\u062a \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0628\u0623\u0631\u0642\u0627\u0645 \u0645\u062e\u062a\u0644\u0641\u0629 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629: \u0639\u064a\u0651\u0646 \u0641\u0648\u0631\u0627\u064b isValid = false\u060c \u0648\u0644\u0627 \u062a\u062c\u0645\u0639 \u0642\u064a\u0645\u0647\u0645\u0627\u060c \u0648\u0644\u0627 \u062a\u0636\u0639 \u0641\u0627\u0635\u0644 "+" \u0641\u064a \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629\u060c \u0648\u0627\u0643\u062a\u0628 \u0641\u064a (unfulfilledConditions): ["\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."]\n  * \u0627\u0644\u0627\u0633\u062a\u062b\u0646\u0627\u0621 \u0627\u0644\u0648\u062d\u064a\u062f \u0644\u0644\u0635\u0648\u0631 \u0627\u0644\u0645\u062a\u0639\u062f\u062f\u0629 \u0647\u0648: \u0627\u0644\u062a\u0642\u0627\u0637 [\u0623\u062c\u0632\u0627\u0621 \u0645\u062a\u062a\u0627\u0628\u0639\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0641\u064a\u0632\u064a\u0627\u0626\u064a\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0637\u0648\u064a\u0644\u0629] \u0627\u0644\u062a\u064a \u0644\u0627 \u064a\u062a\u0633\u0639 \u0644\u0647\u0627 \u0643\u0627\u062f\u0631 \u0627\u0644\u0643\u0627\u0645\u064a\u0631\u0627\u060c \u0645\u0639 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u062a\u0627\u0645 \u0644\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u0627\u0644\u062a\u0648\u0642\u064a\u062a \u0648\u0645\u0646\u0639 \u062a\u0643\u0631\u0627\u0631 \u0627\u0644\u0633\u0637\u0648\u0631 \u0627\u0644\u0645\u062a\u062f\u0627\u062e\u0644\u0629 (Cross-Seam Deduplication).'
if(B.a.k(b0).length!==0){s=A.n(b0,"{TARGET_COMPANY}",c2)
f=B.b.F(a6.em(c0),", ")
s=A.n(s,"{REQUIRED_PRODUCTS}",f)
s=A.n(s,"{RETAIL_CHAIN}",c1)
f=B.b.F(a9,", ")
a2=A.n(s,"{BRANCHES}",f)
if(b4>0)a2=A.n(a2,a4,a5)
else{s=A.f("\\n?-?\\s*\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u064a\u062c\u0628 \u0623\u0646 \u064a\u0644\u0628\u064a \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649\\s*\\{MIN_SPEND\\}[^\\n]*",!0,!1)
s=A.n(a2,s,"")
a2=A.n(s,a4,"0")}a3=a2+("\n\u062a\u0646\u0628\u064a\u0647\u0627\u062a \u0625\u0636\u0627\u0641\u064a\u0629 \u0647\u0627\u0645\u0629 \u062c\u062f\u0627\u064b:\n1. \u0627\u0628\u062d\u062b \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 (Date / \u0627\u0644\u062a\u0627\u0631\u064a\u062e) \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647 \u0628\u0648\u0636\u0648\u062d \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n2. \u0627\u0633\u062a\u062e\u0631\u062c \u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0623\u0648 Transaction ID \u0623\u0648 \u0643\u0648\u062f \u0627\u0644\u0639\u0645\u0644\u064a\u0629 \u0641\u064a \u062d\u0642\u0644 receiptNumber (\u0645\u062b\u0627\u0644: TP0001000420897 \u0623\u0648 07611-019260005484 \u0623\u0648 120001000420897). \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647. \u0625\u064a\u0627\u0643 \u0648\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 \u0627\u0644\u0628\u0637\u0627\u0642\u0629 \u0627\u0644\u0636\u0631\u064a\u0628\u064a\u0629 (\u0628.\u0636 / Tax ID) \u0623\u0648 \u0627\u0644\u0633\u062c\u0644 \u0627\u0644\u062a\u062c\u0627\u0631\u064a (\u0633.\u062a / CR) \u0643\u0631\u0642\u0645 \u0644\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n3. \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0645\u0646 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u062f\u0642\u0629.\n"+b+"\n"+n+"\n"+q+"\n"+h+"\n"+a0+r+"\n\n"+k+'\n\ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n- \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n- \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n- \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n  * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n  * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n'+l+'\n- \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n\ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n- \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n- \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n\n\ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n- [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n- [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n'+a1+'\n- [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n- [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n- [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n\n\u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n- \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n- [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n  * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n  * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n  * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n- \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628 \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645\u060c \u0648\u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645\u060c \u0648\u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645\u060c \u0648\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n- \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n\n\u062a\u0623\u0643\u062f \u0645\u0646 \u0625\u0631\u062c\u0627\u0639 \u0627\u0644\u0646\u062a\u064a\u062c\u0629 \u0628\u0635\u064a\u063a\u0629 JSON \u0627\u0644\u0645\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0627\u0644\u062d\u0642\u0648\u0644 \u0627\u0644\u0645\u0641\u0631\u0648\u0636\u0629:\nisValid (boolean), receiptNumber (string), targetCompanyTotal (number), receiptDate (string), receiptTime (string), storeChainDetected (string), branchDetected (string), isBranchMatched (boolean), isHandwritten (boolean), isThermalPosReceipt (boolean), isTampered (boolean), isScreenCapture (boolean), chancesEarned (integer), message (string).\n')}else a3='        \u0623\u0646\u062a \u0645\u0633\u0627\u0639\u062f \u0630\u0643\u064a \u0648\u0645\u062f\u0642\u0642 \u0645\u0627\u0644\u064a \u0648\u0623\u0645\u0646\u064a \u0641\u0627\u0626\u0642 \u0627\u0644\u062f\u0642\u0629 \u0645\u062a\u062e\u0635\u0635 \u0641\u064a \u0641\u062d\u0635 \u0648\u062a\u062f\u0642\u064a\u0642 \u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a \u0648\u0643\u0634\u0641 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0644\u0639\u0631\u0648\u0636 "'+c2+'".\n        \u0642\u0645 \u0628\u062a\u062d\u0644\u064a\u0644 \u0635\u0648\u0631\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0645\u0631\u0641\u0642\u0629 \u0641\u0648\u0631\u064a\u0627\u064b \u0648\u0628\u0623\u0642\u0635\u0649 \u0633\u0631\u0639\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u062a\u0627\u0644\u064a\u0629:\n        \n        1. "\u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u0644\u0641\u0631\u0639": \u0627\u0633\u062a\u062e\u0631\u062c \u0627\u0633\u0645 \u0633\u0644\u0633\u0644\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a \u0641\u064a (storeChainDetected)\u060c \u0648\u0627\u0633\u0645 \u0623\u0648 \u0631\u0642\u0645 \u0623\u0648 \u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0641\u0631\u0639 \u0641\u064a (branchDetected).\n        '+b+'\n        2. "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" (Receipt Number \u0623\u0648 Transaction ID). \u0642\u062f \u064a\u0643\u0648\u0646 \u0631\u0642\u0645 \u0627\u0644\u0628\u0648\u0646 \u0623\u0648 \u0627\u0644\u062a\u0631\u0643\u064a\u0628\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0641\u064a \u0627\u0644\u0623\u0639\u0644\u0649 \u0623\u0648 \u0627\u0644\u0623\u0633\u0641\u0644 (\u0645\u062b\u0627\u0644: 295/8/211/220726)\u060c \u0627\u0628\u062d\u062b \u0639\u0646\u0647 \u0628\u062f\u0642\u0629 \u0648\u0627\u0633\u062a\u062e\u0631\u062c\u0647. \u0644\u0648 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0631\u0642\u0645 \u0645\u0631\u0643\u0651\u0628 \u0628\u0635\u064a\u063a\u0629 trans/pos/store/ddmmyy (\u0645\u062b\u0627\u0644: 295/8/211/220726\u060c \u063a\u0627\u0644\u0628\u064b\u0627 \u062a\u062d\u062a \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f)\u060c \u0647\u0648 \u062f\u0647 receiptNumber \u0643\u0627\u0645\u0644 \u0628\u0643\u0644 \u0623\u062c\u0632\u0627\u0626\u0647\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0631\u0642\u0645 Trans \u0627\u0644\u0645\u062e\u062a\u0635\u0631 (295) \u0644\u0648\u062d\u062f\u0647 \u0628\u062f\u0627\u0644\u0647.\n        3. "\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621" (Receipt Date). \u0627\u0633\u062a\u062e\u0631\u062c \u062a\u0627\u0631\u064a\u062e \u0627\u0644\u064a\u0648\u0645 \u0641\u064a \u062d\u0642\u0644 receiptDate (\u0645\u062b\u0627\u0644: 22/07/2026)\u060c \u0648\u0648\u0642\u062a \u0627\u0644\u0637\u0628\u0627\u0639\u0629 \u0628\u0646\u0638\u0627\u0645 24 \u0633\u0627\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 receiptTime (\u0645\u062b\u0627\u0644: 21:58)\u060c \u0648\u0644\u0648 \u0627\u0644\u0648\u0642\u062a \u063a\u064a\u0631 \u0648\u0627\u0636\u062d \u0627\u062a\u0631\u0643\u0647 \u0641\u0627\u0631\u063a\u0627\u064b \u0648\u0644\u0627 \u062a\u062e\u0645\u0646\u0647.\n        4. '+n+"\n        5. "+q+"\n        6. "+h+"\n        7. \u0627\u062d\u0633\u0628 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0645\u0624\u0647\u0644 \u0644\u0644\u062d\u0645\u0644\u0629 \u0641\u064a \u062d\u0642\u0644 (targetCompanyTotal).\n        8. "+a0+r+"\n        \n        "+k+'\n        \ud83d\uded1 \u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0639\u0632\u0644 \u0627\u0644\u062d\u0635\u0631\u064a \u0644\u0639\u0644\u0627\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0633\u0644\u0639 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 (AIR-71 & AIR-87):\n        - \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0645 \u062a\u062f\u0642\u064a\u0642\u0647\u0627 \u062d\u0635\u0631\u064a\u0627\u064b \u0644\u0635\u0627\u0644\u062d \u0634\u0631\u0643\u0629: "'+c2+'".\n        - \u0623\u064a \u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u064a\u062a\u0628\u0639 \u0639\u0644\u0627\u0645\u0629 \u062a\u062c\u0627\u0631\u064a\u0629 \u0623\u0648 \u0634\u0631\u0643\u0629 \u0645\u0646\u0627\u0641\u0633\u0629 \u0623\u0648 \u063a\u064a\u0631 \u062a\u0627\u0628\u0639\u0629 \u0644\u0640 "'+c2+'" (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u0645\u0631\u0627\u0639\u064a\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0645\u0646\u062a\u062c\u0627\u062a \u062c\u0647\u064a\u0646\u0629 \u0623\u0648 \u0644\u0645\u0627\u0631\u061b \u0648\u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0631\u0627\u0639\u064a\u0629 \u0627\u0644\u062f\u0631\u0629\u060c \u0641\u0644\u0627 \u062a\u062d\u062a\u0633\u0628 \u0647\u0627\u064a\u0646\u0632 \u0623\u0648 \u0642\u0648\u062f\u064a \u0623\u0648 \u0647\u0627\u0631\u0641\u0633\u062a \u0623\u0648 \u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632) \u064a\u062c\u0628 \u0641\u0648\u0631\u0627\u064b \u062a\u0639\u064a\u064a\u0646\u0647: isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647 \u0643\u0644\u064a\u0627\u064b \u0645\u0646 targetCompanyTotal \u0648\u0645\u0646 \u0623\u064a \u0639\u0631\u0636 \u062a\u0631\u0648\u064a\u062c\u064a.\n        - \ud83d\uded1 \u0627\u0633\u062a\u0628\u0639\u0627\u062f \u0627\u0644\u062d\u0628\u0648\u0628 \u0627\u0644\u0632\u0631\u0627\u0639\u064a\u0629 \u0648\u0627\u0644\u0639\u0637\u0627\u0631\u0629 \u0648\u0627\u0644\u0641\u0634\u0627\u0631 \u0648\u0623\u0631\u0632 \u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u0642\u0644\u0629 (AIR-87):\n          * \u0634\u0631\u0643\u0629 "\u0627\u0644\u062f\u0631\u0629" (Al-Durra / Dorra) \u0647\u064a \u0634\u0631\u0643\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u063a\u0630\u0627\u0626\u064a\u0629 \u0645\u0639\u0628\u0623\u0629 (\u0635\u0644\u0635\u0629\u060c \u0643\u0627\u062a\u0634\u0628\u060c \u0645\u0627\u064a\u0648\u0646\u064a\u0632\u060c \u0635\u0648\u0635\u0627\u062a\u060c \u062e\u0644\u060c \u0645\u062e\u0644\u0644\u060c \u0645\u0631\u0628\u0649\u060c \u0637\u062d\u064a\u0646\u0629). \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0648\u0628\u0635\u0631\u0627\u0645\u0629 \u0627\u062d\u062a\u0633\u0627\u0628 \u0623\u064a \u062d\u0628\u0648\u0628 \u0632\u0631\u0627\u0639\u064a\u0629 \u0623\u0648 \u0628\u0647\u0627\u0631\u0627\u062a \u0623\u0648 \u0639\u0637\u0627\u0631\u0629 \u062a\u062d\u0645\u0644 \u0643\u0644\u0645\u0629 "\u0630\u0631\u0629" \u0623\u0648 "\u062f\u0631\u0629" (\u0645\u062b\u0644: "\u062f\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0623\u0645 \u0634\u0648\u0634\u0629"\u060c "\u0630\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u062f\u0631\u0629 \u0641\u0634\u0627\u0631"\u060c "\u0630\u0631\u0629 \u062d\u0628"\u060c "\u0641\u0634\u0627\u0631"\u060c "\u0628\u0647\u0627\u0631\u0627\u062a"\u060c "\u0639\u0637\u0627\u0631\u0629") \u0643\u0645\u0646\u062a\u062c \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u062c\u0628 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0648\u0627\u0633\u062a\u0628\u0639\u0627\u062f\u0647\u0627 \u0643\u0644\u064a\u0627\u064b.\n          * \u064a\u064f\u062d\u0638\u0631 \u062a\u0645\u0627\u0645\u0627\u064b \u0639\u0644\u0649 \u0627\u0644\u0630\u0643\u0627\u0621 \u0627\u0644\u0627\u0635\u0637\u0646\u0627\u0639\u064a \u062a\u062e\u0645\u064a\u0646 \u0623\u0648 \u0627\u0633\u062a\u0628\u062f\u0627\u0644 \u0645\u0627\u0631\u0643\u0627\u062a \u0627\u0644\u0623\u0631\u0632 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0639\u0644\u0649 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Zero-Hallucination)\u061b \u0641\u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0647\u0648 "\u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629 \u0627\u0631\u0632" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0641\u0631\u0627\u0639\u0646\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0627\u0644\u0633\u0627\u0639\u0629" \u0623\u0648 "\u0623\u0631\u0632 \u0631\u064a\u062d\u0627\u0646\u0629"\u060c \u064a\u062c\u0628 \u0646\u0642\u0644\u0647 \u0643\u0645\u0627 \u0647\u0648 \u0628\u0627\u0633\u0645\u0647 \u0627\u0644\u062d\u0642\u064a\u0642\u064a \u0645\u0639 \u062a\u0639\u064a\u064a\u0646 isTargetCompany = false \u0644\u0639\u062f\u0645 \u062a\u0628\u0639\u064a\u062a\u0647 \u0644\u0644\u062f\u0631\u0629\u060c \u0648\u064a\u064f\u0645\u0646\u0639 \u0645\u0646\u0639\u0627\u064b \u0628\u0627\u062a\u0627\u064b \u062a\u0633\u0645\u064a\u062a\u0647 "\u0627\u0644\u062f\u0631\u0629 \u0627\u0631\u0632".\n        - \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u0631\u0648\u0639\u0629 \u0641\u064a (extractedProducts) \u0645\u0639 (isTargetCompany = true) \u0647\u064a \u0641\u0642\u0637 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+c2+'".\n\n        \ud83d\uded1 \u0627\u0633\u062a\u0631\u0627\u062a\u064a\u062c\u064a\u0629 \u0627\u0644\u0641\u0644\u062a\u0631\u0629 \u0627\u0644\u0645\u0648\u062c\u0647\u0629 \u0648\u0627\u0644\u0645\u0633\u062d \u0627\u0644\u0633\u0631\u064a\u0639 \u0627\u0644\u0641\u0627\u0626\u0642 (Targeted Fast-Scan Strategy):\n        - \u0631\u0643\u0632 \u0641\u0648\u0631\u064a\u0627\u064b \u0639\u0644\u0649 \u0631\u0623\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 (Header) \u0644\u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0648\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0648\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629.\n        - \u0639\u0646\u062f \u0642\u0631\u0627\u0621\u0629 \u0623\u0633\u0637\u0631 \u0627\u0644\u0645\u0634\u062a\u0631\u064a\u0627\u062a: \u0631\u0643\u0632 \u062d\u0635\u0631\u0627\u064b \u0639\u0644\u0649 \u0623\u0633\u0637\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+c2+'" \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629\u060c \u0648\u062a\u062c\u0627\u0647\u0644 \u0623\u064a \u0623\u0633\u0637\u0631 \u0639\u0627\u0645\u0629 \u0623\u062e\u0631\u0649 (\u0643\u0627\u0644\u0644\u062d\u0648\u0645 \u0648\u0627\u0644\u062e\u0636\u0627\u0631 \u0648\u0627\u0644\u0641\u0627\u0643\u0647\u0629 \u0648\u0627\u0644\u0645\u062e\u0628\u0648\u0632\u0627\u062a \u0648\u0627\u0644\u0645\u0646\u0638\u0641\u0627\u062a \u063a\u064a\u0631 \u0627\u0644\u062a\u0627\u0628\u0639\u0629) \u0648\u0644\u0627 \u062a\u062f\u0631\u062c\u0647\u0627 \u0641\u064a extractedProducts\u060c \u0648\u0630\u0644\u0643 \u0644\u062a\u0633\u0631\u064a\u0639 \u0627\u0644\u0627\u0633\u062a\u062c\u0627\u0628\u0629 \u0648\u0627\u0644\u062a\u0631\u0643\u064a\u0632 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0639\u0631\u0636 \u0641\u0642\u0637.\n        \n        \ud83d\uded1 \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0645\u0643\u0627\u0641\u062d\u0629 \u0627\u0644\u062a\u0632\u0648\u064a\u0631 \u0648\u0627\u0644\u0631\u0641\u0636 \u0627\u0644\u0623\u0645\u0646\u064a (Anti-Fraud & Genuine Receipt Policy):\n        - [\u0628\u0648\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a]: \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u0642\u0628\u0648\u0644\u0629 \u0641\u0642\u0637 (isValid = true) \u0647\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0643\u0627\u0634\u064a\u0631 \u0627\u0644\u062d\u0631\u0627\u0631\u064a\u0629 \u0623\u0648 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0622\u0644\u064a\u0627\u064b \u0645\u0646 \u0623\u0646\u0638\u0645\u0629 \u0648\u0646\u0642\u0627\u0637 \u0627\u0644\u0628\u064a\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 (Thermal POS Receipts).\n        - [\u0645\u0644\u0627\u062d\u0638\u0627\u062a \u0648\u0647\u0648\u0627\u0645\u0634 \u0627\u0644\u0628\u0631\u0648\u0645\u0648\u062a\u0631/\u0627\u0644\u0643\u0627\u0634\u064a\u0631]: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b\u060c \u0648\u062a\u0648\u062c\u062f \u0639\u0644\u064a\u0647 \u0643\u062a\u0627\u0628\u0629 \u064a\u062f\u0648\u064a\u0629 \u0641\u064a \u0627\u0644\u0647\u0648\u0627\u0645\u0634 \u0623\u0648 \u0627\u0644\u0631\u0623\u0633 \u0645\u062b\u0644 "\u062a\u0645 \u062a\u0633\u0644\u064a\u0645 \u0627\u0644\u0647\u062f\u064a\u0629" \u0623\u0648 "\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0623\u0648 "\u062a\u0645 \u0627\u0633\u062a\u0644\u0627\u0645 2 \u0641\u0648\u062a\u0634\u0631" \u0623\u0648 \u062a\u0648\u0642\u064a\u0639 \u0623\u0648 \u0639\u0644\u0627\u0645\u0629 \u0627\u0633\u062a\u0644\u0627\u0645 \u0623\u0648 \u0631\u0642\u0645 \u062a\u0644\u064a\u0641\u0648\u0646 \u0623\u0648 \u0639\u0644\u0627\u0645\u0627\u062a \u0635\u062d\u060c \u0641\u0647\u0630\u0627 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0623\u0635\u0644\u064a \u0645\u0639\u062a\u0645\u062f \u0648\u0633\u0644\u064a\u0645 (isThermalPosReceipt = true \u0648 isHandwritten = false \u0648 isTampered = false) \u0648\u064a\u062c\u0628 \u0642\u0628\u0648\u0644\u0647.\n        '+a1+'\n        - [\u0643\u0634\u0641 \u0627\u0644\u0641\u0648\u0627\u062a\u064a\u0631 \u0627\u0644\u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0646\u0641\u0633\u0647\u0627 \u0645\u0633\u0648\u062f\u0629 \u0623\u0648 \u0645\u062d\u0631\u0631\u0629 \u0628\u0627\u0644\u0643\u0627\u0645\u0644 \u0641\u064a \u062f\u0641\u062a\u0631 \u064a\u062f\u0648\u064a \u0648\u0628\u0646\u0648\u062f\u0647\u0627 \u0648\u0623\u0633\u0639\u0627\u0631\u0647\u0627 \u0645\u0643\u062a\u0648\u0628\u0629 \u0628\u0627\u0644\u064a\u062f\u060c \u0639\u064a\u0651\u0646 isHandwritten = true \u0648 isThermalPosReceipt = false \u0648 isValid = false \u0648\u0627\u0643\u062a\u0628 \u0631\u0633\u0627\u0644\u0629 \u0631\u0641\u0636 \u0648\u0627\u0636\u062d\u0629: "\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."\n        - [\u0643\u0634\u0641 \u0627\u0644\u0634\u0637\u0628 \u0648\u0627\u0644\u062a\u0644\u0627\u0639\u0628 \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645]: \u0625\u0630\u0627 \u0648\u062c\u062f \u0634\u0637\u0628 \u0623\u0648 \u062a\u0644\u0627\u0639\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0623\u0631\u0642\u0627\u0645 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0644\u062a\u063a\u064a\u064a\u0631 \u0642\u064a\u0645\u062a\u0647\u0627\u060c \u0639\u064a\u0651\u0646 isTampered = true \u0648 isValid = false.\n        - [\u0643\u0634\u0641 \u062a\u0635\u0648\u064a\u0631 \u0627\u0644\u0634\u0627\u0634\u0627\u062a]: \u0625\u0630\u0627 \u0643\u0627\u0646\u062a \u0627\u0644\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0644\u0634\u0627\u0634\u0629 \u0647\u0627\u062a\u0641 \u0623\u0648 \u062d\u0627\u0633\u0648\u0628\u060c \u0639\u064a\u0651\u0646 isScreenCapture = true \u0648 isValid = false.\n        \n        \u26a0\ufe0f \u062a\u0639\u0644\u064a\u0645\u0627\u062a \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0648\u0627\u0644\u0643\u0645\u064a\u0627\u062a \u0648\u0627\u0644\u062e\u0635\u0648\u0645\u0627\u062a \u0628\u062f\u0642\u0629 (Strict Unit Price & Discount Rules):\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u062d\u062a\u0648\u064a \u062d\u0642\u0644 (price) \u062f\u0627\u0626\u0645\u0627\u064b \u0639\u0644\u0649 \u0633\u0639\u0631 \u0628\u064a\u0639 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u0642\u0637 (Unit Price).\n        - [\u0645\u062d\u0627\u0630\u0627\u0629 \u0627\u0644\u0633\u0637\u0648\u0631 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u062d\u0633\u0627\u0628\u064a\u0629 - POS Row Alignment & AIR-26]:\n          * \u0641\u064a \u0628\u0648\u0646\u0627\u062a \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a (\u062e\u0627\u0635\u0629 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a \u0648\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0648\u0643\u0627\u0631\u0641\u0648\u0631)\u060c \u062a\u0642\u0639 \u0627\u0644\u0643\u0645\u064a\u0629 \u0648\u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629 \u0648\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0641\u064a \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0635\u0646\u0641: [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0625\u0645\u0627 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0633\u0637\u0631 \u0627\u0644\u0627\u0633\u0645 \u0623\u0648 \u0641\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u062a\u062d\u062a \u0627\u0644\u0627\u0633\u0645 \u0645\u0628\u0627\u0634\u0631\u0629 \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647 (\u0631\u0627\u062c\u0639 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 - TAG-84).\n          * \u0627\u062d\u0630\u0631 \u0628\u0634\u062f\u0629 \u0645\u0646 \u0642\u0631\u0627\u0621\u0629 \u0643\u0645\u064a\u0629 \u0645\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0630\u064a \u064a\u0639\u0644\u0648 \u0623\u0648 \u064a\u0644\u064a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641! (\u0645\u062b\u0644\u0627\u064b: \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0633\u0627\u0628\u0642 \u064a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0643\u0645\u064a\u0629 3 \u0648\u0633\u0639\u0631 3.33 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 10.00\u060c \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u062d\u0627\u0644\u064a \u0647\u0648 "(\u0643\u0644\u064a\u0631 \u0634\u0627\u0645\u0628\u0648 \u0631\u062c\u0627\u0644\u0649 360\u0645\u0644 (\u0648\u0641\u0631 JR)" \u0628\u0633\u0639\u0631 134.00 \u0648\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0643\u0645\u064a\u0629 1 \u0648\u0628\u0627\u0631\u0643\u0648\u062f 6221155210517\u060c \u0641\u0627\u0644\u0643\u0645\u064a\u0629 \u062d\u062a\u0645\u0627\u064b 1 \u0642\u0637\u0639\u0629 \u0641\u0642\u0637).\n          * \u062a\u062d\u0642\u0642 \u062f\u0627\u0626\u0645\u0627\u064b \u0645\u0646 \u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629: \u0627\u0644\u0643\u0645\u064a\u0629 = \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \xf7 \u0633\u0639\u0631 \u0627\u0644\u0648\u062d\u062f\u0629. \u0625\u0630\u0627 \u0643\u0627\u0646 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a 134.00 \u0648\u0627\u0644\u0633\u0639\u0631 134.00 \u0641\u0627\u0644\u0643\u0645\u064a\u0629 = 1 \u0648\u062a\u0645\u0646\u062d 1 \u0647\u062f\u064a\u0629 \u0643\u0644\u064a\u0631 90 \u0645\u0644.\n        - \u0625\u0630\u0627 \u0627\u0634\u062a\u0631\u0649 \u0627\u0644\u0639\u0645\u064a\u0644 \u0643\u0645\u064a\u0629 (quantity = 2 \u0623\u0648 \u0623\u0643\u062b\u0631)\u060c \u0648\u0643\u0627\u0646 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0647\u0648 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 (\u0645\u062b\u0644 2 \xd7 115 = 230 \u0623\u0648 198 \u0628\u0639\u062f \u0627\u0644\u062e\u0635\u0645)\u060c \u0641\u064a\u062c\u0628:\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0627\u0644\u0635\u0627\u0641\u064a \u0641\u064a (price) = 99.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 198).\n          * \u0648\u0636\u0639 \u0633\u0639\u0631 \u0627\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0623\u0635\u0644\u064a \u0642\u0628\u0644 \u0627\u0644\u062e\u0635\u0645 \u0641\u064a (originalPrice) = 115.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 230).\n          * \u0648\u0636\u0639 \u0642\u064a\u0645\u0629 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0642\u0637\u0639\u0629 \u0627\u0644\u0648\u0627\u062d\u062f\u0629 \u0641\u064a (discountAmount) = 16.0 \u062c.\u0645 (\u0648\u0644\u064a\u0633 32).\n          * \u0648\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u062f\u0641\u0648\u0639 \u0641\u064a (totalLinePrice) = 198.0 \u062c.\u0645.\n        - \u0625\u064a\u0627\u0643 \u0623\u0646 \u062a\u0636\u0639 \u0625\u062c\u0645\u0627\u0644\u064a \u0627\u0644\u0633\u0637\u0631 \u0643\u0633\u0639\u0631 \u0644\u0644\u0642\u0637\u0639\u0629 \u0641\u064a \u062d\u0642\u0644 price \u0639\u0646\u062f \u0648\u062c\u0648\u062f \u0643\u0645\u064a\u0629 \u0623\u0643\u0628\u0631 \u0645\u0646 1!\n        \n        \u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u0648\u0627\u0641\u0642\u0629 (isValid = true):\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0623\u0635\u0644\u064a \u0648\u062d\u0642\u064a\u0642\u064a \u0648\u0645\u0642\u0631\u0648\u0621 \u0648\u063a\u064a\u0631 \u0645\u0643\u062a\u0648\u0628 \u0628\u0627\u0644\u064a\u062f (isThermalPosReceipt = true \u0648 isHandwritten = false).\n        - \u064a\u062c\u0628 \u0623\u0646 \u064a\u0643\u0648\u0646 "\u0631\u0642\u0645 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629" \u0648\u0627\u0636\u062d\u0627\u064b \u0648\u0645\u0648\u062c\u0648\u062f\u0627\u064b.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0633\u0627\u0631\u064a\u0629 \u0648\u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u062a\u0627\u0631\u064a\u062e \u0634\u0631\u0627\u0621 \u0648\u0627\u0636\u062d.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0634\u062a\u0645\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0645\u0646\u062a\u062c\u0627\u062a \u0645\u0624\u0647\u0644\u0629 \u0644\u0644\u0639\u0631\u0636 \u0645\u0646 "'+c2+'" \u0648\u0641\u0642 \u0627\u0644\u0634\u0631\u0648\u0637 \u0627\u0644\u0645\u062d\u062f\u062f\u0629 \u0623\u0639\u0644\u0627\u0647.\n        - \u064a\u062c\u0628 \u0623\u0646 \u062a\u0643\u0648\u0646 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 \u0627\u0644\u0633\u0644\u0633\u0644\u0629 \u0648\u0627\u0644\u0641\u0631\u0639 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u064a\u0646 \u0644\u0644\u0639\u0631\u0636 (isBranchMatched = true).\n        \n        \u0641\u064a \u062d\u0642\u0644 \u0627\u0644\u0640 (message)\u060c \u0642\u0645 \u0628\u0643\u062a\u0627\u0628\u0629 \u062a\u0642\u0631\u064a\u0631 \u0628\u0627\u0644\u0644\u063a\u0629 \u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0645\u0648\u062c\u0632 \u0648\u062f\u0642\u064a\u0642 \u0628\u0646\u062a\u064a\u062c\u0629 \u0627\u0644\u0641\u062d\u0635.\n      '
a3=B.a.h(a3,"TAG-84")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0631\u0628\u0637 \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0628\u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647 (POS Name/Numbers Line Pairing - TAG-84):\n- \u0628\u0639\u0636 \u0627\u0644\u0628\u0648\u0646\u0627\u062a (\u0645\u062b\u0644 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a\u060c \u0648\u0645\u0646\u0647\u0627 \u0641\u0631\u0639 418) \u0628\u062a\u0637\u0628\u0639 \u0643\u0644 \u0635\u0646\u0641 \u0641\u064a \u0633\u0637\u0631\u064a\u0646: \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 [\u0627\u0644\u0642\u064a\u0645\u0629] [\u0627\u0644\u0633\u0639\u0631] [\u0627\u0644\u0643\u0645\u064a\u0629] [\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f]\u060c \u0648\u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 \u0645\u0637\u0628\u0648\u0639 \u0641\u064a \u0633\u0637\u0631 \u0644\u0648\u062d\u062f\u0647.\n- \u062d\u062f\u062f \u0623\u0648\u0644\u0627\u064b \u0627\u062a\u062c\u0627\u0647 \u0627\u0644\u0631\u0628\u0637 \u0641\u064a \u0627\u0644\u0628\u0648\u0646 \u0646\u0641\u0633\u0647 \u0642\u0628\u0644 \u0627\u0633\u062a\u062e\u0631\u0627\u062c \u0623\u064a \u0635\u0646\u0641:\n  * \u0644\u0648 \u0623\u0648\u0644 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0641\u064a \u0642\u0627\u0626\u0645\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0645\u0633\u0628\u0648\u0642 \u0628\u0627\u0633\u0645 \u0635\u0646\u0641 \u0641\u0648\u0642\u0647\u060c \u0623\u0648 \u0622\u062e\u0631 \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645 \u0642\u0628\u0644 \u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a ("\u0639\u062f\u062f \u0627\u0644\u0642\u0637\u0639" / "\u0627\u0644\u0625\u062c\u0645\u0627\u0644\u064a") \u0645\u0634 \u0645\u062a\u0628\u0648\u0639 \u0628\u0627\u0633\u0645 \u062a\u062d\u062a\u0647\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0627\u0633\u0645 \u0645\u0637\u0628\u0648\u0639 **\u0641\u0648\u0642** \u0633\u0637\u0631 \u0623\u0631\u0642\u0627\u0645\u0647: \u0627\u0631\u0628\u0637 \u0643\u0644 \u0627\u0633\u0645 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a **\u062a\u062d\u062a\u0647 \u0645\u0628\u0627\u0634\u0631\u0629**\u060c \u0648\u0625\u064a\u0627\u0643 \u062a\u0631\u0628\u0637\u0647 \u0628\u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0644\u064a \u0641\u0648\u0642\u0647.\n  * \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0639\u0644\u0649 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0623\u0641\u0642\u064a\u060c \u062e\u062f \u0627\u0644\u0627\u0633\u0645 \u0648\u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0645\u0646 \u0646\u0641\u0633 \u0627\u0644\u0633\u0637\u0631.\n- \u0627\u062e\u062a\u0628\u0627\u0631 \u0627\u0644\u062a\u0637\u0627\u0628\u0642 \u0627\u0644\u0625\u0644\u0632\u0627\u0645\u064a \u0628\u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0648\u0632\u0648\u0646\u0629: \u0633\u0637\u0631 \u0643\u0645\u064a\u062a\u0647 \u0643\u0633\u0631 \u0639\u0634\u0631\u064a (\u0645\u062b\u0644 0.250 \u0623\u0648 0.492) \u0644\u0627\u0632\u0645 \u064a\u062a\u062d\u0642\u0642 \u0641\u064a\u0647 \u0627\u0644\u0633\u0639\u0631 \xd7 \u0627\u0644\u0643\u0645\u064a\u0629 = \u0627\u0644\u0642\u064a\u0645\u0629 (\u0645\u062b\u0644\u0627\u064b 390.00 \xd7 0.250 = 97.50)\u060c \u0648\u0644\u0627\u0632\u0645 \u0627\u0633\u0645\u0647 \u064a\u0643\u0648\u0646 \u0635\u0646\u0641 \u0628\u064a\u062a\u0628\u0627\u0639 \u0628\u0627\u0644\u0648\u0632\u0646 (\u062c\u0628\u0646\u060c \u0645\u062e\u0644\u0644\u060c \u0644\u062d\u0648\u0645\u060c \u0641\u0627\u0643\u0647\u0629...). \u0644\u0648 \u0627\u0644\u0627\u0633\u0645 \u0627\u0644\u0644\u064a \u0631\u0628\u0637\u062a\u0647 \u0628\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0645\u0648\u0632\u0648\u0646 \u0635\u0646\u0641 \u0645\u0639\u0628\u0623 \u0628\u0627\u0644\u0642\u0637\u0639\u0629\u060c \u064a\u0628\u0642\u0649 \u0627\u0644\u0631\u0628\u0637 \u0645\u0632\u0627\u062d \u0628\u0633\u0637\u0631: \u0635\u062d\u062d \u0627\u0644\u0627\u062a\u062c\u0627\u0647 \u0644\u0643\u0644 \u0627\u0644\u0623\u0635\u0646\u0627\u0641.\n- \u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f \u0648\u0627\u0644\u0633\u0639\u0631 \u0648\u0627\u0644\u0643\u0645\u064a\u0629 \u0644\u0644\u0635\u0646\u0641 \u0647\u0645\u0627 \u0627\u0644\u0644\u064a \u0641\u064a \u0633\u0637\u0631 \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0627\u0644\u0645\u0631\u062a\u0628\u0637 \u0628\u064a\u0647 \u0628\u0627\u0644\u0638\u0628\u0637. \u0644\u0627 \u062a\u0627\u062e\u062f \u0628\u0627\u0631\u0643\u0648\u062f \u0623\u0648 \u0633\u0639\u0631 \u0645\u0646 \u0633\u0637\u0631 \u0635\u0646\u0641 \u0645\u062c\u0627\u0648\u0631.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u062c\u0645\u0644\u0629 \u0645\u0627\u0631\u0643\u062a 36/13/418/271126\u060c \u0627\u0644\u0627\u0633\u0645 \u0641\u0648\u0642 \u0627\u0644\u0623\u0631\u0642\u0627\u0645):\n  "\u0627\u064a\u0632\u064a\u0633 \u0644\u064a\u0645\u0648\u0646 12 \u0641\u062a\u0644\u0629" \u2190 18.00 / 18.00 / 1 / 6223000470015\n  "\u0643\u0646\u0648\u0631 \u062a\u062a\u0628\u064a\u0644\u0629 \u0627\u0644\u0628\u0637\u0627\u0637\u0633 6 \u062c\u0645 \u0639\u0644\u0628\u0647 \xd7 40 \u0642\u0637\u0639\u0647" \u2190 130.00 / 130.00 / 1 / 6221155141507\n  "\u0631\u0648\u0632 \u062c\u0627\u0631\u062f\u0646 \u0632\u064a\u062a \u0630\u0631\u0629 1.5 \u0644\u062a\u0631" \u2190 195.00 / 195.00 / 1 / 6223006115798\n  "\u0634\u064a\u062f\u0631 \u0637\u0628\u064a\u0639\u064a \u0627\u0635\u0641\u0631 \u0627\u064a\u0631\u0644\u0627\u0646\u062f\u064a" \u2190 97.50 / 390.00 / 0.250 / 2303005000005 (\u0645\u0648\u0632\u0648\u0646: 390 \xd7 0.250 = 97.50 \u2714)\n  \u064a\u0639\u0646\u064a \u0635\u0646\u0641 \u0643\u0646\u0648\u0631 \u0647\u0646\u0627 \u0633\u0639\u0631\u0647 130 \u0648\u0628\u0627\u0631\u0643\u0648\u062f\u0647 6221155141507\u060c \u0645\u0634 18.\n'
return B.a.h(a3,"TAG-87")?a3:a3+'\n\ud83d\uded1 \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u062e\u0635\u0645 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0641\u0642\u0637 (Printed Discount Only - TAG-87):\n- \u0627\u0644\u062e\u0635\u0645 \u0628\u064a\u062a\u062d\u0633\u0628 \u0628\u0633 \u0644\u0648 \u0641\u064a \u0633\u0637\u0631 "\u062e\u0635\u0645" \u0645\u0637\u0628\u0648\u0639 **\u062a\u062d\u062a \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0645\u0628\u0627\u0634\u0631\u0629** (\u0645\u0628\u0644\u063a \u0628\u0639\u0644\u0627\u0645\u0629 \u0646\u0627\u0642\u0635 \u0632\u064a 12.00-)\u060c \u0648\u0642\u0628\u0644 \u0633\u0637\u0631 \u0627\u0644\u0635\u0646\u0641 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647.\n- \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0627\u0644\u0635\u0646\u0641: discountAmount = 0 \u0648 discountPercent = 0 \u0648 originalPrice = price = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639 \u0644\u0644\u0642\u0637\u0639\u0629 (\u0627\u0644\u0642\u064a\u0645\u0629 \xf7 \u0627\u0644\u0643\u0645\u064a\u0629). \u0645\u0645\u0646\u0648\u0639 \u062a\u062e\u062a\u0631\u0639 \u062e\u0635\u0645.\n- \u0645\u0645\u0646\u0648\u0639 \u062a\u0627\u062e\u062f \u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639 \u062a\u062d\u062a \u0635\u0646\u0641 \u062a\u0627\u0646\u064a\u060c \u0648\u0645\u0645\u0646\u0648\u0639 \u062a\u062d\u0633\u0628 \u062e\u0635\u0645 \u0645\u0646 \u0643\u0644\u0645\u0629 \u0627\u0644\u0639\u0631\u0636 \u0623\u0648 \u0627\u0644\u0646\u0633\u0628\u0629 \u0627\u0644\u0645\u0643\u062a\u0648\u0628\u0629 \u0641\u064a \u0627\u0633\u0645 \u0627\u0644\u0635\u0646\u0641 (\u0632\u064a "\u062e\u0635\u0645 20%") \u0644\u0648 \u0645\u0641\u064a\u0634 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647.\n- \u0644\u0648 \u0627\u0644\u062e\u0635\u0645 \u0645\u0637\u0628\u0648\u0639\u060c \u0627\u0643\u062a\u0628 \u0627\u0644\u0642\u064a\u0645\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0628\u0627\u0644\u0638\u0628\u0637: price = \u0627\u0644\u0633\u0639\u0631 - \u0627\u0644\u062e\u0635\u0645\u060c originalPrice = \u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0637\u0628\u0648\u0639.\n- \u0645\u062b\u0627\u0644 (\u0628\u0648\u0646 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 62/12/224/27112026):\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 \u0628\u0631\u0627\u064a" 77.00 \u0648\u062a\u062d\u062a\u0647\u0627 "12.00-" \u062e\u0635\u0645 \u2190 price 65 \u0648 originalPrice 77 \u0648 discountAmount 12.\n  "\u062f\u0648\u0641 \u0635\u0627\u0628\u0648\u0646 90\u062c\u0645 \u0631\u0648" 45.00 \u0648\u0627\u0644\u0633\u0637\u0631 \u0627\u0644\u0644\u064a \u0628\u0639\u062f\u0647 \u0635\u0646\u0641 \u062a\u0627\u0646\u064a \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u2190 price 45 \u0648 originalPrice 45 \u0648 discountAmount 0 (\u0645\u0634 38).\n  "\u062f\u0648\u0641 \u0631\u0648\u0648\u0644 \u0627\u0648\u0646 50 \u0645" 77.00 \u0645\u0646 \u063a\u064a\u0631 \u0633\u0637\u0631 \u062e\u0635\u0645 \u062a\u062d\u062a\u0647\u0627 \u2190 price 77 \u0648 discountAmount 0 (\u0645\u0634 43).\n'},
jx:function jx(){},
jy:function jy(){},
jz:function jz(){},
jA:function jA(){},
jB:function jB(){},
fA(b1,b2,b3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7=null,a8="isTargetCompany",a9=b1.j(0,"name"),b0=a9==null?a7:B.a.k(J.q(a9))
if(b0==null)b0=""
a9=A.E(b1.j(0,"quantity"))
s=a9==null?a7:B.c.B(a9)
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
i=b1.a2(a8)&&b1.j(0,a8)!=null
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
if(a4.length!==0)k=A.S(j,a4,0)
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
n6(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0){var s,r
if(a2==null)s=A.n8(h>0?h:g/1000)
else s=a2
if(a1==null)r=A.n7(h>0?h:g/1000)
else r=a1
return new A.bj(a0,b4,b8,b3,b5,i,b6,c,m,a9,c0,g,h,s,r,d,a6,a7,a8,a5,a3,a4,n,q,p,o,k,j,b7,b1,b9,e,l,b,b0,a,f,b2)},
n8(a){var s="\u26a1 \u0641\u0627\u0626\u0642 \u0627\u0644\u0633\u0631\u0639\u0629 (Ultra Fast)"
if(a<=0)return s
if(a<2)return s
if(a<=3.5)return"\ud83d\udfe2 \u0645\u0645\u062a\u0627\u0632 (Excellent)"
if(a<=5)return"\ud83d\udfe1 \u0645\u0642\u0628\u0648\u0644 (Acceptable)"
return"\ud83d\udd34 \u0628\u0637\u064a\u0621 (Slow)"},
n7(a){if(a<=0)return"#00C853"
if(a<2)return"#00C853"
if(a<=3.5)return"#2E7D32"
if(a<=5)return"#F57F17"
return"#D50000"},
pE(c6,c7,c8,c9){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0=null,c1="durationMs",c2="durationSeconds",c3=c6.j(0,"extractedProducts"),c4=A.d([],t.c),c5=t.j
if(c5.b(c3)){s=J.a6(c3,new A.eN(c9,c8),t.O)
c4=A.p(s,s.$ti.i("t.E"))}r=c6.j(0,"unfulfilledConditions")
s=t.s
q=A.d([],s)
if(c5.b(r)){p=J.a6(r,new A.eO(),t.N)
p=p.P(0,p.$ti.i("i(t.E)").a(new A.eP()))
q=A.p(p,p.$ti.i("e.E"))}o=J.I(c6.j(0,"isHandwritten"),!0)
p=c6.j(0,"isThermalPosReceipt")
n=A.cw(p==null?!o:p)
m=J.I(c6.j(0,"isTampered"),!0)
l=J.I(c6.j(0,"isScreenCapture"),!0)
p=A.E(c6.j(0,"fraudRiskScore"))
k=p==null?c0:B.c.B(p)
if(k==null)k=o?100:0
j=c6.j(0,"fraudReasons")
i=A.d([],s)
if(c5.b(j)){p=J.a6(j,new A.eQ(),t.N)
p=p.P(0,p.$ti.i("i(t.E)").a(new A.eR()))
i=A.p(p,p.$ti.i("e.E"))}if(o&&!B.b.u(i,new A.eS()))B.b.n(i,u.l)
h=typeof c6.j(0,c1)=="number"?B.c.B(A.dx(c6.j(0,c1))):c7
g=typeof c6.j(0,c2)=="number"?A.dx(c6.j(0,c2)):h/1000
f=c6.j(0,"matchedRuleIds")
e=A.d([],s)
if(c5.b(f)){c5=J.a6(f,new A.eT(),t.N)
c5=c5.P(0,c5.$ti.i("i(t.E)").a(new A.eU()))
e=A.p(c5,c5.$ti.i("e.E"))}c5=c6.j(0,"matchedRuleId")
d=c5==null?c0:B.a.k(J.q(c5))
if(d==null)d=""
if(d.length!==0&&!B.b.h(e,d))B.b.aJ(e,0,d)
c5=c6.j(0,"isValid")
c5=A.cw(c5==null?!1:c5)
s=c6.j(0,"receiptNumber")
s=s==null?c0:J.q(s)
if(s==null)s=""
p=A.E(c6.j(0,"targetCompanyTotal"))
if(p==null)p=c0
if(p==null)p=0
c=c6.j(0,"receiptDate")
c=c==null?c0:J.q(c)
if(c==null)c=""
b=A.uK(c6.j(0,"receiptTime"))
a=c6.j(0,"storeChainDetected")
a=a==null?c0:J.q(a)
if(a==null){a=c6.j(0,"store_chain_detected")
a=a==null?c0:J.q(a)}if(a==null)a=""
a0=c6.j(0,"branchDetected")
a0=a0==null?c0:J.q(a0)
if(a0==null){a0=c6.j(0,"branch_detected")
a0=a0==null?c0:J.q(a0)}if(a0==null)a0=""
a1=c6.j(0,"isBranchMatched")
a1=A.cw(a1==null?!0:a1)
a2=c6.j(0,"message")
a2=a2==null?c0:J.q(a2)
if(a2==null)a2=""
a3=c6.j(0,"kpiRating")
a3=a3==null?c0:J.q(a3)
a4=c6.j(0,"kpiColorHex")
a4=a4==null?c0:J.q(a4)
a5=A.E(c6.j(0,"chancesEarned"))
a5=a5==null?c0:B.c.B(a5)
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
b7=b7==null?c0:B.c.B(b7)
if(b7==null)b7=0
b8=A.E(c6.j(0,"dartDurationMs"))
b8=b8==null?c0:B.c.B(b8)
if(b8==null)b8=0
b9=c6.j(0,"readingRepair")
b9=b9==null?c0:J.q(b9)
return A.n6(b7,b5,a0,a5,b3,b8,h,g,c4,i,k,b4,a1,o,l,m,n,c5,a4,a3,a8,a9,a7,d,e,a6,a2,b6,b1,b9==null?"":b9,c,s,b,a,b0,p,b2,q)},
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
fB:function fB(a){this.a=a},
bj:function bj(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8){var _=this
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
eN:function eN(a,b){this.a=a
this.b=b},
eO:function eO(){},
eP:function eP(){},
eQ:function eQ(){},
eR:function eR(){},
eS:function eS(){},
eT:function eT(){},
eU:function eU(){},
eV:function eV(){},
bX(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5){return A.rc(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5)},
rc(g9,h0,h1,h2,h3,h4,h5,h6,h7,h8,h9,i0,i1,i2,i3,i4,i5,i6,i7,i8,i9,j0,j1,j2,j3){var s=0,r=A.as(t.o),q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5,e6,e7,e8,e9,f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,g0,g1,g2,g3,g4,g5,g6,g7,g8
var $async$bX=A.at(function(j4,j5){if(j4===1)return A.ap(j5,r)
for(;;)switch(s){case 0:g8={}
g8.a=h6
p=A.mz(i8,i6)
o=new A.bA()
$.cb()
o.aC()
n=g8.b=A.pE(A.r8(g9),j2.gaI(),p.a,j3)
p=n.dy
if(p||!n.fr||n.fx||n.fy){m=A.be(n.z,!0,t.N)
if(p){if(!B.b.h(m,u.l))B.b.aJ(m,0,u.l)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u062d\u0631\u0631\u0629 \u0628\u062e\u0637 \u0627\u0644\u064a\u062f. \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u062a\u0631\u0637 \u062d\u0635\u0631\u0627\u064b \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0645\u0637\u0628\u0648\u0639 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0645\u0627\u0643\u064a\u0646\u0629 \u0627\u0644\u0633\u0648\u0628\u0631\u0645\u0627\u0631\u0643\u062a."}else if(n.fx){if(!B.b.h(m,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645"))B.b.aJ(m,0,"\u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0644\u0644\u0623\u0631\u0642\u0627\u0645")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0644\u0648\u062c\u0648\u062f \u0627\u0634\u062a\u0628\u0627\u0647 \u0641\u064a \u062a\u0644\u0627\u0639\u0628 \u0623\u0648 \u0634\u0637\u0628 \u0648\u062a\u0639\u062f\u064a\u0644 \u064a\u062f\u0648\u064a \u0641\u064a \u0627\u0644\u0623\u0631\u0642\u0627\u0645 \u0648\u0627\u0644\u0623\u0633\u0639\u0627\u0631."}else if(n.fy){if(!B.b.h(m,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629"))B.b.aJ(m,0,"\u0635\u0648\u0631\u0629 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629")
l="\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0635\u0648\u0631\u0629 \u0644\u0623\u0646\u0647\u0627 \u0645\u0644\u062a\u0642\u0637\u0629 \u0645\u0646 \u0634\u0627\u0634\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0629. \u064a\u0631\u062c\u0649 \u062a\u0635\u0648\u064a\u0631 \u0623\u0635\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0627\u0644\u0648\u0631\u0642\u064a\u0629 \u0627\u0644\u0645\u0637\u0628\u0648\u0639\u0629 \u0645\u0628\u0627\u0634\u0631\u0629."}else if(!n.fr){if(!B.b.h(m,u.b))B.b.aJ(m,0,u.b)
l="\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0628\u0648\u0639 \u0645\u0639\u062a\u0645\u062f."}else l=""
n=n.cz(0,!1,l.length!==0?l:n.y,m)
g8.b=n
p=n}else p=n
k=!h1
if(k){j=B.a.k(p.b)
i=B.a.h(j,"+")||B.a.h(j," + ")||B.a.h(j," \u0648 ")||B.a.h(j," AND ")||B.a.h(j," and ")
h=p.y
g=B.a.h(h,"\u0628\u0648\u0646\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646\u0627\u062a \u0645\u062f\u0645\u062c\u0629")||B.a.h(h,"\u0641\u0627\u062a\u0648\u0631\u062a\u064a\u0646")||B.a.h(h,"\u0628\u0648\u0646 \u062a\u0643\u0645\u064a\u0644\u064a")||B.a.h(h,"\u062a\u0643\u0645\u0644\u0629 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629")
h=p.z
f=B.b.u(h,new A.jG())
if(!i)e=g&&p.a||f
else e=!0
if(e){m=A.be(h,!0,t.N)
if(!B.b.h(m,u.d))B.b.aJ(m,0,u.d)
n=p.cz(0,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u062a\u0645 \u0631\u0641\u0636 \u0627\u0644\u0639\u0645\u0644\u064a\u0629: \u063a\u064a\u0631 \u0645\u0633\u0645\u0648\u062d \u0628\u062f\u0645\u062c \u0623\u0648 \u062a\u062c\u0645\u064a\u0639 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0628\u0648\u0646 \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644 \u0644\u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0642\u064a\u0645\u0629 \u0627\u0644\u0639\u0631\u0636. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629.",m)
g8.b=n
p=n}}d=p.a
if(k&&i0>1&&J.aa(p.f)){n=p.aG(A.ra(p.f))
g8.b=n
p=n}g8.c=null
s=h7!=null&&h8.length===0&&h6.a===0&&J.aa(p.f)?3:5
break
case 3:s=6
return A.X(h7.$1(p.f),$async$bX)
case 6:c=j5
if(c!=null){h8=c.a
h6=c.b
g8.a=h6
g8.c=c.c
k=h6}else k=h6
s=4
break
case 5:k=h6
case 4:b=A.oP(j3)
h=A.u(k)
e=h.i("ah<2>")
a=t.N
e=A.mm(new A.ah(k,e),e.i("a(e.E)").a(new A.jH()),e.i("e.E"),a)
a0=A.u(e)
a1=a0.i("w<e.E>")
a2=A.bS(new A.w(e,a0.i("i(e.E)").a(new A.jI()),a1),a1.i("e.E"))
if(b&&J.aa(p.f)){e=J.a6(p.f,new A.jT(a2),t.O)
a3=A.p(e,e.$ti.i("t.E"))
n=p.aG(a3)
g8.b=n
p=n}a4=B.a.h(j3,"\u0627\u062f\u0643\u0648")||B.a.h(j3,"\u0625\u062f\u0643\u0648")||B.a.h(j3.toLowerCase(),"adco")
if(a4&&J.aa(p.f)){e=J.a6(p.f,new A.k_(),t.O)
a3=A.p(e,e.$ti.i("t.E"))
p=g8.b=p.aG(a3)}a5=B.a.h(j3,"\u0634\u0648\u0645\u0627\u0646")||B.a.h(j3.toLowerCase(),"shoman")||B.a.h(j3.toLowerCase(),"shouman")
a6=B.a.h(j3,"\u0627\u0644\u062f\u0631\u0629")||B.a.h(j3,"\u0627\u0644\u062f\u0631\u0647")||B.a.h(j3,"\u062f\u0631\u0629")||B.a.h(j3,"\u062f\u0631\u0647")||B.a.h(j3.toLowerCase(),"dorra")||B.a.h(j3.toLowerCase(),"durra")
e=!a5
if((!e||a6)&&J.aa(p.f)){a0=J.a6(p.f,new A.k0(),t.O)
a3=A.p(a0,a0.$ti.i("t.E"))
n=g8.b=p.aG(a3)
if(!J.bK(n.f,new A.k1()))g8.b=n.e1(0,"","",B.h,"",0)}if(h8.length!==0)a7=h8
else{p=A.d([],t.d)
for(k=new A.ac(k,h.i("ac<1,2>")).gv(0);k.l();){a8=k.d
p.push(new A.aD(a8.a,a8.b))}a7=p}a9=A.rJ(new A.k2(g8,a7))
s=i6.length!==0&&J.aa(g8.b.f)?7:8
break
case 7:s=9
return A.X(A.ed(a7,g8.b.f,i6,null,g8.c),$async$bX)
case 9:b0=j5
p=g8.b
if(b0!==p.f)g8.b=p.aG(b0)
case 8:s=A.eb(i6)&&J.aa(g8.b.f)?10:11
break
case 10:s=12
return A.X(A.bU(i6,g8.b.f),$async$bX)
case 12:i6=j5
case 11:p=j0==="consuming"
if(p){b1=J.bK(i6,A.oT())
k=g8.b
if(!b1){h=A.d([],t.c)
for(a0=J.C(g8.b.f);a0.l();){a1=a0.gp()
if(a1.d)h.push(a1.ai(!1))
else h.push(a1)}a0=A.p(g8.b.z,a)
a0.push("\u062a\u0639\u0630\u0631 \u0627\u062d\u062a\u0633\u0627\u0628 \u0627\u0644\u0647\u062f\u0627\u064a\u0627: \u062d\u0645\u0644\u0629 \u0634\u0631\u0627\u0626\u062d \u0627\u0644\u0625\u0646\u0641\u0627\u0642 \u0644\u0627 \u062a\u062d\u062a\u0648\u064a \u0639\u0644\u0649 \u0642\u0627\u0639\u062f\u0629 \u0625\u0646\u0641\u0627\u0642\u060c \u0648\u0644\u0627 \u062a\u064f\u062d\u062a\u0633\u0628 \u0625\u0634\u0627\u0631\u0629 \u0627\u0644\u0634\u0631\u0643\u0629 \u0628\u062f\u064a\u0644\u0627\u064b \u0639\u0646 \u0630\u0644\u0643.")
g8.b=k.e0(0,h,!1,0,a0)}else{b2=A.qS(k.f,i6)
b3=A.r4(b2,i6,j0)
g8.b=g8.b.dQ(b2,b3.a)}}if(!p){p=g8.b
k=b||a4||!e||a6
g8.b=p.bA(A.r9(k,p.f,p.c))}b4=A.dF(j0)!=="consuming"&&A.mw(i6)
b5=0
if(g8.b.a){p=J.a1(i6)
b6=p.gS(i6)?A.iZ(h2,!0,B.j,i2,i6,g8.b,j0):A.d([],t.q)
k=J.a8(b6)
b7=k.u(b6,new A.k3())
b8=k.gS(b6)
if(b7){b9=k.W(b6,0,new A.k4(),t.S)
b5=b9>0?b9:1
if(!(b4&&i2<=1)&&i2>0&&b5>i2)b5=i2}else if(b8){b9=k.W(b6,0,new A.k5(),t.S)
b5=b9>0?b9:1
if(i2>0&&b5>i2)b5=i2}else if(!p.gS(i6)){c0=1
if(i3>0&&g8.b.c>=i3){if(h2)p=i4==="spend"||i4==="both"
else p=!1
if(p){c1=B.c.cG(g8.b.c/i3)
c0=c1>0?c1:1
if(i2>0&&c0>i2)c0=i2}}if(h2)p=i4==="quantity"||i4==="both"
else p=!1
c2=1
if(p){p=J.cc(g8.b.f,new A.jJ())
c3=A.p(p,p.$ti.i("e.E"))
c4=B.b.W(c3,0,new A.jK(),t.S)
if(c4>1)c2=i2>0&&c4>i2?i2:c4}if(i4==="quantity")b5=c2
else b5=i4==="spend"?c0:Math.max(c2,c0)
if(b5<=0){b5=g8.b.ay
b5=b5>0?b5:1}if(i2>0&&b5>i2)b5=i2}}b5=A.oX(b5,h2,b4,i2)
n=g8.b.dM(b5)
g8.b=n
if(g8.a.a!==0&&J.aa(n.f)){p=J.a6(g8.b.f,new A.jL(g8,a7,a9),t.O)
c5=A.p(p,p.$ti.i("t.E"))
n=g8.b.aG(c5)
g8.b=n
c6=J.cc(n.f,new A.jM()).W(0,0,new A.jN(),t.i)
p=g8.b
if(c6>p.c)g8.b=p.bA(c6)}c7=A.o2(g8.b.b).length===0?g8.b.k1:""
c8=new A.jF(g8,h4,h5,c7)
if(i7.length!==0){p=t.dj
c9=A.rw(g8.b.b,i7,p)
if(c9==null)c9=A.rx(c7,i7,p)
if(c9!=null&&B.a.k(c9.G("branchName")).length!==0){p=g8.b
d0=p.w
k=c9.G("branchName")
h=B.a.k(d0).length!==0&&d0!==c9.G("branchName")
e=g8.b.y
if(h){h=c9.G("branchName")
h=A.n(e,d0,h)}else h=e
g8.b=p.dP(k,h)}}else c9=null
if(i7.length!==0){p=g8.b
d1=A.aX(p.b+" "+p.w+" "+p.y+" "+p.r,!0)
p=i7.length
k=t.f
h=t.z
e=c9!=null
d3=0
for(;;){if(!(d3<i7.length)){d2=c9
break}d4=i7[d3]
if(e){d2=c9
break}a0=d4.a
a1=a0.j(0,"receiptSignature")==null?null:new A.bD(A.T(k.a(a0.j(0,"receiptSignature")),a,h))
if(a1==null)a1=null
else{a1=a1.a.j(0,"storeId")
a1=B.a.k(A.j(a1==null?"":a1))}d5=A.aX(B.a.k(a1==null?"":a1),!0)
a0=a0.j(0,"branchCode")
d6=A.aX(B.a.k(B.a.k(A.j(a0==null?"":a0))),!0)
if(d5.length!==0&&d5!=="0"){d7=A.f("(?:Store|\u0627\u0644\u0645\u062a\u062c\u0631|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dG(d5)+"\\b|[\\/\\-_]"+A.dG(d5)+"[\\/\\-_]",!1,!1)
if(!d7.b.test(d1))d8=A.S(d1,"/"+d5+"/",0)
else d8=!0}else d8=!1
if(!d8&&d6.length!==0&&d6!=="0"&&d6!=="DEF"){d9=A.f("(?:Store|\u0643\u0648\u062f|\u0641\u0631\u0639|POS|Pos|pos)[\\s:]*"+A.dG(d6)+"\\b|[\\/\\-_]"+A.dG(d6)+"[\\/\\-_]",!1,!1)
if(!d9.b.test(d1))a0=A.S(d1,"/"+d6+"/",0)
else a0=!0
if(a0)d8=!0}if(d8){d2=d4
break}i7.length===p||(0,A.r)(i7);++d3}if(d2!=null){e0=A.ne(d2.G("branchName"),h3)
e1=i1||h3.length===0||e0!=null
e2=e0==null?d2.G("branchName"):e0
p=g8.b
e3=p.w
if(e1){e4=!p.x
if(e4&&B.a.h(p.y,"\u0641\u0631\u0639"))d=!0
k=d2.G("retailChainName").length!==0?d2.G("retailChainName"):g8.b.r
if(e4){h=g8.b
e=i3>0?i3:0
if(h.c>=e)h=J.bw(i6)||J.aa(g8.b.f)||g8.b.ch.length!==0
else h=!1}else h=g8.b.a
if(e4){e=g8.b.y
if(B.a.h(e,"\u0641\u0631\u0639"))e="\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0643\u0648\u062f \u0627\u0644\u0645\u062a\u062c\u0631 \u0627\u0644\u0645\u0639\u062a\u0645\u062f ("+e2+")."}else{e=g8.b.y
if(e3.length!==0)e=A.n(e,e3,e2)}g8.b=p.e_(e2,!0,h,e,k)}else g8.b=p.dU(e2,!1,d2.G("retailChainName").length!==0?d2.G("retailChainName"):g8.b.r)}}if(h3.length!==0){e5=B.a.k(g8.b.w)
e6=A.m6(e5)
e7=A.ne(e5,h3)
e8=c8.$0()
if(e8!=null){p=g8.b
k=p.z
h=A.x(k)
e=h.i("w<1>")
k=A.p(new A.w(k,h.i("i(1)").a(new A.jO()),e),e.i("e.E"))
g8.b=p.cw(e8,!0,k)}else if(e7!=null)g8.b=g8.b.dO(e7,!0)
else if(!i1&&e6.length!==0)g8.b=g8.b.dR(!1,!1)}p=g8.b.w
if(B.a.h(p,"(")||B.a.h(p,")")){e9=B.a.k(p)
for(;;){if(!(B.a.D(e9,"(")&&B.a.a7(e9,")")&&B.a.ab("(",e9).gq(0)>1))break
e9=B.a.k(B.a.K(e9,1,e9.length-1))}for(;;){if(!(B.a.D(e9,"(")&&B.a.ab("(",e9).gq(0)>B.a.ab(")",e9).gq(0)))break
e9=B.a.k(B.a.I(e9,1))}for(;;){if(!(B.a.a7(e9,")")&&B.a.ab(")",e9).gq(0)>B.a.ab("(",e9).gq(0)))break
e9=B.a.k(B.a.K(e9,0,e9.length-1))}g8.b=g8.b.dL(e9)}if(h4.length!==0){e8=c8.$0()
if(e8!=null&&g8.b.w!==e8){p=g8.b
k=p.z
h=A.x(k)
e=h.i("w<1>")
k=A.p(new A.w(k,h.i("i(1)").a(new A.jP()),e),e.i("e.E"))
g8.b=p.cw(e8,!0,k)}}p=B.a.a6(i9,A.f("[\\\u2022\\,\\\u060c\\/\\-\\|\\+]",!0,!1))
k=A.x(p)
h=k.i("D<1,a>")
h=new A.D(p,k.i("a(1)").a(new A.jQ()),h).P(0,h.i("i(t.E)").a(new A.jR()))
f0=A.p(h,h.$ti.i("e.E"))
p=B.a.k(g8.b.r)
f1=f0.length===0||B.b.u(f0,new A.jS(p.toLowerCase()))
p=g8.b
if(p.x&&f1){p=p.z
k=A.x(p)
h=k.i("w<1>")
f2=A.p(new A.w(p,k.i("i(1)").a(new A.jU()),h),h.i("e.E"))
p=f2.length===0
if(p&&g8.b.z.length!==0)d=!0
if(p)f3=i3>0&&g8.b.c<i3
else f3=!0
p=g8.b
k=!f3
if(k){h=p.y
h=B.a.h(h,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")||B.a.h(h,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629")}else h=!1
g8.b=p.dV(k,h?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0641\u0631\u0639 \u0628\u0646\u062c\u0627\u062d.":p.y,f2)}s=A.eb(i6)&&J.aa(g8.b.f)?13:14
break
case 13:s=15
return A.X(A.bU(i6,g8.b.f),$async$bX)
case 15:i6=j5
case 14:p=J.a1(i6)
if(p.gS(i6)&&J.aa(g8.b.f)){f4=A.iZ(h2,!1,B.j,null,i6,g8.b,j0)
k=J.a1(f4)
if(k.gS(f4)){f5=A.uP(f4)
h=g8.b
if(f5>h.c)g8.b=h.bA(f5)
h=p.Y(i6,new A.jV())
e=h.$ti
a0=t.i
f6=new A.b4(h,e.i("v(1)").a(new A.jW()),e.i("b4<1,v>")).W(0,i3,new A.jX(),a0)
e=g8.b
h=f6<=0||e.c>=f6
f2=A.rd(e.z,h)
if(f2.length===0)f3=f6>0&&g8.b.c<f6||!g8.b.x
else f3=!0
f7=k.gE(f4)
h=g8.b
e=!f3
a1=f7.a
f8=a1.b
a=k.ae(f4,new A.jY(),a).F(0," + ")
a0=k.W(f4,0,new A.jZ(),a0)
k=e?"\u062a\u0645 \u0627\u0644\u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0645\u0637\u0627\u0628\u0642\u0629 \u0627\u0644\u0639\u0631\u0636 \u0627\u0644\u062a\u0631\u0648\u064a\u062c\u064a \u0628\u0646\u062c\u0627\u062d ("+f8+").":g8.b.y
g8.b=h.e3(e,a0,a1.at,a,a1.a,f8,k,f2)}}if(o.b==null)o.b=$.cl.$0()
f9=o.gaI()
if(j2.b==null)j2.b=$.cl.$0()
g0=j2.gaI()
g1=g0/1000
if(B.a.k(i9).length!==0&&!i1&&h3.length!==0){k=g8.b
if(!k.x){g2=k.w
g2=B.a.k(g2).length!==0?g2:"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f"
q=k.e2(h0,f9,g0,g1,!1,!1,"\u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0635\u0627\u062f\u0631\u0629 \u0645\u0646 ("+g2+") \u0628\u064a\u0646\u0645\u0627 \u0627\u0644\u0639\u0631\u0636 \u0633\u0627\u0631\u064d \u062d\u0635\u0631\u064a\u0627\u064b \u0641\u064a \u0641\u0631\u0648\u0639: ["+B.b.F(h3,"\u060c ")+"].",i5)
s=1
break}}k=j1==null
if(!k||h9!=null){g3=B.a.k(g8.b.d)
if(g3.length!==0){g4=A.oQ(g3,h9,j1)
if(g4!=null){if(A.oW(g4,j1)){g5=k?null:A.dE(j1)
g6=g5==null?"":""+A.aO(g5)+"/"+A.aP(g5)+"/"+A.aj(g5)
q=g8.b.cA(h0,f9,g0,g1,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g3+") \u0623\u0642\u062f\u0645 \u0645\u0646 \u062a\u0627\u0631\u064a\u062e \u0628\u062f\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g6+"). \u0627\u0644\u0634\u0631\u0627\u0621 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644 \u0628\u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}if(A.oV(g4,h9)){g5=h9==null?null:A.dE(h9)
g7=g5==null?"":""+A.aO(g5)+"/"+A.aP(g5)+"/"+A.aj(g5)
q=g8.b.cA(h0,f9,g0,g1,!1,"\u062a\u0627\u0631\u064a\u062e \u0627\u0644\u0634\u0631\u0627\u0621 \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 ("+g3+") \u0645\u062a\u0623\u062e\u0631 \u0639\u0646 \u062a\u0627\u0631\u064a\u062e \u0646\u0647\u0627\u064a\u0629 \u0627\u0644\u062d\u0645\u0644\u0629 ("+g7+"). \u0639\u0630\u0631\u0627\u064b\u060c \u0627\u0646\u062a\u0647\u0649 \u0627\u0644\u0639\u0631\u0636.",i5)
s=1
break}k=B.a.ba(B.d.t(A.aO(g4)),2,"0")
h=B.a.ba(B.d.t(A.aP(g4)),2,"0")
g8.b=g8.b.dN(k+"/"+h+"/"+A.aj(g4))}}}if(d)g8.b=A.re(g8.b,p.gS(i6),i3)
q=g8.b.dY(h0,f9,g0,g1,i5)
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$bX,r)},
re(a,b,c){var s,r
if(a.a||!a.x||a.z.length!==0||c<=0||a.c>=c)return a
s=new A.k7()
r="\u0625\u062c\u0645\u0627\u0644\u064a \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 "+A.j(s.$1(a.c))+" \u062c.\u0645\u060c \u0623\u0642\u0644 \u0645\u0646 \u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649 \u0627\u0644\u0645\u0637\u0644\u0648\u0628 "+A.j(s.$1(c))+" \u062c.\u0645."
return a.dT(r,b?null:A.d([r],t.s))},
rb(a){var s,r
if(B.a.h(a,"\u0627\u0644\u062d\u062f \u0627\u0644\u0623\u062f\u0646\u0649")||B.a.h(a,"\u0623\u0642\u0644 \u0645\u0646"))return!0
s=A.f("[\u0623\u0625\u0622]",!0,!1)
s=A.n(a,s,"\u0627")
r=A.n(s,"\u0649","\u064a")
s=A.f("(^|[^\\u0621-\\u064A])[\u0648\u0641]?(\u0627\u0644\u062d\u062f|\u0644\u0644\u062d\u062f|\u0628\u0627\u0644\u062d\u062f|\u0644\u062d\u062f|\u0628\u062d\u062f|\u062d\u062f)\\s+(\u0627\u0644)?\u0627\u062f\u0646\u064a",!0,!1)
if(!s.b.test(r))return!1
return!B.b.u(B.ah,B.a.gct(r))},
rd(a,b){var s=A.x(a),r=s.i("w<1>")
s=A.p(new A.w(a,s.i("i(1)").a(new A.k6(b)),r),r.i("e.E"))
return s},
r9(a,b,c){var s,r,q,p=A.d([],t.c)
for(s=J.C(b);s.l();){r=s.gp()
if(r.d)p.push(r)}q=B.b.W(p,0,new A.jC(),t.i)
if(q>c||a)return q
return p.length!==0&&B.b.aj(p,new A.jD())&&c-q>0.005?q:c},
ra(a){var s,r,q,p,o,n,m,l,k,j,i=J.a1(a)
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
r8(b6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3=null,b4="readingRepair",b5=B.a.k(b6)
if(J.n3(b5,"```json"))b5=J.n4(b5,7)
else if(J.n3(b5,"```"))b5=J.n4(b5,3)
if(J.pv(b5,"```"))b5=J.m2(b5,0,J.V(b5)-3)
b5=J.pC(b5)
r=J.pz(b5,"{")
q=J.pA(b5,"}")
if(r!==-1&&q!==-1&&q>r)b5=J.m2(b5,r,q+1)
try{p=A.T(t.f.a(B.e.a3(b5,b3)),t.N,t.z)
p.aT(0,b4)
return p}catch(o){s=A.r7(b5)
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
a2=a2[1]}a2=A.mn(a2==null?"":a2)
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
b1=b1[1]}b1=A.mn(b1==null?"":b1)
if(b1==null)b1=0
if(a==null)b2=b3
else{b2=a.b
if(1>=b2.length)return A.b(b2,1)
b2=b2[1]}if(b2==null)b2=""
b2=A.a0(["isValid",a0==="true","receiptNumber",a1,"targetCompanyTotal",a2,"receiptDate",a3,"receiptTime",a4,"storeChainDetected",a5,"branchDetected",a6,"isBranchMatched",a7!=="false","message",p,"matchedRuleId",a8,"matchedRuleTitle",a9,"matchedRewardValue",b0,"matchedRewardAmount",b1,"matchedRewardType",b2,"extractedProducts",A.d([],t.Y),"unfulfilledConditions",A.d([],t.s)],t.N,t.z)
b2.m(0,b4,"repair_failed")
return b2}},
r7(a){var s,r,q,p,o,n,m,l,k,j,i,h=null
try{s=new A.bZ("")
r=0
q=0
p=!1
o=!1
n=0
l=a.length
for(;;){k=n
if(typeof k!=="number")return k.bg()
if(!(k<l))break
A:{m=B.a.j(a,n)
k=!1
if(!p)if(J.I(m,",")){k=$.p8()
j=A.ao(n)
if(j<0||j>l)A.b9(A.am(j,0,l,h,h))
k=k.dn(a,j)!=null}if(k)break A
k=s
j=A.j(m)
k.a+=j
if(o){o=!1
break A}if(J.I(m,"\\")){o=!0
break A}if(J.I(m,'"')){p=!p
break A}if(!p){if(J.I(m,"{")){k=r
if(typeof k!=="number")return k.aV()
r=k+1}if(J.I(m,"}")){k=r
if(typeof k!=="number")return k.bi()
r=k-1}if(J.I(m,"[")){k=q
if(typeof k!=="number")return k.aV()
q=k+1}if(J.I(m,"]")){k=q
if(typeof k!=="number")return k.bi()
q=k-1}}}k=n
if(typeof k!=="number")return k.aV()
n=k+1}if(p)s.a+='"'
for(;;){l=q
if(typeof l!=="number")return l.ag()
if(!(l>0))break
s.a+="]"
l=q
if(typeof l!=="number")return l.bi()
q=l-1}for(;;){l=r
if(typeof l!=="number")return l.ag()
if(!(l>0))break
s.a+="}"
l=r
if(typeof l!=="number")return l.bi()
r=l-1}l=s.a
l=A.T(t.f.a(B.e.a3(l.charCodeAt(0)==0?l:l,h)),t.N,t.z)
return l}catch(i){return h}},
cf:function cf(a,b,c){this.a=a
this.b=b
this.c=c},
jG:function jG(){},
jH:function jH(){},
jI:function jI(){},
jT:function jT(a){this.a=a},
jE:function jE(a){this.a=a},
k_:function k_(){},
k0:function k0(){},
k1:function k1(){},
k2:function k2(a,b){this.a=a
this.b=b},
k3:function k3(){},
k4:function k4(){},
k5:function k5(){},
jJ:function jJ(){},
jK:function jK(){},
jL:function jL(a,b,c){this.a=a
this.b=b
this.c=c},
jM:function jM(){},
jN:function jN(){},
jF:function jF(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
jO:function jO(){},
jP:function jP(){},
jQ:function jQ(){},
jR:function jR(){},
jS:function jS(a){this.a=a},
jU:function jU(){},
jV:function jV(){},
jW:function jW(){},
jX:function jX(){},
jY:function jY(){},
jZ:function jZ(){},
k7:function k7(){},
k6:function k6(a){this.a=a},
jC:function jC(){},
jD:function jD(){},
rf(a,b){var s,r,q=b.gbJ(),p=B.a.k(q),o=B.a.k(a.r)
if(p.length===0||o.length===0)return null
q=new A.kc()
s=q.$1(o)
r=t.dv
return new A.D(A.d(p.split("\u2022"),t.s),t.dG.a(new A.k9(q)),r).P(0,r.i("i(t.E)").a(new A.ka())).u(0,new A.kb(s))},
d4:function d4(a,b,c){this.a=a
this.b=b
this.c=c},
k8:function k8(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
kf:function kf(a,b){this.a=a
this.b=b},
ke:function ke(a){this.a=a},
kd:function kd(a){this.a=a},
kc:function kc(){},
k9:function k9(a){this.a=a},
ka:function ka(){},
kb:function kb(a){this.a=a},
ri(a,b,c){var s,r,q,p,o,n,m,l,k,j="requiredProducts",i=t.N,h=A.J(i),g=new A.kh(h),f=A.J(i),e=A.d([],t.n)
for(s=a.length,r=t.g,q=0;q<a.length;a.length===s||(0,A.r)(a),++q){p=a[q]
o=p.b
if(b){o=r.a(o.j(0,j))
g.$1(A.be(o==null?B.o:o,!0,i))}else{o=r.a(o.j(0,j))
h.C(0,A.be(o==null?B.o:o,!0,i))}for(o=J.C(p.c),n=p.a+"_";o.l();){m=o.gp()
if(b){l=m.a
l=f.n(0,n+(l.length!==0?l:m.b))}else l=!0
if(l)B.b.n(e,m)
l=m.dy
g.$1(l!=null?l.r:m.as)
g.$1(m.y)}}s=A.p(h,h.$ti.c)
if(b){i=A.J(i)
for(r=a.length,q=0;q<a.length;a.length===r||(0,A.r)(a),++q)for(o=a[q].gbw(),n=o.length,k=0;k<o.length;o.length===n||(0,A.r)(o),++k){m=B.a.k(o[k])
if(m.length!==0)i.n(0,m)}i=A.p(i,i.$ti.c)}else i=B.b.gaB(a).gbw()
r=B.b.u(a,new A.ki())
return new A.kg(c,b,e,s,i,r,b?0:new A.b4(new A.w(e,t.dK.a(new A.kj()),t.gY),t.by.a(new A.kk()),t.gq).W(0,B.b.gaB(a).gaL(),new A.kl(),t.i))},
rj(a){var s,r,q,p,o,n=t.N,m=A.K(n,n)
for(n=a.length,s=0;s<a.length;a.length===n||(0,A.r)(a),++s){r=a[s]
for(q=0;p=r.gdI(),q<p.length;++q){o=B.a.k(p[q])
if(o.length!==0)m.az(o,new A.km(q,r))}}n=m.$ti
p=n.i("aM<1>")
p=A.p(new A.aM(m,p),p.i("e.E"))
n=n.i("ah<2>")
n=A.p(new A.ah(m,n),n.i("e.E"))
return new A.dk(p,n)},
kg:function kg(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
kh:function kh(a){this.a=a},
ki:function ki(){},
kj:function kj(){},
kk:function kk(){},
kl:function kl(){},
kn:function kn(){},
km:function km(a,b){this.a=a
this.b=b},
rk(a,b){var s,r,q,p=A.d([],t.n),o=t.g.a(b.j(0,"promotionalRules"))
o=J.C(o==null?B.o:o)
s=t.f
r=t.N
q=t.z
while(o.l())p.push(A.mq(A.T(s.a(o.gp()),r,q),a))
return new A.b6(a,b,p)},
rl(a){var s
t.g.a(a)
s=a==null?B.o:a
return A.be(s,!0,t.N)},
nX(a){var s,r,q,p,o=A.J(t.N)
for(s=A.rl(a),r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=B.a.k(s[q])
if(p.length!==0)o.n(0,p)}o=A.p(o,o.$ti.c)
return o},
b6:function b6(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.e=_.d=$},
nY(a,b){return J.bK(b,new A.ks(a))},
ro(a,b){var s=b.c
if(J.bw(s))return a.c>=b.gaL()
return J.aa(A.iZ(J.I(b.b.j(0,"allowMultipleChances"),!0),!0,B.j,b.gbE(),s,a,b.gbQ()))},
rm(a){var s,r
t.D.a(a)
s=a.c
r=J.a1(s)
return r.gJ(s)?a.gaL()>0:r.u(s,new A.kp())},
eh(a){var s,r,q=A.d([],t.c)
for(s=J.C(a.f);s.l();){r=s.gp()
if(r.d)q.push(r)}return q},
rr(a,b,c,d,e,f){var s,r,q=null
if(a||c)return q
if(d.a>=25e6)return q
if(f.dy||f.fx||f.fy||!f.fr||!f.x||!e)return q
s=A.aX(f.b,!0)
r=A.f("[^0-9]+",!0,!1)
if(B.a.k(A.n(s,r," ")).length===0)return q
if(!J.bK(b,A.v0()))return q
if(A.nY(f,b))return q
if(A.eh(f).length===0)return"no_company_lines"
return"short_amount"},
rs(a,b,c,d){var s,r,q
if(!d.a)return"not_valid"
s=A.aX(b.b,!0)
r=A.f("[^0-9]+",!0,!1)
s=B.a.k(A.n(s,r," "))
r=A.aX(d.b,!0)
q=A.f("[^0-9]+",!0,!1)
if(s!==B.a.k(A.n(r,q," ")))return"other_number"
if(B.a.k(b.d)!==B.a.k(d.d))return"other_date"
if(!A.nY(d,a))return"still_short"
if(c)return"price_flags"
if(A.rn(b,d))return"lost_discounts"
if(!A.rq(b,d))return"other_lines"
return null},
cm(a,b,c,d,e,f){return A.rt(a,b,c,d,e,f)},
rt(a1,a2,a3,a4,a5,a6){var s=0,r=A.as(t.h0),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0
var $async$cm=A.at(function(a7,a8){if(a7===1){o.push(a8)
s=p}for(;;)switch(s){case 0:d=new A.bA()
$.cb()
d.aC()
n=null
m=null
p=4
s=7
return A.X(a5.$0(),$async$cm)
case 7:j=a8
n=j
l=j
s=8
return A.X(a4.$1(l.f),$async$cm)
case 8:b=A
a=a1.$0()
a0=a2
s=9
return A.X(a3.$1(l.f),$async$cm)
case 9:m=b.rs(a,a0,a8,l)
p=2
s=6
break
case 4:p=3
c=o.pop()
k=A.aW(c)
m="error"
s=6
break
case 3:s=2
break
case 6:h=n!=null&&m==null
s=!h?10:11
break
case 10:s=12
return A.X(a4.$1(a2.f),$async$cm)
case 12:case 11:if(d.b==null)d.b=$.cl.$0()
g=h?n.cv(a2.Q+n.Q):a2
f=A.K(t.N,t.K)
f.m(0,"reason",a6)
f.m(0,"used",h)
e=m
if(e!=null)f.m(0,"not_used",e)
f.m(0,"ms",d.gaI())
f.m(0,"first_total",a2.c)
f.m(0,"first_lines",J.V(a2.f))
e=n
e=e==null?null:e.c
if(e!=null)f.m(0,"second_total",e)
e=n
e=e==null?null:J.V(e.f)
if(e!=null)f.m(0,"second_lines",e)
q=new A.b_(g,f)
s=1
break
case 1:return A.aq(q,r)
case 2:return A.ap(o.at(-1),r)}})
return A.ar($async$cm,r)},
rn(a,b){var s=new A.kq()
return B.b.u(A.eh(a),s)&&!B.b.u(A.eh(b),s)},
rq(a,b){var s,r,q,p,o,n,m=A.eh(a),l=A.eh(b)
for(s=m.length,r=l.$flags|0,q=0,p=0;o=m.length,p<o;m.length===s||(0,A.r)(m),++p){n=B.b.ea(l,new A.kr(m[p]))
if(n<0)continue
r&1&&A.bJ(l,"removeAt",1)
o=l.length
if(n>=o)A.b9(A.js(n,null))
l.splice(n,1)[0];++q}return q*3>=o*2},
rp(a,b){var s,r=B.a.k(a.e)
if(r.length!==0&&r===B.a.k(b.e))return!0
s=A.nD(a.a)
if(s.length!==0&&s===A.nD(b.a))return!0
return a.gaq()>0&&Math.abs(a.gaq()-b.gaq())<0.01},
ks:function ks(a){this.a=a},
kp:function kp(){},
kq:function kq(){},
kr:function kr(a){this.a=a},
pJ(a){var s,r,q,p,o,n,m="brand_words",l="misaligned"
if(a.dy!=null)return"set_backed"
if(a.fx!=null)return"product_scope"
if(a.fr!==!1)return m
if(a.e==="combo_spend"&&B.b.u(a.y,new A.eZ()))return m
if(!a.gac())return"no_listed_items"
s=a.as
r=a.Q
q=s.length
p=r.length
if(q!==p)return l
for(o=0;o<q;++o){if(B.a.k(s[o]).length!==0){if(!(o<p))return A.b(r,o)
n=B.a.k(r[o]).length===0}else n=!0
if(n)return l}return null},
nd(a){var s,r,q,p=A.d(a.slice(0),A.x(a))
if(p.length===0)return B.x
if(B.b.u(p,new A.f_()))return B.S
s=A.d([],t.n)
for(r=p.length,q=0;q<p.length;p.length===r||(0,A.r)(p),++q)B.b.C(s,p[q])
return A.m7(s)},
m7(a){var s,r,q,p,o,n,m,l,k=J.pB(a),j=k.length
if(j===0)return B.x
s=t.W
r=A.K(t.N,s)
for(q=0;q<k.length;k.length===j||(0,A.r)(k),++q){p=k[q]
o=A.pJ(p)
if(o!=null){j=p.a
return new A.ce(null,o,j.length!==0?j:p.b)}for(n=p.Q,m=0;m<n.length;++m){l=B.a.k(n[m])
r.az(l,new A.f0(p,m,l))}}return new A.ce(A.nB(new A.ah(r,r.$ti.i("ah<2>")),s),"campaign_rules","")},
ce:function ce(a,b,c){this.a=a
this.b=b
this.c=c},
eZ:function eZ(){},
f_:function f_(){},
f0:function f0(a,b,c){this.a=a
this.b=b
this.c=c},
nn(a){var s,r,q,p,o,n,m,l,k=t.N,j=A.J(k),i=A.K(k,t.I)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=A.au(a[r])
if(q.length===0)continue
j.n(0,B.b.gE(q))
for(p=A.x(q),o=p.i("c_<1>"),n=new A.c_(q,1,null,o),n.d4(q,1,null,p.c),n=new A.a5(n,n.gq(0),o.i("a5<t.E>")),o=o.i("t.E");n.l();){p=n.d
if(p==null)p=o.a(p)
if(p.length>=3){m=$.a4()
m=m.b.test(p)}else m=!0
if(m)continue
m=i.j(0,p)
if(m==null){m=A.J(k)
i.m(0,p,m)
p=m}else p=m
p.n(0,B.b.gE(q))}}k=A.J(k)
for(s=new A.ac(i,i.$ti.i("ac<1,2>")).gv(0);s.l();){l=s.d
p=l.b
if(p.gq(p)>=2)k.n(0,l.a)}return new A.bO(j,k)},
mb(a){var s=A.bN(a),r=A.f("[\u0623\u0625\u0622]",!0,!1)
s=A.n(s,r,"\u0627")
s=A.n(s,"\u0629","\u0647")
s=A.n(s,"\u0649","\u064a")
r=A.f("[^\u0600-\u06ffa-zA-Z0-9]+",!0,!1)
s=A.n(s,r," ")
r=A.f("[\u064b-\u065f\u0670\u0640]",!0,!1)
s=A.n(s,r,"")
r=A.f("\\s+",!0,!1)
return B.a.k(A.n(s,r," ")).toLowerCase()},
bN(a){var s,r,q
for(s=new A.ef(a),r="";s.l();){q=s.d
if(q>=1632&&q<=1641)r+=A.ad(48+q-1632)
else r=q>=1776&&q<=1785?r+A.ad(48+q-1776):r+A.ad(q)}return r.charCodeAt(0)==0?r:r},
au(a){var s=t.U
s=A.p(new A.w(A.d(A.mb(a).split(" "),t.s),t.Q.a(new A.fd()),s),s.i("e.E"))
return s},
fs(a,b){var s,r,q,p,o,n,m,l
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
mc(a,b){var s,r,q,p,o,n,m,l
if(a===b)return!1
s=a.length
if(s<3||b.length<3)return!1
r=$.a4().b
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
n=A.mk([s,b[q]],t.N)
return n.a===2&&n.h(0,"\u0648")&&n.h(0,"\u064a")}if(Math.abs(s-r)!==1)return!1
s=s>r
m=s?a:b
l=s?b:a
for(s=m.length,p=0;p<s;++p){if(!B.b5.h(0,m[p]))continue
if(B.a.K(m,0,p)+B.a.I(m,p+1)===l)return!0}return!1},
ng(a){return new A.bE(A.pR(a),t.c3)},
pR(a){return function(){var s=a
var r=0,q=1,p=[],o,n
return function $async$ng(b,c,d){if(c===1){p.push(d)
r=q}for(;;)switch(r){case 0:o=s.length,n=0
case 2:if(!(n<o)){r=4
break}r=s[n]==="\u0648"?5:6
break
case 5:r=7
return b.b=B.a.K(s,0,n)+"\u064a"+B.a.I(s,n+1),1
case 7:case 6:r=s[n]==="\u064a"?8:9
break
case 8:r=10
return b.b=B.a.K(s,0,n)+"\u0648"+B.a.I(s,n+1),1
case 10:case 9:case 3:++n
r=2
break
case 4:return 0
case 1:return b.c=p.at(-1),3}}}},
nl(a){var s,r,q,p,o,n=a.length
if(!B.b3.h(0,n))return!1
s=A.f("^\\d+$",!0,!1)
if(!s.b.test(a))return!1
for(r=n-2,q=0,p=3;r>=0;--r,p=4-p)q+=(a.charCodeAt(r)-48)*p
o=B.d.am(10-B.d.am(q,10),10)
s=n-1
if(!(s>=0))return A.b(a,s)
return o===a.charCodeAt(s)-48},
pV(a,b){var s,r,q,p=a.length,o=b.length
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
pW(a,b){var s,r,q,p=A.f("^\\d{14}$",!0,!1)
if(p.b.test(a)){p=A.f("^\\d{13}$",!0,!1)
p=!p.b.test(b)}else p=!0
if(p)return!1
for(p=a.length,s=0;s<p;s=r){r=s+1
q=A.jt(s,r,p)
if(a.substring(0,s)+a.substring(q)===b)return!0}return!1},
pU(a,b){return $.oZ().ab(0,A.bN(b)).u(0,new A.fr(a))},
nm(a,b){var s,r,q,p=A.au(a),o=A.au(b)
if(p.length===0||o.length===0)return!1
s=B.b.gE(p)
r=B.b.gE(o)
q=!0
if(s!==r)if(!A.fs(s,r))if(!A.fx(s,r))if(!(p.length>1&&s+p[1]===r))q=o.length>1&&r+o[1]===s
return q},
pY(a,b){var s,r,q=$.a4(),p=A.bN(a)
q=q.b
if(q.test(p))return!1
p=A.bN(b)
if(!q.test(p))return!1
if(A.dK(a)+2>17)return!1
s=A.au(a)
for(r=0;r<s.length;++r)if(A.nm(B.b.F(B.b.aX(s,r)," "),b))return!1
return!A.pO(s,A.au(b))},
pO(a,b){var s,r,q,p,o,n,m,l
for(s=a.length,r=0,q=0;q<a.length;a.length===s||(0,A.r)(a),++q,r=l){p=a[q]
o=p.length>=3
for(;;){n=b.length
if(r<n){if(!(r>=0))return A.b(b,r)
n=b[r]
m=!0
if(n!==p)if(!(o&&B.a.D(n,p)))if(!A.fs(p,n)){if(!(r<b.length))return A.b(b,r)
if(!A.mc(p,b[r])){if(!(r<b.length))return A.b(b,r)
n=A.fx(p,b[r])}else n=m}else n=m
else n=m
else n=m
n=!n}else n=!1
if(!n)break;++r}l=r+1
if(r>=b.length)return!1}return!0},
ma(a,b,c,d){var s,r,q,p=A.au(a),o=A.au(b)
if(o.length===0)return!1
if(A.m9(A.mb(a).length,p,o,d,!1))return!0
if(!c)return!1
s=A.dK(a)
if(A.m9(s,p,o,d,!0))return!0
r=A.fw(p)
q=A.fw(o)
if(r.length===p.length&&q.length===o.length)return!1
return A.m9(s,r,q,d,!0)},
m9(a,b,c,d,e){var s,r
if(A.cD(b,c,1,!1))return!0
if(A.nf(b,c,a,e)||A.pP(b,c))return!0
s=A.f6(b)
r=A.f6(c)
if(A.cD(s,r,1,!0))return!0
return d!=null&&A.pN(a,s,r,d)},
dK(a){var s,r,q=A.bN(a),p=A.f("[\u064b-\u0670\u065f\u0640]",!0,!1)
q=A.n(q,p,"")
p=A.f("\\s+",!0,!1)
s=B.a.k(A.n(q,p," ")).length
r=A.mb(a).length
return s>r?s:r},
fw(a){var s,r,q,p,o,n,m,l=A.d([],t.s)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.r)(a),++r){q=a[r]
for(p=q.length,o=0,n=1;n<p;++n){m=q.charCodeAt(n)
if(m>=48&&m<=57){m=q.charCodeAt(n-1)
m=!(m>=48&&m<=57)}else m=!1
if(m){B.b.n(l,B.a.K(q,o,n))
o=n}}B.b.n(l,B.a.I(q,o))}return l},
f6(a){var s,r,q,p,o,n,m=A.d([],t.s)
for(s=0;s<a.length;++s){r=a[s]
q=$.p0().H(r)
if(q==null){B.b.n(m,r)
continue}p=q.b
if(2>=p.length)return A.b(p,2)
o=p[2]
n=o.length===0
if(!n&&!B.F.h(0,o)){B.b.n(m,r)
continue}if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
B.b.n(m,p)
p=!1
if(n){n=s+1
if(n<a.length){p=a[n]
p=p!=="\u062c"&&B.F.h(0,p)}}if(p)++s}return m},
pM(a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=a1.length,a0=a2.length
if(Math.abs(a-a0)>a3)return a3+1
s=a+1
r=J.nv(s,t.bW)
for(q=a0+1,p=t.S,o=0;o<s;++o)r[o]=A.aG(q,0,!1,p)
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
fx(a,b){var s,r,q,p
if(a===b)return!1
s=$.a4().b
if(!s.test(a))s=s.test(b)
else s=!0
if(s)return!1
a=A.ni(a)
b=A.ni(b)
r=a.length
q=b.length
r=r<q?r:q
if(a===b)return r>=5
if(r<5)return!1
p=r>=8?2:1
return A.pM(a,b,p)<=p},
ni(a){return a.length>4&&B.a.D(a,"\u0627\u0644")?B.a.I(a,2):a},
pN(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h
if(c.length===0||b.length<2)return!1
s=B.b.gE(c)
if(s.length>=3){r=$.a4()
r=r.b.test(s)||d.b.h(0,s)}else r=!0
if(r)return!1
r=d.b
q=d.a
p=a>=17
o=1
for(;;){if(!(o<=2&&o<b.length))break
A:{n=B.b.aX(b,o)
if(B.b.gE(n)!==s)break A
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
else if(h&&q.u(0,new A.f7(s,j)))m=!0
else l=i}}++k}if(!l)break A
if(n.length===1){if(p)return!0
break A}if(A.cD(n,c,m?0:1,!0))return!0}++o}return!1},
cD(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e
if(a.length<2||b.length===0)return!1
s=b.length
r=A.aG(s,!1,!1,t.y)
for(q=0,p=0;p<a.length;++p){o=a[p]
n=$.a4()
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
if(!r[k]){i=$.a4()
if(!(k<n))return A.b(b,k)
n=b[k]
if(!i.b.test(n)){if(!(k<b.length))return A.b(b,k)
n=B.a.D(b[k],o)}else n=j}else n=j
if(n)l=k;++k}}h=!1
if(l<0&&!m){n=p>0
k=0
for(;;){j=b.length
if(!(k<j&&l<0))break
if(!(k<s))return A.b(r,k)
i=!1
if(!r[k]){if(!(k<j))return A.b(b,k)
if(!A.fs(o,b[k])){if(n){if(!(k<b.length))return A.b(b,k)
j=A.mc(o,b[k])}else j=!1
if(!j)if(d){if(!(k<b.length))return A.b(b,k)
j=A.fx(o,b[k])}else j=i
else j=!0}else j=!0}else j=i
if(j){l=k
h=!0}++k}}if(l<0&&!m&&p>0&&o.length>=3)for(n=A.ng(o),j=n.$ti,n=new A.aS(n.a(),j.i("aS<1>")),j=j.c;n.l();){i=n.b
if(i==null)i=j.a(i)
k=0
for(;;){g=b.length
if(!(k<g&&l<0))break
if(!(k<s))return A.b(r,k)
f=!1
if(!r[k]){e=$.a4()
if(!(k<g))return A.b(b,k)
g=b[k]
if(!e.b.test(g)){if(!(k<b.length))return A.b(b,k)
g=B.a.D(b[k],i)}else g=f}else g=f
if(g){l=k
h=!0}++k}if(l>=0)break}if(l<0)return!1
if(h){++q
n=q>c}else n=!1
if(n)return!1
B.b.m(r,l,!0)}return!0},
nf(a,b,c,d){var s,r,q,p,o,n,m,l,k
if(a.length<3)return!1
s=B.b.F(a," ").length
if((d&&c>s?c:s)<17)return!1
r=B.b.gaK(a)
q=r.length
p=!0
if(q!==0)if(q<=2){q=$.a4()
q=q.b.test(r)}else q=p
else q=p
if(q)return!1
o=a.length-1
q=A.ek(a,0,A.bv(o,"count",t.S),A.x(a).c)
n=q.P(0,q.$ti.i("i(t.E)").a(new A.fa())).gq(0)
if(n<2)q=!(d&&n>=1&&o>=3)
else q=!1
if(q)return!1
m=A.aG(b.length,!1,!1,t.y)
for(l=0;l<a.length-1;++l){k=A.dJ(b,m,new A.fb(a,l))
if(k<0)return!1
B.b.m(m,k,!0)}return A.dJ(b,m,new A.fc(r))>=0},
pP(a,b){var s,r,q,p,o,n,m,l
for(s=t.N,r=0;q=r+1,p=a.length,q<p;r=q){if(!(r<p))return A.b(a,r)
o=a[r]
n=a[q]
if(o.length>2&&n.length>2)continue
p=$.a4().b
if(!p.test(o))p=p.test(n)
else p=!0
if(p)continue
m=o+n
if(m.length<4||!B.b.h(b,m))continue
p=A.p(B.b.aY(a,0,r),s)
p.push(m)
B.b.C(p,B.b.aX(a,r+2))
l=A.x(p)
if(new A.w(p,l.i("i(1)").a(new A.f8()),l.i("w<1>")).gq(0)<2)continue
if(A.cD(p,b,0,!1))return!0}return!1},
pT(a,b){var s,r,q,p,o,n,m,l,k=A.f6(A.au(a)),j=A.f6(A.au(b)),i=new A.fq()
for(s=0;r=s+1,q=j.length,r<q;s=r){if(!(s<q))return A.b(j,s)
q=j[s]
if(q.length>=4){p=$.a4()
q=!p.b.test(q)}else q=!1
if(q){if(!(r<j.length))return A.b(j,r)
q=j[r]
if(q.length>=4){p=$.a4()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=j.length
if(!(s<q))return A.b(j,s)
p=j[s]
if(!(r<q))return A.b(j,r)
o=B.b.bC(k,p+j[r])
if(o<0||!i.$2(k,o))continue
if(A.cD(k,A.m8(j,s),0,!1))return!0}for(n=0;m=n+1,q=k.length,m<q;n=m){if(!(n<q))return A.b(k,n)
q=k[n]
if(q.length>=4){p=$.a4()
q=!p.b.test(q)}else q=!1
if(q){if(!(m<k.length))return A.b(k,m)
q=k[m]
if(q.length>=4){p=$.a4()
q=!p.b.test(q)}else q=!1
q=!q}else q=!0
if(q)continue
q=k.length
if(!(n<q))return A.b(k,n)
p=k[n]
if(!(m<q))return A.b(k,m)
if(!B.b.h(j,p+k[m]))continue
l=A.m8(k,n)
if(!i.$2(l,n))continue
if(A.cD(l,j,0,!1))return!0}return!1},
m8(a,b){var s,r,q=A.p(B.b.aY(a,0,b),t.N),p=a.length
if(!(b<p))return A.b(a,b)
s=a[b]
r=b+1
if(!(r<p))return A.b(a,r)
q.push(s+a[r])
B.b.C(q,B.b.aX(a,b+2))
return q},
pS(a,b){var s,r,q,p,o,n,m,l,k,j,i=A.au(a),h=A.au(b)
if(i.length<3||A.dK(a)<17)return!1
s=B.b.gaK(i)
if(s.length===2){r=$.a4()
r=r.b.test(s)}else r=!0
if(r)return!1
q=B.b.aY(i,0,i.length-1)
r=A.x(q)
if(new A.w(q,r.i("i(1)").a(new A.fm()),r.i("w<1>")).gq(0)<2)return!1
r=h.length
p=A.aG(r,!1,!1,t.y)
for(o=-1,n=0;m=q.length,n<m;++n){l=A.dJ(h,p,new A.fn(q,n))
if(l>=0)B.b.m(p,l,!0)
else{if(n===0||o>=0)return!1
o=n}}if(o<0)return!1
k=new A.fp()
if(!(o<m))return A.b(q,o)
j=q[o]
if(!k.$1(j))return!1
for(l=0;l<h.length;++l){if(!(l<r))return A.b(p,l)
m=!0
if(!p[l])if(k.$1(h[l])){if(!(l<h.length))return A.b(h,l)
m=!A.mc(j,h[l])}if(m)continue
B.b.m(p,l,!0)
if(A.dJ(h,p,new A.fo(s))>=0)return!0
B.b.m(p,l,!1)}return!1},
pZ(a,b){var s,r,q,p,o,n,m=A.au(a),l=A.au(b)
if(m.length<4||B.b.gaK(m).length!==2)return!1
for(s=0;r=m.length,s+2<r;s=p){if(!(s<r))return A.b(m,s)
q=m[s]
p=s+1
if(!(p<r))return A.b(m,p)
o=m[p]
if(q.length>2&&o.length>2)continue
r=$.a4().b
if(!r.test(q))r=r.test(o)
else r=!0
if(r)continue
n=q+o
if(n.length<4||!B.b.h(l,n))continue
if(A.nf(A.m8(m,s),l,0,!1))return!0}return!1},
pQ(a,b,c){var s,r,q=new A.f9(c),p=A.f("^(\\d+)(.*)$",!0,!1)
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
return new A.b_(q,1)}if(r.length===0){r=b+1
q=r<a.length&&q.$1(a[r])}else q=!1
if(q){if(1>=p.length)return A.b(p,1)
q=p[1]
q.toString
return new A.b_(q,2)}return null},
nh(a,b){var s,r,q,p,o,n=A.d([],t.s)
for(s=0;s<a.length;++s){r=A.pQ(a,s,b)
if(r==null){if(!(s>=0&&s<a.length))return A.b(a,s)
B.b.n(n,a[s])
continue}if(s>0){q=$.p_()
p=s-1
if(!(p<a.length))return A.b(a,p)
p=a[p]
o=q.b.test(p)}else o=!1
q=r.a
if(o){if(0>=n.length)return A.b(n,-1)
q=n.pop()+"+"+q+"#"}else q+="#"
B.b.n(n,q)
s+=r.b-1}return n},
pX(a,b){var s,r,q,p,o,n=$.mY(),m=A.bN(a)
if(n.b.test(m))return!1
s=A.nh(A.au(a),!1)
if(!B.b.u(s,new A.ft()))return!1
n=A.x(s)
if(new A.w(s,n.i("i(1)").a(new A.fu()),n.i("w<1>")).gq(0)<2)return!1
r=A.nh(A.au(b),!0)
q=A.aG(r.length,!1,!1,t.y)
for(n=s.length,p=0;p<s.length;s.length===n||(0,A.r)(s),++p){o=A.dJ(r,q,new A.fv(s[p]))
if(o<0)return!1
B.b.m(q,o,!0)}return!0},
dJ(a,b,c){var s,r
for(s=b.length,r=0;r<a.length;++r){if(!(r<s))return A.b(b,r)
if(!b[r]&&c.$1(a[r]))return r}return-1},
fe(a,b,c,d,e){var s,r,q,p,o,n=new A.fl(b,d),m=n.$1(new A.ff(a,e))
if(J.V(m)!==0||!c)return m
s=n.$1(new A.fg(a,e))
if(J.V(s)!==0)return s
r=n.$1(new A.fh(a))
if(J.V(r)!==0)return r
q=n.$1(new A.fi(a))
p=J.a1(q)
if(p.gq(q)!==0)return p.gq(q)===1?q:B.h
o=n.$1(new A.fj(a))
p=J.a1(o)
if(p.gq(o)!==0)return p.gq(o)===1?o:B.h
return n.$1(new A.fk(a))},
nk(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=$.mY(),d=A.bN(a)
if(e.b.test(d))return B.h
s=A.v6(a)
r=A.no(A.fw(A.au(s)))
q=A.dK(s)
p=A.K(t.N,t.i)
for(e=b.length,d=c.b,o=1/0,n=0;n<b.length;b.length===e||(0,A.r)(b),++n){m=b[n]
l=B.a.k(m.a)
if(l.length===0)continue
k=A.ug(r,A.no(A.fw(A.au(l))),d,q)
if(k==null)continue
j=B.a.k(m.b)
i=j.length!==0?j:"name:"+l
h=p.j(0,i)
if(h==null||k<h)p.m(0,i,k)
if(k<o)o=k}e=A.d([],t.s)
for(d=new A.ac(p,p.$ti.i("ac<1,2>")).gv(0),g=o+1;d.l();){f=d.d
if(f.b<=g)e.push(f.a)}B.b.an(e)
return e},
nj(a,b){var s,r,q,p=null,o=a.length
if(o===0||o>30)return p
for(s=p,r=0;r<a.length;a.length===o||(0,A.r)(a),++r){q=b.$1(a[r])
if(q.gJ(q))return p
if(s==null)s=q
else if(s.gq(s)!==q.gq(q)||!s.dK(q))return p}return B.b.gE(a)},
aD:function aD(a,b){this.a=a
this.b=b},
bO:function bO(a,b){this.a=a
this.b=b},
fd:function fd(){},
fr:function fr(a){this.a=a},
f7:function f7(a,b){this.a=a
this.b=b},
fa:function fa(){},
fb:function fb(a,b){this.a=a
this.b=b},
fc:function fc(a){this.a=a},
f8:function f8(){},
fq:function fq(){},
fm:function fm(){},
fn:function fn(a,b){this.a=a
this.b=b},
fp:function fp(){},
fo:function fo(a){this.a=a},
f9:function f9(a){this.a=a},
ft:function ft(){},
fu:function fu(){},
fv:function fv(a){this.a=a},
fl:function fl(a,b){this.a=a
this.b=b},
ff:function ff(a,b){this.a=a
this.b=b},
fg:function fg(a,b){this.a=a
this.b=b},
fh:function fh(a){this.a=a},
fi:function fi(a){this.a=a},
fj:function fj(a){this.a=a},
fk:function fk(a){this.a=a},
no(a){var s,r,q,p,o,n,m,l,k,j,i=A.d([],t.s)
for(s=!1,r=0;r<a.length;++r){q=$.pm().H(a[r])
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
if(B.t.h(0,a[p])){p=r-2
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
if(B.G.h(0,j)||B.t.h(0,j)){l=j
r=o}else s=k}else s=k
if(B.t.h(0,l)){o=m?"+":""
if(1>=p.length)return A.b(p,1)
B.b.n(i,o+A.j(p[1])+"#")}else{if(1>=p.length)return A.b(p,1)
p=p[1]
p.toString
B.b.n(i,p)
if(l.length!==0&&!B.G.h(0,l))B.b.n(i,l)}}return new A.fy(i,s)},
dy(a){var s,r,q
for(s=new A.bP(a),r=t.e8,s=new A.a5(s,s.gq(0),r.i("a5<B.E>")),r=r.i("B.E");s.l();){q=s.d
if(q==null)q=r.a(q)
if(q>=48&&q<=57)return!0}return!1},
ta(a,b){var s,r
if(a===b)return 0
s=$.cC()
if(s.h(0,a)&&s.h(0,b))return 0.5
s=$.po()
r=s.j(0,a)
return r!=null&&r===s.j(0,b)?0.5:1},
dB(a6,a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4=a6.length,a5=a7.length
if(a4-a5<=4)s=!a8&&a5-a4>4
else s=!0
if(s)return 99
s=a5+1
r=t.i
q=A.aG(s,0,!1,r)
p=A.aG(s,0,!1,r)
o=A.aG(s,0,!1,r)
for(n=1;n<=a5;++n){s=n-1
r=p[s]
B.b.m(p,n,r+($.cC().h(0,a7.charCodeAt(s))?0.5:1))}for(m=1;m<=a4;++m,l=o,o=q,q=p,p=l){k=a6.charCodeAt(m-1)
s=p.length
if(0>=s)return A.b(p,0)
r=p[0]
j=$.cC()
B.b.m(o,0,r+(j.h(0,k)?0.5:1))
r=o.length
if(0>=r)return A.b(o,0)
i=o[0]
for(h=m>1,g=m-2,f=q.length,n=1;n<=a5;++n){e=n-1
d=a7.charCodeAt(e)
if(!(e<s))return A.b(p,e)
c=p[e]+A.ta(k,d)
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
op(a){var s=t.e8
return A.rA(new A.w(new A.bP(a),s.i("i(B.E)").a(new A.lf()),s.i("w<B.E>")))},
v6(a){var s=$.pp(),r=t.gQ.a(new A.lZ())
A.r5(0,0,a.length,"startIndex")
return A.v3(a,s,r,0)},
ot(a){var s,r,q,p,o
if(a.length<3)return null
for(s=0;s<3;++s){if(!(s<a.length))return A.b(a,s)
r=a[s]
if(r.length>3||A.dy(r))return null}r=a.length
if(0>=r)return A.b(a,0)
q=a[0]
if(1>=r)return A.b(a,1)
p=a[1]
if(2>=r)return A.b(a,2)
o=q+p+a[2]
return o.length>=6?o:null},
ug(a,b,c,d){var s,r,q,p={},o=a.a,n=b.a
if(o.length<2||n.length===0||A.dy(B.b.gE(o)))return null
s=c.h(0,B.b.gE(n))
r=s?2:1
q=A.aG(n.length,!1,!1,t.y)
p.a=null
new A.lu(p,o,r,q,n,a,d,s,c,new A.lt(q)).$5(0,0,0,0,!0)
return p.a},
fy:function fy(a,b){this.a=a
this.b=b},
lf:function lf(){},
lZ:function lZ(){},
lt:function lt(a){this.a=a},
lu:function lu(a,b,c,d,e,f,g,h,i,j){var _=this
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
lv:function lv(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
r6(a){var s,r,q,p=a.as,o=a.Q
if(p.length!==o.length||B.b.u(p,new A.jw()))return null
s=A.d([],t.cg)
for(r=0;r<p.length;++r){q=B.a.k(p[r])
if(!(r<o.length))return A.b(o,r)
s.push(new A.dj(B.a.k(o[r]),q))}return s},
mz(a0,a1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=t.N,c=A.bS(a0,d),b=A.J(d),a=A.J(d)
for(s=a1.length,r=t.s,q=0;q<a1.length;a1.length===s||(0,A.r)(a1),++q){p=a1[q]
o=A.d([],r)
n=p.dy
m=n!=null
n=m?n.r:p.as
l=n.length
k=0
for(;k<n.length;n.length===l||(0,A.r)(n),++k){j=B.a.k(n[k])
if(j.length!==0)o.push(j)}c.C(0,o)
n=A.d([],r)
for(l=p.y,j=l.length,k=0;k<l.length;l.length===j||(0,A.r)(l),++k){i=B.a.k(l[k])
if(i.length!==0)n.push(i)}c.C(0,n)
b.C(0,n)
h=m?null:A.r6(p)
if(h==null||B.b.u(h,new A.jv())){b.C(0,o)
continue}g=A.J(d)
for(o=h.length,k=0;k<h.length;h.length===o||(0,A.r)(h),++k){f=h[k]
n=$.p7()
m=f.b
if(n.b.test(m)&&g.n(0,f.a))b.n(0,m)
else a.n(0,m)}}a.eg(b)
d=A.d([],r)
for(s=A.u(c),r=A.bs(c,c.r,s.c),o=r.$ti.c;r.l();){n=r.d
if(n==null)n=o.a(n)
if(!a.h(0,B.a.k(n)))d.push(n)}e=A.p(c,s.c)
return new A.ju(e,d.length===0?e:d)},
ju:function ju(a,b){this.a=a
this.b=b},
jw:function jw(){},
jv:function jv(){},
m6(a){if($.m5.a>5000)$.m5.aF(0)
return $.m5.az(a,new A.eX(a))},
pH(a){var s,r,q,p,o,n,m=A.f("[\\u064B-\\u065F\\u0670\\u0640]",!0,!1)
m=A.n(a.toLowerCase(),m,"")
s=A.f("[\u0623\u0625\u0622]",!0,!1)
m=A.n(m,s,"\u0627")
m=A.n(m,"\u0629","\u0647")
m=A.n(m,"\u0649","\u064a")
m=A.n(m,"\u0624","\u0648")
r=A.n(m,"\u0626","\u064a")
m=A.f("\\s*\\([^)]*\\)|\\s*\\[[^\\]]*\\]",!0,!1)
r=A.n(r,m," ")
for(q=0;q<11;++q){p=B.aj[q]
r=A.n(r,p," ")}m=A.f("[^\\w\\s\\d\\u0600-\\u06FF]",!0,!1)
m=B.a.a6(A.n(r,m," "),A.f("\\s+",!0,!1))
s=A.x(m)
o=s.i("w<1>")
n=A.p(new A.w(m,s.i("i(1)").a(new A.eW()),o),o.i("e.E"))
return B.a.k(B.b.F(n," "))},
eX:function eX(a){this.a=a},
eW:function eW(){},
ne(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.m6(a)
if(g.length===0||b.length===0)return null
s=A.K(t.S,t.N)
for(r=0;r<b.length;++r){q=A.m6(b[r])
if(q.length!==0)s.m(0,r,q)}if(s.a===0)return null
p=s.$ti
o=p.i("ac<1,2>")
n=o.i("i(e.E)")
m=o.i("w<e.E>")
l=m.i("e.E")
k=A.p(new A.w(new A.ac(s,o),n.a(new A.f1(g)),m),l)
j=k.length
if(j===1){p=B.b.gE(k).a
if(!(p>=0&&p<b.length))return A.b(b,p)
return b[p]}if(j>1)return null
i=A.p(new A.w(new A.ac(s,o),n.a(new A.f2(g)),m),l)
if(i.length!==0){B.b.a5(i,new A.f3())
o=A.x(i)
n=o.i("w<1>")
h=A.p(new A.w(i,o.i("i(1)").a(new A.f4(B.b.gE(i).b.length)),n),n.i("e.E"))
if(h.length===1)if(!new A.ah(s,p.i("ah<2>")).u(0,new A.f5(B.b.gE(h).b,g))){p=B.b.gE(h).a
if(!(p>=0&&p<b.length))return A.b(b,p)
return b[p]}}return A.pL(g,s,b)},
pK(a,b){if(!B.a.D(b,a)||b.length<=a.length)return!1
return B.a.D(B.a.I(b,a.length)," ")},
pL(a,b,c){var s,r,q,p,o,n,m=A.J(t.S)
for(s=A.u(b).i("bm<1,2>"),r=0;r<14;++r){q=B.as[r]
if(!A.S(a,q,0))continue
for(p=new A.bm(b,b.r,b.e,s);p.l();){o=p.d
n=o.b
if(A.S(n,q,0))m.n(0,o.a)}}if(m.a!==1)return null
s=m.gE(0)
if(!(s>=0&&s<c.length))return A.b(c,s)
return c[s]},
f1:function f1(a){this.a=a},
f2:function f2(a){this.a=a},
f3:function f3(){},
f4:function f4(a){this.a=a},
f5:function f5(a,b){this.a=a
this.b=b},
oQ(c4,c5,c6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0=null,c1=864e8,c2=c6==null?c0:A.dE(c6),c3=c5==null?c0:A.dE(c5)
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
if(J.n0(q,"/")){p=J.n2(q,"/")
if(J.V(p)>=3){o=A.bH(J.a9(p,0))
n=A.bH(J.a9(p,1))
m=A.bH(J.a9(p,2))
b5=m
if(typeof b5!=="number")return b5.bg()
if(b5<100){b5=m
if(typeof b5!=="number")return b5.aV()
m=b5+2000}l=new A.lG(c2,c3)
b5=o
if(typeof b5!=="number")return b5.ag()
if(b5>1000){b5=l.$3(o,n,A.bH(J.a9(p,2)))
return b5}b5=o
if(typeof b5!=="number")return b5.ag()
if(b5>12){b5=n
if(typeof b5!=="number")return b5.aW()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,n,o)
return b5}b5=n
if(typeof b5!=="number")return b5.ag()
if(b5>12){b5=o
if(typeof b5!=="number")return b5.aW()
b5=b5<=12}else b5=!1
if(b5){b5=l.$3(m,o,n)
return b5}k=l.$3(m,n,o)
j=l.$3(m,o,n)
i=new A.ak(Date.now(),0,!1)
h=i.ah(c1)
g=k.Z(h)
f=j.Z(h)
if(g&&!f)return j
if(f&&!g)return k
if(c2!=null||c3!=null){e=c2!=null?A.ai(A.aj(c2),A.aP(c2),A.aO(c2)):A.ai(2000,1,1)
d=c3!=null?A.ai(A.aj(c3),A.aP(c3),A.aO(c3)):A.ai(2100,1,1)
c=!k.a8(e)&&!k.Z(d)
b=!j.a8(e)&&!j.Z(d)
if(b&&!c)return j
if(c&&!b)return k}a=Math.abs(B.d.a1(i.cB(k).a,c1))
a0=Math.abs(B.d.a1(i.cB(j).a,c1))
b5=a0
b6=a
if(typeof b5!=="number")return b5.bg()
if(typeof b6!=="number")return A.ut(b6)
if(b5<b6){b5=a0
if(typeof b5!=="number")return b5.aW()
b5=b5<=60}else b5=!1
if(b5)return j
return k}}else if(J.n0(q,"-")){a1=J.n2(q,"-")
if(J.V(a1)>=3){a2=A.bH(J.a9(a1,0))
a3=A.bH(J.a9(a1,1))
a4=A.bH(J.a9(a1,2))
a5=new A.lH(c2,c3)
b5=a2
if(typeof b5!=="number")return b5.ag()
if(b5>1000){b5=a5.$3(a2,a3,a4)
return b5}else{b5=a4
if(typeof b5!=="number")return b5.bg()
if(b5<100){b5=a4
if(typeof b5!=="number")return b5.aV()
m=b5+2000}else m=a4
a6=m
b5=a2
if(typeof b5!=="number")return b5.ag()
if(b5>12){b5=a3
if(typeof b5!=="number")return b5.aW()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a3,a2)
return b5}b5=a3
if(typeof b5!=="number")return b5.ag()
if(b5>12){b5=a2
if(typeof b5!=="number")return b5.aW()
b5=b5<=12}else b5=!1
if(b5){b5=a5.$3(a6,a2,a3)
return b5}a7=a5.$3(a6,a3,a2)
a8=a5.$3(a6,a2,a3)
a9=new A.ak(Date.now(),0,!1)
b0=a9.ah(c1)
if(a7.Z(b0)&&!a8.Z(b0))return a8
if(a8.Z(b0)&&!a7.Z(b0))return a7
if(c2!=null||c3!=null){b1=c2!=null?A.ai(A.aj(c2),A.aP(c2),A.aO(c2)):A.ai(2000,1,1)
b2=c3!=null?A.ai(A.aj(c3),A.aP(c3),A.aO(c3)):A.ai(2100,1,1)
b3=!a7.a8(b1)&&!a7.Z(b2)
b4=!a8.a8(b1)&&!a8.Z(b2)
if(b4&&!b3)return a8
if(b3&&!b4)return a7}return a7}}}}catch(b9){}return c0},
lG:function lG(a,b){this.a=a
this.b=b},
lH:function lH(a,b){this.a=a
this.b=b},
uK(a){var s,r,q,p,o,n=$.pq(),m=n.H(B.a.k(A.aX(A.j(a==null?"":a),!0)).toLowerCase())
if(m==null)return""
n=m.b
if(1>=n.length)return A.b(n,1)
s=n[1]
s.toString
r=A.bH(s)
if(2>=n.length)return A.b(n,2)
s=n[2]
s.toString
q=A.bH(s)
if(3>=n.length)return A.b(n,3)
p=n[3]
if(q>59||r>23)return""
if(p!=null&&r<=12){o=B.a.D(p,"p")||p==="\u0645"
if(r===0)return""
n=B.d.am(r,12)
r=n+(o?12:0)}n=new A.lI()
return A.j(n.$1(r))+":"+A.j(n.$1(q))},
lI:function lI(){},
mB(a){var s=B.a.a6(B.a.k(A.aX(a,!0)),A.f("[\\/\\-\\\\\\s]+",!0,!1)),r=A.x(s),q=r.i("w<1>")
s=A.p(new A.w(s,r.i("i(1)").a(new A.kz()),q),q.i("e.E"))
return s},
o0(a){return a.length!==0&&a!=="0"&&a.toUpperCase()!=="DEF"},
ry(a){var s,r=A.f("(\\d+)$",!0,!1).H(A.aX(B.a.k(a),!0))
if(r==null)s=""
else{s=r.b
if(1>=s.length)return A.b(s,1)
s=s[1]
s.toString}return s},
o1(a){var s,r=A.d([],t.s),q=new A.kx(r)
q.$1(a.G("branchCode"))
s=a.gbH()
s=s==null?null:s.G("storeId")
q.$1(s==null?"":s)
return r},
rv(a,b){var s,r,q,p,o,n=a.gbH()
n=n==null?null:n.G("receiptPattern")
s=B.a.k(n==null?"":n)
if(s.length===0)return null
n=A.mB(s)
r=A.x(n)
q=r.i("D<1,a>")
p=A.p(new A.D(n,r.i("a(1)").a(new A.kw()),q),q.i("t.E"))
o=B.b.b8(p,b.toUpperCase())
if(o<0)return null
return p.length-1-o},
rw(a,b,c){var s,r,q,p,o,n,m,l,k,j=A.mB(a),i=A.x(j),h=i.i("D<1,a>"),g=A.p(new A.D(j,i.i("a(1)").a(new A.ky()),h),h.i("t.E"))
if(g.length<2)return null
s=A.K(t.N,c)
for(j=b.length,r=0;r<b.length;b.length===j||(0,A.r)(b),++r){q=b[r]
for(i=A.o1(q),h=i.length,p=0;p<i.length;i.length===h||(0,A.r)(i),++p){o=i[p]
n=A.rv(q,o)
if(n==null){m=B.b.gaK(g)
l=A.f("^\\d{6,8}$",!0,!1)
if(!l.b.test(m))continue
n=1}m=g.length
k=m-1-n
if(k<0||k>=m)continue
if(!(k>=0&&k<m))return A.b(g,k)
if(g[k]===o){i=q.a.j(0,"id")
s.m(0,B.a.k(A.j(i==null?"":i)),q)
break}}}return s.a===1?new A.ah(s,s.$ti.i("ah<2>")).gE(0):null},
o2(a){var s,r,q,p=A.mB(a)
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
nZ(a,b){var s,r,q,p,o,n,m
if(a.length===0)return null
s=A.d([],t.h)
for(r="_"+a,q=0;q<b.length;++q){p=B.a.k(b[q])
o=A.S(p,"_",0)?B.a.I(p,B.a.b8(p,"_")+1):p
n=!0
if(p!==a)if(!B.a.a7(p,r)){m=A.f("(\\d+)$",!0,!1).H(A.aX(B.a.k(o),!0))
if(m==null)n=""
else{n=m.b
if(1>=n.length)return A.b(n,1)
n=n[1]
n.toString}n=n===a}if(n)B.b.n(s,q)}return s.length===1?B.b.gE(s):null},
o3(a){var s=A.f("^\\D*0*([1-9]\\d{2,5})$",!0,!1).H(B.a.k(A.aX(a,!0)))
if(s==null)s=null
else{s=s.b
if(1>=s.length)return A.b(s,1)
s=s[1]}return s==null?"":s},
rx(a,b,c){var s,r,q,p,o,n=A.o3(a)
if(n.length===0)return null
s=A.K(t.N,c)
for(r=b.length,q=0;q<b.length;b.length===r||(0,A.r)(b),++q){p=b[q]
if(B.b.h(A.o1(p),n)){o=p.a.j(0,"id")
s.m(0,B.a.k(A.j(o==null?"":o)),p)}}return s.a===1?new A.ah(s,s.$ti.i("ah<2>")).gE(0):null},
o_(a,b){var s
if(a==null||a>=b.length)return null
if(a>>>0!==a||a>=b.length)return A.b(b,a)
s=B.a.k(b[a])
return s.length===0?null:s},
kz:function kz(){},
kx:function kx(a){this.a=a},
kw:function kw(){},
ky:function ky(){},
qD(a,b){var s,r,q,p,o,n=null,m=a.j(0,"productSetVersion"),l=m==null?n:B.a.k(J.q(m))
if(l==null)l=""
if(l.length===0)return n
m=new A.h7()
s=A.E(a.j(0,"productSetCount"))
if(s!=null)B.c.B(s)
s=A.E(a.j(0,"productSetBarcodeCount"))
s=s==null?n:B.c.B(s)
if(s==null)s=0
r=A.E(a.j(0,"productSetNameCount"))
r=r==null?n:B.c.B(r)
if(r==null)r=0
q=a.j(0,"productSetHash")
q=q==null?n:J.q(q)
if(q==null)q=""
p=m.$1(a.j(0,"productSetCoveredBrandTokens"))
o=m.$1(a.j(0,"productSetBrandHints"))
J.I(a.j(0,"productSetMentionsRollOn"),!0)
return new A.h6(l,s,r,q,p,o,m.$1(a.j(0,"productSetBrandsInNames")),b)},
mp(a){var s
if(t.j.b(a)){s=J.a6(a,new A.h_(),t.N)
s=s.P(0,s.$ti.i("i(t.E)").a(new A.h0()))
s=A.p(s,s.$ti.i("e.E"))}else s=B.h
return s},
qz(a){var s
if(!t.f.b(a))return null
s=a.j(0,"type")
s=s==null?null:J.q(s)
if(s==null)s=""
return new A.fZ(s,A.mp(a.j(0,"excludeRuleIds")),A.mp(a.j(0,"brandWords")))},
pI(a){if(!t.f.b(a))return null
return new A.eY(A.mp(a.j(0,"brandWords")))},
qE(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){return new A.L(f,a2,a6,m,c,n,l,d,k,q,a4,a3,a5,a0,a1,r,a,g,h,i,e,s,p,j,o,b)},
mq(b3,b4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5="linkedGifts",a6=null,a7="rewardAmount",a8="rewardType",a9="rewardOptions",b0="matchBrandWords",b1=A.d([],t.ce),b2=t.j
if(b2.b(b3.j(0,a5))){s=J.a6(b2.a(b3.j(0,a5)),new A.hc(),t.G)
s=s.P(0,s.$ti.i("i(t.E)").a(new A.hd()))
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
B.b.n(b1,new A.Z(r,s,1,p,o==null?"product":o,a6))}s=t.g
p=s.a(b3.j(0,"requiredBrands"))
if(p==null)n=a6
else{p=J.a6(p,new A.he(),t.N)
p=p.P(0,p.$ti.i("i(t.E)").a(new A.hg()))
p=A.p(p,p.$ti.i("e.E"))
n=p}if(n==null)n=A.d([],t.s)
p=s.a(b3.j(0,"selectedProductIds"))
if(p==null)m=a6
else{p=J.a6(p,new A.hh(),t.N)
p=p.P(0,p.$ti.i("i(t.E)").a(new A.hi()))
p=A.p(p,p.$ti.i("e.E"))
m=p}if(m==null)m=A.d([],t.s)
p=s.a(b3.j(0,"selectedBarcodes"))
if(p==null)l=a6
else{p=J.a6(p,new A.hj(),t.N)
p=p.P(0,p.$ti.i("i(t.E)").a(new A.hk()))
p=A.p(p,p.$ti.i("e.E"))
l=p}if(l==null)l=A.d([],t.s)
s=s.a(b3.j(0,"selectedProductNames"))
if(s==null)k=a6
else{s=J.a6(s,new A.hl(),t.N)
s=s.P(0,s.$ti.i("i(t.E)").a(new A.hm()))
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
f=s==null?0:s}if(b2.b(b3.j(0,a9))){b2=J.pD(b2.a(b3.j(0,a9)),t.f)
s=b2.$ti
s=A.mm(b2,s.i("bg(e.E)").a(new A.hn()),s.i("e.E"),t.bG)
b2=A.u(s)
p=b2.i("w<e.E>")
e=A.p(new A.w(s,b2.i("i(e.E)").a(new A.hf()),p),p.i("e.E"))}else e=A.d([],t.dM)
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
o=o==null?a6:B.c.B(o)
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
a2=A.qD(b3,b4)
a3=A.lh(b3.j(0,b0))?A.cw(b3.j(0,b0)):a6
a4=A.qz(b3.j(0,"productScope"))
return A.qE(!a0,A.pI(b3.j(0,"brandFallback")),j,f,a1,b2,r,q,b1,a3,d,g,o,h,a4,a2,n,a,e,c,b,s,l,m,k,p)},
dF(a){if((a==null?null:B.a.k(J.q(a)).toLowerCase())==="consuming")return"consuming"
return"exclusive"},
Z:function Z(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
bg:function bg(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
h6:function h6(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.c=b
_.d=c
_.e=d
_.f=e
_.r=f
_.x=g
_.y=h},
h7:function h7(){},
h8:function h8(){},
h9:function h9(){},
fZ:function fZ(a,b,c){this.a=a
this.b=b
this.c=c},
h_:function h_(){},
h0:function h0(){},
eY:function eY(a){this.a=a},
L:function L(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,a0,a1,a2,a3,a4,a5,a6){var _=this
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
ho:function ho(){},
hp:function hp(){},
hq:function hq(){},
hr:function hr(){},
hc:function hc(){},
hd:function hd(){},
he:function he(){},
hg:function hg(){},
hh:function hh(){},
hi:function hi(){},
hj:function hj(){},
hk:function hk(){},
hl:function hl(){},
hm:function hm(){},
hn:function hn(){},
hf:function hf(){},
lp(a){return A.mK(new A.lq(a))},
oo(a){return A.mK(new A.lb(a))},
tN(a){$.nK=new A.lo(t.R.a(a))},
tL(a,b){var s=t.N
return A.nt(A.lN(A.h(a),new A.lm(t.R.a(b))).cP(new A.ln(),s),s)},
uC(){v.G.globalThis.tashilScan={judgeReceipt:A.oo(A.uX()),buildInstructions:A.lp(A.uV()),judgeReading:A.oo(A.uW()),ruleCatalog:A.lp(A.v_()),linesForCatalog:A.lp(A.uY()),originalLines:A.lp(A.uZ()),setMemberLoader:A.mK(A.uE()),scanReceipt:A.os(A.uD())}},
lq:function lq(a){this.a=a},
lb:function lb(a){this.a=a},
la:function la(){},
lo:function lo(a){this.a=a},
lm:function lm(a){this.a=a},
ln:function ln(){},
tA(a){return A.T(t.f.a(a),t.N,t.z)},
b1(a){t.g.a(a)
return a==null?B.an:a},
bi(a){var s,r=A.d([],t.s)
for(s=J.C(A.b1(a));s.l();)r.push(A.j(s.gp()))
return r},
ub(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=t.f,d=t.N,c=t.z,b=A.T(e.a(B.e.a3(a,null)),d,c)
c=A.T(e.a(b.j(0,"campaign")),d,c)
s=new A.es(c)
d=A.E(b.j(0,"imageCount"))
e=d==null?null:B.c.B(d)
if(e==null)e=1
d=s.aU("targetCompany")
r=s.gaL()
q=A.bi(c.j(0,"requiredProducts"))
p=A.bi(c.j(0,"registeredBarcodes"))
o=s.bN("registeredProductCount")
n=s.aU("retailChainName")
m=A.bi(c.j(0,"allowedBranches"))
l=J.I(c.j(0,"isAllBranches"),!1)
k=s.gcr()
j=s.aU("customPrompt")
i=J.I(c.j(0,"allowMultipleChances"),!0)
h=s.bd("multiplierBasis","both")
g=s.bN("maxChancesPerReceipt")
f=s.gbK()
return A.nV(J.I(c.j(0,"allowComplementaryReceipts"),!0),i,m,j,e,!l,g,r,h,f,p,k,o,q,n,d)},
lC(a){var s=0,r=A.as(t.N),q,p,o,n,m,l,k,j,i
var $async$lC=A.at(function(b,c){if(b===1)return A.ap(c,r)
for(;;)switch(s){case 0:n=t.f
m=t.N
l=t.z
k=A.T(n.a(B.e.a3(a,null)),m,l)
j=new A.es(A.T(n.a(k.j(0,"campaign")),m,l))
if(A.eb(j.gbK())){q=B.e.V(A.a0(["error","product_set_unavailable"],m,m),null)
s=1
break}n=A.d([],t.d)
for(m=J.a6(A.b1(k.j(0,"catalog")),A.lX(),t.b),l=m.$ti,m=new A.a5(m,m.gq(0),l.i("a5<t.E>")),l=l.i("t.E");m.l();){p=m.d
if(p==null)p=l.a(p)
o=p.j(0,"name")
o=A.j(o==null?"":o)
p=p.j(0,"barcode")
n.push(new A.aD(o,A.j(p==null?"":p)))}i=B.e
s=3
return A.X(A.nM(new A.lD(k,j,n),t.o),$async$lC)
case 3:q=i.V(c.ak(),null)
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$lC,r)},
mO(a){var s,r,q,p,o,n,m=A.d([],t.n)
for(s=J.C(A.b1(a.j(0,"rules"))),r=t.f,q=t.N,p=t.z;s.l();){o=A.T(r.a(s.gp()),q,p)
n=a.j(0,"eventId")
m.push(A.mq(o,A.j(n==null?"":n)))}return m},
le(a){var s,r,q,p,o=A.d([],t.d)
for(s=J.a6(A.b1(a),A.lX(),t.b),r=s.$ti,s=new A.a5(s,s.gq(0),r.i("a5<t.E>")),r=r.i("t.E");s.l();){q=s.d
if(q==null)q=r.a(q)
p=q.j(0,"name")
p=A.j(p==null?"":p)
q=q.j(0,"barcode")
o.push(new A.aD(p,A.j(q==null?"":q)))}return o},
oH(a){var s,r,q
if(a==null)s=null
else{t.f.a(a)
s=t.N
r=t.z
q=A.bi(A.T(a,s,r).j(0,"brands"))
r=A.bi(A.T(a,s,r).j(0,"common"))
r=new A.bO(A.cP(q,A.x(q).c),A.cP(r,A.x(r).c))
s=r}return s},
uA(a){var s,r,q,p,o=null,n=[]
for(s=t.f,r=t.N,q=t.z,p=J.C(A.b1(A.T(s.a(B.e.a3(a,o)),r,q).j(0,"lines")));p.l();)n.push(A.fA(A.T(s.a(p.gp()),r,q),o,o))
return B.e.V(A.a0(["lines",A.oK(n)],r,t.x),o)},
uS(a){var s,r,q,p="campaigns",o=t.N,n=t.z,m=A.T(t.f.a(B.e.a3(a,null)),o,n)
if(m.j(0,p)==null)s=A.m7(A.mO(m))
else{r=A.d([],t.ar)
for(q=J.C(A.b1(m.j(0,p)));q.l();)r.push(A.mO(A.a0(["rules",q.gp()],o,n)))
s=A.nd(r)}n=s.a
if(n==null)n=null
else{r=A.x(n)
q=r.i("D<1,A<a,a>>")
n=A.p(new A.D(n,r.i("A<a,a>(1)").a(new A.lM()),q),q.i("t.E"))}return B.e.V(A.a0(["items",n,"reason",s.b,"ruleId",s.c],o,t.X),null)},
uI(a){var s,r,q,p,o,n=null,m=t.f,l=t.N,k=t.z,j=A.T(m.a(B.e.a3(a,n)),l,k),i=A.K(l,l)
for(s=A.le(j.j(0,"catalog")),r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=s[q]
i.m(0,p.a,p.b)}s=A.d([],t.bM)
for(r=J.C(A.b1(j.j(0,"lines")));r.l();){o=A.uH(A.fA(A.T(m.a(r.gp()),l,k),n,n),i)
s.push(o==null?n:o.ak())}return B.e.V(A.a0(["lines",s],l,t.d7),n)},
eL(a2){var s=0,r=A.as(t.N),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
var $async$eL=A.at(function(a3,a4){if(a3===1){o.push(a4)
s=p}for(;;)switch(s){case 0:e=t.f
d=t.N
c=t.z
b=A.T(e.a(B.e.a3(a2,null)),d,c)
a=A.mO(b)
a0=A.d([],t.c)
for(l=J.C(A.b1(J.a9(b,"lines")));l.l();)a0.push(A.fA(A.T(e.a(l.gp()),d,c),null,null))
n=a0
m=A.le(J.a9(b,"catalog"))
p=4
s=J.V(m)!==0?7:8
break
case 7:e=n
c=a
a0=A.oH(J.a9(b,"vocabulary"))
l=A.E(J.a9(b,"setLookupLines"))
l=l==null?null:B.c.B(l)
if(l==null)l=80
s=9
return A.X(A.ed(m,e,c,l,a0),$async$eL)
case 9:n=a4
case 8:s=10
return A.X(A.bU(a,n),$async$eL)
case 10:a=a4
p=2
s=6
break
case 4:p=3
a1=o.pop()
if(A.aW(a1) instanceof A.cY){q=B.e.V(A.a0(["error","product_set_unavailable"],d,d),null)
s=1
break}else throw a1
s=6
break
case 3:s=2
break
case 6:e=n
c=a
j=A.iZ(J.I(J.a9(b,"allowMultipleChances"),!0),!1,e,null,c,null,A.dF(J.a9(b,"spendLadderMode")))
c=J.a8(j)
i=c.W(j,0,new A.lE(),t.S)
e=c.gS(j)
a0=J.I(J.a9(b,"allowMultipleChances"),!0)
l=A.E(J.a9(b,"maxChancesPerReceipt"))
l=l==null?null:B.c.B(l)
if(l==null)l=0
a0=A.oX(i,a0,A.mw(a)&&!J.I(J.a9(b,"spendLadderMode"),"consuming"),l)
l=A.mx(j)
h=A.d([],t.ez)
for(c=c.gv(j),g=t.K;c.l();){f=c.gp()
h.push(A.a0(["id",f.a.a,"times",f.b],d,g))}c=A.d([],t.Y)
for(f=J.C(n);f.l();)c.push(f.gp().ak())
q=B.e.V(A.a0(["eligible",e,"units",i,"chances",a0,"value",l,"rules",h,"lines",c],d,g),null)
s=1
break
case 1:return A.aq(q,r)
case 2:return A.ap(o.at(-1),r)}})
return A.ar($async$eL,r)},
lN(a,b){return A.uU(a,b)},
uU(b3,b4){var s=0,r=A.as(t.N),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2
var $async$lN=A.at(function(b5,b6){if(b5===1){o.push(b6)
s=p}for(;;)switch(s){case 0:a6={}
a7=t.f
a8=t.N
a9=t.z
b0=A.T(a7.a(B.e.a3(b3,null)),a8,a9)
b1=A.d([],t.gb)
for(f=J.a6(A.b1(b0.j(0,"campaigns")),A.lX(),t.b),e=f.$ti,f=new A.a5(f,f.gq(0),e.i("a5<t.E>")),e=e.i("t.E");f.l();){d=f.d
if(d==null)d=e.a(d)
b1.push(A.rk(A.j(d.j(0,"id")),d))}n=b1
m=J.pw(n,new A.lQ(b0))
c=J.I(b0.j(0,"isMulti"),!0)
b1=A.E(b0.j(0,"imageCount"))
b=b1==null?null:B.c.B(b1)
if(b==null)b=1
b1=A.d([],t.ft)
for(f=J.C(A.b1(b0.j(0,"branches")));f.l();)b1.push(new A.bD(A.T(a7.a(f.gp()),a8,a9)))
a=A.rj(n)
l=A.ri(n,c,m)
if(c){f=A.d([],t.ar)
for(e=n,d=e.length,a0=0;a0<e.length;e.length===d||(0,A.r)(e),++a0)f.push(e[a0].c)
a1=A.nd(f)}else a1=A.m7(m.c)
k=a1
a2=k.a!=null||b0.j(0,"summary")==null?null:A.T(a7.a(b0.j(0,"summary")),a8,a9)
a3=k.a
if(a3==null)a3=B.am
if(k.a!=null)a4=a3
else a4=A.le(a2==null?null:a2.j(0,"items"))
a6.a=k.a==null&&a2==null
j=new A.lO(b4)
i=new A.lV(j,b,l,a4,a2,b1,m,a3,k,new A.lP(a6,j),a)
a6.b=n
p=4
s=7
return A.X(new A.k8(i,new A.lR(k,j),new A.lS(a6,n),new A.lT(a6),m,new A.lU(a6)).af(),$async$lN)
case 7:h=b6
a7=l
a7=B.e.V(A.a0(["result",h.a.ak(),"price_check",h.b,"second_read",h.c,"reading_names",A.mz(a7.d,a7.c).gbO(),"catalog_failed",a6.a,"set_lines",A.nJ(h.a.f)],a8,t.K),null)
q=a7
s=1
break
p=2
s=6
break
case 4:p=3
b2=o.pop()
a7=A.aW(b2)
if(a7 instanceof A.cY){q=B.e.V(A.a0(["error","product_set_unavailable"],a8,a8),null)
s=1
break}else{g=a7
a7=B.e.V(A.a0(["error","scan_failed","message",A.j(g)],a8,a8),null)
q=a7
s=1
break}s=6
break
case 3:s=2
break
case 6:case 1:return A.aq(q,r)
case 2:return A.ap(o.at(-1),r)}})
return A.ar($async$lN,r)},
bD:function bD(a){this.a=a},
es:function es(a){this.a=a
this.c=this.b=$},
lD:function lD(a,b,c){this.a=a
this.b=b
this.c=c},
lM:function lM(){},
lE:function lE(){},
lQ:function lQ(a){this.a=a},
lO:function lO(a){this.a=a},
lP:function lP(a,b){this.a=a
this.b=b},
lV:function lV(a,b,c,d,e,f,g,h,i,j,k){var _=this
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
lW:function lW(a,b,c,d,e,f,g,h,i){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i},
lR:function lR(a,b){this.a=a
this.b=b},
lS:function lS(a,b){this.a=a
this.b=b},
lT:function lT(a){this.a=a},
lU:function lU(a){this.a=a},
uJ(a){if(typeof dartPrint=="function"){dartPrint(a)
return}if(typeof console=="object"&&typeof console.log!="undefined"){console.log(a)
return}if(typeof print=="function"){print(a)
return}throw"Unable to print message: "+String(a)},
oK(a){var s,r,q,p,o,n,m,l,k,j,i=null,h=t.gE,g=A.d([],h),f=A.d([],h)
for(h=J.C(a),s=t.N;h.l();){r=h.gp()
q=r.gaw()
p=q==null?i:B.a.k(q)
if(p==null)p=""
o=B.a.k(r.gb4())
n=r instanceof A.F?r:i
q=n==null
m=(q?i:n.gbP())!=null
if(m){l=A.f("[.,]",!0,!1)
k=A.S(o,l,0)}else k=!1
B.b.n(g,A.a0(["name",p,"barcode",k?"":o],s,s))
if(m&&!k)B.b.n(f,A.a0(["name",p,"barcode",""],s,s))
j=q?i:n.gcK()
if(j!=null)q=o.length===0||m
else q=!1
if(q)B.b.n(f,A.a0(["name",j.a,"barcode",""],s,s))}h=A.p(g,t.ck)
B.b.C(h,f)
return h},
mR(a,b){return A.ul(a,t.x.a(b))},
ul(a,b){var s=0,r=A.as(t.B),q
var $async$mR=A.at(function(c,d){if(c===1)return A.ap(d,r)
for(;;)switch(s){case 0:q=A.b9(B.r)
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$mR,r)},
aX(a,b){var s,r,q,p
for(s=a,r=0;r<10;++r){q=B.ac[r]
p=B.z[r]
s=A.n(s,q,p)
q=B.Z[r]
p=B.z[r]
s=A.n(s,q,p)}if(b){q=A.n(s,"\u066b",".")
s=A.n(q,"\u060c",".")}return s},
ua(a,b){var s=B.a.k(a),r=B.a.k(b)
if(s.length===0||r.length===0)return!1
if(s===r)return!0
return A.dD(s,r)},
dD(a,b){var s=B.a.k(a),r=B.a.k(b),q=s.length<=r.length?new A.b_(s,r):new A.b_(r,s),p=q.a,o=q.b,n=$.pr()
if(n.b.test(p)){n=$.pk()
n=n.b.test(o)&&B.a.D(o,p)}else n=!1
return n},
us(a,b){var s,r,q=B.a.k(a),p=B.a.k(b),o=A.f("^\\d+$",!0,!1).b
if(o.test(q))o=!o.test(p)
else o=!0
if(o)return!1
s=q.length===14?q:p
r=s===q?p:q
if(s.length!==14||r.length!==13)return!1
return B.a.K(s,1,13)===B.a.K(r,0,12)},
ox(a,b,c){var s=A.q4(a,b+1,0)
while(A.qv(s)!==c)s=s.ah(-864e8)
return s},
uc(a){var s,r,q=a.cR()
if(A.aj(q)<2023)return 2
s=A.ox(A.aj(q),4,5).ah(-72e8)
r=A.ox(A.aj(q),10,4).ah(756e8)
return!q.a8(s)&&q.a8(r)?3:2},
dE(a){var s=a.cR(),r=s.ah(A.fz(A.uc(s),0,0).a)
return A.ai(A.aj(r),A.aP(r),A.aO(r))},
li(a){return A.aj(a)*1e4+A.aP(a)*100+A.aO(a)},
oW(a,b){var s=b==null?null:A.dE(b)
return s!=null&&A.li(a)<A.li(s)},
oV(a,b){var s=b==null?null:A.dE(b)
return s!=null&&A.li(a)>A.li(s)},
uQ(a,b,c){var s
if(b==null&&c==null)return null
if(B.a.k(a).length===0)return null
s=A.oQ(a,c,b)
if(s==null)return null
return!A.oW(s,b)&&!A.oV(s,c)},
uH(a,b){var s,r=null,q=B.a.k(a.e),p=q.length===0,o=p?r:A.nQ(q,b),n=o==null?"":" "+o,m=n.length,l=m>1&&B.a.a7(a.a,n),k=a.a
if(l)k=B.a.K(k,0,k.length-m)
A:{s=a.x
if(""===s)return a.bz(k)
if("catalog_name_fill"===s)return r
if("catalog_digit_fix"===s){if(a.y.length===0)return r
break A}if("catalog_fill"===s||"catalog_guess"===s){if(a.z.length!==0||p)return r
break A}return r}return a.dX(a.y,"","",k)}},B={}
var w=[A,J,B]
var $={}
A.mg.prototype={}
J.dU.prototype={
al(a,b){return a===b},
gO(a){return A.cX(a)},
t(a){return"Instance of '"+A.ea(a)+"'"},
gT(a){return A.c8(A.mL(this))}}
J.dW.prototype={
t(a){return String(a)},
gO(a){return a?519018:218159},
gT(a){return A.c8(t.y)},
$iQ:1,
$ii:1}
J.cJ.prototype={
al(a,b){return null==b},
t(a){return"null"},
gO(a){return 0},
$iQ:1}
J.a3.prototype={$iY:1}
J.by.prototype={
gO(a){return 0},
t(a){return String(a)}}
J.e9.prototype={}
J.c0.prototype={}
J.av.prototype={
t(a){var s=a[$.p1()]
if(s==null)s=a[$.m_()]
if(s==null)return this.d3(a)
return"JavaScript function for "+J.q(s)},
$ibQ:1}
J.cK.prototype={
gO(a){return 0},
t(a){return String(a)}}
J.cL.prototype={
gO(a){return 0},
t(a){return String(a)}}
J.G.prototype={
n(a,b){A.x(a).c.a(b)
a.$flags&1&&A.bJ(a,29)
a.push(b)},
aJ(a,b,c){var s
A.x(a).c.a(c)
a.$flags&1&&A.bJ(a,"insert",2)
s=a.length
if(b>s)throw A.k(A.js(b,null))
a.splice(b,0,c)},
Y(a,b){var s=A.x(a)
return new A.w(a,s.i("i(1)").a(b),s.i("w<1>"))},
C(a,b){var s
A.x(a).i("e<1>").a(b)
a.$flags&1&&A.bJ(a,"addAll",2)
if(Array.isArray(b)){this.da(a,b)
return}for(s=J.C(b);s.l();)a.push(s.gp())},
da(a,b){var s,r
t.A.a(b)
s=b.length
if(s===0)return
if(a===b)throw A.k(A.ab(a))
for(r=0;r<s;++r)a.push(b[r])},
ae(a,b,c){var s=A.x(a)
return new A.D(a,s.A(c).i("1(2)").a(b),s.i("@<1>").A(c).i("D<1,2>"))},
F(a,b){var s,r=A.aG(a.length,"",!1,t.N)
for(s=0;s<a.length;++s)this.m(r,s,A.j(a[s]))
return r.join(b)},
cN(a,b){return A.ek(a,0,A.bv(b,"count",t.S),A.x(a).c)},
W(a,b,c,d){var s,r,q
d.a(b)
A.x(a).A(d).i("1(1,2)").a(c)
s=a.length
for(r=b,q=0;q<s;++q){r=c.$2(r,a[q])
if(a.length!==s)throw A.k(A.ab(a))}return r},
e7(a,b){var s,r,q
A.x(a).i("i(1)").a(b)
s=a.length
for(r=0;r<s;++r){q=a[r]
if(b.$1(q))return q
if(a.length!==s)throw A.k(A.ab(a))}throw A.k(A.cH())},
a_(a,b){if(!(b>=0&&b<a.length))return A.b(a,b)
return a[b]},
aY(a,b,c){var s=a.length
if(b>s)throw A.k(A.am(b,0,s,"start",null))
if(c==null)c=s
else if(c<b||c>s)throw A.k(A.am(c,b,s,"end",null))
if(b===c)return A.d([],A.x(a))
return A.d(a.slice(b,c),A.x(a))},
aX(a,b){return this.aY(a,b,null)},
gE(a){if(a.length>0)return a[0]
throw A.k(A.cH())},
gaK(a){var s=a.length
if(s>0)return a[s-1]
throw A.k(A.cH())},
gaB(a){var s=a.length
if(s===1){if(0>=s)return A.b(a,0)
return a[0]}if(s===0)throw A.k(A.cH())
throw A.k(A.qf())},
cF(a,b,c,d){var s
A.x(a).i("1?").a(d)
a.$flags&2&&A.bJ(a,"fillRange")
A.jt(b,c,a.length)
for(s=b;s<c;++s)a[s]=d},
u(a,b){var s,r
A.x(a).i("i(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(b.$1(a[r]))return!0
if(a.length!==s)throw A.k(A.ab(a))}return!1},
aj(a,b){var s,r
A.x(a).i("i(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(!b.$1(a[r]))return!1
if(a.length!==s)throw A.k(A.ab(a))}return!0},
a5(a,b){var s,r,q,p,o,n=A.x(a)
n.i("c(1,1)?").a(b)
a.$flags&2&&A.bJ(a,"sort")
s=a.length
if(s<2)return
if(b==null)b=J.tm()
if(s===2){r=a[0]
q=a[1]
n=b.$2(r,q)
if(typeof n!=="number")return n.ag()
if(n>0){a[0]=q
a[1]=r}return}p=0
if(n.c.b(null))for(o=0;o<a.length;++o)if(a[o]===void 0){a[o]=null;++p}a.sort(A.c7(b,2))
if(p>0)this.dC(a,p)},
an(a){return this.a5(a,null)},
dC(a,b){var s,r=a.length
for(;s=r-1,r>0;r=s)if(a[s]===null){a[s]=void 0;--b
if(b===0)break}},
bC(a,b){var s,r=a.length
if(0>=r)return-1
for(s=0;s<r;++s){if(!(s<a.length))return A.b(a,s)
if(J.I(a[s],b))return s}return-1},
b8(a,b){var s,r=a.length,q=r-1
if(q<0)return-1
q<r
for(s=q;s>=0;--s){if(!(s<a.length))return A.b(a,s)
if(J.I(a[s],b))return s}return-1},
h(a,b){var s
for(s=0;s<a.length;++s)if(J.I(a[s],b))return!0
return!1},
gJ(a){return a.length===0},
gS(a){return a.length!==0},
t(a){return A.me(a,"[","]")},
bM(a,b){var s=A.d(a.slice(0),A.x(a))
return s},
cQ(a){return this.bM(a,!0)},
gv(a){return new J.bM(a,a.length,A.x(a).i("bM<1>"))},
gO(a){return A.cX(a)},
gq(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.k(A.eK(a,b))
return a[b]},
m(a,b,c){A.x(a).c.a(c)
a.$flags&2&&A.bJ(a)
if(!(b>=0&&b<a.length))throw A.k(A.eK(a,b))
a[b]=c},
cS(a,b){return new A.c2(a,b.i("c2<0>"))},
ea(a,b){var s
A.x(a).i("i(1)").a(b)
if(0>=a.length)return-1
for(s=0;s<a.length;++s)if(b.$1(a[s]))return s
return-1},
$iy:1,
$ie:1,
$im:1}
J.dV.prototype={
el(a){var s,r,q
if(!Array.isArray(a))return null
s=a.$flags|0
if((s&4)!==0)r="const, "
else if((s&2)!==0)r="unmodifiable, "
else r=(s&1)!==0?"fixed, ":""
q="Instance of '"+A.ea(a)+"'"
if(r==="")return q
return q+" ("+r+"length: "+a.length+")"}}
J.fJ.prototype={}
J.bM.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=q.length
if(r.b!==p){q=A.r(q)
throw A.k(q)}s=r.c
if(s>=p){r.d=null
return!1}r.d=q[s]
r.c=s+1
return!0},
$iN:1}
J.ch.prototype={
R(a,b){var s
A.dx(b)
if(a<b)return-1
else if(a>b)return 1
else if(a===b){if(a===0){s=this.gb7(b)
if(this.gb7(a)===s)return 0
if(this.gb7(a))return-1
return 1}return 0}else if(isNaN(a)){if(isNaN(b))return 0
return 1}else return-1},
gb7(a){return a===0?1/a<0:a<0},
B(a){var s
if(a>=-2147483648&&a<=2147483647)return a|0
if(isFinite(a)){s=a<0?Math.ceil(a):Math.floor(a)
return s+0}throw A.k(A.aY(""+a+".toInt()"))},
cG(a){var s,r
if(a>=0){if(a<=2147483647)return a|0}else if(a>=-2147483648){s=a|0
return a===s?s:s-1}r=Math.floor(a)
if(isFinite(r))return r
throw A.k(A.aY(""+a+".floor()"))},
ei(a){if(a>0){if(a!==1/0)return Math.round(a)}else if(a>-1/0)return 0-Math.round(0-a)
throw A.k(A.aY(""+a+".round()"))},
aM(a){if(a<0)return-Math.round(-a)
else return Math.round(a)},
ar(a,b,c){if(B.d.R(b,c)>0)throw A.k(A.dC(b))
if(this.R(a,b)<0)return b
if(this.R(a,c)>0)return c
return a},
aP(a,b){var s
if(b>20)throw A.k(A.am(b,0,20,"fractionDigits",null))
s=a.toFixed(b)
if(a===0&&this.gb7(a))return"-"+s
return s},
t(a){if(a===0&&1/a<0)return"-0.0"
else return""+a},
gO(a){var s,r,q,p,o=a|0
if(a===o)return o&536870911
s=Math.abs(a)
r=Math.log(s)/0.6931471805599453|0
q=Math.pow(2,r)
p=s<1?s/q:q/s
return((p*9007199254740992|0)+(p*3542243181176521|0))*599197+r*1259&536870911},
am(a,b){var s=a%b
if(s===0)return 0
if(s>0)return s
return s+b},
aD(a,b){if((a|0)===a)if(b>=1||b<-1)return a/b|0
return this.ck(a,b)},
a1(a,b){return(a|0)===a?a/b|0:this.ck(a,b)},
ck(a,b){var s=a/b
if(s>=-2147483648&&s<=2147483647)return s|0
if(s>0){if(s!==1/0)return Math.floor(s)}else if(s>-1/0)return Math.ceil(s)
throw A.k(A.aY("Result of truncating division is "+A.j(s)+": "+A.j(a)+" ~/ "+A.j(b)))},
bu(a,b){var s
if(a>0)s=this.dG(a,b)
else{s=b>31?31:b
s=a>>s>>>0}return s},
dG(a,b){return b>31?0:a>>>b},
gT(a){return A.c8(t.bZ)},
$iaK:1,
$iv:1,
$iaJ:1}
J.cI.prototype={
gT(a){return A.c8(t.S)},
$iQ:1,
$ic:1}
J.dX.prototype={
gT(a){return A.c8(t.i)},
$iQ:1}
J.bl.prototype={
b3(a,b,c){var s=b.length
if(c>s)throw A.k(A.am(c,0,s,null,null))
return new A.eD(b,a,c)},
ab(a,b){return this.b3(a,b,0)},
a7(a,b){var s=b.length,r=a.length
if(s>r)return!1
return b===this.I(a,r-s)},
a6(a,b){var s
if(typeof b=="string")return A.d(a.split(b),t.s)
else{if(b instanceof A.bR){s=b.e
s=!(s==null?b.e=b.dh():s)}else s=!1
if(s)return A.d(a.split(b.b),t.s)
else return this.dk(a,b)}},
eh(a,b,c,d){var s=A.jt(b,c,a.length)
return a.substring(0,b)+d+a.substring(s)},
dk(a,b){var s,r,q,p,o,n,m=A.d([],t.s)
for(s=J.m1(b,a),s=s.gv(s),r=0,q=1;s.l();){p=s.gp()
o=p.gbh()
n=p.gaS()
q=n-o
if(q===0&&r===o)continue
B.b.n(m,this.K(a,r,o))
r=n}if(r<a.length||q>0)B.b.n(m,this.I(a,r))
return m},
D(a,b){var s=b.length
if(s>a.length)return!1
return b===a.substring(0,s)},
K(a,b,c){return a.substring(b,A.jt(b,c,a.length))},
I(a,b){return this.K(a,b,null)},
k(a){var s,r,q,p=a.trim(),o=p.length
if(o===0)return p
if(0>=o)return A.b(p,0)
if(p.charCodeAt(0)===133){s=J.qk(p,1)
if(s===o)return""}else s=0
r=o-1
if(!(r>=0))return A.b(p,r)
q=p.charCodeAt(r)===133?J.ql(p,r):o
if(s===0&&q===o)return p
return p.substring(s,q)},
d1(a,b){var s,r
if(0>=b)return""
if(b===1||a.length===0)return a
if(b!==b>>>0)throw A.k(B.R)
for(s=a,r="";;){if((b&1)===1)r=s+r
b=b>>>1
if(b===0)break
s+=s}return r},
ba(a,b,c){var s=b-a.length
if(s<=0)return a
return this.d1(c,s)+a},
bC(a,b){var s=a.indexOf(b,0)
return s},
b8(a,b){var s=a.length,r=b.length
if(s+r>s)s-=r
return a.lastIndexOf(b,s)},
cu(a,b,c){var s
t.eh.a(b)
s=a.length
if(c>s)throw A.k(A.am(c,0,s,null,null))
return A.S(a,b,c)},
h(a,b){return this.cu(a,b,0)},
R(a,b){var s
A.h(b)
if(a===b)s=0
else s=a<b?-1:1
return s},
t(a){return a},
gO(a){var s,r,q
for(s=a.length,r=0,q=0;q<s;++q){r=r+a.charCodeAt(q)&536870911
r=r+((r&524287)<<10)&536870911
r^=r>>6}r=r+((r&67108863)<<3)&536870911
r^=r>>11
return r+((r&16383)<<15)&536870911},
gT(a){return A.c8(t.N)},
gq(a){return a.length},
j(a,b){if(!(b>=0&&b<a.length))throw A.k(A.eK(a,b))
return a[b]},
$iQ:1,
$iaK:1,
$ick:1,
$ia:1}
A.cO.prototype={
t(a){return"LateInitializationError: "+this.a}}
A.bP.prototype={
gq(a){return this.a.length},
j(a,b){var s=this.a
if(!(b>=0&&b<s.length))return A.b(s,b)
return s.charCodeAt(b)}}
A.kt.prototype={}
A.y.prototype={}
A.t.prototype={
gv(a){var s=this
return new A.a5(s,s.gq(s),A.u(s).i("a5<t.E>"))},
gJ(a){return this.gq(this)===0},
F(a,b){var s,r,q,p=this,o=p.gq(p)
if(b.length!==0){if(o===0)return""
s=A.j(p.a_(0,0))
if(o!==p.gq(p))throw A.k(A.ab(p))
for(r=s,q=1;q<o;++q){r=r+b+A.j(p.a_(0,q))
if(o!==p.gq(p))throw A.k(A.ab(p))}return r.charCodeAt(0)==0?r:r}else{for(q=0,r="";q<o;++q){r+=A.j(p.a_(0,q))
if(o!==p.gq(p))throw A.k(A.ab(p))}return r.charCodeAt(0)==0?r:r}},
Y(a,b){return this.P(0,A.u(this).i("i(t.E)").a(b))},
ae(a,b,c){var s=A.u(this)
return new A.D(this,s.A(c).i("1(t.E)").a(b),s.i("@<t.E>").A(c).i("D<1,2>"))}}
A.c_.prototype={
d4(a,b,c,d){var s,r=this.b
A.d2(r,"start")
s=this.c
if(s!=null){A.d2(s,"end")
if(r>s)throw A.k(A.am(r,0,s,"start",null))}},
gdl(){var s=J.V(this.a),r=this.c
if(r==null||r>s)return s
return r},
gdH(){var s=J.V(this.a),r=this.b
if(r>s)return s
return r},
gq(a){var s,r=J.V(this.a),q=this.b
if(q>=r)return 0
s=this.c
if(s==null||s>=r)return r-q
return s-q},
a_(a,b){var s=this,r=s.gdH()+b
if(b<0||r>=s.gdl())throw A.k(A.fI(b,s.gq(0),s,null,"index"))
return J.n1(s.a,r)}}
A.a5.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s,r=this,q=r.a,p=J.a1(q),o=p.gq(q)
if(r.b!==o)throw A.k(A.ab(q))
s=r.c
if(s>=o){r.d=null
return!1}r.d=p.a_(q,s);++r.c
return!0},
$iN:1}
A.b4.prototype={
gv(a){return new A.cR(J.C(this.a),this.b,A.u(this).i("cR<1,2>"))},
gq(a){return J.V(this.a)}}
A.bk.prototype={$iy:1}
A.cR.prototype={
l(){var s=this,r=s.b
if(r.l()){s.a=s.c.$1(r.gp())
return!0}s.a=null
return!1},
gp(){var s=this.a
return s==null?this.$ti.y[1].a(s):s},
$iN:1}
A.D.prototype={
gq(a){return J.V(this.a)},
a_(a,b){return this.b.$1(J.n1(this.a,b))}}
A.w.prototype={
gv(a){return new A.c1(J.C(this.a),this.b,this.$ti.i("c1<1>"))}}
A.c1.prototype={
l(){var s,r
for(s=this.a,r=this.b;s.l();)if(r.$1(s.gp()))return!0
return!1},
gp(){return this.a.gp()},
$iN:1}
A.kA.prototype={
gv(a){var s=this.a
return new A.d7(s.gv(s),this.b,A.u(this).i("d7<1>"))}}
A.d7.prototype={
l(){if(--this.b>=0)return this.a.l()
this.b=-1
return!1},
gp(){if(this.b<0){this.$ti.c.a(null)
return null}return this.a.gp()},
$iN:1}
A.ku.prototype={
gv(a){var s=this.a
return new A.d5(s.gv(s),this.b,A.u(this).i("d5<1>"))}}
A.d5.prototype={
l(){var s,r
for(s=this.a,r=0;r<this.b;++r)s.l()
this.b=0
return s.l()},
gp(){return this.a.gp()},
$iN:1}
A.c2.prototype={
gv(a){return new A.da(J.C(this.a),this.$ti.i("da<1>"))}}
A.da.prototype={
l(){var s,r
for(s=this.a,r=this.$ti.c;s.l();)if(r.b(s.gp()))return!0
return!1},
gp(){return this.$ti.c.a(this.a.gp())},
$iN:1}
A.a2.prototype={
sq(a,b){throw A.k(A.aY("Cannot change the length of a fixed-length list"))},
n(a,b){A.aC(a).i("a2.E").a(b)
throw A.k(A.aY("Cannot add to a fixed-length list"))}}
A.bC.prototype={
m(a,b,c){A.u(this).i("bC.E").a(c)
throw A.k(A.aY("Cannot modify an unmodifiable list"))},
sq(a,b){throw A.k(A.aY("Cannot change the length of an unmodifiable list"))},
n(a,b){A.u(this).i("bC.E").a(b)
throw A.k(A.aY("Cannot add to an unmodifiable list"))}}
A.co.prototype={}
A.eA.prototype={
gq(a){return J.V(this.a)},
a_(a,b){var s=J.V(this.a)
if(0>b||b>=s)A.b9(A.fI(b,s,this,null,"index"))
return b}}
A.cQ.prototype={
j(a,b){return this.a2(b)?J.a9(this.a,A.ao(b)):null},
gq(a){return J.V(this.a)},
gad(){return new A.eA(this.a)},
gJ(a){return J.bw(this.a)},
a2(a){return A.eJ(a)&&a>=0&&a<J.V(this.a)},
a4(a,b){var s,r,q,p
this.$ti.i("~(c,1)").a(b)
s=this.a
r=J.a1(s)
q=r.gq(s)
for(p=0;p<q;++p){b.$2(p,r.j(s,p))
if(q!==r.gq(s))throw A.k(A.ab(s))}}}
A.b_.prototype={$r:"+(1,2)",$s:1}
A.dj.prototype={
gb4(){return this.a},
gaw(){return this.b},
$r:"+barcode,name(1,2)",
$s:2}
A.ax.prototype={$r:"+brands,company(1,2)",$s:3}
A.ct.prototype={$r:"+eligibleNet,invoiceNet(1,2)",$s:4}
A.dk.prototype={$r:"+ids,names(1,2)",$s:5}
A.dl.prototype={$r:"+indices,results(1,2)",$s:6}
A.bt.prototype={
gaw(){return this.a},
$r:"+name,size(1,2)",
$s:7}
A.cE.prototype={
gJ(a){return this.gq(this)===0},
t(a){return A.ml(this)},
$iA:1}
A.bd.prototype={
gq(a){return this.b.length},
gdu(){var s=this.$keys
if(s==null){s=Object.keys(this.a)
this.$keys=s}return s},
a2(a){if(typeof a!="string")return!1
if("__proto__"===a)return!1
return this.a.hasOwnProperty(a)},
j(a,b){if(!this.a2(b))return null
return this.b[this.a[b]]},
a4(a,b){var s,r,q,p
this.$ti.i("~(1,2)").a(b)
s=this.gdu()
r=this.b
for(q=s.length,p=0;p<q;++p)b.$2(s[p],r[p])}}
A.c3.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c
if(r>=s.b){s.d=null
return!1}s.d=s.a[r]
s.c=r+1
return!0},
$iN:1}
A.cg.prototype={
n(a,b){A.u(this).c.a(b)
A.nr()},
aT(a,b){A.nr()}}
A.az.prototype={
gq(a){return this.b},
gJ(a){return this.b===0},
gS(a){return this.b!==0},
gv(a){var s,r=this,q=r.$keys
if(q==null){q=Object.keys(r.a)
r.$keys=q}s=q
return new A.c3(s,s.length,r.$ti.i("c3<1>"))},
h(a,b){if(typeof b!="string")return!1
if("__proto__"===b)return!1
return this.a.hasOwnProperty(b)}}
A.b2.prototype={
gq(a){return this.a.length},
gJ(a){return this.a.length===0},
gS(a){return this.a.length!==0},
gv(a){var s=this.a
return new A.c3(s,s.length,this.$ti.i("c3<1>"))},
dt(){var s,r,q,p,o=this,n=o.$map
if(n==null){n=new A.cM(o.$ti.i("cM<1,1>"))
for(s=o.a,r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=s[q]
n.m(0,p,p)}o.$map=n}return n},
h(a,b){return this.dt().a2(b)}}
A.fW.prototype={
$0(){return B.c.cG(1000*this.a.now())},
$S:32}
A.d3.prototype={}
A.kB.prototype={
aa(a){var s,r,q=this,p=new RegExp(q.a).exec(a)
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
A.cW.prototype={
t(a){return"Null check operator used on a null value"}}
A.dY.prototype={
t(a){var s,r=this,q="NoSuchMethodError: method not found: '",p=r.b
if(p==null)return"NoSuchMethodError: "+r.a
s=r.c
if(s==null)return q+p+"' ("+r.a+")"
return q+p+"' on '"+s+"' ("+r.a+")"}}
A.en.prototype={
t(a){var s=this.a
return s.length===0?"Error":"Error: "+s}}
A.fT.prototype={
t(a){return"Throw of null ('"+(this.a===null?"null":"undefined")+"' from JavaScript)"}}
A.cG.prototype={}
A.dn.prototype={
t(a){var s,r=this.b
if(r!=null)return r
r=this.a
s=r!==null&&typeof r==="object"?r.stack:null
return this.b=s==null?"":s},
$ian:1}
A.bx.prototype={
t(a){var s=this.constructor,r=s==null?null:s.name
return"Closure '"+A.oY(r==null?"unknown":r)+"'"},
$ibQ:1,
gep(){return this},
$C:"$1",
$R:1,
$D:null}
A.dL.prototype={$C:"$0",$R:0}
A.dM.prototype={$C:"$2",$R:2}
A.el.prototype={}
A.ei.prototype={
t(a){var s=this.$static_name
if(s==null)return"Closure of unknown static method"
return"Closure '"+A.oY(s)+"'"}}
A.cd.prototype={
al(a,b){if(b==null)return!1
if(this===b)return!0
if(!(b instanceof A.cd))return!1
return this.$_target===b.$_target&&this.a===b.a},
gO(a){return(A.mW(this.a)^A.cX(this.$_target))>>>0},
t(a){return"Closure '"+this.$_name+"' of "+("Instance of '"+A.ea(this.a)+"'")}}
A.eg.prototype={
t(a){return"RuntimeError: "+this.a}}
A.b3.prototype={
gq(a){return this.a},
gJ(a){return this.a===0},
gad(){return new A.aM(this,A.u(this).i("aM<1>"))},
a2(a){var s,r
if(typeof a=="string"){s=this.b
if(s==null)return!1
return s[a]!=null}else if(typeof a=="number"&&(a&0x3fffffff)===a){r=this.c
if(r==null)return!1
return r[a]!=null}else return this.eb(a)},
eb(a){var s=this.d
if(s==null)return!1
return this.b6(s[this.b5(a)],a)>=0},
C(a,b){A.u(this).i("A<1,2>").a(b).a4(0,new A.fK(this))},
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
s=q[this.b5(a)]
r=this.b6(s,a)
if(r<0)return null
return s[r].b},
m(a,b,c){var s,r,q=this,p=A.u(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"){s=q.b
q.bR(s==null?q.b=q.br():s,b,c)}else if(typeof b=="number"&&(b&0x3fffffff)===b){r=q.c
q.bR(r==null?q.c=q.br():r,b,c)}else q.ed(b,c)},
ed(a,b){var s,r,q,p,o=this,n=A.u(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=o.br()
r=o.b5(a)
q=s[r]
if(q==null)s[r]=[o.bs(a,b)]
else{p=o.b6(q,a)
if(p>=0)q[p].b=b
else q.push(o.bs(a,b))}},
az(a,b){var s,r,q=this,p=A.u(q)
p.c.a(a)
p.i("2()").a(b)
if(q.a2(a)){s=q.j(0,a)
return s==null?p.y[1].a(s):s}r=b.$0()
q.m(0,a,r)
return r},
aT(a,b){var s=this.d7(this.b,b)
return s},
aF(a){var s=this
if(s.a>0){s.b=s.c=s.d=s.e=s.f=null
s.a=0
s.bq()}},
a4(a,b){var s,r,q=this
A.u(q).i("~(1,2)").a(b)
s=q.e
r=q.r
while(s!=null){b.$2(s.a,s.b)
if(r!==q.r)throw A.k(A.ab(q))
s=s.c}},
bR(a,b,c){var s,r=A.u(this)
r.c.a(b)
r.y[1].a(c)
s=a[b]
if(s==null)a[b]=this.bs(b,c)
else s.b=c},
d7(a,b){var s
if(a==null)return null
s=a[b]
if(s==null)return null
this.d8(s)
delete a[b]
return s.b},
bq(){this.r=this.r+1&1073741823},
bs(a,b){var s=this,r=A.u(s),q=new A.fO(r.c.a(a),r.y[1].a(b))
if(s.e==null)s.e=s.f=q
else{r=s.f
r.toString
q.d=r
s.f=r.c=q}++s.a
s.bq()
return q},
d8(a){var s=this,r=a.d,q=a.c
if(r==null)s.e=q
else r.c=q
if(q==null)s.f=r
else q.d=r;--s.a
s.bq()},
b5(a){return J.bb(a)&1073741823},
b6(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.I(a[r].a,b))return r
return-1},
t(a){return A.ml(this)},
br(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
$imi:1}
A.fK.prototype={
$2(a,b){var s=this.a,r=A.u(s)
s.m(0,r.c.a(a),r.y[1].a(b))},
$S(){return A.u(this.a).i("~(1,2)")}}
A.fO.prototype={}
A.aM.prototype={
gq(a){return this.a.a},
gJ(a){return this.a.a===0},
gv(a){var s=this.a
return new A.bn(s,s.r,s.e,this.$ti.i("bn<1>"))}}
A.bn.prototype={
gp(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.k(A.ab(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.a
r.c=s.c
return!0}},
$iN:1}
A.ah.prototype={
gq(a){return this.a.a},
gv(a){var s=this.a
return new A.aF(s,s.r,s.e,this.$ti.i("aF<1>"))}}
A.aF.prototype={
gp(){return this.d},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.k(A.ab(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.b
r.c=s.c
return!0}},
$iN:1}
A.ac.prototype={
gq(a){return this.a.a},
gv(a){var s=this.a
return new A.bm(s,s.r,s.e,this.$ti.i("bm<1,2>"))}}
A.bm.prototype={
gp(){var s=this.d
s.toString
return s},
l(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.k(A.ab(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=new A.a_(s.a,s.b,r.$ti.i("a_<1,2>"))
r.c=s.c
return!0}},
$iN:1}
A.cM.prototype={
b5(a){return A.uh(a)&1073741823},
b6(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.I(a[r].a,b))return r
return-1}}
A.ly.prototype={
$1(a){return this.a(a)},
$S:26}
A.lz.prototype={
$2(a,b){return this.a(a,b)},
$S:61}
A.lA.prototype={
$1(a){return this.a(A.h(a))},
$S:49}
A.aH.prototype={
t(a){return this.cm(!1)},
cm(a){var s,r,q,p,o,n=this.dr(),m=this.c4(),l=(a?"Record ":"")+"("
for(s=n.length,r="",q=0;q<s;++q,r=", "){l+=r
p=n[q]
if(typeof p=="string")l=l+p+": "
if(!(q<m.length))return A.b(m,q)
o=m[q]
l=a?l+A.nG(o):l+A.j(o)}l+=")"
return l.charCodeAt(0)==0?l:l},
dr(){var s,r=this.$s
while($.l0.length<=r)B.b.n($.l0,null)
s=$.l0[r]
if(s==null){s=this.dg()
B.b.m($.l0,r,s)}return s},
dg(){var s,r,q,p=this.$r,o=p.indexOf("("),n=p.substring(1,o),m=p.substring(o),l=m==="()"?0:m.replace(/[^,]/g,"").length+1,k=t.K,j=J.nv(l,k)
for(s=0;s<l;++s)j[s]=s
if(n!==""){r=n.split(",")
s=r.length
for(q=l;s>0;){--q;--s
B.b.m(j,q,r[s])}}return A.nB(j,k)}}
A.aZ.prototype={
c4(){return[this.a,this.b]},
al(a,b){if(b==null)return!1
return b instanceof A.aZ&&this.$s===b.$s&&J.I(this.a,b.a)&&J.I(this.b,b.b)},
gO(a){return A.nC(this.$s,this.a,this.b,B.i)}}
A.bR.prototype={
t(a){return"RegExp/"+this.a+"/"+this.b.flags},
gc6(){var s=this,r=s.c
if(r!=null)return r
r=s.b
return s.c=A.mf(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"g")},
gdw(){var s=this,r=s.d
if(r!=null)return r
r=s.b
return s.d=A.mf(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"y")},
dh(){var s,r=this.a
if(!B.a.h(r,"("))return!1
s=this.b.unicode?"u":""
return new RegExp("(?:)|"+r,s).exec("").length>1},
H(a){var s=this.b.exec(a)
if(s==null)return null
return new A.cs(s)},
b3(a,b,c){var s=b.length
if(c>s)throw A.k(A.am(c,0,s,null,null))
return new A.ep(this,b,c)},
ab(a,b){return this.b3(0,b,0)},
dq(a,b){var s,r=this.gc6()
if(r==null)r=A.b8(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.cs(s)},
dn(a,b){var s,r=this.gdw()
if(r==null)r=A.b8(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.cs(s)},
$ick:1,
$irg:1}
A.cs.prototype={
gbh(){return this.b.index},
gaS(){var s=this.b
return s.index+s[0].length},
L(a){var s=this.b
if(!(a<s.length))return A.b(s,a)
return s[a]},
$ibf:1,
$ibY:1}
A.ep.prototype={
gv(a){return new A.cq(this.a,this.b,this.c)}}
A.cq.prototype={
gp(){var s=this.d
return s==null?t.u.a(s):s},
l(){var s,r,q,p,o,n,m=this,l=m.b
if(l==null)return!1
s=m.c
r=l.length
if(s<=r){q=m.a
p=q.dq(l,s)
if(p!=null){m.d=p
o=p.gaS()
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
$iN:1}
A.ej.prototype={
gaS(){return this.a+this.c.length},
L(a){if(a!==0)A.b9(A.js(a,null))
return this.c},
$ibf:1,
gbh(){return this.a}}
A.eD.prototype={
gv(a){return new A.eE(this.a,this.b,this.c)}}
A.eE.prototype={
l(){var s,r,q=this,p=q.c,o=q.b,n=o.length,m=q.a,l=m.length
if(p+n>l){q.d=null
return!1}s=m.indexOf(o,p)
if(s<0){q.c=l+1
q.d=null
return!1}r=s+n
q.d=new A.ej(s,o)
q.c=r===q.c?r+1:r
return!0},
gp(){var s=this.d
s.toString
return s},
$iN:1}
A.kW.prototype={}
A.ci.prototype={
gT(a){return B.b9},
$iQ:1}
A.cU.prototype={}
A.e_.prototype={
gT(a){return B.ba},
$iQ:1}
A.cj.prototype={
gq(a){return a.length},
$iaL:1}
A.cS.prototype={
j(a,b){A.bu(b,a,a.length)
return a[b]},
m(a,b,c){A.aI(c)
a.$flags&2&&A.bJ(a)
A.bu(b,a,a.length)
a[b]=c},
$iy:1,
$ie:1,
$im:1}
A.cT.prototype={
m(a,b,c){A.ao(c)
a.$flags&2&&A.bJ(a)
A.bu(b,a,a.length)
a[b]=c},
$iy:1,
$ie:1,
$im:1}
A.e0.prototype={
gT(a){return B.bb},
$iQ:1}
A.e1.prototype={
gT(a){return B.bc},
$iQ:1}
A.e2.prototype={
gT(a){return B.bd},
j(a,b){A.bu(b,a,a.length)
return a[b]},
$iQ:1}
A.e3.prototype={
gT(a){return B.be},
j(a,b){A.bu(b,a,a.length)
return a[b]},
$iQ:1}
A.e4.prototype={
gT(a){return B.bf},
j(a,b){A.bu(b,a,a.length)
return a[b]},
$iQ:1}
A.e5.prototype={
gT(a){return B.bh},
j(a,b){A.bu(b,a,a.length)
return a[b]},
$iQ:1}
A.e6.prototype={
gT(a){return B.bi},
j(a,b){A.bu(b,a,a.length)
return a[b]},
$iQ:1}
A.cV.prototype={
gT(a){return B.bj},
gq(a){return a.length},
j(a,b){A.bu(b,a,a.length)
return a[b]},
$iQ:1}
A.e7.prototype={
gT(a){return B.bk},
gq(a){return a.length},
j(a,b){A.bu(b,a,a.length)
return a[b]},
$iQ:1}
A.df.prototype={}
A.dg.prototype={}
A.dh.prototype={}
A.di.prototype={}
A.b5.prototype={
i(a){return A.du(v.typeUniverse,this,a)},
A(a){return A.ok(v.typeUniverse,this,a)}}
A.ew.prototype={}
A.eG.prototype={
t(a){return A.aT(this.a,null)}}
A.ev.prototype={
t(a){return this.a}}
A.dq.prototype={$ibo:1}
A.kE.prototype={
$1(a){var s=this.a,r=s.a
s.a=null
r.$0()},
$S:29}
A.kD.prototype={
$1(a){var s,r
this.a.a=t.M.a(a)
s=this.b
r=this.c
s.firstChild?s.removeChild(r):s.appendChild(r)},
$S:40}
A.kF.prototype={
$0(){this.a.$0()},
$S:12}
A.kG.prototype={
$0(){this.a.$0()},
$S:12}
A.dp.prototype={
d5(a,b){if(self.setTimeout!=null)self.setTimeout(A.c7(new A.l6(this,b),0),a)
else throw A.k(A.aY("`setTimeout()` not found."))},
d6(a,b){if(self.setTimeout!=null)self.setInterval(A.c7(new A.l5(this,a,Date.now(),b),0),a)
else throw A.k(A.aY("Periodic timer."))},
$ib7:1}
A.l6.prototype={
$0(){this.a.c=1
this.b.$0()},
$S:4}
A.l5.prototype={
$0(){var s,r=this,q=r.a,p=q.c+1,o=r.b
if(o>0){s=Date.now()-r.c
if(s>(p+1)*o)p=B.d.aD(s,o)}q.c=p
r.d.$1(q)},
$S:12}
A.eq.prototype={
bx(a){var s,r=this,q=r.$ti
q.i("1/?").a(a)
if(a==null)a=q.c.a(a)
if(!r.b)r.a.bS(a)
else{s=r.a
if(q.i("P<1>").b(a))s.bT(a)
else s.bX(a)}},
by(a,b){var s=this.a
if(this.b)s.bm(new A.ay(a,b))
else s.bj(new A.ay(a,b))}}
A.lc.prototype={
$1(a){return this.a.$2(0,a)},
$S:18}
A.ld.prototype={
$2(a,b){this.a.$2(1,new A.cG(a,t.l.a(b)))},
$S:47}
A.lr.prototype={
$2(a,b){this.a(A.ao(a),b)},
$S:56}
A.aS.prototype={
gp(){var s=this.b
return s==null?this.$ti.c.a(s):s},
dD(a,b){var s,r,q
a=A.ao(a)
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
o.d=null}q=o.dD(m,n)
if(1===q)return!0
if(0===q){o.b=null
p=o.e
if(p==null||p.length===0){o.a=A.of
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
o.a=A.of
throw n
return!1}if(0>=p.length)return A.b(p,-1)
o.a=p.pop()
m=1
continue}throw A.k(A.kv("sync*"))}return!1},
eq(a){var s,r,q=this
if(a instanceof A.bE){s=a.a()
r=q.e
if(r==null)r=q.e=[]
B.b.n(r,q.a)
q.a=s
return 2}else{q.d=J.C(a)
return 2}},
$iN:1}
A.bE.prototype={
gv(a){return new A.aS(this.a(),this.$ti.i("aS<1>"))}}
A.ay.prototype={
t(a){return A.j(this.a)},
$iW:1,
gaQ(){return this.b}}
A.et.prototype={
by(a,b){var s=this.a
if((s.a&30)!==0)throw A.k(A.kv("Future already completed"))
s.bj(A.tl(a,b))},
cs(a){return this.by(a,null)}}
A.db.prototype={
bx(a){var s,r=this.$ti
r.i("1/?").a(a)
s=this.a
if((s.a&30)!==0)throw A.k(A.kv("Future already completed"))
s.bS(r.i("1/").a(a))}}
A.bq.prototype={
ee(a){if((this.c&15)!==6)return!0
return this.b.b.aO(t.al.a(this.d),a.a,t.y,t.K)},
e8(a){var s,r=this,q=r.e,p=null,o=t.z,n=t.K,m=a.a,l=r.b.b
if(t.ag.b(q))p=l.cM(q,m,a.b,o,n,t.l)
else p=l.aO(t.bI.a(q),m,o,n)
try{o=r.$ti.i("2/").a(p)
return o}catch(s){if(t.eK.b(A.aW(s))){if((r.c&1)!==0)throw A.k(A.bL("The error handler of Future.then must return a value of the returned future's type","onError"))
throw A.k(A.bL("The error handler of Future.catchError must return a value of the future's type","onError"))}else throw s}}}
A.ae.prototype={
be(a,b,c){var s,r,q,p=this.$ti
p.A(c).i("1/(2)").a(a)
s=$.R
if(s===B.f){if(b!=null&&!t.ag.b(b)&&!t.bI.b(b))throw A.k(A.m3(b,"onError",u.c))}else{a=s.bc(a,c.i("0/"),p.c)
if(b!=null)b=A.tE(b,s)}r=new A.ae($.R,c.i("ae<0>"))
q=b==null?1:3
this.aZ(new A.bq(r,q,a,b,p.i("@<1>").A(c).i("bq<1,2>")))
return r},
cP(a,b){return this.be(a,null,b)},
cl(a,b,c){var s,r=this.$ti
r.A(c).i("1/(2)").a(a)
s=new A.ae($.R,c.i("ae<0>"))
this.aZ(new A.bq(s,19,a,b,r.i("@<1>").A(c).i("bq<1,2>")))
return s},
dF(a){this.a=this.a&1|16
this.c=a},
b_(a){this.a=a.a&30|this.a&1
this.c=a.c},
aZ(a){var s,r=this,q=r.a
if(q<=3){a.a=t.F.a(r.c)
r.c=a}else{if((q&4)!==0){s=t._.a(r.c)
if((s.a&24)===0){s.aZ(a)
return}r.b_(s)}r.b.aA(new A.kM(r,a))}},
c8(a){var s,r,q,p,o,n,m=this,l={}
l.a=a
if(a==null)return
s=m.a
if(s<=3){r=t.F.a(m.c)
m.c=a
if(r!=null){q=a.a
for(p=a;q!=null;p=q,q=o)o=q.a
p.a=r}}else{if((s&4)!==0){n=t._.a(m.c)
if((n.a&24)===0){n.c8(a)
return}m.b_(n)}l.a=m.b2(a)
m.b.aA(new A.kQ(l,m))}},
b1(){var s=t.F.a(this.c)
this.c=null
return this.b2(s)},
b2(a){var s,r,q
for(s=a,r=null;s!=null;r=s,s=q){q=s.a
s.a=r}return r},
bX(a){var s,r=this
r.$ti.c.a(a)
s=r.b1()
r.a=8
r.c=a
A.cr(r,s)},
df(a){var s,r,q,p=this
if((a.a&16)!==0){s=p.b
r=a.b
s=!(s===r||s.gau()===r.gau())}else s=!1
if(s)return
q=p.b1()
p.b_(a)
A.cr(p,q)},
bm(a){var s=this.b1()
this.dF(a)
A.cr(this,s)},
bS(a){var s=this.$ti
s.i("1/").a(a)
if(s.i("P<1>").b(a)){this.bT(a)
return}this.dc(a)},
dc(a){var s=this
s.$ti.c.a(a)
s.a^=2
s.b.aA(new A.kO(s,a))},
bT(a){A.mD(this.$ti.i("P<1>").a(a),this,!1)
return},
bj(a){this.a^=2
this.b.aA(new A.kN(this,a))},
$iP:1}
A.kM.prototype={
$0(){A.cr(this.a,this.b)},
$S:4}
A.kQ.prototype={
$0(){A.cr(this.b,this.a.a)},
$S:4}
A.kP.prototype={
$0(){A.mD(this.a.a,this.b,!0)},
$S:4}
A.kO.prototype={
$0(){this.a.bX(this.b)},
$S:4}
A.kN.prototype={
$0(){this.a.bm(this.b)},
$S:4}
A.kT.prototype={
$0(){var s,r,q,p,o,n,m,l,k=this,j=null
try{q=k.a.a
j=q.b.b.aN(t.fO.a(q.d),t.z)}catch(p){s=A.aW(p)
r=A.bG(p)
if(k.c&&t.t.a(k.b.a.c).a===s){q=k.a
q.c=t.t.a(k.b.a.c)}else{q=s
o=r
if(o==null)o=A.m4(q)
n=k.a
n.c=new A.ay(q,o)
q=n}q.b=!0
return}if(j instanceof A.ae&&(j.a&24)!==0){if((j.a&16)!==0){q=k.a
q.c=t.t.a(j.c)
q.b=!0}return}if(j instanceof A.ae){m=k.b.a
l=new A.ae(m.b,m.$ti)
j.be(new A.kU(l,m),new A.kV(l),t.H)
q=k.a
q.c=l
q.b=!1}},
$S:4}
A.kU.prototype={
$1(a){this.a.df(this.b)},
$S:29}
A.kV.prototype={
$2(a,b){A.b8(a)
t.l.a(b)
this.a.bm(new A.ay(a,b))},
$S:99}
A.kS.prototype={
$0(){var s,r,q,p,o,n,m,l
try{q=this.a
p=q.a
o=p.$ti
n=o.c
m=n.a(this.b)
q.c=p.b.b.aO(o.i("2/(1)").a(p.d),m,o.i("2/"),n)}catch(l){s=A.aW(l)
r=A.bG(l)
q=s
p=r
if(p==null)p=A.m4(q)
o=this.a
o.c=new A.ay(q,p)
o.b=!0}},
$S:4}
A.kR.prototype={
$0(){var s,r,q,p,o,n,m,l=this
try{s=t.t.a(l.a.a.c)
p=l.b
if(p.a.ee(s)&&p.a.e!=null){p.c=p.a.e8(s)
p.b=!1}}catch(o){r=A.aW(o)
q=A.bG(o)
p=t.t.a(l.a.a.c)
if(p.a===r){n=l.b
n.c=p
p=n}else{p=r
n=q
if(n==null)n=A.m4(p)
m=l.b
m.c=new A.ay(p,n)
p=m}p.b=!0}},
$S:4}
A.er.prototype={}
A.eC.prototype={}
A.U.prototype={}
A.cu.prototype={
bt(a,b,c){var s,r,q,p,o,n,m,l,k,j
t.l.a(c)
l=this.gbp()
s=l.a
if(s===B.f){A.lj(b,c)
return}r=l.b
q=s.ga0()
k=s.gcL()
k.toString
p=k
o=$.R
try{$.R=p
r.$5(s,q,a,b,c)
$.R=o}catch(j){n=A.aW(j)
m=A.bG(j)
$.R=o
k=b===n?c:m
p.bt(s,n,k)}},
$io:1}
A.eu.prototype={
gc0(){var s=this.at
return s==null?this.at=new A.cv(this):s},
ga0(){return this.ax.gc0()},
gau(){return this.as.a},
bL(a){var s,r,q
t.M.a(a)
try{this.aN(a,t.H)}catch(q){s=A.aW(q)
r=A.bG(q)
this.bt(this,A.b8(s),t.l.a(r))}},
bv(a,b){return new A.kI(this,this.bb(b.i("0()").a(a),b),b)},
cq(a,b,c){return new A.kJ(this,this.bc(b.i("@<0>").A(c).i("1(2)").a(a),b,c),c,b)},
cp(a){return new A.kH(this,this.bb(t.M.a(a),t.H))},
j(a,b){var s,r=this.ay,q=r.j(0,b)
if(q!=null||r.a2(b))return q
s=this.ax.j(0,b)
if(s!=null)r.m(0,b,s)
return s},
bB(a,b){this.bt(this,a,t.l.a(b))},
cH(a,b){var s=this.Q,r=s.a
return s.b.$5(r,r.ga0(),this,a,b)},
aN(a,b){var s,r
b.i("0()").a(a)
s=this.a
r=s.a
return s.b.$1$4(r,r.ga0(),this,a,b)},
aO(a,b,c,d){var s,r
c.i("@<0>").A(d).i("1(2)").a(a)
d.a(b)
s=this.b
r=s.a
return s.b.$2$5(r,r.ga0(),this,a,b,c,d)},
cM(a,b,c,d,e,f){var s,r
d.i("@<0>").A(e).A(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
s=this.c
r=s.a
return s.b.$3$6(r,r.ga0(),this,a,b,c,d,e,f)},
bb(a,b){var s,r
b.i("0()").a(a)
s=this.d
r=s.a
return s.b.$1$4(r,r.ga0(),this,a,b)},
bc(a,b,c){var s,r
b.i("@<0>").A(c).i("1(2)").a(a)
s=this.e
r=s.a
return s.b.$2$4(r,r.ga0(),this,a,b,c)},
bI(a,b,c,d){var s,r
b.i("@<0>").A(c).A(d).i("1(2,3)").a(a)
s=this.f
r=s.a
return s.b.$3$4(r,r.ga0(),this,a,b,c,d)},
cE(a,b){var s=this.r,r=s.a
if(r===B.f)return null
return s.b.$5(r,r.ga0(),this,a,b)},
aA(a){var s,r
t.M.a(a)
s=this.w
r=s.a
return s.b.$4(r,r.ga0(),this,a)},
gce(){return this.a},
gcg(){return this.b},
gcf(){return this.c},
gcb(){return this.d},
gcc(){return this.e},
gca(){return this.f},
gc1(){return this.r},
gci(){return this.w},
gc_(){return this.x},
gbZ(){return this.y},
gc9(){return this.z},
gc2(){return this.Q},
gbp(){return this.as},
gcL(){return this.ax},
gc5(){return this.ay}}
A.kI.prototype={
$0(){return this.a.aN(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.kJ.prototype={
$1(a){var s=this,r=s.c
return s.a.aO(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").A(this.c).i("1(2)")}}
A.kH.prototype={
$0(){return this.a.bL(this.b)},
$S:4}
A.eB.prototype={
gce(){return B.bt},
gcg(){return B.bv},
gcf(){return B.bu},
gcb(){return B.bs},
gcc(){return B.bn},
gca(){return B.bx},
gc1(){return B.bp},
gci(){return B.bw},
gc_(){return B.bo},
gbZ(){return B.bm},
gc9(){return B.br},
gc2(){return B.bq},
gbp(){return B.bl},
gcL(){return null},
gc5(){return $.pj()},
gc0(){var s=$.l1
return s==null?$.l1=new A.cv(this):s},
ga0(){var s=$.l1
return s==null?$.l1=new A.cv(this):s},
gau(){return this},
bL(a){var s,r,q
t.M.a(a)
try{if(B.f===$.R){a.$0()
return}A.ll(null,null,this,a,t.H)}catch(q){s=A.aW(q)
r=A.bG(q)
A.lj(A.b8(s),t.l.a(r))}},
bv(a,b){return new A.l3(this,b.i("0()").a(a),b)},
cq(a,b,c){return new A.l4(this,b.i("@<0>").A(c).i("1(2)").a(a),c,b)},
cp(a){return new A.l2(this,t.M.a(a))},
j(a,b){return null},
bB(a,b){A.lj(a,t.l.a(b))},
cH(a,b){return A.oy(null,null,this,a,b)},
aN(a,b){b.i("0()").a(a)
if($.R===B.f)return a.$0()
return A.ll(null,null,this,a,b)},
aO(a,b,c,d){c.i("@<0>").A(d).i("1(2)").a(a)
d.a(b)
if($.R===B.f)return a.$1(b)
return A.mN(null,null,this,a,b,c,d)},
cM(a,b,c,d,e,f){d.i("@<0>").A(e).A(f).i("1(2,3)").a(a)
e.a(b)
f.a(c)
if($.R===B.f)return a.$2(b,c)
return A.oC(null,null,this,a,b,c,d,e,f)},
bb(a,b){return b.i("0()").a(a)},
bc(a,b,c){return b.i("@<0>").A(c).i("1(2)").a(a)},
bI(a,b,c,d){return b.i("@<0>").A(c).A(d).i("1(2,3)").a(a)},
cE(a,b){return null},
aA(a){A.oD(null,null,this,t.M.a(a))}}
A.l3.prototype={
$0(){return this.a.aN(this.b,this.c)},
$S(){return this.c.i("0()")}}
A.l4.prototype={
$1(a){var s=this,r=s.c
return s.a.aO(s.b,r.a(a),s.d,r)},
$S(){return this.d.i("@<0>").A(this.c).i("1(2)")}}
A.l2.prototype={
$0(){return this.a.bL(this.b)},
$S:4}
A.cv.prototype={$iH:1}
A.lk.prototype={
$0(){A.q8(this.a,this.b)},
$S:4}
A.eI.prototype={$ieo:1}
A.dc.prototype={
gq(a){return this.a},
gJ(a){return this.a===0},
gad(){return new A.dd(this,A.u(this).i("dd<1>"))},
a2(a){var s=this.dj(a)
return s},
dj(a){var s=this.d
if(s==null)return!1
return this.ao(this.c3(s,a),a)>=0},
j(a,b){var s,r,q
if(typeof b=="string"&&b!=="__proto__"){s=this.b
r=s==null?null:A.o9(s,b)
return r}else if(typeof b=="number"&&(b&1073741823)===b){q=this.c
r=q==null?null:A.o9(q,b)
return r}else return this.ds(b)},
ds(a){var s,r,q=this.d
if(q==null)return null
s=this.c3(q,a)
r=this.ao(s,a)
return r<0?null:s[r+1]},
m(a,b,c){var s,r,q=this,p=A.u(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
q.bV(s==null?q.b=A.mE():s,b,c)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
q.bV(r==null?q.c=A.mE():r,b,c)}else q.dE(b,c)},
dE(a,b){var s,r,q,p,o=this,n=A.u(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=A.mE()
r=o.aE(a)
q=s[r]
if(q==null){A.mF(s,r,[a,b]);++o.a
o.e=null}else{p=o.ao(q,a)
if(p>=0)q[p+1]=b
else{q.push(a,b);++o.a
o.e=null}}},
a4(a,b){var s,r,q,p,o,n,m=this,l=A.u(m)
l.i("~(1,2)").a(b)
s=m.bY()
for(r=s.length,q=l.c,l=l.y[1],p=0;p<r;++p){o=s[p]
q.a(o)
n=m.j(0,o)
b.$2(o,n==null?l.a(n):n)
if(s!==m.e)throw A.k(A.ab(m))}},
bY(){var s,r,q,p,o,n,m,l,k,j,i=this,h=i.e
if(h!=null)return h
h=A.aG(i.a,null,!1,t.z)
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
bV(a,b,c){var s=A.u(this)
s.c.a(b)
s.y[1].a(c)
if(a[b]==null){++this.a
this.e=null}A.mF(a,b,c)},
aE(a){return J.bb(a)&1073741823},
c3(a,b){return a[this.aE(b)]},
ao(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;r+=2)if(J.I(a[r],b))return r
return-1}}
A.dd.prototype={
gq(a){return this.a.a},
gJ(a){return this.a.a===0},
gv(a){var s=this.a
return new A.de(s,s.bY(),this.$ti.i("de<1>"))}}
A.de.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.b,q=s.c,p=s.a
if(r!==p.e)throw A.k(A.ab(p))
else if(q>=r.length){s.d=null
return!1}else{s.d=r[q]
s.c=q+1
return!0}},
$iN:1}
A.br.prototype={
gv(a){var s=this,r=new A.aR(s,s.r,A.u(s).i("aR<1>"))
r.c=s.e
return r},
gq(a){return this.a},
gJ(a){return this.a===0},
gS(a){return this.a!==0},
h(a,b){var s,r
if(typeof b=="string"&&b!=="__proto__"){s=this.b
if(s==null)return!1
return t.V.a(s[b])!=null}else if(typeof b=="number"&&(b&1073741823)===b){r=this.c
if(r==null)return!1
return t.V.a(r[b])!=null}else return this.di(b)},
di(a){var s=this.d
if(s==null)return!1
return this.ao(s[this.aE(a)],a)>=0},
gE(a){var s=this.e
if(s==null)throw A.k(A.kv("No elements"))
return A.u(this).c.a(s.a)},
n(a,b){var s,r,q=this
A.u(q).c.a(b)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
return q.bU(s==null?q.b=A.mG():s,b)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
return q.bU(r==null?q.c=A.mG():r,b)}else return q.d9(b)},
d9(a){var s,r,q,p=this
A.u(p).c.a(a)
s=p.d
if(s==null)s=p.d=A.mG()
r=p.aE(a)
q=s[r]
if(q==null)s[r]=[p.bl(a)]
else{if(p.ao(q,a)>=0)return!1
q.push(p.bl(a))}return!0},
aT(a,b){var s=this
if(typeof b=="string"&&b!=="__proto__")return s.cd(s.b,b)
else if(typeof b=="number"&&(b&1073741823)===b)return s.cd(s.c,b)
else return s.dB(b)},
dB(a){var s,r,q,p,o=this,n=o.d
if(n==null)return!1
s=o.aE(a)
r=n[s]
q=o.ao(r,a)
if(q<0)return!1
p=r.splice(q,1)[0]
if(0===r.length)delete n[s]
o.cn(p)
return!0},
bU(a,b){A.u(this).c.a(b)
if(t.V.a(a[b])!=null)return!1
a[b]=this.bl(b)
return!0},
cd(a,b){var s
if(a==null)return!1
s=t.V.a(a[b])
if(s==null)return!1
this.cn(s)
delete a[b]
return!0},
bW(){this.r=this.r+1&1073741823},
bl(a){var s,r=this,q=new A.ez(A.u(r).c.a(a))
if(r.e==null)r.e=r.f=q
else{s=r.f
s.toString
q.c=s
r.f=s.b=q}++r.a
r.bW()
return q},
cn(a){var s=this,r=a.c,q=a.b
if(r==null)s.e=q
else r.b=q
if(q==null)s.f=r
else q.c=r;--s.a
s.bW()},
aE(a){return J.bb(a)&1073741823},
ao(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.I(a[r].a,b))return r
return-1},
$inA:1}
A.ez.prototype={}
A.aR.prototype={
gp(){var s=this.d
return s==null?this.$ti.c.a(s):s},
l(){var s=this,r=s.c,q=s.a
if(s.b!==q.r)throw A.k(A.ab(q))
else if(r==null){s.d=null
return!1}else{s.d=s.$ti.i("1?").a(r.a)
s.c=r.b
return!0}},
$iN:1}
A.fH.prototype={
$2(a,b){this.a.m(0,this.b.a(a),this.c.a(b))},
$S:31}
A.fP.prototype={
$2(a,b){this.a.m(0,this.b.a(a),this.c.a(b))},
$S:31}
A.B.prototype={
gv(a){return new A.a5(a,this.gq(a),A.aC(a).i("a5<B.E>"))},
a_(a,b){return this.j(a,b)},
gJ(a){return this.gq(a)===0},
gS(a){return this.gq(a)!==0},
gE(a){if(this.gq(a)===0)throw A.k(A.cH())
return this.j(a,0)},
u(a,b){var s,r
A.aC(a).i("i(B.E)").a(b)
s=this.gq(a)
for(r=0;r<s;++r){if(b.$1(this.j(a,r)))return!0
if(s!==this.gq(a))throw A.k(A.ab(a))}return!1},
Y(a,b){var s=A.aC(a)
return new A.w(a,s.i("i(B.E)").a(b),s.i("w<B.E>"))},
cS(a,b){return new A.c2(a,b.i("c2<0>"))},
ae(a,b,c){var s=A.aC(a)
return new A.D(a,s.A(c).i("1(B.E)").a(b),s.i("@<B.E>").A(c).i("D<1,2>"))},
W(a,b,c,d){var s,r,q
d.a(b)
A.aC(a).A(d).i("1(1,B.E)").a(c)
s=this.gq(a)
for(r=b,q=0;q<s;++q){r=c.$2(r,this.j(a,q))
if(s!==this.gq(a))throw A.k(A.ab(a))}return r},
cN(a,b){return A.ek(a,0,A.bv(b,"count",t.S),A.aC(a).i("B.E"))},
bM(a,b){var s,r,q,p,o=this
if(o.gq(a)===0){s=J.nw(0,A.aC(a).i("B.E"))
return s}r=o.j(a,0)
q=A.aG(o.gq(a),r,!0,A.aC(a).i("B.E"))
for(p=1;p<o.gq(a);++p)B.b.m(q,p,o.j(a,p))
return q},
cQ(a){return this.bM(a,!0)},
ek(a){var s,r=A.mj(A.aC(a).i("B.E"))
for(s=0;s<this.gq(a);++s)r.n(0,this.j(a,s))
return r},
n(a,b){var s
A.aC(a).i("B.E").a(b)
s=this.gq(a)
this.sq(a,s+1)
this.m(a,s,b)},
t(a){return A.me(a,"[","]")},
$iy:1,
$ie:1,
$im:1}
A.O.prototype={
a4(a,b){var s,r,q,p=A.u(this)
p.i("~(O.K,O.V)").a(b)
for(s=this.gad(),s=s.gv(s),p=p.i("O.V");s.l();){r=s.gp()
q=this.j(0,r)
b.$2(r,q==null?p.a(q):q)}},
ge6(){return this.gad().ae(0,new A.fQ(this),A.u(this).i("a_<O.K,O.V>"))},
gq(a){var s=this.gad()
return s.gq(s)},
gJ(a){var s=this.gad()
return s.gJ(s)},
t(a){return A.ml(this)},
$iA:1}
A.fQ.prototype={
$1(a){var s=this.a,r=A.u(s)
r.i("O.K").a(a)
s=s.j(0,a)
if(s==null)s=r.i("O.V").a(s)
return new A.a_(a,s,r.i("a_<O.K,O.V>"))},
$S(){return A.u(this.a).i("a_<O.K,O.V>(O.K)")}}
A.fR.prototype={
$2(a,b){var s,r=this.a
if(!r.a)this.b.a+=", "
r.a=!1
r=this.b
s=A.j(a)
r.a=(r.a+=s)+": "
s=A.j(b)
r.a+=s},
$S:21}
A.cp.prototype={}
A.dv.prototype={}
A.bh.prototype={
gJ(a){return this.gq(this)===0},
gS(a){return this.gq(this)!==0},
C(a,b){var s
for(s=J.C(A.u(this).i("e<1>").a(b));s.l();)this.n(0,s.gp())},
eg(a){var s,r,q
for(s=A.bs(a,a.r,A.u(a).c),r=s.$ti.c;s.l();){q=s.d
this.aT(0,q==null?r.a(q):q)}},
dK(a){var s
for(s=a.gv(a);s.l();)if(!this.h(0,s.gp()))return!1
return!0},
ae(a,b,c){var s=A.u(this)
return new A.bk(this,s.A(c).i("1(2)").a(b),s.i("@<1>").A(c).i("bk<1,2>"))},
t(a){return A.me(this,"{","}")},
aj(a,b){var s
A.u(this).i("i(1)").a(b)
for(s=this.gv(this);s.l();)if(!b.$1(s.gp()))return!1
return!0},
F(a,b){var s,r,q=this.gv(this)
if(!q.l())return""
s=J.q(q.gp())
if(!q.l())return s
if(b.length===0){r=s
do r+=A.j(q.gp())
while(q.l())}else{r=s
do r=r+b+A.j(q.gp())
while(q.l())}return r.charCodeAt(0)==0?r:r},
u(a,b){var s
A.u(this).i("i(1)").a(b)
for(s=this.gv(this);s.l();)if(b.$1(s.gp()))return!0
return!1},
$iy:1,
$ie:1,
$iaB:1}
A.dm.prototype={}
A.eH.prototype={
n(a,b){this.$ti.c.a(b)
return A.ol()},
aT(a,b){return A.ol()}}
A.d8.prototype={
h(a,b){return this.a.h(0,b)},
gq(a){return this.a.a},
gv(a){var s=this.a
return A.bs(s,s.r,A.u(s).c)}}
A.dw.prototype={}
A.ex.prototype={
j(a,b){var s,r=this.b
if(r==null)return this.c.j(0,b)
else if(typeof b!="string")return null
else{s=r[b]
return typeof s=="undefined"?this.dA(b):s}},
gq(a){return this.b==null?this.c.a:this.b0().length},
gJ(a){return this.gq(0)===0},
gad(){if(this.b==null){var s=this.c
return new A.aM(s,A.u(s).i("aM<1>"))}return new A.ey(this)},
a4(a,b){var s,r,q,p,o=this
t.cA.a(b)
if(o.b==null)return o.c.a4(0,b)
s=o.b0()
for(r=0;r<s.length;++r){q=s[r]
p=o.b[q]
if(typeof p=="undefined"){p=A.lg(o.a[q])
o.b[q]=p}b.$2(q,p)
if(s!==o.c)throw A.k(A.ab(o))}},
b0(){var s=t.g.a(this.c)
if(s==null)s=this.c=A.d(Object.keys(this.a),t.s)
return s},
dA(a){var s
if(!Object.prototype.hasOwnProperty.call(this.a,a))return null
s=A.lg(this.a[a])
return this.b[a]=s}}
A.ey.prototype={
gq(a){return this.a.gq(0)},
a_(a,b){var s=this.a
if(s.b==null)s=s.gad().a_(0,b)
else{s=s.b0()
if(!(b>=0&&b<s.length))return A.b(s,b)
s=s[b]}return s},
gv(a){var s=this.a
if(s.b==null){s=s.gad()
s=s.gv(s)}else{s=s.b0()
s=new J.bM(s,s.length,A.x(s).i("bM<1>"))}return s}}
A.dN.prototype={}
A.dP.prototype={}
A.cN.prototype={
t(a){var s=A.dS(this.a)
return(this.b!=null?"Converting object to an encodable object failed:":"Converting object did not return an encodable object:")+" "+s}}
A.dZ.prototype={
t(a){return"Cyclic error in JSON stringify"}}
A.fL.prototype={
a3(a,b){var s=A.tC(a,this.ge4().a)
return s},
V(a,b){var s=A.rL(a,this.ge5().b,null)
return s},
ge5(){return B.Y},
ge4(){return B.X}}
A.fN.prototype={}
A.fM.prototype={}
A.kZ.prototype={
cU(a){var s,r,q,p,o,n,m=a.length
for(s=this.c,r=0,q=0;q<m;++q){p=a.charCodeAt(q)
if(p>92){if(p>=55296){o=p&64512
if(o===55296){n=q+1
n=!(n<m&&(a.charCodeAt(n)&64512)===56320)}else n=!1
if(!n)if(o===56320){o=q-1
o=!(o>=0&&(a.charCodeAt(o)&64512)===55296)}else o=!1
else o=!0
if(o){if(q>r)s.a+=B.a.K(a,r,q)
r=q+1
o=A.ad(92)
s.a+=o
o=A.ad(117)
s.a+=o
o=A.ad(100)
s.a+=o
o=p>>>8&15
o=A.ad(o<10?48+o:87+o)
s.a+=o
o=p>>>4&15
o=A.ad(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.ad(o<10?48+o:87+o)
s.a+=o}}continue}if(p<32){if(q>r)s.a+=B.a.K(a,r,q)
r=q+1
o=A.ad(92)
s.a+=o
switch(p){case 8:o=A.ad(98)
s.a+=o
break
case 9:o=A.ad(116)
s.a+=o
break
case 10:o=A.ad(110)
s.a+=o
break
case 12:o=A.ad(102)
s.a+=o
break
case 13:o=A.ad(114)
s.a+=o
break
default:o=A.ad(117)
s.a+=o
o=A.ad(48)
s.a=(s.a+=o)+o
o=p>>>4&15
o=A.ad(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.ad(o<10?48+o:87+o)
s.a+=o
break}}else if(p===34||p===92){if(q>r)s.a+=B.a.K(a,r,q)
r=q+1
o=A.ad(92)
s.a+=o
o=A.ad(p)
s.a+=o}}if(r===0)s.a+=a
else if(r<m)s.a+=B.a.K(a,r,m)},
bk(a){var s,r,q,p
for(s=this.a,r=s.length,q=0;q<r;++q){p=s[q]
if(a==null?p==null:a===p)throw A.k(new A.dZ(a,null))}B.b.n(s,a)},
bf(a){var s,r,q,p,o=this
if(o.cT(a))return
o.bk(a)
try{s=o.b.$1(a)
if(!o.cT(s)){q=A.ny(a,null,o.gc7())
throw A.k(q)}q=o.a
if(0>=q.length)return A.b(q,-1)
q.pop()}catch(p){r=A.aW(p)
q=A.ny(a,r,o.gc7())
throw A.k(q)}},
cT(a){var s,r,q=this
if(typeof a=="number"){if(!isFinite(a))return!1
q.c.a+=B.c.t(a)
return!0}else if(a===!0){q.c.a+="true"
return!0}else if(a===!1){q.c.a+="false"
return!0}else if(a==null){q.c.a+="null"
return!0}else if(typeof a=="string"){s=q.c
s.a+='"'
q.cU(a)
s.a+='"'
return!0}else if(t.j.b(a)){q.bk(a)
q.en(a)
s=q.a
if(0>=s.length)return A.b(s,-1)
s.pop()
return!0}else if(t.f.b(a)){q.bk(a)
r=q.eo(a)
s=q.a
if(0>=s.length)return A.b(s,-1)
s.pop()
return r}else return!1},
en(a){var s,r,q=this.c
q.a+="["
s=J.a1(a)
if(s.gS(a)){this.bf(s.j(a,0))
for(r=1;r<s.gq(a);++r){q.a+=","
this.bf(s.j(a,r))}}q.a+="]"},
eo(a){var s,r,q,p,o,n,m=this,l={}
if(a.gJ(a)){m.c.a+="{}"
return!0}s=a.gq(a)*2
r=A.aG(s,null,!1,t.X)
q=l.a=0
l.b=!0
a.a4(0,new A.l_(l,r))
if(!l.b)return!1
p=m.c
p.a+="{"
for(o='"';q<s;q+=2,o=',"'){p.a+=o
m.cU(A.h(r[q]))
p.a+='":'
n=q+1
if(!(n<s))return A.b(r,n)
m.bf(r[n])}p.a+="}"
return!0}}
A.l_.prototype={
$2(a,b){var s,r
if(typeof a!="string")this.a.b=!1
s=this.b
r=this.a
B.b.m(s,r.a++,a)
B.b.m(s,r.a++,b)},
$S:21}
A.kY.prototype={
gc7(){var s=this.c.a
return s.charCodeAt(0)==0?s:s}}
A.dQ.prototype={
$0(){var s=this
return A.b9(A.bL("("+s.a+", "+s.b+", "+s.c+", "+s.d+", "+s.e+", "+s.f+", "+s.r+", "+s.w+")",null))},
$S:87}
A.ak.prototype={
ah(a){var s=1000,r=B.d.am(a,s),q=B.d.a1(a-r,s),p=this.b+r,o=B.d.am(p,s),n=this.c
return new A.ak(A.q6(this.a+B.d.a1(p-o,s)+q,o,n),o,n)},
cB(a){return A.fz(0,this.b-a.b,this.a-a.a)},
al(a,b){if(b==null)return!1
return b instanceof A.ak&&this.a===b.a&&this.b===b.b&&this.c===b.c},
gO(a){return A.nC(this.a,this.b,B.i,B.i)},
a8(a){var s=this.a,r=a.a
if(s>=r)s=s===r&&this.b<a.b
else s=!0
return s},
Z(a){var s=this.a,r=a.a
if(s<=r)s=s===r&&this.b>a.b
else s=!0
return s},
R(a,b){var s
t.dy.a(b)
s=B.d.R(this.a,b.a)
if(s!==0)return s
return B.d.R(this.b,b.b)},
cR(){var s=this
if(s.c)return s
return new A.ak(s.a,s.b,!0)},
t(a){var s=this,r=A.q5(A.aj(s)),q=A.dR(A.aP(s)),p=A.dR(A.aO(s)),o=A.dR(A.qr(s)),n=A.dR(A.qt(s)),m=A.dR(A.qu(s)),l=A.ns(A.qs(s)),k=s.b,j=k===0?"":A.ns(k)
k=r+"-"+q
if(s.c)return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j+"Z"
else return k+"-"+p+" "+o+":"+n+":"+m+"."+l+j},
$iaK:1}
A.aE.prototype={
al(a,b){if(b==null)return!1
return b instanceof A.aE&&this.a===b.a},
gO(a){return B.d.gO(this.a)},
R(a,b){return B.d.R(this.a,t.w.a(b).a)},
t(a){var s,r,q,p,o,n=this.a,m=B.d.a1(n,36e8),l=n%36e8
if(n<0){m=0-m
n=0-l
s="-"}else{n=l
s=""}r=B.d.a1(n,6e7)
n%=6e7
q=r<10?"0":""
p=B.d.a1(n,1e6)
o=p<10?"0":""
return s+m+":"+q+r+":"+o+p+"."+B.a.ba(B.d.t(n%1e6),6,"0")},
$iaK:1}
A.kK.prototype={
t(a){return this.dm()}}
A.W.prototype={
gaQ(){return A.qq(this)}}
A.dH.prototype={
t(a){var s=this.a
if(s!=null)return"Assertion failed: "+A.dS(s)
return"Assertion failed"}}
A.bo.prototype={}
A.bc.prototype={
gbo(){return"Invalid argument"+(!this.a?"(s)":"")},
gbn(){return""},
t(a){var s=this,r=s.c,q=r==null?"":" ("+r+")",p=s.d,o=p==null?"":": "+p,n=s.gbo()+q+o
if(!s.a)return n
return n+s.gbn()+": "+A.dS(s.gbD())},
gbD(){return this.b},
gaw(){return this.c}}
A.d1.prototype={
gbD(){return A.E(this.b)},
gbo(){return"RangeError"},
gbn(){var s,r=this.e,q=this.f
if(r==null)s=q!=null?": Not less than or equal to "+A.j(q):""
else if(q==null)s=": Not greater than or equal to "+A.j(r)
else if(q>r)s=": Not in inclusive range "+A.j(r)+".."+A.j(q)
else s=q<r?": Valid value range is empty":": Only valid value is "+A.j(r)
return s}}
A.dT.prototype={
gbD(){return A.ao(this.b)},
gbo(){return"RangeError"},
gbn(){if(A.ao(this.b)<0)return": index must not be negative"
var s=this.f
if(s===0)return": no indices are valid"
return": index should be less than "+s},
gq(a){return this.f}}
A.d9.prototype={
t(a){return"Unsupported operation: "+this.a}}
A.em.prototype={
t(a){return"UnimplementedError: "+this.a}}
A.cn.prototype={
t(a){return"Bad state: "+this.a}}
A.dO.prototype={
t(a){var s=this.a
if(s==null)return"Concurrent modification during iteration."
return"Concurrent modification during iteration: "+A.dS(s)+"."}}
A.e8.prototype={
t(a){return"Out of Memory"},
gaQ(){return null},
$iW:1}
A.d6.prototype={
t(a){return"Stack Overflow"},
gaQ(){return null},
$iW:1}
A.kL.prototype={
t(a){return"Exception: "+this.a}}
A.fC.prototype={
t(a){var s=this.a,r=""!==s?"FormatException: "+s:"FormatException",q=this.b
if(typeof q=="string"){if(q.length>78)q=B.a.K(q,0,75)+"..."
return r+"\n"+q}else return r}}
A.e.prototype={
ae(a,b,c){var s=A.u(this)
return A.mm(this,s.A(c).i("1(e.E)").a(b),s.i("e.E"),c)},
Y(a,b){var s=A.u(this)
return new A.w(this,s.i("i(e.E)").a(b),s.i("w<e.E>"))},
h(a,b){var s
for(s=this.gv(this);s.l();)if(J.I(s.gp(),b))return!0
return!1},
W(a,b,c,d){var s,r
d.a(b)
A.u(this).A(d).i("1(1,e.E)").a(c)
for(s=this.gv(this),r=b;s.l();)r=c.$2(r,s.gp())
return r},
F(a,b){var s,r,q=this.gv(this)
if(!q.l())return""
s=J.q(q.gp())
if(!q.l())return s
if(b.length===0){r=s
do r+=J.q(q.gp())
while(q.l())}else{r=s
do r=r+b+J.q(q.gp())
while(q.l())}return r.charCodeAt(0)==0?r:r},
u(a,b){var s
A.u(this).i("i(e.E)").a(b)
for(s=this.gv(this);s.l();)if(b.$1(s.gp()))return!0
return!1},
gq(a){var s,r=this.gv(this)
for(s=0;r.l();)++s
return s},
gJ(a){return!this.gv(this).l()},
gE(a){var s=this.gv(this)
if(!s.l())throw A.k(A.cH())
return s.gp()},
a_(a,b){var s,r
A.d2(b,"index")
s=this.gv(this)
for(r=b;s.l();){if(r===0)return s.gp();--r}throw A.k(A.fI(b,b-r,this,null,"index"))},
t(a){return A.qg(this,"(",")")}}
A.a_.prototype={
t(a){return"MapEntry("+A.j(this.a)+": "+A.j(this.b)+")"}}
A.al.prototype={
gO(a){return A.l.prototype.gO.call(this,0)},
t(a){return"null"}}
A.l.prototype={$il:1,
al(a,b){return this===b},
gO(a){return A.cX(this)},
t(a){return"Instance of '"+A.ea(this)+"'"},
gT(a){return A.uq(this)},
toString(){return this.t(this)}}
A.eF.prototype={
t(a){return""},
$ian:1}
A.bA.prototype={
gcC(){var s=this.gcD()
if($.cb()===1e6)return s
return s*1000},
gaI(){var s=this.gcD()
if($.cb()===1000)return s
return B.d.a1(s,1000)},
aC(){var s=this,r=s.b
if(r!=null){s.a=s.a+($.cl.$0()-r)
s.b=null}},
gcD(){var s=this.b
if(s==null)s=$.cl.$0()
return s-this.a}}
A.ef.prototype={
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
$iN:1}
A.bZ.prototype={
gq(a){return this.a.length},
t(a){var s=this.a
return s.charCodeAt(0)==0?s:s},
$irz:1}
A.fS.prototype={
t(a){return"Promise was rejected with a value of `"+(this.a?"undefined":"null")+"`."}}
A.fG.prototype={
$2(a,b){var s=t.R
this.a.be(new A.fE(s.a(a)),new A.fF(s.a(b)),t.X)},
$S:82}
A.fE.prototype={
$1(a){var s=this.a
s.call(s,a)
return a},
$S:79}
A.fF.prototype={
$2(a,b){var s,r,q,p
A.b8(a)
t.l.a(b)
s=t.R.a(v.G.Error)
r=A.ud(s,["Dart exception thrown from converted Future. Use the properties 'error' to fetch the boxed error and 'stack' to recover the stack trace."],t.m)
if(t.aX.b(a))A.b9("Attempting to box non-Dart object.")
q={}
q[$.pl()]=a
r.error=q
r.stack=b.t(0)
p=this.a
p.call(p,r)
return r},
$S:77}
A.lJ.prototype={
$1(a){return this.a.bx(this.b.i("0/?").a(a))},
$S:18}
A.lK.prototype={
$1(a){if(a==null)return this.a.cs(new A.fS(a===undefined))
return this.a.cs(a)},
$S:18}
A.lL.prototype={
$1(a){return B.a.h(A.h(a),this.a)},
$S:0}
A.aw.prototype={
dm(){return"ReceiptIssueKind."+this.b}}
A.ls.prototype={
$1(a){return B.b.u(t.r.a(a),B.a.gct(this.a))},
$S:68}
A.aN.prototype={
ak(){var s=this
return A.a0(["name",s.a,"price",s.b,"ref",A.lx(B.c.aP(s.c,2)),"by",s.d],t.N,t.z)},
gaw(){return this.a}}
A.fV.prototype={
$1(a){t.cN.a(a)
return'- "'+a.a+'": \u0642\u0631\u0623\u062a \u0627\u0644\u0633\u0639\u0631 '+A.j(a.b)+"\u060c \u0648\u0627\u0644\u0633\u0639\u0631 \u0627\u0644\u0645\u0639\u062a\u0627\u062f \u062d\u0648\u0627\u0644\u064a "+B.c.aP(a.c,1)},
$S:65}
A.fU.prototype={
$1(a){return t.O.a(a).d},
$S:6}
A.bT.prototype={}
A.cY.prototype={
t(a){return"\u062a\u0639\u0630\u0631 \u0642\u0631\u0627\u0621\u0629 \u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062d\u0645\u0644\u0629 \u062d\u0627\u0644\u064a\u0627\u064b. \u062d\u0627\u0648\u0644 \u062a\u0627\u0646\u064a \u0628\u0639\u062f \u0634\u0648\u064a\u0629."}}
A.h3.prototype={
$1(a){return t.p.a(a).dy!=null},
$S:1}
A.h4.prototype={
$1(a){var s
t.g.a(a)
if(a==null)s=null
else{s=J.a6(a,new A.h5(),t.N)
s=A.p(s,s.$ti.i("t.E"))}return s==null?B.h:s},
$S:28}
A.h5.prototype={
$1(a){return J.q(a)},
$S:5}
A.h2.prototype={
$1(a){t.ck.a(a)
return A.j(a.j(0,"barcode"))+"\x01"+A.j(a.j(0,"name"))},
$S:48}
A.j5.prototype={
$1(a){return B.a.k(t.p.a(a).a).toLowerCase()===this.a},
$S:1}
A.j6.prototype={
$1(a){return A.z(t.p.a(a).b)===this.a},
$S:1}
A.j7.prototype={
$1(a){return A.z(t.p.a(a).ax)===this.a},
$S:1}
A.j8.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.j9.prototype={
$2(a,b){var s=t.bg
s.a(a)
return B.d.R(s.a(b).b,a.b)},
$S:41}
A.ja.prototype={
$1(a){t.p.a(a)
return a.gM()&&!a.ga9()&&this.a.c>=a.gU()},
$S:1}
A.jb.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.R(s.a(b).gU(),a.gU())},
$S:7}
A.j4.prototype={
$1(a){t.G.a(a)
return a.aR(a.c*this.a.a)},
$S:8}
A.hO.prototype={
$1(a){return t.p.a(a).gM()},
$S:1}
A.hP.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.R(s.a(b).gU(),a.gU())},
$S:7}
A.hQ.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return A.iP(s,a)&&A.aQ(s,a.c,a,this.b,this.c,!1)},
$S:1}
A.hR.prototype={
$2(a,b){return A.aI(a)+A.aI(b)},
$S:13}
A.hS.prototype={
$1(a){t.G.a(a)
return a.aR(a.c*this.a.a)},
$S:8}
A.j3.prototype={
$2$generalAcceptedLines(a,b){var s=this
t.L.a(a)
return A.qL(s.c,s.d,s.b,t.g5.a(b),a,s.a,s.e)},
$1(a){return this.$2$generalAcceptedLines(a,null)},
$S:36}
A.j_.prototype={
$1(a){var s
t.bz.a(a)
s=this.a.a
return s<=0?a:A.qQ(a,!0,s)},
$S:35}
A.j2.prototype={
$1(a){var s=this.b.$1(t.bz.a(a)),r=this.a
if(A.mx(s)>A.mx(r.b))r.b=s},
$S:34}
A.j0.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.j1.prototype={
$1(a){return!this.a.h(0,t.p.a(a).a)},
$S:1}
A.jp.prototype={
$1(a){var s
if(!a.ga9())s=a.gM()||a.e==="by_spend"
else s=!1
return s},
$S:1}
A.jn.prototype={
$1(a){var s
t.p.a(a)
s=!1
if(this.a.$1(a))if(A.bV(a))s=!(a.fx==null&&a.fr===!1&&a.gac())
return s},
$S:1}
A.jo.prototype={
$1(a){var s,r
t.O.a(a)
if(a.d){s=this.a
r=this.b
s=A.aQ(a,s.c,s,null,r,!1)&&B.b.u(this.c,new A.jm(a,r))}else s=!1
return s},
$S:6}
A.jm.prototype={
$1(a){var s
t.p.a(a)
s=this.a
return a.fx!=null?A.my(s,a,this.b):A.bW(s,a)},
$S:1}
A.iV.prototype={
$1(a){t.p.a(a)
return A.aQ(this.a,a.c,a,null,this.b,!1)},
$S:1}
A.jh.prototype={
$1(a){var s
t.O.a(a)
if(this.a.h(0,A.nS(a))){s=this.b
s=!A.bW(a,s)&&A.aQ(a,s.c,s,null,this.c,!1)}else s=!1
return s},
$S:6}
A.jc.prototype={
$2(a,b){var s,r
A.aI(a)
t.E.a(b)
s=A.mu(b)
r=b.b
return a+s*(r>0?r:1)},
$S:33}
A.iQ.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.iR.prototype={
$1(a){return A.dD(this.a,A.h(a))},
$S:0}
A.iS.prototype={
$1(a){var s=A.z(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.jq.prototype={
$2(a,b){return A.aI(a)+t.O.a(b).gbG()},
$S:20}
A.jr.prototype={
$1(a){return A.iP(this.a,t.p.a(a))},
$S:1}
A.iD.prototype={
$1(a){return t.p.a(a).gM()},
$S:1}
A.iE.prototype={
$1(a){return A.iP(this.a,t.p.a(a))},
$S:1}
A.iA.prototype={
$2(a,b){var s
A.ao(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.iB.prototype={
$2(a,b){var s=t.E
s.a(a)
return B.c.R(A.mu(s.a(b)),A.mu(a))},
$S:37}
A.iC.prototype={
$1(a){t.G.a(a)
return a.aR(a.c*this.a)},
$S:8}
A.hE.prototype={
$0(){var s,r=this,q=$.hx
$.hx=r.a
try{s=A.qK(r.e,r.f,r.c,r.d,r.b,r.r)
return s}finally{$.hx=q}},
$S:38}
A.hF.prototype={
$0(){return A.d([],t.n)},
$S:58}
A.hG.prototype={
$1(a){return t.p.a(a).gM()},
$S:1}
A.hH.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.c.R(s.a(b).gU(),a.gU())},
$S:7}
A.hI.prototype={
$1(a){return t.p.a(a).gM()},
$S:1}
A.hJ.prototype={
$2(a,b){var s,r=t.p
r.a(a)
r.a(b)
s=B.c.R(b.gU(),a.gU())
return s!==0?s:A.nR(a,b)},
$S:7}
A.hK.prototype={
$1(a){return this.a.h(0,A.h(a))},
$S:0}
A.hL.prototype={
$1(a){t.G.a(a)
return a.aR(a.c*this.a.a)},
$S:8}
A.hM.prototype={
$2(a,b){var s=t.p
s.a(a)
return B.d.R(s.a(b).d,a.d)},
$S:7}
A.hN.prototype={
$1(a){t.G.a(a)
return a.aR(a.c*this.a.a)},
$S:8}
A.hB.prototype={
$1(a){return A.z(A.h(a))},
$S:2}
A.hC.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hD.prototype={
$1(a){return!B.J.h(0,A.h(a))},
$S:0}
A.hy.prototype={
$1(a){return A.z(A.h(a))},
$S:2}
A.hz.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hA.prototype={
$1(a){A.h(a)
return(a==="\u0627\u0643\u0633"||a==="axe")&&!B.a.h(a,"\u0643\u0633\u0628")},
$S:0}
A.iT.prototype={
$1(a){return B.a.h(this.a,A.z(A.h(a)))},
$S:0}
A.iU.prototype={
$1(a){return B.a.h(this.a,A.z(A.h(a)))},
$S:0}
A.hs.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.ht.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hu.prototype={
$1(a){return A.dD(this.a,A.h(a))},
$S:0}
A.iW.prototype={
$1(a){return B.a.k(A.h(a))===this.a},
$S:0}
A.iX.prototype={
$1(a){return A.dD(this.a,A.h(a))},
$S:0}
A.iY.prototype={
$1(a){var s=A.z(A.h(a))
return s.length!==0&&s===this.a},
$S:0}
A.iF.prototype={
$1(a){return t.p.a(a).gac()},
$S:1}
A.iG.prototype={
$0(){return this.a.a},
$S:17}
A.iH.prototype={
$1(a){t.W.a(a)
return B.a.k(a.b)===B.b.gaB(this.a)&&A.ma(a.a,this.b.a,!1,null)},
$S:42}
A.iI.prototype={
$1(a){var s,r
A.h(a)
s=this.a
s=s==null?null:s.a
if(s==null)s=this.b.a
r=B.a.D(a,"name:")?B.a.I(a,5):null
if(r==null)r=this.c.j(0,a)
return A.pY(s,r==null?"":r)},
$S:0}
A.iL.prototype={
$1(a){var s=B.a.D(a,"name:")?B.a.I(a,5):null,r=s==null,q=r?this.a.j(0,a):s
if(q==null)q=""
return new A.F(q,0,1,!0,r?a:"",null,0,0,"","","")},
$S:43}
A.iM.prototype={
$1(a){return this.a.az(a,new A.iN(this.b,a,this.c))},
$S:44}
A.iN.prototype={
$0(){var s,r,q,p,o,n=this.a.j(0,this.b)
if(n==null)return B.l
s=n.e.length!==0?n.bz(""):n
r=A.J(t.N)
for(q=this.c,p=0;p<q.length;++p)if(A.bW(s,q[p])){if(!(p<q.length))return A.b(q,p)
o=q[p].a
r.n(0,o.length!==0?o:"rule_"+p)}return r},
$S:45}
A.iK.prototype={
$2(a,b){var s,r,q,p,o,n=a.ai(!0)
for(s=this.a,r=J.C(s.a),q=this.b;r.l();){p=r.gp()
o=p.c
if(A.aQ(n,o,p,q,s.a,!0)&&!A.aQ(b,o,p,q,s.a,!0))return!0}return!1},
$S:46}
A.iJ.prototype={
$1(a){return A.bW(this.a,t.p.a(a))},
$S:1}
A.jj.prototype={
$1(a){return B.a.k(t.p.a(a).a)===this.a},
$S:1}
A.jk.prototype={
$1(a){var s
t.p.a(a)
if(!A.bW(this.a,a)){s=this.b
s=s.length!==0&&B.b.u(a.Q,new A.ji(s))}else s=!0
return s},
$S:1}
A.ji.prototype={
$1(a){return A.us(this.a,A.h(a))},
$S:0}
A.iy.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.iz.prototype={
$1(a){return B.a.h(" "+this.a+" "," "+A.h(a)+" ")},
$S:0}
A.jd.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jf.prototype={
$1(a){return B.b.u(this.a,new A.jg(A.h(a)))},
$S:0}
A.jg.prototype={
$1(a){return B.a.h(" "+A.h(a)+" "," "+this.a+" ")},
$S:0}
A.je.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.ir.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.hU.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(a.gM()||a.e==="by_spend")if(A.mt(a)){s=a.fx!=null?r.d:null
s=A.aQ(r.b,a.c,a,r.c,s,!1)}return s},
$S:1}
A.hV.prototype={
$1(a){return A.dD(this.a,A.h(a))},
$S:0}
A.hW.prototype={
$1(a){return A.z(A.h(a))===A.z(this.a.a)},
$S:0}
A.i2.prototype={
$1(a){var s,r=this
t.p.a(a)
s=!1
if(a.a!==r.a.a)if(!a.ga9())if(a.gM()||a.e==="by_spend")if(a.fx!=null)s=A.my(r.b,a,r.c)
else s=a.gav()>0&&A.bV(a)&&!A.mr(r.b,a)
return s},
$S:1}
A.i3.prototype={
$1(a){return A.z(A.h(a))===this.a},
$S:0}
A.i4.prototype={
$1(a){return A.dD(this.a,A.h(a))},
$S:0}
A.i5.prototype={
$1(a){A.h(a)
return this.a.h(0,a)||B.a.h(this.b,a)},
$S:0}
A.i6.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u0633\u064a\u062c\u0646\u0627\u0644")||B.a.h(a,"\u0643\u0644\u0648\u0633")},
$S:0}
A.i7.prototype={
$1(a){A.h(a)
return B.a.h(A.z(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f")||B.a.h(A.z(a),"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f")||B.a.h(A.z(a),"nescafe gold")},
$S:0}
A.i8.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.k.h(0,a)},
$S:0}
A.i9.prototype={
$1(a){return!B.K.h(0,A.h(a))},
$S:0}
A.hX.prototype={
$1(a){return this.a.a.h(0,A.h(a))},
$S:0}
A.hY.prototype={
$1(a){return B.b.h(this.a,A.h(a))},
$S:0}
A.hZ.prototype={
$1(a){var s=A.z(A.h(a))
return this.a.h(0,s)||B.a.h(this.b,s)},
$S:0}
A.i_.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.k.h(0,a)},
$S:0}
A.i0.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.k.h(0,a)},
$S:0}
A.i1.prototype={
$1(a){var s
A.h(a)
s=this.a
if(B.b.h(s,a)||B.a.h(this.b,a))return!0
return B.b.u(s,new A.hT(a,this.c))},
$S:0}
A.hT.prototype={
$1(a){return A.qH(A.h(a),this.a,this.b)},
$S:0}
A.it.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.k.h(0,a)},
$S:0}
A.iu.prototype={
$1(a){return!B.K.h(0,A.h(a))},
$S:0}
A.ib.prototype={
$1(a){return A.j(a.L(1))+" "+A.j(a.L(2))},
$S:3}
A.ic.prototype={
$1(a){return A.j(a.L(1))+" "+A.j(a.L(2))},
$S:3}
A.id.prototype={
$1(a){return A.j(a.L(1))+"\u062f\u0631\u0647"+A.j(a.L(2))},
$S:3}
A.ii.prototype={
$1(a){return A.j(a.L(1))+"\u0627\u0643\u0633 "+A.j(a.L(2))},
$S:3}
A.ij.prototype={
$1(a){return A.j(a.L(1))+A.j(a.L(2))+" \u0627\u0643\u0633"+A.j(a.L(3))},
$S:3}
A.ik.prototype={
$1(a){return A.j(a.L(1))+"\u0627\u0643\u0633 "+A.j(a.L(2))},
$S:3}
A.il.prototype={
$1(a){return A.j(a.L(1))+"\u0631\u0632 "+A.j(a.L(2))},
$S:3}
A.im.prototype={
$1(a){return"\u0631\u0632"},
$S:3}
A.io.prototype={
$1(a){return A.j(a.L(1))+"\u0633\u0628\u064a\u062f "+A.j(a.L(2))},
$S:3}
A.ip.prototype={
$1(a){return A.j(a.L(1))+" \u0643\u062c\u0645"},
$S:3}
A.iq.prototype={
$1(a){return A.j(a.L(1))+" \u062c\u0645"},
$S:3}
A.ie.prototype={
$1(a){return A.j(a.L(1))+" \u0645\u0644"},
$S:3}
A.ig.prototype={
$1(a){return A.j(a.L(1))+" \u0644\u062a\u0631"},
$S:3}
A.ih.prototype={
$1(a){return A.j(a.L(1))+" \u0627\u0633\u0628\u0631\u0627\u064a"},
$S:3}
A.hw.prototype={
$1(a){A.h(a)
return a.length>=2&&!B.k.h(0,a)},
$S:0}
A.jl.prototype={
$2(a,b){A.aI(a)
t.G.a(b)
return a+b.d*b.c},
$S:30}
A.iO.prototype={
$1(a){return A.ao(a)>1},
$S:16}
A.iw.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.ix.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.M.prototype={}
A.cZ.prototype={
de(){this.b=!1
this.a.aF(0)},
dv(a,b,c){var s,r,q,p,o
t.L.a(b)
t.gP.a(c)
s=this.a.az(a,new A.ha())
for(r=J.a8(s),q=r.gv(s);q.l();){p=q.gp()
if(p.d2(b)){++this.c
r=A.p(p.b,t.E)
return r}}++this.d
o=c.$0()
q=A.p(b,t.p)
p=A.p(o,t.E)
r.n(s,new A.c5(q,p))
return o}}
A.hb.prototype={
$0(){var s=this.a.$0(),r=t.fO.a(this.b.gdd()),q=s.$ti,p=$.R,o=new A.ae(p,q)
if(p!==B.f)r=p.bb(r,t.z)
s.aZ(new A.bq(o,8,r,null,q.i("bq<1,1>")))
return o},
$S(){return this.c.i("P<0>()")}}
A.ha.prototype={
$0(){return A.d([],t.fs)},
$S:50}
A.c5.prototype={
d2(a){var s,r,q
t.L.a(a)
s=J.a1(a)
r=this.a
if(s.gq(a)!==r.length)return!1
for(q=0;q<r.length;++q)if(r[q]!==s.j(a,q))return!1
return!0}}
A.jx.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j
t.fn.a(a)
s=a.a+1
r=a.b
q=r.a
q=q.length!==0?q:"rule_"+s
if(r.gX()>0)p=" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.B(r.gX())+" \u062c.\u0645]"
else{o=r.ay
p=o>0?" [\u0642\u064a\u0645\u0629 \u0646\u0642\u062f\u064a\u0629: "+B.c.B(o)+" \u062c.\u0645]":""}if(r.gM()){n=r.gU()>0?B.c.B(r.gU()):B.c.B(r.f)
o=r.w
m=o>0?" (\u0633\u0645\u0627\u062d\u064a\u0629 \u062e\u0635\u0645 "+B.c.B(o)+" \u062c.\u0645\u060c \u0623\u064a \u062a\u0642\u0628\u0644 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0628\u0645\u0634\u062a\u0631\u064a\u0627\u062a \u0635\u0627\u0641\u064a\u0629 "+n+" \u062c.\u0645 \u0623\u0648 \u0623\u0643\u062b\u0631)":""
if(r.ga9()&&r.y.length!==0)l="\u0634\u0631\u0627\u0621 \u0628\u0642\u064a\u0645\u0629 \u0625\u062c\u0645\u0627\u0644\u064a\u0629 ("+n+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u062a\u0634\u0645\u0644 \u0645\u0646\u062a\u062c\u0627\u062a ("+B.b.F(r.y," \u0648 ")+") \u0645\u0639\u0627\u064b \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+r.c+"]"
else{if(r.ge9()){o=r.r
o=o!=null&&o>r.f}else o=!1
k=""+n
j=r.c
if(o){o=r.r
o.toString
l="\u0625\u0646\u0641\u0627\u0642 \u0641\u064a \u0627\u0644\u0646\u0637\u0627\u0642 \u0645\u0646 ("+k+" \u062c.\u0645"+m+") \u062d\u062a\u0649 ("+B.c.B(o)+" \u062c.\u0645) \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}else l="\u0625\u0646\u0641\u0627\u0642 \u0628\u0642\u064a\u0645\u0629 ("+k+" \u062c.\u0645"+m+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0623\u0635\u0646\u0627\u0641 ["+j+"]"}}else l="\u0634\u0631\u0627\u0621 ("+r.d+") \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 ["+r.c+"]"
return""+s+'. [\u0645\u0639\u0631\u0641 ID: "'+q+'"] "'+r.b+'" \u2794 \u0627\u0644\u0634\u0631\u0637: '+l+" \u2794 \u0627\u0644\u062c\u0627\u0626\u0632\u0629 \u0627\u0644\u0645\u0633\u062a\u062d\u0642\u0629: ["+r.ax+p+"] (\u0646\u0648\u0639: "+r.at+")"},
$S:51}
A.jy.prototype={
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
A.jz.prototype={
$1(a){var s,r,q,p,o,n,m="branchCode",l="receiptPattern",k="headerKeywords"
t.dj.a(a)
s=a.gbH()
r=a.G(m).length!==0?'\u0643\u0648\u062f: "'+a.G(m)+'", ':""
q=a.G("city").length!==0?'\u0627\u0644\u0645\u062f\u064a\u0646\u0629: "'+a.G("city")+'", ':""
p=a.G("address").length!==0?'\u0627\u0644\u0639\u0646\u0648\u0627\u0646: "'+a.G("address")+'", ':""
if(s!=null)o=s.G("storeId").length!==0||s.G(l).length!==0||A.bi(s.a.j(0,k)).length!==0
else o=!1
n=o?'Store ID: "'+s.G("storeId")+'", \u0646\u0633\u0642 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629/\u0627\u0644\u0628\u0627\u0631\u0643\u0648\u062f: "'+s.G(l)+'", \u0646\u0633\u0642 \u0627\u0644\u0640 POS: "'+s.G("posNumberPattern")+'", \u0627\u0644\u0631\u0642\u0645 \u0627\u0644\u0636\u0631\u064a\u0628\u064a: "'+s.G("taxNumber")+'", \u0627\u0644\u0647\u0627\u062a\u0641: "'+s.G("hotline")+'", \u0643\u0644\u0645\u0627\u062a \u0627\u0644\u0631\u0623\u0633: '+B.b.F(A.bi(s.a.j(0,k)),"/"):""
return'  * \u0641\u0631\u0639 "'+a.G("branchName")+'" ('+a.G("retailChainName")+"): ["+r+q+p+n+"]"},
$S:52}
A.jA.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.jB.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.F.prototype={
gap(){return new A.bE(this.dz(),t.el)},
dz(){var s=this
return function(){var r=0,q=2,p=[],o,n,m,l,k
return function $async$gap(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:k=s.f
if(k==null)k=s.b
k=A.mk([k,s.b],t.i)
k=A.bs(k,k.r,k.$ti.c)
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
return a.b=new A.b_(l,m[1]),1
case 5:r=3
break
case 4:case 1:return 0
case 2:return a.c=p.at(-1),3}}}},
gbP(){var s,r,q,p,o,n,m,l=B.a.k(this.e),k=$.p3().H(l)
if(k==null){s=$.p4()
return s.b.test(l)?this.cj(l):null}s=k.b
if(1>=s.length)return A.b(s,1)
r=s[1]
r.toString
for(q=this.gap(),p=q.$ti,q=new A.aS(q.a(),p.i("aS<1>")),p=p.c;q.l();){o=q.b
if(o==null)o=p.a(o)
n=o.a
m=o.b
if(2>=s.length)return A.b(s,2)
if(s[2]===m&&B.a.a7(r,n))return B.a.K(r,0,r.length-n.length)}return null},
cj(a){var s,r,q,p,o
for(s=this.gap(),r=s.$ti,s=new A.aS(s.a(),r.i("aS<1>")),r=r.c,q=a.length;s.l();){p=s.b
if(p==null)p=r.a(p)
o=p.a
if(p.b==="00"&&q>o.length&&B.a.a7(a,o))return B.a.K(a,0,q-o.length)}return null},
gcK(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=null,c=$.p2().H(B.a.k(A.bN(e.a)))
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
n=A.dK(q)
m=n+2>17
if(o!=null){if(m){if(!e.gap().h(0,new A.b_(p,o)))l=o==="00"&&A.lx(p)>=e.b
else l=!0
return l?new A.bt(q,""):d}for(s=e.gap(),r=s.$ti,s=new A.aS(s.a(),r.i("aS<1>")),r=r.c,k=p.length;s.l();){j=s.b
if(j==null)j=r.a(j)
i=j.a
if(o===j.b&&k>i.length&&B.a.a7(p,i))return new A.bt(q,B.a.K(p,0,k-i.length))}return d}if(m)return e.gap().h(0,new A.b_(p,"00"))?new A.bt(q,""):d
s=p.length
if(s>=4){h=e.cj(p)
if(h!=null)return new A.bt(q,h)}g=17-n-1
if(g>=2&&s>g){f=B.a.I(p,g)
if(e.gap().u(0,new A.fB(f)))return new A.bt(q,B.a.K(p,0,g))}return d},
gaq(){var s=this.b,r=this.c,q=s*r
if(q>0)return q
r=r>0?r:1
if(!(s>0)){q=this.f
s=q==null?0:q}return s*r},
gbG(){var s,r,q,p,o=this,n=o.c
n=n>0?n:1
s=o.gaq()
r=o.r
if(r<=0)return s
q=o.f
if(q!=null){p=o.b
p=q>p&&Math.abs(p+r-q)<1.5}else p=!1
if(p)return s
p=o.b
if(r>=p&&r<s)return B.c.ar(s-r,0,1/0)
if(r<p)return B.c.ar((p-r)*n,0,1/0)
return s},
ak(){var s,r,q,p=this,o=A.K(t.N,t.z)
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
ai(a){var s=null
return this.aH(s,s,s,a,s,s)},
dS(a,b){var s=null
return this.aH(s,s,s,a,b,s)},
bz(a){var s=null
return this.aH(s,s,s,s,a,s)},
dZ(a,b,c,d,e){return this.aH(a,null,b,c,d,e)},
dW(a,b,c,d){return this.aH(a,b,c,d,null,null)},
dX(a,b,c,d){return this.aH(a,b,c,null,d,null)},
gaw(){return this.a},
gb4(){return this.e}}
A.fB.prototype={
$1(a){return B.a.D(t.fz.a(a).a,this.a)},
$S:53}
A.bj.prototype={
ak(){var s,r=this,q=A.K(t.N,t.z)
q.m(0,"isValid",r.a)
q.m(0,"receiptNumber",r.b)
q.m(0,"targetCompanyTotal",r.c)
q.m(0,"receiptDate",r.d)
q.m(0,"receiptTime",r.e)
s=J.a6(r.f,new A.eV(),t.b)
s=A.p(s,s.$ti.i("t.E"))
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
g=!s?A.n8(r):a4.at
s=!s?A.n7(r):a4.ax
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
return A.n6(a2,a4.p1,l,f,a4.k4,a3,h,r,n,a4.id,a4.go,a4.ok,k,a4.dy,a4.fy,a4.fx,a4.fr,q,s,g,a,a0,b,e,d,c,j,a1,a4.k2,a4.R8,o,a4.b,a4.e,m,a4.k1,p,a4.k3,i)},
cv(a){var s=null
return this.N(s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
cz(a,b,c,d){var s=null
return this.N(s,s,a,s,s,s,s,s,b,s,s,s,s,s,s,c,s,s,s,s,d)},
aG(a){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
e1(a,b,c,d,e,f){var s=null
return this.N(s,s,s,s,s,s,s,s,s,a,s,b,c,d,e,s,s,s,s,f,s)},
e0(a,b,c,d,e){var s=null
return this.N(s,s,a,s,s,s,b,s,c,s,s,s,s,s,s,s,s,s,s,d,e)},
dQ(a,b){var s=null
return this.N(s,s,s,s,s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,b,s)},
bA(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s)},
dM(a){var s=null
return this.N(s,s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dP(a,b){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,b,s,s,s,s,s)},
e_(a,b,c,d,e){var s=null
return this.N(s,a,s,s,s,s,s,b,c,s,s,s,s,s,s,d,s,s,e,s,s)},
dU(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,c,s,s)},
cw(a,b,c){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,c)},
dO(a,b){var s=null
return this.N(s,a,s,s,s,s,s,b,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dR(a,b){var s=null
return this.N(s,s,s,s,s,s,s,a,b,s,s,s,s,s,s,s,s,s,s,s,s)},
dL(a){var s=null
return this.N(s,a,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s)},
dV(a,b,c){var s=null
return this.N(s,s,s,s,s,s,s,s,a,s,s,s,s,s,s,b,s,s,s,s,c)},
e3(a,b,c,d,e,f,g,h){var s=null
return this.N(s,s,s,s,s,s,s,s,a,b,c,d,e,s,f,g,s,s,s,s,h)},
e2(a,b,c,d,e,f,g,h){var s=null
return this.N(a,s,s,b,c,d,s,e,f,s,s,s,s,s,s,g,h,s,s,s,s)},
cA(a,b,c,d,e,f,g){var s=null
return this.N(a,s,s,b,c,d,s,s,e,s,s,s,s,s,s,f,g,s,s,s,s)},
dN(a){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s)},
dY(a,b,c,d,e){var s=null
return this.N(a,s,s,b,c,d,s,s,s,s,s,s,s,s,s,s,e,s,s,s,s)},
dT(a,b){var s=null
return this.N(s,s,s,s,s,s,s,s,s,s,s,s,s,s,s,a,s,s,s,s,b)}}
A.eN.prototype={
$1(a){return A.fA(A.T(t.f.a(a),t.N,t.z),this.b,this.a)},
$S:54}
A.eO.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.eP.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eQ.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.eR.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eS.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u064a\u062f\u0648\u064a\u0627\u064b")||B.a.h(a,"\u062e\u0637 \u0627\u0644\u064a\u062f")},
$S:0}
A.eT.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.eU.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eV.prototype={
$1(a){return t.O.a(a).ak()},
$S:55}
A.cf.prototype={}
A.jG.prototype={
$1(a){A.h(a)
return B.a.h(a,"\u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a")||B.a.h(a,"\u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629")||B.a.h(a,"\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629")},
$S:0}
A.jH.prototype={
$1(a){return B.a.k(A.h(a))},
$S:2}
A.jI.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jT.prototype={
$1(a){var s,r
t.O.a(a)
s=a.a.toLowerCase()
if(B.a.h(s,"\u0645\u0627\u0644\u062a\u064a \u0628\u0627\u0643")||B.a.h(s,"\u0645\u0627\u0644\u062a\u0649 \u0628\u0627\u0643"))r=B.a.h(s,"\u0634\u0648\u0643\u0648\u0644")||B.a.h(s,"\u0634\u0643\u0648\u0644")||B.a.h(s,"choc")
else r=!1
if(r&&a.d&&!this.a.h(0,B.a.k(a.e)))if(!B.b.u(B.a6,new A.jE(s)))return a.ai(!1)
return a},
$S:9}
A.jE.prototype={
$1(a){return B.a.h(this.a,A.h(a))},
$S:0}
A.k_.prototype={
$1(a){var s
t.O.a(a)
s=a.a.toLowerCase()
if((B.a.h(s,"\u0643\u0644\u0648\u0631\u0643\u0633")||B.a.h(s,"clorox"))&&a.d)return a.ai(!1)
return a},
$S:9}
A.k0.prototype={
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
if(n||m||l)return a.ai(!1)
if(o)return a.ai(!0)
return a},
$S:9}
A.k1.prototype={
$1(a){return t.O.a(a).d},
$S:6}
A.k2.prototype={
$0(){var s,r,q,p,o=this.a.c
if(o==null){o=A.d([],t.s)
for(s=this.b,r=s.length,q=0;q<s.length;s.length===r||(0,A.r)(s),++q){p=s[q]
if(B.a.k(p.b).length!==0)o.push(p.a)}o=A.nn(o)}return o},
$S:57}
A.k3.prototype={
$1(a){return t.E.a(a).a.gM()},
$S:116}
A.k4.prototype={
$2(a,b){var s
A.ao(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.k5.prototype={
$2(a,b){var s
A.ao(a)
s=t.E.a(b).b
return a+(s>0?s:1)},
$S:10}
A.jJ.prototype={
$1(a){return t.O.a(a).d},
$S:6}
A.jK.prototype={
$2(a,b){return A.ao(a)+A.d_(t.O.a(b))},
$S:59}
A.jL.prototype={
$1(a){var s,r,q,p,o
t.O.a(a)
s=B.a.k(a.e)
if(s.length!==0){r=A.nQ(s,this.a.a)
if(r==null)return a
return a.dS(!0,A.qR(a.a,r))}if(!a.d){q=this.c
p=q.b
if(p===q){o=q.c.$0()
if(q.b!==q)A.b9(new A.cO("Local '' has been assigned during initialization."))
q.b=o
q=o}else q=p
q=A.fe(a.a,this.b,!1,!1,q).length!==0}else q=!1
if(q)return a.ai(!0)
return a},
$S:9}
A.jM.prototype={
$1(a){return t.O.a(a).d},
$S:6}
A.jN.prototype={
$2(a,b){A.aI(a)
t.O.a(b)
return a+b.b*b.c},
$S:20}
A.jF.prototype={
$0(){var s,r,q=this,p=q.b
if(p.length===0)p=null
else{s=q.c
r=A.o_(A.nZ(A.o2(q.a.b.b),p),s)
p=r==null?A.o_(A.nZ(A.o3(q.d),p),s):r}return p},
$S:60}
A.jO.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.jP.prototype={
$1(a){A.h(a)
return!B.a.h(a,"\u0641\u0631\u0639")&&!B.a.h(a,"\u0627\u0644\u0641\u0631\u0648\u0639")},
$S:0}
A.jQ.prototype={
$1(a){return B.a.k(A.h(a)).toLowerCase()},
$S:2}
A.jR.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.jS.prototype={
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
A.jU.prototype={
$1(a){var s,r=A.h(a).toLowerCase(),q=!0
if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0629 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629"))if(!B.a.h(r,"\u0633\u0644\u0633\u0644\u0647 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647")){if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636"))if(!B.a.h(r,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644\u0647 \u0628\u0627\u0644\u0639\u0631\u0636"))s=B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")&&!B.a.h(r,"\u0623\u0642\u0644 \u0645\u0646")||B.a.h(r,"\u0641\u0631\u0639 \u063a\u064a\u0631 \u0645\u0639\u062a\u0645\u062f")
else s=q
else s=q
q=s}return!q},
$S:0}
A.jV.prototype={
$1(a){return t.p.a(a).gM()},
$S:1}
A.jW.prototype={
$1(a){return t.p.a(a).gU()},
$S:27}
A.jX.prototype={
$2(a,b){var s
A.aI(a)
A.aI(b)
if(b>0)s=a<=0||b<a
else s=!1
return s?b:a},
$S:13}
A.jY.prototype={
$1(a){return t.E.a(a).e},
$S:62}
A.jZ.prototype={
$2(a,b){return A.aI(a)+t.E.a(b).d},
$S:33}
A.k7.prototype={
$1(a){return a===B.c.aM(a)?B.d.t(B.c.B(a)):B.c.aP(a,2)},
$S:63}
A.k6.prototype={
$1(a){var s
A.h(a)
if(!(B.a.h(a,"\u0634\u0631\u0637 \u0639\u0631\u0636")||B.a.h(a,"\u0627\u0644\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0633\u062a\u0648\u0641\u0649")||B.a.h(a,"\u0642\u0637\u0639\u0629 \u0641\u0642\u0637")||B.a.h(a,"\u0642\u0637\u0639\u062a\u064a\u0646")||B.a.h(a,"\u0634\u0631\u0627\u0621 2")||B.a.h(a,"\u063a\u064a\u0631 \u0645\u0634\u0645\u0648\u0644")))s=!(this.a&&A.rb(a))
else s=!1
return s},
$S:0}
A.jC.prototype={
$2(a,b){A.aI(a)
t.O.a(b)
return a+b.b*b.c},
$S:20}
A.jD.prototype={
$1(a){t.O.a(a)
return a.b>0&&a.c>0},
$S:6}
A.d4.prototype={}
A.k8.prototype={
af(){return this.ej()},
ej(){var s=0,r=A.as(t.aj),q,p=2,o=[],n=this,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1
var $async$af=A.at(function(b2,b3){if(b2===1){o.push(b3)
s=p}for(;;)switch(s){case 0:a9={}
b0=new A.bA()
$.cb()
b0.aC()
d=n.a
s=3
return A.X(d.$0(),$async$af)
case 3:m=b3
if(b0.b==null)b0.b=$.cl.$0()
a9.a=!1
l=new A.kf(a9,n)
s=4
return A.X(l.$1(m.f),$async$af)
case 4:k=b3
c=J.bw(k)&&a9.a?B.av:B.A
s=J.aa(k)&&A.fz(0,b0.gcC(),0).a>=25e6?5:7
break
case 5:d=A.d([],t.Y)
for(b=J.n5(k,5),a=b.$ti,b=new A.a5(b,b.gq(0),a.i("a5<t.E>")),a0=t.N,a1=t.z,a=a.i("t.E");b.l();){a2=b.d
if(a2==null)a2=a.a(a2)
d.push(A.a0(["name",a2.a,"price",a2.b,"ref",A.lx(B.c.aP(a2.c,2)),"by",a2.d],a0,a1))}c=A.a0(["flags",d,"reread",!1,"used","skipped_slow","first_scan_ms",b0.gaI()],a0,a1)
s=6
break
case 7:s=J.aa(k)?8:9
break
case 8:a3=new A.bA()
a3.aC()
j="original"
i=B.n
h=""
p=11
s=14
return A.X(d.$1$extraPrompt(A.qo(k)),$async$af)
case 14:g=b3
s=15
return A.X(l.$1(g.f),$async$af)
case 15:i=b3
if(A.qn(i,k,g)){j="reread"
m=g.cv(m.Q+g.Q)}p=2
s=13
break
case 11:p=10
b1=o.pop()
f=A.aW(b1)
e=J.q(f)
h=J.V(e)>150?J.m2(e,0,150):e
s=13
break
case 10:s=2
break
case 13:d=t.N
b=t.z
a=A.K(d,b)
a0=A.d([],t.Y)
for(a1=J.n5(k,5),a2=a1.$ti,a1=new A.a5(a1,a1.gq(0),a2.i("a5<t.E>")),a2=a2.i("t.E");a1.l();){a5=a1.d
if(a5==null)a5=a2.a(a5)
a0.push(A.a0(["name",a5.a,"price",a5.b,"ref",A.lx(B.c.aP(a5.c,2)),"by",a5.d],d,b))}a.m(0,"flags",a0)
a.m(0,"reread",!0)
a.m(0,"used",j)
a.m(0,"flags_after",J.V(i))
a.m(0,"ms",a3.gaI())
if(J.V(h)!==0)a.m(0,"error",h)
c=a
case 9:case 6:d=n.c
s=16
return A.X(d.$1(m.f),$async$af)
case 16:b=m
a=n.d
a0=a.$0()
a1=n.e
a2=!1
if(A.rf(m,a1)!==!1){a5=m.d
a1=a1.b
a6=a1.j(0,"startDate")
a6=typeof a6=="number"?A.cF(B.c.B(a6)):null
a1=a1.j(0,"endDate")
a1=typeof a1=="number"?A.cF(B.c.B(a1)):null
if(A.uQ(a5,a6,a1)!==!1)a1=m.a||A.uG(m.z)
else a1=a2}else a1=a2
a2=n.f.$0()
a7=A.rr(J.aa(k),a0,a2,A.fz(0,b0.gcC(),0),a1,b)
if(a7==null){q=new A.d4(m,c,B.A)
s=1
break}s=17
return A.X(A.cm(a,m,new A.kd(l),d,new A.ke(n),a7),$async$af)
case 17:a8=b3
q=new A.d4(a8.a,c,a8.b)
s=1
break
case 1:return A.aq(q,r)
case 2:return A.ap(o.at(-1),r)}})
return A.ar($async$af,r)}}
A.kf.prototype={
cW(a){var s=0,r=A.as(t.ev),q,p=this,o,n
var $async$$1=A.at(function(b,c){if(b===1)return A.ap(c,r)
for(;;)switch(s){case 0:s=3
return A.X(p.b.b.$1(a),$async$$1)
case 3:o=c
n=o==null
if(n)p.a.a=!0
q=n?B.n:o
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$1,r)},
$1(a){return this.cW(t.a.a(a))},
$S:64}
A.ke.prototype={
$0(){return this.a.a.$2$extraPrompt$second("\u0642\u0631\u0627\u064a\u0629 \u062a\u0627\u0646\u064a\u0629 \u0645\u0633\u062a\u0642\u0644\u0629 \u0644\u0646\u0641\u0633 \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629: \u0627\u0642\u0631\u0627 \u062c\u062f\u0648\u0644 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0645\u0646 \u0623\u0648\u0644 \u0633\u0637\u0631 \u0644\u0622\u062e\u0631 \u0633\u0637\u0631.",!0)},
$S:15}
A.kd.prototype={
$1(a){return this.cV(t.a.a(a))},
cV(a){var s=0,r=A.as(t.y),q,p=this,o
var $async$$1=A.at(function(b,c){if(b===1)return A.ap(c,r)
for(;;)switch(s){case 0:o=J
s=3
return A.X(p.a.$1(a),$async$$1)
case 3:q=o.aa(c)
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$1,r)},
$S:66}
A.kc.prototype={
$1(a){var s=A.f("[\\s\u0640]",!0,!1)
s=A.n(a,s,"")
s=A.n(s,"\u0623","\u0627")
s=A.n(s,"\u0625","\u0627")
s=A.n(s,"\u0629","\u0647")
return A.n(s,"\u0649","\u064a")},
$S:2}
A.k9.prototype={
$1(a){return this.a.$1(A.h(a))},
$S:2}
A.ka.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.kb.prototype={
$1(a){var s
A.h(a)
s=this.a
return B.a.h(s,a)||B.a.h(a,s)},
$S:0}
A.kg.prototype={
ef(a,b){var s=A.d([],t.s)
if(!this.b)s.push(a)
s.push(b)
return new A.w(s,t.Q.a(new A.kn()),t.U).F(0,"\n\n")}}
A.kh.prototype={
$1(a){var s,r,q,p
t.cs.a(a)
for(s=a.length,r=this.a,q=0;q<a.length;a.length===s||(0,A.r)(a),++q){p=B.a.k(a[q])
if(p.length!==0)r.n(0,p)}},
$S:67}
A.ki.prototype={
$1(a){var s=t.D.a(a).b.j(0,"isAllBranches")
return A.cw(s==null?!0:s)},
$S:14}
A.kj.prototype={
$1(a){return t.p.a(a).gM()},
$S:1}
A.kk.prototype={
$1(a){return t.p.a(a).gU()},
$S:27}
A.kl.prototype={
$2(a,b){var s
A.aI(a)
A.aI(b)
if(b>0)s=a<=0||b<a
else s=!1
return s?b:a},
$S:13}
A.kn.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.km.prototype={
$0(){var s=this.a,r=this.b.gbw()
return s<r.length?r[s]:""},
$S:17}
A.b6.prototype={
gcO(){var s=this.b.j(0,"targetCompany")
return A.h(s==null?"":s)},
gaL(){var s=A.E(this.b.j(0,"minimumSpend"))
if(s==null)s=null
return s==null?0:s},
gbJ(){var s=this.b.j(0,"retailChainName")
return A.j(s==null?"":s)},
gdI(){var s,r=this,q=r.d
if(q===$){s=A.nX(r.b.j(0,"branchIds"))
r.d!==$&&A.lY()
r.d=s
q=s}return q},
gbw(){var s,r=this,q=r.e
if(q===$){s=A.nX(r.b.j(0,"branchNames"))
r.e!==$&&A.lY()
r.e=s
q=s}return q},
gcJ(){var s=this.b.j(0,"multiplierBasis")
return A.j(s==null?"both":s)},
gbE(){var s=A.E(this.b.j(0,"maxChancesPerReceipt"))
s=s==null?null:B.c.B(s)
return s==null?0:s},
gbQ(){var s=this.b,r=s.j(0,"spendLadderMode")
return A.dF(r==null?s.j(0,"spend_ladder_mode"):r)},
gco(){var s=this.b
return J.I(s.j(0,"allowComplementaryReceipts"),!0)||J.I(s.j(0,"allow_complementary_receipts"),!0)},
$iko:1}
A.ks.prototype={
$1(a){return A.ro(this.a,t.D.a(a))},
$S:14}
A.kp.prototype={
$1(a){return t.p.a(a).gM()},
$S:1}
A.kq.prototype={
$1(a){var s
t.O.a(a)
s=a.f
if(s==null)s=0
return s>a.b+0.01},
$S:6}
A.kr.prototype={
$1(a){return A.rp(this.a,t.O.a(a))},
$S:6}
A.ce.prototype={}
A.eZ.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.f_.prototype={
$1(a){return J.bw(t.L.a(a))},
$S:69}
A.f0.prototype={
$0(){var s=this.a.as,r=this.b
if(!(r<s.length))return A.b(s,r)
return new A.aD(B.a.k(s[r]),this.c)},
$S:70}
A.aD.prototype={
gaw(){return this.a},
gb4(){return this.b}}
A.bO.prototype={}
A.fd.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fr.prototype={
$1(a){var s=t.u.a(a).b
if(0>=s.length)return A.b(s,0)
s=s[0]
s.toString
return B.a.D(s,this.a)},
$S:71}
A.f7.prototype={
$1(a){var s
A.h(a)
if(a!==this.a){s=this.b
s=A.fs(s,a)||A.fx(s,a)}else s=!1
return s},
$S:0}
A.fa.prototype={
$1(a){var s
A.h(a)
s=$.a4()
return!s.b.test(a)},
$S:0}
A.fb.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.b(s,r)
return a===s[r]},
$S:0}
A.fc.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a4()
r=!s.b.test(a)&&B.a.D(a,r)}else r=!1
return r},
$S:0}
A.f8.prototype={
$1(a){var s
A.h(a)
s=$.a4()
return!s.b.test(a)},
$S:0}
A.fq.prototype={
$2(a,b){var s,r,q
t.r.a(a)
for(s=0;s<a.length;++s){r=!1
if(s!==b){q=a[s]
if(q.length>=3){r=$.a4()
r=!r.b.test(q)}}if(r)return!0}return!1},
$S:72}
A.fm.prototype={
$1(a){var s
A.h(a)
s=$.a4()
return!s.b.test(a)},
$S:0}
A.fn.prototype={
$1(a){var s=this.a,r=this.b
if(!(r<s.length))return A.b(s,r)
return a===s[r]},
$S:0}
A.fp.prototype={
$1(a){var s
if(a.length>=5){s=$.a4()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.fo.prototype={
$1(a){var s,r=this.a
if(a.length>r.length){s=$.a4()
r=!s.b.test(a)&&B.a.D(a,r)}else r=!1
return r},
$S:0}
A.f9.prototype={
$1(a){var s
if(this.a)s=a==="\u0642\u0637\u0639\u0647"||a==="\u0642\u0637\u0639"
else s=a==="\u0642"
return s},
$S:0}
A.ft.prototype={
$1(a){return B.a.a7(A.h(a),"#")},
$S:0}
A.fu.prototype={
$1(a){var s
A.h(a)
if(a.length>=3){s=$.a4()
s=!s.b.test(a)}else s=!1
return s},
$S:0}
A.fv.prototype={
$1(a){return a===this.a},
$S:0}
A.fl.prototype={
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
B.b.an(r)
return r},
$S:73}
A.ff.prototype={
$1(a){return A.ma(this.a,a,!1,this.b)},
$S:0}
A.fg.prototype={
$1(a){return A.ma(this.a,a,!0,this.b)},
$S:0}
A.fh.prototype={
$1(a){return A.pT(this.a,a)},
$S:0}
A.fi.prototype={
$1(a){return A.pS(this.a,a)},
$S:0}
A.fj.prototype={
$1(a){return A.pZ(this.a,a)},
$S:0}
A.fk.prototype={
$1(a){return A.pX(this.a,a)},
$S:0}
A.fy.prototype={}
A.lf.prototype={
$1(a){A.ao(a)
return!$.cC().h(0,a)},
$S:16}
A.lZ.prototype={
$1(a){var s=a.b
if(1>=s.length)return A.b(s,1)
s=s[1]
s.toString
return s},
$S:3}
A.lt.prototype={
$1(a){var s,r,q
for(s=this.a,r=s.length,q=0;q<r;++q)if(s[q]!==q<a)return!1
return!0},
$S:16}
A.lu.prototype={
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
n=new A.lv(o,c6,c7,c8,c9,d0,d1)
m=c7===0
if(m&&r>3){l=A.ot(s)
k=A.ot(c6.e)
if(l!=null&&k!=null&&l.length===k.length){j=A.dB(l,k,!1)
if(j<=1){r=j===0
n.$6$isOwn$lineWords$nameWords$sameButVowels(0,r?0:j+0.25,!0,3,3,r)}}}if(A.dy(q)){for(s=c6.e,r=o.length,m=q+"#",i=c6.f.b,h=c7>=2,g=q.length,f=g>=2,e=c6.r>=16,++g,d=0;d<s.length;++d){if(!(d<r))return A.b(o,d)
if(o[d])continue
c=s[d]
if(c===q||c===m)n.$3$sameButVowels(d,0,!0)
else if(p&&i&&h&&f&&e&&c.length===g&&!B.a.a7(c,"#")&&B.a.D(c,q))n.$2(d,0.5)}return}if(!p){r=c7+1
if(!(r<s.length))return A.b(s,r)
r=A.dy(s[r])}else r=!0
if(r)b=null
else{r=c7+1
if(!(r<s.length))return A.b(s,r)
b=s[r]}for(r=c6.e,i=b!=null,h=c7>0,g=q.length,f=g>4,e=o.length,c=c6.w,a=c6.x,a0=c9>=1,a1=d0>=2,a2=c6.r,a3=a2>=16,a4=c6.y,a5=g===3,a6=g===1,a7=c9>=2,a2=a2>=17,a8=g>=6,a9=c7+2,d=0;d<r.length;++d){if(!(d<e))return A.b(o,d)
if(o[d]||A.dy(r[d]))continue
b0=!1
if(m)if(d!==0)b0=!(c&&d===1)
if(b0)continue
if(!(d<r.length))return A.b(r,d)
b1=r[d]
b0=b1.length
b2=b0>=3&&!a.h(0,b1)
b3=q===b1
if(b3)n.$4$isOwn$sameButVowels(d,0,b2,!0)
else{l=f&&B.a.D(q,"\u0627\u0644")?B.a.I(q,2):q
k=b0>4&&B.a.D(b1,"\u0627\u0644")?B.a.I(b1,2):b1
b4=A.dB(l,k,!1)
b5=l.length
b6=k.length
b7=b5<b6
b8=b7?b5:b6
if(b8<=3)b8=0
else if(b8===4)b8=0.5
else if(b8<=7)b8=1
else b8=b8<=9?1.5:2
if(b4<=b8)n.$4$isOwn$sameButVowels(d,b4,b2,l===k||A.op(l)===A.op(k))
if(p&&a0&&a1&&a3&&b0>3&&a4.$1(d)){if(0>=g)return A.b(q,0)
b9=q.charCodeAt(0)
if(a6&&d1&&!B.b8.h(0,b1)&&B.a.D(b1,q)&&!$.cC().h(0,b9))n.$2(d,0.5)
if(a5){if(0>=b0)return A.b(b1,0)
b8=b9!==b1.charCodeAt(0)&&!$.cC().h(0,b9)&&B.a.K(b1,1,3)===B.a.I(q,1)}else b8=!1
if(b8)n.$2(d,1)}b8=!1
if(p)if(a7)b6=(b5===2||b5===3)&&a2&&b6>b5&&B.a.D(k,B.a.K(l,0,b5-1))&&!B.a.D(k,l)
else b6=b8
else b6=b8
if(b6)n.$2(d,1)
if(h&&b7)if(b5>=3){c0=A.dB(l,k,!0)
if(b5>=6)b6=1
else b6=b5===5?0.5:0
if(c0<=b6){b5=b2&&b5>=4
n.$3$isOwn(d,c0+0.1,b5)}}else if(p&&b5===2&&a2&&B.a.D(k,l))n.$2(d,0.5)}b5=d+1
if(b5<r.length){if(!(b5<e))return A.b(o,b5)
b6=!o[b5]&&!A.dy(r[b5])}else b6=!1
if(b6){if(!(b5<r.length))return A.b(r,b5)
c1=b1+r[b5]
if(a8){c2=A.dB(q,c1,!1)
if(c2<=1)n.$4$isOwn$nameWords(d,c2+0.25,!0,2)}if(i&&c1.length>=6&&g+b.length>=6){c3=A.dB(q+b,c1,!1)
if(c3>0&&c3<=1)n.$5$isOwn$lineWords$nameWords(d,c3+0.25,!0,2,2)}}if(i&&!b3&&b0>=5&&g+b.length>=5){c4=q+b
c5=A.dB(c4,b1,!1)
if(c5<=(c4.length>=8?1:0.5))n.$4$isOwn$lineWords(d,c5+0.25,b2,2)
else if(a9===s.length&&B.a.D(b1,c4))n.$3$lineWords(d,0.5,2)}}},
$S:74}
A.lv.prototype={
$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,f){var s,r,q=this,p=q.a,o=a+e
B.b.cF(p,a,o,!0)
s=c?1:0
r=q.r&&f
q.b.$5(q.c+d,q.d+b,q.e+s,q.f+e,r)
B.b.cF(p,a,o,!1)},
$2(a,b){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,!1)},
$3$sameButVowels(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,1,1,c)},
$4$isOwn$sameButVowels(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,d)},
$3$isOwn(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,1,!1)},
$4$isOwn$nameWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,1,d,!1)},
$5$isOwn$lineWords$nameWords(a,b,c,d,e){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,e,!1)},
$4$isOwn$lineWords(a,b,c,d){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,c,d,1,!1)},
$3$lineWords(a,b,c){return this.$6$isOwn$lineWords$nameWords$sameButVowels(a,b,!1,c,1,!1)},
$S:75}
A.ju.prototype={
gbO(){return this.a.length<=120||this.b.length<=300?this.b.length:40},
em(a){var s,r,q,p,o
t.cs.a(a)
s=this.b
r=A.cP(s,A.x(s).c)
s=A.d([],t.s)
for(q=a.length,p=0;p<a.length;a.length===q||(0,A.r)(a),++p){o=a[p]
if(r.h(0,o))s.push(o)}return s},
dJ(a){var s=this.b,r=s.length
if(r===0)return'\u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0627\u0644\u0623\u0635\u0646\u0627\u0641 \u0627\u0644\u0645\u0634\u062a\u0631\u0627\u0629\u060c \u0648\u0642\u0645 \u0628\u062a\u0635\u0641\u064a\u062a\u0647\u0627 \u0644\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0634\u0631\u0643\u0629 "'+a+'" \u0641\u0642\u0637 \u0648\u062c\u0645\u0639 \u0623\u0633\u0639\u0627\u0631\u0647\u0627.'
if(this.a.length<=120)return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0641\u064a \u0647\u0630\u0627 \u0627\u0644\u0639\u0631\u0636 \u0647\u064a: ["+B.b.F(s,"\u060c ")+']. \u064a\u062c\u0628 \u0623\u0646 \u062a\u062d\u062a\u0648\u064a \u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0639\u0644\u0649 \u0648\u0627\u062d\u062f \u0623\u0648 \u0623\u0643\u062b\u0631 \u0645\u0646 \u0647\u0630\u0647 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u062d\u062f\u062f\u0629\u060c \u0648\u064a\u062a\u0645 \u0627\u062d\u062a\u0633\u0627\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0623\u0633\u0639\u0627\u0631 \u0645\u0646\u062a\u062c\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0627\u0644\u0645\u0634\u0645\u0648\u0644\u0629 \u0628\u0627\u0644\u0639\u0631\u0636.'
return"\u062a\u0646\u0628\u064a\u0647 \u062e\u0627\u0635 \u0628\u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u0645\u0634\u0631\u0648\u0637\u0629 \u0628\u0627\u0644\u0639\u0631\u0636: \u0627\u0644\u0639\u0631\u0636 \u064a\u0634\u0645\u0644 "+r+' \u0635\u0646\u0641\u0627\u064b \u0645\u0639\u062a\u0645\u062f\u0627\u064b \u0644\u0634\u0631\u0643\u0629 "'+a+'" (\u0645\u062b\u0644: '+A.ek(s,0,A.bv(this.gbO(),"count",t.S),A.x(s).c).F(0,"\u060c ")+'... \u0625\u0644\u062e). \u0627\u0628\u062d\u062b \u0639\u0646 \u0643\u0627\u0641\u0629 \u0623\u0635\u0646\u0627\u0641 \u0648\u0639\u0644\u0627\u0645\u0627\u062a \u0634\u0631\u0643\u0629 "'+a+'" \u0628\u0627\u0644\u0641\u0627\u062a\u0648\u0631\u0629 \u0648\u0627\u062d\u0633\u0628 \u0625\u062c\u0645\u0627\u0644\u064a (targetCompanyTotal) \u0628\u0646\u0627\u0621\u064b \u0639\u0644\u0649 \u0627\u0644\u0645\u0646\u062a\u062c\u0627\u062a \u0627\u0644\u062a\u0627\u0628\u0639\u0629 \u0644\u0644\u0634\u0631\u0643\u0629.'}}
A.jw.prototype={
$1(a){return B.a.k(A.h(a)).length===0},
$S:0}
A.jv.prototype={
$1(a){return t.eM.a(a).a.length===0},
$S:76}
A.eX.prototype={
$0(){return A.pH(this.a)},
$S:17}
A.eW.prototype={
$1(a){A.h(a)
return a.length!==0&&!B.b4.h(0,a)},
$S:0}
A.f1.prototype={
$1(a){return t.k.a(a).b===this.a},
$S:11}
A.f2.prototype={
$1(a){return B.a.h(this.a,t.k.a(a).b)},
$S:11}
A.f3.prototype={
$2(a,b){var s=t.k
s.a(a)
return B.d.R(s.a(b).b.length,a.b.length)},
$S:78}
A.f4.prototype={
$1(a){return t.k.a(a).b.length===this.a},
$S:11}
A.f5.prototype={
$1(a){var s
A.h(a)
s=this.a
return a.length>s.length&&A.pK(s,a)&&!B.a.h(this.b,a)},
$S:0}
A.lG.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.ai(a,b,c),m=this.a
if(m!=null&&n.a8(m)){s=A.aj(m)
if(a!==s){r=A.ai(s,b,c)
q=A.ai(A.aj(m),A.aP(m),A.aO(m))
m=this.b
p=m!=null?A.ai(A.aj(m),A.aP(m),A.aO(m)):A.ai(2100,1,1)
o=new A.ak(Date.now(),0,!1).ah(864e8)
if(!r.a8(q)&&!r.Z(p)&&!r.Z(o))return r}}return n},
$S:24}
A.lH.prototype={
$3(a,b,c){var s,r,q,p,o,n=A.ai(a,b,c),m=this.a
if(m!=null&&n.a8(m)){s=A.aj(m)
if(a!==s){r=A.ai(s,b,c)
q=A.ai(A.aj(m),A.aP(m),A.aO(m))
m=this.b
p=m!=null?A.ai(A.aj(m),A.aP(m),A.aO(m)):A.ai(2100,1,1)
o=new A.ak(Date.now(),0,!1).ah(864e8)
if(!r.a8(q)&&!r.Z(p)&&!r.Z(o))return r}}return n},
$S:24}
A.lI.prototype={
$1(a){return B.a.ba(B.d.t(a),2,"0")},
$S:80}
A.kz.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.kx.prototype={
$1(a){var s,r=this,q=A.aX(B.a.k(a),!0).toUpperCase()
if(A.o0(q)&&!B.b.h(r.a,q))B.b.n(r.a,q)
s=A.ry(q)
if(A.o0(s)&&!B.b.h(r.a,s))B.b.n(r.a,s)},
$S:81}
A.kw.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:2}
A.ky.prototype={
$1(a){return A.h(a).toUpperCase()},
$S:2}
A.Z.prototype={
gcI(){var s,r=this.e
if(r==="voucher")return!0
if(r==="product")return!1
s=this.b.toLowerCase()
if(this.d>0)r=B.a.h(s,"\u0641\u0648\u0627\u062a\u0634\u0631")||B.a.h(s,"\u0641\u0648\u062a\u0634\u0631")||B.a.h(s,"\u0642\u0633\u064a\u0645\u0629")||B.a.h(s,"\u0642\u0633\u0627\u0626\u0645")||B.a.h(s,"\u0643\u0627\u0631\u062a \u0645\u0634\u062a\u0631\u064a\u0627\u062a")||B.a.h(s,"\u0643\u0648\u0628\u0648\u0646")||B.a.h(s,"voucher")||B.a.h(s,"coupon")
else r=!1
return r},
aR(a){var s=this
return new A.Z(s.a,s.b,a,s.d,s.e,s.f)}}
A.bg.prototype={
gbF(){var s,r=this
if(r.b==="voucher"){s=r.d
return s>0?s:r.w}return r.r==="voucher"?r.w:0}}
A.h6.prototype={}
A.h7.prototype={
$1(a){var s
t.g.a(a)
if(a==null)s=null
else{s=J.a6(a,new A.h8(),t.N)
s=s.P(0,s.$ti.i("i(t.E)").a(new A.h9()))
s=A.p(s,s.$ti.i("e.E"))}return s==null?B.h:s},
$S:28}
A.h8.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.h9.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.fZ.prototype={}
A.h_.prototype={
$1(a){var s=a==null?null:B.a.k(J.q(a))
return s==null?"":s},
$S:5}
A.h0.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.eY.prototype={}
A.L.prototype={
gav(){var s,r=this.dy
r=r==null?null:r.c
if(r==null){r=this.Q
s=A.x(r)
s=new A.w(r,s.i("i(1)").a(new A.ho()),s.i("w<1>")).gq(0)
r=s}return r},
gb9(){var s,r=this.dy
r=r==null?null:r.d
if(r==null){r=this.as
s=A.x(r)
s=new A.w(r,s.i("i(1)").a(new A.hp()),s.i("w<1>")).gq(0)
r=s}return r},
gac(){return this.gav()>0||this.gb9()>0},
gM(){var s=this.e,r=!0
if(s!=="by_spend")if(s!=="combo_spend")s=s!=="by_quantity"&&this.f>0
else s=r
else s=r
return s},
ge9(){if(this.gM()){var s=this.r
s=s!=null&&s>this.f}else s=!1
return s},
gU(){return this.gM()?B.c.ar(this.f-this.w,0,1/0):0},
ga9(){if(this.e!=="combo_spend")var s=this.x==="AND"&&this.y.length>1
else s=!0
return s},
gX(){var s,r=this.cy
if(r.length!==0){s=A.x(r)
return new A.w(r,s.i("i(1)").a(new A.hq()),s.i("w<1>")).W(0,0,new A.hr(),t.i)}return this.ay}}
A.ho.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.hp.prototype={
$1(a){return B.a.k(A.h(a)).length!==0},
$S:0}
A.hq.prototype={
$1(a){return t.G.a(a).gcI()},
$S:23}
A.hr.prototype={
$2(a,b){A.aI(a)
t.G.a(b)
return a+(b.gcI()?b.d*b.c:0)},
$S:30}
A.hc.prototype={
$1(a){var s,r,q,p,o,n=null,m="imageUrl",l=A.T(t.f.a(a),t.N,t.z),k=l.j(0,"giftId")
k=k==null?n:J.q(k)
if(k==null)k=""
s=l.j(0,"giftName")
s=s==null?n:J.q(s)
if(s==null)s=""
r=A.E(l.j(0,"quantity"))
r=r==null?n:B.c.B(r)
if(r==null)r=1
q=A.E(l.j(0,"unitValue"))
if(q==null)q=n
if(q==null)q=0
p=l.j(0,"giftType")
p=p==null?n:J.q(p)
if(p==null)p="product"
o=A.mJ(l.j(0,m))
return new A.Z(k,s,r,q,p,(o==null?n:o.length!==0)===!0?A.h(l.j(0,m)):n)},
$S:83}
A.hd.prototype={
$1(a){return t.G.a(a).a.length!==0},
$S:23}
A.he.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.hg.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hh.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.hi.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hj.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.hk.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hl.prototype={
$1(a){return B.a.k(J.q(a))},
$S:5}
A.hm.prototype={
$1(a){return A.h(a).length!==0},
$S:0}
A.hn.prototype={
$1(a){var s,r,q,p,o,n,m=null,l=A.T(t.f.a(a),t.N,t.z),k=l.j(0,"kind"),j=(k==null?m:J.q(k))==="gift"?"gift":"voucher"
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
if(l!=null)B.c.B(l)
return new A.bg(k,j,s,r,q,p,o,n)},
$S:84}
A.hf.prototype={
$1(a){var s
t.bG.a(a)
if(a.b==="gift")s=a.e.length!==0||a.f.length!==0
else s=a.gbF()>0||a.c.length!==0
return s},
$S:85}
A.lq.prototype={
$1(a){return this.a.$1(A.h(a))},
$S:2}
A.lb.prototype={
$1(a){var s=t.N
return A.nt(this.a.$1(A.h(a)).cP(new A.la(),s),s)},
$S:86}
A.la.prototype={
$1(a){return A.h(a)},
$S:2}
A.lo.prototype={
$2(a,b){return this.cX(a,t.x.a(b))},
cX(a,b){var s=0,r=A.as(t.B),q,p=this,o,n
var $async$$2=A.at(function(c,d){if(c===1)return A.ap(d,r)
for(;;)switch(s){case 0:o=A
n=B.e
s=3
return A.X(A.oS(A.l9(p.a.call(null,a,B.e.V(b,null))),t.N),$async$$2)
case 3:q=o.qC(n.a3(d,null))
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$2,r)},
$S:22}
A.lm.prototype={
$2(a,b){var s=0,r=A.as(t.N),q,p=this
var $async$$2=A.at(function(c,d){if(c===1)return A.ap(d,r)
for(;;)switch(s){case 0:s=3
return A.X(A.oS(A.l9(p.a.call(null,a,b)),t.N),$async$$2)
case 3:q=d
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$2,r)},
$S:88}
A.ln.prototype={
$1(a){return A.h(a)},
$S:2}
A.bD.prototype={
G(a){var s=this.a.j(0,a)
return B.a.k(A.j(s==null?"":s))},
gbH(){var s="receiptSignature",r=this.a
return r.j(0,s)==null?null:new A.bD(A.T(t.f.a(r.j(0,s)),t.N,t.z))},
$iee:1}
A.es.prototype={
bd(a,b){var s=this.a.j(0,a)
return A.j(s==null?b:s)},
aU(a){return this.bd(a,"")},
bN(a){var s=A.E(this.a.j(0,a))
s=s==null?null:B.c.B(s)
return s==null?0:s},
gaL(){var s=A.E(this.a.j(0,"minimumSpend"))
if(s==null)s=null
return s==null?0:s},
gbK(){var s,r,q,p,o,n=this,m=n.b
if(m===$){s=A.d([],t.n)
for(r=J.C(A.b1(n.a.j(0,"promotionalRules"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(A.mq(A.T(q.a(r.gp()),p,o),""))
n.b!==$&&A.lY()
n.b=s
m=s}return m},
gcr(){var s,r,q,p,o,n=this,m=n.c
if(m===$){s=A.d([],t.ft)
for(r=J.C(A.b1(n.a.j(0,"registeredBranches"))),q=t.f,p=t.N,o=t.z;r.l();)s.push(new A.bD(A.T(q.a(r.gp()),p,o)))
n.c!==$&&A.lY()
n.c=s
m=s}return m}}
A.lD.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=null,a4=this.a,a5=A.j(a4.j(0,"reading"))
a4=A.E(a4.j(0,"imageCount"))
a4=a4==null?a3:B.c.B(a4)
if(a4==null)a4=1
s=new A.bA()
$.cb()
s.aC()
r=this.b
q=r.aU("targetCompany")
p=r.gaL()
o=r.a
n=A.bi(o.j(0,"requiredProducts"))
m=this.c
l=t.N
l=A.K(l,l)
for(k=m.length,j=0;j<m.length;m.length===k||(0,A.r)(m),++j){i=m[j]
l.m(0,i.a,i.b)}k=r.aU("retailChainName")
h=A.bi(o.j(0,"allowedBranches"))
g=J.I(o.j(0,"isAllBranches"),!1)
f=r.gcr()
e=A.bi(o.j(0,"campaignBranchIds"))
d=A.bi(o.j(0,"campaignBranchNames"))
c=o.j(0,"startMs")
c=c==null?a3:A.cF(B.c.B(A.dx(c)))
b=o.j(0,"endMs")
b=b==null?a3:A.cF(B.c.B(A.dx(b)))
a=J.I(o.j(0,"allowMultipleChances"),!0)
a0=r.bd("multiplierBasis","both")
a1=r.bN("maxChancesPerReceipt")
a2=r.gbK()
r=r.bd("spendLadderMode","exclusive")
return A.bX(a5,0,J.I(o.j(0,"allowComplementaryReceipts"),!0),a,h,e,d,l,a3,m,b,a4,!g,a1,p,a0,"server",a2,f,n,k,r,c,s,q)},
$S:15}
A.lM.prototype={
$1(a){var s
t.W.a(a)
s=t.N
return A.a0(["name",a.a,"barcode",a.b],s,s)},
$S:89}
A.lE.prototype={
$2(a,b){return A.ao(a)+t.E.a(b).b},
$S:10}
A.lQ.prototype={
$1(a){return t.gg.a(a).a===A.j(this.a.j(0,"primaryId"))},
$S:90}
A.lO.prototype={
$2(a,b){var s=0,r=A.as(t.c9),q,p=this,o,n
var $async$$2=A.at(function(c,d){if(c===1)return A.ap(d,r)
for(;;)switch(s){case 0:n=B.e
s=3
return A.X(p.a.$2(a,B.e.V(b,null)),$async$$2)
case 3:o=n.a3(d,null)
q=o==null?null:A.T(t.f.a(o),t.N,t.z)
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$2,r)},
$S:91}
A.lP.prototype={
cY(a){var s=0,r=A.as(t.gh),q,p=this,o,n,m,l,k,j,i
var $async$$1=A.at(function(b,c){if(b===1)return A.ap(c,r)
for(;;)switch(s){case 0:l=t.N
s=3
return A.X(p.b.$2("catalog",A.a0(["lines",A.oK(a)],l,t.x)),$async$$1)
case 3:k=c
j=k==null
i=j?null:k.j(0,"setLookupLines")
$.nI=typeof i=="number"?B.d.ar(B.c.B(i),80,320):80
p.a.a=j
if(j){q=null
s=1
break}j=A.d([],t.d)
for(i=A.le(k.j(0,"items")),o=i.length,n=0;n<i.length;i.length===o||(0,A.r)(i),++n){m=i[n]
if(m.a.length!==0)j.push(m)}l=A.K(l,l)
for(i=j.length,n=0;n<j.length;j.length===i||(0,A.r)(j),++n){m=j[n]
o=m.b
if(o.length!==0)l.m(0,m.a,o)}i=A.oH(k.j(0,"vocabulary"))
q=new A.cf(j,l,i==null?B.y:i)
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$1,r)},
$1(a){return this.cY(t.a.a(a))},
$S:92}
A.lV.prototype={
d0(a2,a3){var s=0,r=A.as(t.o),q,p=this,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
var $async$$2$extraPrompt$second=A.at(function(a4,a5){if(a4===1)return A.ap(a5,r)
for(;;)switch(s){case 0:a=new A.bA()
$.cb()
a.aC()
o=p.b
n=p.c
m=n.a
l=m.gcO()
k=A.d([],t.s)
for(j=p.d,i=j.length,h=0;h<j.length;j.length===i||(0,A.r)(j),++h){g=j[h]
k.push(g.a+" ("+g.b+")")}j=p.e
j=A.E(j==null?null:j.j(0,"count"))
j=j==null?null:B.c.B(j)
if(j==null)j=0
i=m.gbJ()
f=p.f
e=p.r.b.j(0,"customPrompt")
e=n.ef(A.h(e==null?"":e),a2)
d=n.b
c=d||J.I(m.b.j(0,"allowMultipleChances"),!0)
b=d?"both":m.gcJ()
d=d?0:m.gbE()
a0=A
a1=A
s=3
return A.X(p.a.$2("read",A.a0(["second",a3,"instructions",A.nV(m.gco(),c,n.e,e,o,n.f,d,n.r,b,n.c,k,f,j,n.d,i,l)],t.N,t.K)),$async$$2$extraPrompt$second)
case 3:q=a0.nM(new a1.lW(a5,o,a,n,p.w,p.x,p.y,f,p.z),t.o)
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$2$extraPrompt$second,r)},
$2$extraPrompt$second(a,b){return this.d0(A.h(a),A.cw(b))},
$0(){return this.$2$extraPrompt$second("",!1)},
$1$extraPrompt(a){return this.$2$extraPrompt$second(a,!1)},
$S:93}
A.lW.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=this,b=null,a=c.a,a0=A.j(a.j(0,"text"))
a=A.E(a.j(0,"ms"))
a=a==null?b:B.c.B(a)
if(a==null)a=0
s=c.d
r=s.a
q=r.gcO()
p=c.e
o=t.N
o=A.K(o,o)
for(n=p.length,m=0;m<n;++m){l=p[m]
o.m(0,l.a,l.b)}n=c.f.a!=null?b:c.r
k=r.gbJ()
j=c.x
i=s.b
if(i)h=b
else{h=r.b.j(0,"startDate")
h=typeof h=="number"?A.cF(B.c.B(h)):b}if(i)g=b
else{g=r.b.j(0,"endDate")
g=typeof g=="number"?A.cF(B.c.B(g)):b}f=i||J.I(r.b.j(0,"allowMultipleChances"),!0)
e=i?"both":r.gcJ()
d=i?0:r.gbE()
i=i?"exclusive":r.gbQ()
return A.bX(a0,a,r.gco(),f,s.e,j.a,j.b,o,n,p,g,c.b,s.f,d,s.r,e,"fast_tier",s.c,c.w,s.d,k,i,h,c.c,q)},
$S:15}
A.lR.prototype={
$1(a){return this.d_(t.a.a(a))},
d_(a){var s=0,r=A.as(t.f9),q,p=this,o,n,m,l,k,j,i,h,g,f,e
var $async$$1=A.at(function(b,c){if(b===1)return A.ap(c,r)
for(;;)switch(s){case 0:if(p.a.a!=null){q=B.n
s=1
break}o=A.d([],t.ez)
for(i=J.C(a),h=t.N,g=t.K;i.l();){n=i.gp()
if(n.d&&n.b>0)J.eM(o,A.a0(["name",n.a,"barcode",B.a.k(n.e),"price",n.b],h,g))}m=o
if(J.V(m)===0){q=B.n
s=1
break}s=3
return A.X(p.b.$2("prices",A.a0(["lines",m],h,t.d3)),$async$$1)
case 3:l=c
if(l==null){q=null
s=1
break}k=A.d([],t.dX)
for(o=J.a6(A.b1(l.j(0,"flags")),A.lX(),t.b),i=o.$ti,o=new A.a5(o,o.gq(0),i.i("a5<t.E>")),i=i.i("t.E");o.l();){h=o.d
j=h==null?i.a(h):h
h=J.a9(j,"name")
h=A.j(h==null?"":h)
g=A.E(J.a9(j,"price"))
if(g==null)g=null
if(g==null)g=0
f=A.E(J.a9(j,"ref"))
if(f==null)f=null
if(f==null)f=0
e=J.a9(j,"by")
J.eM(k,new A.aN(h,g,f,A.j(e==null?"name":e)))}q=k
s=1
break
case 1:return A.aq(q,r)}})
return A.ar($async$$1,r)},
$S:94}
A.lS.prototype={
$1(a){return this.cZ(t.a.a(a))},
cZ(a){var s=0,r=A.as(t.H),q,p=this,o,n,m,l,k,j,i,h,g
var $async$$1=A.at(function(b,c){if(b===1)return A.ap(c,r)
for(;;)switch(s){case 0:if(J.bw(a)){s=1
break}o=A.d([],t.gb)
m=p.b,l=m.length,k=t.L,j=0
case 3:if(!(j<m.length)){s=5
break}n=m[j]
i=n
g=k
s=6
return A.X(A.bU(n.c,a),$async$$1)
case 6:h=g.a(c)
J.eM(o,new A.b6(i.a,i.b,h))
case 4:m.length===l||(0,A.r)(m),++j
s=3
break
case 5:p.a.b=o
case 1:return A.aq(q,r)}})
return A.ar($async$$1,r)},
$S:95}
A.lT.prototype={
$0(){return this.a.b},
$S:96}
A.lU.prototype={
$0(){return this.a.a},
$S:97};(function aliases(){var s=J.by.prototype
s.d3=s.t
s=A.e.prototype
s.P=s.Y})();(function installTearOffs(){var s=hunkHelpers._static_2,r=hunkHelpers.installInstanceTearOff,q=hunkHelpers._static_0,p=hunkHelpers._static_1,o=hunkHelpers.installStaticTearOff,n=hunkHelpers._instance_0u
s(J,"tm","qj",98)
r(J.bl.prototype,"gct",1,1,null,["$2","$1"],["cu","h"],39,0,0)
q(A,"tz","qp",32)
p(A,"tV","rG",19)
p(A,"tW","rH",19)
p(A,"tX","rI",19)
q(A,"oJ","tQ",4)
o(A,"u1",5,null,["$5"],["tI"],100,0)
o(A,"u6",4,null,["$1$4","$4"],["ll",function(a,b,c,d){return A.ll(a,b,c,d,t.z)}],101,0)
o(A,"u8",5,null,["$2$5","$5"],["mN",function(a,b,c,d,e){var m=t.z
return A.mN(a,b,c,d,e,m,m)}],102,0)
o(A,"u7",6,null,["$3$6"],["oC"],103,0)
o(A,"u4",4,null,["$1$4","$4"],["oA",function(a,b,c,d){return A.oA(a,b,c,d,t.z)}],104,0)
o(A,"u5",4,null,["$2$4","$4"],["oB",function(a,b,c,d){var m=t.z
return A.oB(a,b,c,d,m,m)}],105,0)
o(A,"u3",4,null,["$3$4","$4"],["oz",function(a,b,c,d){var m=t.z
return A.oz(a,b,c,d,m,m,m)}],106,0)
o(A,"u_",5,null,["$5"],["tH"],107,0)
o(A,"u9",4,null,["$4"],["oD"],108,0)
o(A,"tZ",5,null,["$5"],["tG"],109,0)
o(A,"tY",5,null,["$5"],["tF"],110,0)
o(A,"u2",4,null,["$4"],["tJ"],111,0)
o(A,"u0",5,null,["$5"],["oy"],112,0)
p(A,"uj","tb",26)
p(A,"uM","qI",1)
p(A,"uO","nT",1)
p(A,"oT","qX",1)
p(A,"mX","d0",2)
s(A,"uN","nR",7)
n(A.cZ.prototype,"gdd","de",4)
p(A,"v0","rm",14)
p(A,"uE","tN",113)
s(A,"uD","tL",114)
p(A,"lX","tA",115)
p(A,"uV","ub",2)
p(A,"uW","lC",25)
p(A,"uY","uA",2)
p(A,"v_","uS",2)
p(A,"uZ","uI",2)
p(A,"uX","eL",25)
s(A,"uL","mR",22)})();(function inheritance(){var s=hunkHelpers.mixin,r=hunkHelpers.inherit,q=hunkHelpers.inheritMany
r(A.l,null)
q(A.l,[A.mg,J.dU,A.d3,J.bM,A.W,A.B,A.kt,A.e,A.a5,A.cR,A.c1,A.d7,A.d5,A.da,A.a2,A.bC,A.O,A.aH,A.cE,A.c3,A.bh,A.bx,A.kB,A.fT,A.cG,A.dn,A.fO,A.bn,A.aF,A.bm,A.bR,A.cs,A.cq,A.ej,A.eE,A.kW,A.b5,A.ew,A.eG,A.dp,A.eq,A.aS,A.ay,A.et,A.bq,A.ae,A.er,A.eC,A.U,A.cu,A.cv,A.eI,A.de,A.ez,A.aR,A.dv,A.eH,A.dN,A.dP,A.kZ,A.ak,A.aE,A.kK,A.e8,A.d6,A.kL,A.fC,A.a_,A.al,A.eF,A.bA,A.ef,A.bZ,A.fS,A.aN,A.bT,A.cY,A.M,A.cZ,A.c5,A.F,A.bj,A.cf,A.d4,A.k8,A.kg,A.b6,A.ce,A.aD,A.bO,A.fy,A.ju,A.Z,A.bg,A.h6,A.fZ,A.eY,A.L,A.bD,A.es])
q(J.dU,[J.dW,J.cJ,J.a3,J.cK,J.cL,J.ch,J.bl])
q(J.a3,[J.by,J.G,A.ci,A.cU])
q(J.by,[J.e9,J.c0,J.av])
r(J.dV,A.d3)
r(J.fJ,J.G)
q(J.ch,[J.cI,J.dX])
q(A.W,[A.cO,A.bo,A.dY,A.en,A.eg,A.ev,A.cN,A.dH,A.bc,A.d9,A.em,A.cn,A.dO])
r(A.co,A.B)
r(A.bP,A.co)
q(A.e,[A.y,A.b4,A.w,A.kA,A.ku,A.c2,A.ep,A.eD,A.bE])
q(A.y,[A.t,A.aM,A.ah,A.ac,A.dd])
q(A.t,[A.c_,A.D,A.eA,A.ey])
r(A.bk,A.b4)
q(A.O,[A.cp,A.b3,A.dc,A.ex])
r(A.cQ,A.cp)
r(A.aZ,A.aH)
q(A.aZ,[A.b_,A.dj,A.ax,A.ct,A.dk,A.dl,A.bt])
r(A.bd,A.cE)
q(A.bh,[A.cg,A.dm,A.dw])
q(A.cg,[A.az,A.b2])
q(A.bx,[A.dL,A.dM,A.el,A.ly,A.lA,A.kE,A.kD,A.lc,A.kU,A.kJ,A.l4,A.fQ,A.fE,A.lJ,A.lK,A.lL,A.ls,A.fV,A.fU,A.h3,A.h4,A.h5,A.h2,A.j5,A.j6,A.j7,A.j8,A.ja,A.j4,A.hO,A.hQ,A.hS,A.j3,A.j_,A.j2,A.j0,A.j1,A.jp,A.jn,A.jo,A.jm,A.iV,A.jh,A.iQ,A.iR,A.iS,A.jr,A.iD,A.iE,A.iC,A.hG,A.hI,A.hK,A.hL,A.hN,A.hB,A.hC,A.hD,A.hy,A.hz,A.hA,A.iT,A.iU,A.hs,A.ht,A.hu,A.iW,A.iX,A.iY,A.iF,A.iH,A.iI,A.iL,A.iM,A.iJ,A.jj,A.jk,A.ji,A.iy,A.iz,A.jd,A.jf,A.jg,A.je,A.ir,A.hU,A.hV,A.hW,A.i2,A.i3,A.i4,A.i5,A.i6,A.i7,A.i8,A.i9,A.hX,A.hY,A.hZ,A.i_,A.i0,A.i1,A.hT,A.it,A.iu,A.ib,A.ic,A.id,A.ii,A.ij,A.ik,A.il,A.im,A.io,A.ip,A.iq,A.ie,A.ig,A.ih,A.hw,A.iO,A.iw,A.ix,A.jx,A.jy,A.jz,A.jA,A.jB,A.fB,A.eN,A.eO,A.eP,A.eQ,A.eR,A.eS,A.eT,A.eU,A.eV,A.jG,A.jH,A.jI,A.jT,A.jE,A.k_,A.k0,A.k1,A.k3,A.jJ,A.jL,A.jM,A.jO,A.jP,A.jQ,A.jR,A.jS,A.jU,A.jV,A.jW,A.jY,A.k7,A.k6,A.jD,A.kf,A.kd,A.kc,A.k9,A.ka,A.kb,A.kh,A.ki,A.kj,A.kk,A.kn,A.ks,A.kp,A.kq,A.kr,A.eZ,A.f_,A.fd,A.fr,A.f7,A.fa,A.fb,A.fc,A.f8,A.fm,A.fn,A.fp,A.fo,A.f9,A.ft,A.fu,A.fv,A.fl,A.ff,A.fg,A.fh,A.fi,A.fj,A.fk,A.lf,A.lZ,A.lt,A.lu,A.lv,A.jw,A.jv,A.eW,A.f1,A.f2,A.f4,A.f5,A.lG,A.lH,A.lI,A.kz,A.kx,A.kw,A.ky,A.h7,A.h8,A.h9,A.h_,A.h0,A.ho,A.hp,A.hq,A.hc,A.hd,A.he,A.hg,A.hh,A.hi,A.hj,A.hk,A.hl,A.hm,A.hn,A.hf,A.lq,A.lb,A.la,A.ln,A.lM,A.lQ,A.lP,A.lV,A.lR,A.lS])
q(A.dL,[A.fW,A.kF,A.kG,A.l6,A.l5,A.kM,A.kQ,A.kP,A.kO,A.kN,A.kT,A.kS,A.kR,A.kI,A.kH,A.l3,A.l2,A.lk,A.dQ,A.hE,A.hF,A.iG,A.iN,A.hb,A.ha,A.k2,A.jF,A.ke,A.km,A.f0,A.eX,A.lD,A.lW,A.lT,A.lU])
r(A.cW,A.bo)
q(A.el,[A.ei,A.cd])
q(A.dM,[A.fK,A.lz,A.ld,A.lr,A.kV,A.fH,A.fP,A.fR,A.l_,A.fG,A.fF,A.j9,A.jb,A.hP,A.hR,A.jc,A.jq,A.iA,A.iB,A.hH,A.hJ,A.hM,A.iK,A.jl,A.k4,A.k5,A.jK,A.jN,A.jX,A.jZ,A.jC,A.kl,A.fq,A.f3,A.hr,A.lo,A.lm,A.lE,A.lO])
r(A.cM,A.b3)
q(A.cU,[A.e_,A.cj])
q(A.cj,[A.df,A.dh])
r(A.dg,A.df)
r(A.cS,A.dg)
r(A.di,A.dh)
r(A.cT,A.di)
q(A.cS,[A.e0,A.e1])
q(A.cT,[A.e2,A.e3,A.e4,A.e5,A.e6,A.cV,A.e7])
r(A.dq,A.ev)
r(A.db,A.et)
q(A.cu,[A.eu,A.eB])
r(A.br,A.dm)
r(A.d8,A.dw)
r(A.dZ,A.cN)
r(A.fL,A.dN)
q(A.dP,[A.fN,A.fM])
r(A.kY,A.kZ)
q(A.bc,[A.d1,A.dT])
r(A.aw,A.kK)
s(A.co,A.bC)
s(A.df,A.B)
s(A.dg,A.a2)
s(A.dh,A.B)
s(A.di,A.a2)
s(A.cp,A.dv)
s(A.dw,A.eH)})()
var v={G:typeof self!="undefined"?self:globalThis,typeUniverse:{eC:new Map(),tR:{},eT:{},tPV:{},sEA:[]},mangledGlobalNames:{c:"int",v:"double",aJ:"num",a:"String",i:"bool",al:"Null",m:"List",l:"Object",A:"Map",Y:"JSObject"},mangledNames:{},types:["i(a)","i(L)","a(a)","a(bf)","~()","a(@)","i(F)","c(L,L)","Z(Z)","F(F)","c(c,M)","i(a_<c,a>)","al()","v(v,v)","i(ko)","P<bj>()","i(c)","a()","~(@)","~(~())","v(v,F)","~(l?,l?)","P<A<a,bT>>(a,m<A<a,a>>)","i(Z)","ak(c,c,c)","P<a>(a)","@(@)","v(L)","m<a>(l?)","al(@)","v(v,Z)","~(@,@)","c()","v(v,M)","~(m<M>)","m<M>(m<M>)","m<M>(m<L>{generalAcceptedLines:aB<a>?})","c(M,M)","m<M>()","i(ck[c])","al(~())","c(a_<L,c>,a_<L,c>)","i(aD)","F(a)","aB<a>(a)","aB<a>()","i(F,F)","al(@,an)","a(A<a,a>)","@(a)","m<c5>()","a(a_<c,L>)","a(ee)","i(+(a,a))","F(@)","A<a,@>(F)","~(c,@)","bO()","m<L>()","c(c,F)","a?()","@(@,a)","a(M)","a(v)","P<m<aN>>(m<F>)","a(aN)","P<i>(m<F>)","~(e<a>)","i(m<a>)","i(m<L>)","aD()","i(bY)","i(m<a>,c)","m<a>(i(a))","~(c,v,c,c,i)","~(c,v{isOwn:i,lineWords:c,nameWords:c,sameButVowels:i})","i(+barcode,name(a,a))","Y(l,an)","c(a_<c,a>,a_<c,a>)","l?(l?)","a(c)","~(a)","al(av,av)","Z(@)","bg(A<@,@>)","i(bg)","Y(a)","0&()","P<a>(a,a)","A<a,a>(aD)","i(b6)","P<A<a,@>?>(a,l?)","P<cf?>(m<F>)","P<bj>({extraPrompt:a,second:i})","P<m<aN>?>(m<F>)","P<~>(m<F>)","m<b6>()","i()","c(@,@)","al(l,an)","~(o?,H?,o,l,an)","0^(o?,H?,o,0^())<l?>","0^(o?,H?,o,0^(1^),1^)<l?,l?>","0^(o?,H?,o,0^(1^,2^),1^,2^)<l?,l?,l?>","0^()(o,H,o,0^())<l?>","0^(1^)(o,H,o,0^(1^))<l?,l?>","0^(1^,2^)(o,H,o,0^(1^,2^))<l?,l?,l?>","ay?(o,H,o,l,an?)","~(o?,H?,o,~())","b7(o,H,o,aE,~())","b7(o,H,o,aE,~(b7))","~(o,H,o,a)","o(o?,H?,o,eo?,A<l?,l?>?)","~(av)","Y(a,av)","A<a,@>(l?)","i(M)"],interceptorsByTag:null,leafTags:null,arrayRti:Symbol("$ti"),rttc:{"2;":(a,b)=>c=>c instanceof A.b_&&a.b(c.a)&&b.b(c.b),"2;barcode,name":(a,b)=>c=>c instanceof A.dj&&a.b(c.a)&&b.b(c.b),"2;brands,company":(a,b)=>c=>c instanceof A.ax&&a.b(c.a)&&b.b(c.b),"2;eligibleNet,invoiceNet":(a,b)=>c=>c instanceof A.ct&&a.b(c.a)&&b.b(c.b),"2;ids,names":(a,b)=>c=>c instanceof A.dk&&a.b(c.a)&&b.b(c.b),"2;indices,results":(a,b)=>c=>c instanceof A.dl&&a.b(c.a)&&b.b(c.b),"2;name,size":(a,b)=>c=>c instanceof A.bt&&a.b(c.a)&&b.b(c.b)}}
A.t_(v.typeUniverse,JSON.parse('{"av":"by","e9":"by","c0":"by","vj":"ci","dW":{"i":[],"Q":[]},"cJ":{"Q":[]},"a3":{"Y":[]},"by":{"a3":[],"Y":[]},"G":{"m":["1"],"a3":[],"y":["1"],"Y":[],"e":["1"]},"dV":{"d3":[]},"fJ":{"G":["1"],"m":["1"],"a3":[],"y":["1"],"Y":[],"e":["1"]},"bM":{"N":["1"]},"ch":{"v":[],"aJ":[],"aK":["aJ"]},"cI":{"v":[],"c":[],"aJ":[],"aK":["aJ"],"Q":[]},"dX":{"v":[],"aJ":[],"aK":["aJ"],"Q":[]},"bl":{"a":[],"aK":["a"],"ck":[],"Q":[]},"cO":{"W":[]},"bP":{"B":["c"],"bC":["c"],"m":["c"],"y":["c"],"e":["c"],"B.E":"c","bC.E":"c"},"y":{"e":["1"]},"t":{"y":["1"],"e":["1"]},"c_":{"t":["1"],"y":["1"],"e":["1"],"t.E":"1","e.E":"1"},"a5":{"N":["1"]},"b4":{"e":["2"],"e.E":"2"},"bk":{"b4":["1","2"],"y":["2"],"e":["2"],"e.E":"2"},"cR":{"N":["2"]},"D":{"t":["2"],"y":["2"],"e":["2"],"t.E":"2","e.E":"2"},"w":{"e":["1"],"e.E":"1"},"c1":{"N":["1"]},"kA":{"e":["1"],"e.E":"1"},"d7":{"N":["1"]},"ku":{"e":["1"],"e.E":"1"},"d5":{"N":["1"]},"c2":{"e":["1"],"e.E":"1"},"da":{"N":["1"]},"co":{"B":["1"],"bC":["1"],"m":["1"],"y":["1"],"e":["1"]},"eA":{"t":["c"],"y":["c"],"e":["c"],"t.E":"c","e.E":"c"},"cQ":{"O":["c","1"],"dv":["c","1"],"A":["c","1"],"O.K":"c","O.V":"1"},"b_":{"aZ":[],"aH":[]},"dj":{"aZ":[],"aH":[]},"ax":{"aZ":[],"aH":[]},"ct":{"aZ":[],"aH":[]},"dk":{"aZ":[],"aH":[]},"dl":{"aZ":[],"aH":[]},"bt":{"aZ":[],"aH":[]},"cE":{"A":["1","2"]},"bd":{"cE":["1","2"],"A":["1","2"]},"c3":{"N":["1"]},"cg":{"bh":["1"],"aB":["1"],"y":["1"],"e":["1"]},"az":{"cg":["1"],"bh":["1"],"aB":["1"],"y":["1"],"e":["1"]},"b2":{"cg":["1"],"bh":["1"],"aB":["1"],"y":["1"],"e":["1"]},"cW":{"bo":[],"W":[]},"dY":{"W":[]},"en":{"W":[]},"dn":{"an":[]},"bx":{"bQ":[]},"dL":{"bQ":[]},"dM":{"bQ":[]},"el":{"bQ":[]},"ei":{"bQ":[]},"cd":{"bQ":[]},"eg":{"W":[]},"b3":{"O":["1","2"],"mi":["1","2"],"A":["1","2"],"O.K":"1","O.V":"2"},"aM":{"y":["1"],"e":["1"],"e.E":"1"},"bn":{"N":["1"]},"ah":{"y":["1"],"e":["1"],"e.E":"1"},"aF":{"N":["1"]},"ac":{"y":["a_<1,2>"],"e":["a_<1,2>"],"e.E":"a_<1,2>"},"bm":{"N":["a_<1,2>"]},"cM":{"b3":["1","2"],"O":["1","2"],"mi":["1","2"],"A":["1","2"],"O.K":"1","O.V":"2"},"aZ":{"aH":[]},"bR":{"rg":[],"ck":[]},"cs":{"bY":[],"bf":[]},"ep":{"e":["bY"],"e.E":"bY"},"cq":{"N":["bY"]},"ej":{"bf":[]},"eD":{"e":["bf"],"e.E":"bf"},"eE":{"N":["bf"]},"ci":{"a3":[],"Y":[],"Q":[]},"cU":{"a3":[],"Y":[]},"e_":{"a3":[],"Y":[],"Q":[]},"cj":{"aL":["1"],"a3":[],"Y":[]},"cS":{"B":["v"],"m":["v"],"aL":["v"],"a3":[],"y":["v"],"Y":[],"e":["v"],"a2":["v"]},"cT":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"]},"e0":{"B":["v"],"m":["v"],"aL":["v"],"a3":[],"y":["v"],"Y":[],"e":["v"],"a2":["v"],"Q":[],"B.E":"v","a2.E":"v"},"e1":{"B":["v"],"m":["v"],"aL":["v"],"a3":[],"y":["v"],"Y":[],"e":["v"],"a2":["v"],"Q":[],"B.E":"v","a2.E":"v"},"e2":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"],"Q":[],"B.E":"c","a2.E":"c"},"e3":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"],"Q":[],"B.E":"c","a2.E":"c"},"e4":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"],"Q":[],"B.E":"c","a2.E":"c"},"e5":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"],"Q":[],"B.E":"c","a2.E":"c"},"e6":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"],"Q":[],"B.E":"c","a2.E":"c"},"cV":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"],"Q":[],"B.E":"c","a2.E":"c"},"e7":{"B":["c"],"m":["c"],"aL":["c"],"a3":[],"y":["c"],"Y":[],"e":["c"],"a2":["c"],"Q":[],"B.E":"c","a2.E":"c"},"ev":{"W":[]},"dq":{"bo":[],"W":[]},"ay":{"W":[]},"dp":{"b7":[]},"aS":{"N":["1"]},"bE":{"e":["1"],"e.E":"1"},"db":{"et":["1"]},"ae":{"P":["1"]},"cu":{"o":[]},"eu":{"cu":[],"o":[]},"eB":{"cu":[],"o":[]},"cv":{"H":[]},"eI":{"eo":[]},"dc":{"O":["1","2"],"A":["1","2"],"O.K":"1","O.V":"2"},"dd":{"y":["1"],"e":["1"],"e.E":"1"},"de":{"N":["1"]},"br":{"bh":["1"],"nA":["1"],"aB":["1"],"y":["1"],"e":["1"]},"aR":{"N":["1"]},"B":{"m":["1"],"y":["1"],"e":["1"]},"O":{"A":["1","2"]},"cp":{"O":["1","2"],"dv":["1","2"],"A":["1","2"]},"bh":{"aB":["1"],"y":["1"],"e":["1"]},"dm":{"bh":["1"],"aB":["1"],"y":["1"],"e":["1"]},"d8":{"bh":["1"],"eH":["1"],"aB":["1"],"y":["1"],"e":["1"]},"ex":{"O":["a","@"],"A":["a","@"],"O.K":"a","O.V":"@"},"ey":{"t":["a"],"y":["a"],"e":["a"],"t.E":"a","e.E":"a"},"cN":{"W":[]},"dZ":{"W":[]},"ak":{"aK":["ak"]},"v":{"aJ":[],"aK":["aJ"]},"aE":{"aK":["aE"]},"c":{"aJ":[],"aK":["aJ"]},"m":{"y":["1"],"e":["1"]},"aJ":{"aK":["aJ"]},"bY":{"bf":[]},"aB":{"y":["1"],"e":["1"]},"a":{"aK":["a"],"ck":[]},"dH":{"W":[]},"bo":{"W":[]},"bc":{"W":[]},"d1":{"W":[]},"dT":{"W":[]},"d9":{"W":[]},"em":{"W":[]},"cn":{"W":[]},"dO":{"W":[]},"e8":{"W":[]},"d6":{"W":[]},"eF":{"an":[]},"ef":{"N":["c"]},"bZ":{"rz":[]},"b6":{"ko":[]},"bD":{"ee":[]},"qe":{"m":["c"],"y":["c"],"e":["c"]},"rE":{"m":["c"],"y":["c"],"e":["c"]},"rD":{"m":["c"],"y":["c"],"e":["c"]},"qc":{"m":["c"],"y":["c"],"e":["c"]},"rB":{"m":["c"],"y":["c"],"e":["c"]},"qd":{"m":["c"],"y":["c"],"e":["c"]},"rC":{"m":["c"],"y":["c"],"e":["c"]},"q9":{"m":["v"],"y":["v"],"e":["v"]},"qa":{"m":["v"],"y":["v"],"e":["v"]}}'))
A.rZ(v.typeUniverse,JSON.parse('{"y":1,"co":1,"cj":1,"cp":2,"dm":1,"dw":1,"dN":2,"dP":2}'))
var u={i:"(^|\\s)(\u0627\u0644\u062f\u0631\u0629|\u0627\u0644\u062f\u0631\u0647|\u062f\u0631\u0629|\u062f\u0631\u0647|\u062f\\s*\u0631\\s*[\u0647\u0629]|dorra|durra)(\\s|$)",c:"Error handler must accept one Object or one Object and a StackTrace as arguments, and return a value of the returned future's type",b:"\u0627\u0644\u0645\u0633\u062a\u0646\u062f \u0627\u0644\u0645\u0631\u0641\u0642 \u0644\u064a\u0633 \u0628\u0648\u0646 \u0643\u0627\u0634\u064a\u0631 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0639\u062a\u0645\u062f",l:"\u0641\u0627\u062a\u0648\u0631\u0629 \u0645\u062d\u0631\u0631\u0629 \u064a\u062f\u0648\u064a\u0627\u064b \u0648\u063a\u064a\u0631 \u0645\u0637\u0628\u0648\u0639\u0629 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0645\u0646 \u0627\u0644\u0643\u0627\u0634\u064a\u0631",d:"\u0645\u062e\u0627\u0644\u0641\u0629 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0623\u0647\u0644\u064a\u0629: \u062a\u0645 \u0631\u0635\u062f \u0645\u062d\u0627\u0648\u0644\u0629 \u062f\u0645\u062c \u0628\u0648\u0646\u0627\u062a \u0634\u0631\u0627\u0621 \u0645\u0646\u0641\u0635\u0644\u0629 \u0630\u0627\u062a \u0623\u0631\u0642\u0627\u0645 \u0623\u0648 \u062a\u0648\u0642\u064a\u062a\u0627\u062a \u0645\u062e\u062a\u0644\u0641\u0629 \u0641\u064a \u0645\u0639\u0627\u0645\u0644\u0629 \u0648\u0627\u062d\u062f\u0629. \u064a\u0634\u062a\u0631\u0637 \u0627\u0644\u0646\u0638\u0627\u0645 \u0627\u0633\u062a\u064a\u0641\u0627\u0621 \u0634\u0631\u0648\u0637 \u0627\u0644\u0639\u0631\u0636 \u0641\u064a \u0641\u0627\u062a\u0648\u0631\u0629 \u0634\u0631\u0627\u0621 \u0648\u0627\u062d\u062f\u0629 \u0645\u0633\u062a\u0642\u0644\u0629."}
var t=(function rtii(){var s=A.a7
return{o:s("bj"),t:s("ay"),W:s("aD"),e8:s("bP"),gc:s("aK<@>"),ff:s("bd<a,@>"),P:s("az<a>"),dy:s("ak"),w:s("aE"),gw:s("y<@>"),C:s("W"),O:s("F"),Z:s("bQ"),v:s("b2<a>"),cs:s("e<a>"),hf:s("e<@>"),d:s("G<aD>"),c:s("G<F>"),ce:s("G<Z>"),ar:s("G<m<L>>"),ez:s("G<A<a,l>>"),gE:s("G<A<a,a>>"),Y:s("G<A<a,@>>"),q:s("G<M>"),dX:s("G<aN>"),n:s("G<L>"),cg:s("G<+barcode,name(a,a)>"),dM:s("G<bg>"),gb:s("G<b6>"),s:s("G<a>"),ft:s("G<bD>"),fs:s("G<c5>"),A:s("G<@>"),h:s("G<c>"),bM:s("G<A<a,@>?>"),T:s("cJ"),m:s("Y"),R:s("av"),aU:s("aL<@>"),aX:s("a3"),G:s("Z"),a:s("m<F>"),d3:s("m<A<a,l>>"),x:s("m<A<a,a>>"),bz:s("m<M>"),gP:s("m<M>()"),ev:s("m<aN>"),L:s("m<L>"),r:s("m<a>"),cl:s("m<c5>"),j:s("m<@>"),bW:s("m<c>"),d7:s("m<A<a,@>?>"),bg:s("a_<L,c>"),fn:s("a_<c,L>"),k:s("a_<c,a>"),B:s("A<a,bT>"),ck:s("A<a,a>"),b:s("A<a,@>"),f:s("A<@,@>"),gq:s("b4<L,v>"),dv:s("D<a,a>"),E:s("M"),e:s("al"),K:s("l"),eh:s("ck"),cN:s("aN"),gI:s("bT"),p:s("L"),dj:s("ee"),gT:s("vp"),bQ:s("+()"),h0:s("+(bj,A<a,@>)"),fz:s("+(a,a)"),eM:s("+barcode,name(a,a)"),u:s("bY"),bG:s("bg"),aj:s("d4"),D:s("ko"),gg:s("b6"),I:s("aB<a>"),l:s("an"),N:s("a"),gQ:s("a(bf)"),dG:s("a(a)"),aF:s("b7"),dm:s("Q"),eK:s("bo"),ak:s("c0"),am:s("d8<a>"),gY:s("w<L>"),U:s("w<a>"),J:s("o"),_:s("ae<@>"),el:s("bE<+(a,a)>"),c3:s("bE<a>"),ek:s("U<~(o,H,o,l,an)>"),y:s("i"),al:s("i(l)"),dK:s("i(L)"),Q:s("i(a)"),i:s("v"),by:s("v(L)"),z:s("@"),fO:s("@()"),bI:s("@(l)"),ag:s("@(l,an)"),S:s("c"),gh:s("cf?"),eH:s("P<al>?"),an:s("Y?"),b6:s("m<F>?"),f9:s("m<aN>?"),bk:s("m<a>?"),g:s("m<@>?"),c9:s("A<a,@>?"),fF:s("A<@,@>?"),aK:s("A<l?,l?>?"),X:s("l?"),g5:s("aB<a>?"),gO:s("an?"),dk:s("a?"),ey:s("a(bf)?"),ea:s("o?"),di:s("H?"),fr:s("eo?"),F:s("bq<@,@>?"),V:s("ez?"),fQ:s("i?"),cD:s("v?"),h6:s("c?"),e6:s("aJ?"),bZ:s("aJ"),H:s("~"),M:s("~()"),cA:s("~(a,@)"),cB:s("~(b7)")}})();(function constants(){var s=hunkHelpers.makeConstList
B.U=J.dU.prototype
B.b=J.G.prototype
B.d=J.cI.prototype
B.c=J.ch.prototype
B.a=J.bl.prototype
B.V=J.av.prototype
B.W=J.a3.prototype
B.B=J.e9.prototype
B.u=J.c0.prototype
B.v=function getTagFallback(o) {
  var s = Object.prototype.toString.call(o);
  return s.substring(8, s.length - 1);
}
B.L=function() {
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
B.Q=function(getTagFallback) {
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
B.M=function(hooks) {
  if (typeof dartExperimentalFixupGetTag != "function") return hooks;
  hooks.getTag = dartExperimentalFixupGetTag(hooks.getTag);
}
B.P=function(hooks) {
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
B.O=function(hooks) {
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
B.N=function(hooks) {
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
B.w=function(hooks) { return hooks; }

B.e=new A.fL()
B.R=new A.e8()
B.r=new A.cY()
B.i=new A.kt()
B.f=new A.eB()
B.m=new A.eF()
B.S=new A.ce(null,"campaign_without_rules","")
B.x=new A.ce(null,"no_rules","")
B.p={}
B.l=new A.az(B.p,0,t.P)
B.y=new A.bO(B.l,B.l)
B.T=new A.aE(0)
B.X=new A.fM(null)
B.Y=new A.fN(null)
B.Z=s(["\u06f0","\u06f1","\u06f2","\u06f3","\u06f4","\u06f5","\u06f6","\u06f7","\u06f8","\u06f9"],t.s)
B.z=s(["0","1","2","3","4","5","6","7","8","9"],t.s)
B.a6=s(["\u0643\u0627\u062f\u0628\u0648\u0631\u064a","\u0643\u062f\u0628\u0648\u0631\u064a","cadbury","\u062f\u064a\u0631\u064a \u0645\u064a\u0644\u0643","\u062f\u064a\u0631\u0649 \u0645\u064a\u0644\u0643","dairy milk","\u0645\u0648\u0631\u0648","moro","\u0628\u0627\u0628\u0644\u064a","\u0628\u0627\u0628\u0644\u0649","bubbly","\u0627\u0648\u0631\u064a\u0648","\u0623\u0648\u0631\u064a\u0648","oreo","\u0628\u0648\u0631\u064a\u0648","\u0645\u0627\u0646\u062f\u0648\u0644\u064a\u0646","\u0645\u0646\u062f\u0648\u0644\u064a\u0646","mandolin","\u0641\u0644\u064a\u0643","flake","\u0633\u064a \u062f\u064a \u0627\u0645","\u0633\u0649 \u062f\u0649 \u0627\u0645","cdm","\u062a\u0648\u0643","tuc","\u062a\u0631\u0627\u064a\u062f\u0646\u062a","trident","\u0643\u0644\u0648\u0631\u062a\u0633","clorets","\u0647\u0648\u0644\u0632","halls","\u062a\u0627\u0646\u062c","tang"],t.s)
B.a8=s(["\u0634\u0631\u0643\u0647","\u0634\u0631\u0643\u0629","company","\u0643\u0644 \u0645\u0646\u062a\u062c\u0627\u062a","\u062c\u0645\u064a\u0639 \u0645\u0646\u062a\u062c\u0627\u062a","all products"],t.s)
B.ac=s(["\u0660","\u0661","\u0662","\u0663","\u0664","\u0665","\u0666","\u0667","\u0668","\u0669"],t.s)
B.ah=s(["\u0635\u0648\u0631","\u0634\u0627\u0634","\u0648\u0627\u0636\u062d","\u0645\u0642\u0644\u0648\u0628","\u062a\u0627\u0631\u064a\u062e","\u0641\u0631\u0639","\u0641\u0631\u0648\u0639","\u0633\u0644\u0633\u0644","\u062a\u0644\u0627\u0639\u0628","\u0634\u0637\u0628","\u062e\u0637 \u0627\u0644\u064a\u062f","\u064a\u062f\u0648\u064a","\u0628\u0648\u0646","\u0645\u0643\u0631\u0631","\u0643\u0645\u064a","\u0642\u0637\u0639"],t.s)
B.aj=s(["\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0627\u0633\u0648\u0627\u0642 \u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647 \u0644\u0644\u062c\u0645\u0644\u0647","\u0641\u062a\u062d \u0627\u0644\u0644\u0647","\u062c\u0645\u0644\u0647 \u0645\u0627\u0631\u0643\u062a","\u0628\u064a\u062a \u0627\u0644\u062c\u0645\u0644\u0647","\u062e\u064a\u0631 \u0632\u0645\u0627\u0646","\u0647\u0627\u064a\u0628\u0631 \u0648\u0627\u0646","\u0633\u0648\u0628\u0631 \u0645\u0627\u0631\u0643\u062a","fatha..a","fathalla"],t.s)
B.am=s([],t.d)
B.j=s([],t.c)
B.bz=s([],t.ce)
B.n=s([],t.dX)
B.bA=s([],t.n)
B.bB=s([],A.a7("G<ee>"))
B.bC=s([],t.dM)
B.h=s([],t.s)
B.o=s([],t.A)
B.an=s([],A.a7("G<l?>"))
B.as=s(["\u0639\u0628\u0648\u0631","\u0631\u062d\u0627\u0628","\u0633\u0645\u0648\u062d\u0647","\u0633\u062a\u0627\u0646\u0644\u064a","\u062c\u0627\u0631\u062f\u064a\u0646\u064a\u0627","\u0639\u062c\u0645\u064a","\u0645\u062d\u0644\u0647","\u062a\u062c\u0645\u0639","\u0627\u0643\u062a\u0648\u0628\u0631","\u0645\u0646\u0635\u0648\u0631\u0647","\u0634\u0628\u064a\u0646","\u0645\u0646\u062a\u0632\u0647","\u0645\u064a\u0627\u0645\u064a","\u062c\u0646\u0627\u0643\u0644\u064a\u0633"],t.s)
B.ab=s(["\u062f\u064a\u0641\u0627","diva","\u062f\u064a\u0641\u0627\u062a\u0648\u0644","divatol","\u0641\u064a\u0628\u0627","feba","\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643","maxel magic","\u0641\u0644\u0641\u064a\u062a\u0627","velveta","\u0643\u0644\u0648\u0631\u064a\u0644","clorel","\u0633\u0628\u064a\u062f","speed","\u062c\u0644\u0627\u0633\u064a","glassy","\u0631\u0627\u0628\u064a\u062f\u0648","rapido","\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633","super max"],t.s)
B.a2=s(["\u0627\u062f\u0643\u0648","adco"],t.s)
B.aX=new A.ax(B.ab,B.a2)
B.ap=s(["\u0643\u064a\u062a \u0643\u0627\u062a","kitkat","\u0646\u0633\u0643\u0627\u0641\u064a\u0647","\u0646\u0633\u0643\u0627\u0641\u064a\u0629","nescafe","\u0633\u064a\u0631\u064a\u0644\u0627\u0643","cerelac","\u0627\u0633 26","s 26","\u0646\u0633\u0643\u0648\u064a\u0643","nesquik","\u0645\u0627\u062c\u064a","maggi","\u0646\u064a\u062f\u0648","nido"],t.s)
B.aq=s(["\u0646\u0633\u062a\u0644\u0647","\u0646\u0633\u062a\u0644\u0629","nestle"],t.s)
B.aV=new A.ax(B.ap,B.aq)
B.a9=s(["\u0633\u064a\u062c\u0646\u0627\u0644","signal","\u0643\u0644\u0648\u0633 \u0627\u0628","\u0643\u0644\u0648\u0633\u0627\u0628","closeup","\u0631\u064a\u0643\u0633\u0648\u0646\u0627","rexona","axe","\u062f\u0648\u0641","dove","\u0644\u0648\u0643\u0633","lux","\u0635\u0627\u0646\u0633\u064a\u0644\u0643","\u0635\u0646\u0633\u064a\u0644\u0643","sunsilk","\u0643\u0644\u064a\u0631","clear","\u062a\u0631\u064a\u0632\u064a\u0645\u064a","tresemme","\u0644\u0627\u064a\u0641 \u0628\u0648\u064a","\u0644\u0627\u064a\u0641\u0628\u0648\u064a","lifebuoy","\u0643\u0646\u0648\u0631","knorr","\u0644\u064a\u0628\u062a\u0648\u0646","lipton","\u0641\u0627\u0632\u0644\u064a\u0646","vaseline"],t.s)
B.aa=s(["\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631","unilever"],t.s)
B.aZ=new A.ax(B.a9,B.aa)
B.ao=s(["\u0645\u0648\u0644\u062a\u0648","molto","\u0647\u0648\u0647\u0648\u0632","hohos","\u062a\u0648\u064a\u0646\u0643\u064a\u0632","twinkies","\u0641\u0631\u064a\u0633\u0643\u0627","freska","\u0628\u064a\u0643 \u0631\u0648\u0644\u0632","\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633","\u0645\u064a\u0645\u064a\u0643\u0633","mimix","\u0627\u0648\u0646\u064a\u0631\u0648","oniro"],t.s)
B.ai=s(["\u0627\u064a\u062f\u064a\u062a\u0627","edita"],t.s)
B.aY=new A.ax(B.ao,B.ai)
B.a0=s(["\u0627\u0631\u064a\u0627\u0644","ariel","\u062a\u0627\u064a\u062f","tide","\u0628\u0648\u0646\u0643\u0633","bonux","\u062f\u0627\u0648\u0646\u064a","downy","\u0641\u064a\u0631\u064a","fairy","\u0628\u0627\u0645\u0628\u0631\u0632","pampers","\u0628\u0627\u0646\u062a\u064a\u0646","pantene","\u0647\u064a\u062f \u0627\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632","head shoulders","\u0627\u0648\u0644\u0648\u064a\u0632","always","\u062c\u064a\u0644\u064a\u062a","gillette"],t.s)
B.a7=s(["\u0628\u0631\u0648\u0643\u062a\u0631","p g"],t.s)
B.aW=new A.ax(B.a0,B.a7)
B.a1=s(["\u0639\u0627\u0641\u064a\u0647","afia","\u0647\u0646\u0627\u062f\u064a","hanadi","\u0645\u0643\u0631\u0648\u0646\u062a\u0648","macaronto"],t.s)
B.ag=s(["\u0635\u0627\u0641\u0648\u0644\u0627","savola"],t.s)
B.b0=new A.ax(B.a1,B.ag)
B.ak=s(["\u0641\u0644\u0627\u0641\u064a","fluffy","\u0641\u0627\u064a\u0646 \u0643\u064a\u0631","fine care"],t.s)
B.a_=s(["\u0641\u0627\u064a\u0646","fine"],t.s)
B.b1=new A.ax(B.ak,B.a_)
B.ad=s(["\u0628\u064a\u062a\u064a","beyti","\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627","tropicana"],t.s)
B.a3=s(["\u0627\u0644\u0645\u0631\u0627\u0639\u064a","almarai"],t.s)
B.b_=new A.ax(B.ad,B.a3)
B.a4=s(["\u062f\u0648\u0645\u062a\u064a","domty"],t.s)
B.aU=new A.ax(B.h,B.a4)
B.ar=s(["\u0643\u0631\u0627\u0641\u062a","kraft"],t.s)
B.ae=s(["\u0647\u0627\u064a\u0646\u0632","heinz"],t.s)
B.b2=new A.ax(B.ar,B.ae)
B.a5=s(["\u0627\u0644\u062f\u0631\u0647","\u062f\u0631\u0647","dorra","durra","\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648","seyidoglu"],t.s)
B.af=s(["\u0634\u0648\u0645\u0627\u0646","shoman","shouman"],t.s)
B.aS=new A.ax(B.a5,B.af)
B.al=s(["\u0643\u0644\u0648\u0631\u0643\u0633","clorox","\u0642\u0648\u062f\u064a","goody","\u0647\u0627\u0631\u0641\u0633\u062a","harvest","\u0641\u0627\u064a\u0646 \u0641\u0648\u062f\u0632","\u0627\u0645\u0631\u064a\u0643\u0627\u0646\u0627","americana","\u062c\u0647\u064a\u0646\u0647","juhayna","\u0644\u0645\u0627\u0631","lamar","\u0627\u0644\u0636\u062d\u064a","\u0643\u0627\u062f\u0628\u0648\u0631\u064a","cadbury","\u0627\u0648\u0631\u064a\u0648","oreo"],t.s)
B.aT=new A.ax(B.al,B.h)
B.at=s([B.aX,B.aV,B.aZ,B.aY,B.aW,B.b0,B.b1,B.b_,B.aU,B.b2,B.aS,B.aT],A.a7("G<+brands,company(m<a>,m<a>)>"))
B.au=s(["\u0628\u062a\u062b\u0646\u064a","\u062c\u062d\u062e","\u062f\u0630","\u0631\u0632","\u0633\u0634","\u0635\u0636","\u0637\u0638","\u0639\u063a","\u0641\u0642"],t.s)
B.aH={server_failed:0}
B.av=new A.bd(B.aH,[!0],t.ff)
B.bD=new A.bd(B.p,[],A.a7("bd<a,a>"))
B.A=new A.bd(B.p,[],t.ff)
B.aw=new A.bd(B.p,[],A.a7("bd<@,@>"))
B.aI=new A.aw(10,"screenCapture")
B.aJ=new A.aw(11,"wrongChain")
B.aK=new A.aw(12,"wrongBranch")
B.aL=new A.aw(13,"outOfDate")
B.C=new A.aw(14,"noProducts")
B.D=new A.aw(15,"belowMinimum")
B.E=new A.aw(18,"promoNotMet")
B.aN=new A.aw(5,"notReceipt")
B.aO=new A.aw(6,"unreadable")
B.aP=new A.aw(7,"incomplete")
B.aQ=new A.aw(8,"handwritten")
B.aR=new A.aw(9,"tampered")
B.b3=new A.b2([8,12,13,14],A.a7("b2<c>"))
B.ax={"\u0634\u0631\u0627\u0621":0,"\u0639\u0631\u0636":1,"\u0645\u0646":2,"\u0642\u0637\u0639\u0629":3,"\u0642\u0637\u0639":4,"\u0639\u0644\u0628\u0629":5,"\u0639\u0628\u0648\u0629":6,"\u0639\u062f\u062f":7,"\u0645\u0639":8,"\u0639\u0644\u0649":9,"\u0641\u064a":10,"\u0627\u0648":11,or:12,and:13,"\u0645\u0644":14,ml:15,"\u062c\u0631\u0627\u0645":16,"\u062c\u0645":17,g:18,gm:19,"\u0643\u064a\u0644\u0648":20,"\u0643\u062c\u0645":21,kg:22,"\u0627\u0633\u0646\u0627\u0646":23,"\u0623\u0633\u0646\u0627\u0646":24,"\u0633\u0646\u0627\u0646":25,"\u0645\u0639\u062c\u0648\u0646":26,"\u0641\u0631\u0634\u0627\u0629":27,"\u0639\u0646\u0627\u064a\u0629":28,"\u062d\u0631\u064a\u0645\u064a":29,"\u062d\u0631\u064a\u0645\u0649":30,"\u0631\u062c\u0627\u0644\u064a":31,"\u0631\u062c\u0627\u0644":32,"\u0646\u0633\u0627\u0626\u064a":33,"\u0646\u0633\u0627\u0626\u0649":34,"\u0628\u0646\u0627\u062a\u064a":35,"\u0627\u0637\u0641\u0627\u0644":36,"\u0623\u0637\u0641\u0627\u0644":37,"\u062c\u062f\u064a\u062f":38,"\u0642\u062f\u064a\u0645":39,"\u0634\u0643\u0644":40,"\u0627\u0648\u0646":41,"\u0623\u0648\u0646":42,on:43,"\u0645\u0632\u064a\u0644":44,"\u0639\u0631\u0642":45,"\u0645\u0646\u062a\u062c\u0627\u062a":46,"\u0645\u0646\u062a\u062c":47,"\u0635\u0646\u0641":48,"\u0627\u0635\u0646\u0627\u0641":49,"\u0623\u0635\u0646\u0627\u0641":50,"\u0628\u0627\u0631\u0643\u0648\u062f":51,"\u0628\u0627\u0631":52}
B.k=new A.az(B.ax,53,t.P)
B.ay={"\u0627\u0633\u0648\u0627\u0642":0,"\u0633\u0648\u0642":1,"\u0641\u062a\u062d":2,"\u0627\u0644\u0644\u0647":3,"\u0644\u0644\u062c\u0645\u0644\u0647":4,"\u0643\u0627\u0631\u0641\u0648\u0631":5,"\u0633\u0628\u064a\u0646\u0633":6,"\u0632\u0647\u0631\u0627\u0646":7,"\u0643\u0627\u0632\u064a\u0648\u0646":8,"\u0628\u064a\u0645":9,"\u0647\u0627\u064a\u0628\u0631":10,"\u0633\u0648\u0628\u0631":11,"\u0645\u0627\u0631\u0643\u062a":12,"\u0633\u0644\u0633\u0644\u0647":13,"\u0641\u0631\u0639":14,"\u0645\u0641\u0631\u0639":15,fathalla:16,fatha:17,gomla:18,carrefour:19,spinneys:20,store:21,branch:22,pos:23}
B.b4=new A.az(B.ay,24,t.P)
B.aC={"\u0627":0,"\u0648":1,"\u064a":2}
B.b5=new A.az(B.aC,3,t.P)
B.az={"\u062a\u0631\u064a\u0632\u064a\u0645\u064a":0,"\u0631\u064a\u0643\u0633\u0648\u0646\u0627":1,"\u0627\u0643\u0633":2,"\u0643\u0644\u064a\u0631":3,"\u0635\u0646\u0633\u064a\u0644\u0643":4,"\u062f\u0648\u0641":5,"\u0644\u0648\u0643\u0633":6,"\u0644\u0627\u064a\u0641\u0628\u0648\u064a":7,"\u0633\u064a\u062c\u0646\u0627\u0644":8,"\u0641\u0627\u0632\u0644\u064a\u0646":9,"\u0643\u0644\u0648\u0633 \u0627\u0628":10,"\u0643\u0644\u0648\u0633\u0627\u0628":11,"\u0627\u0644\u0636\u062d\u0649":12,"\u0627\u0644\u0636\u062d\u064a":13,"\u0627\u0644\u0635\u062d\u064a":14,"\u0627\u0644\u0635\u062d\u0649":15,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":16,"\u0627\u0644\u0645\u0631\u0627\u0639\u0649":17,almarai:18,"\u0634\u0648\u0645\u0627\u0646":19,shoman:20,shouman:21,"\u0627\u0644\u062f\u0631\u0647":22,"\u0627\u0644\u062f\u0631\u0629":23,"\u062f\u0631\u0647":24,"\u062f\u0631\u0629":25,dorra:26,"\u0647\u0627\u064a\u0646\u0632":27,heinz:28,"\u0642\u0648\u062f\u064a":29,"\u0642\u0648\u062f\u0649":30,goody:31,"\u0647\u0627\u0631\u0641\u0633\u062a":32,harvest:33,"\u0643\u064a\u062a \u0643\u0627\u062a":34,"\u0643\u064a\u062a":35,kitkat:36,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f":37,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629 \u062c\u0648\u0644\u062f":38,"nescafe gold":39,"\u0646\u0633\u0643\u0627\u0641\u064a\u0647":40,"\u0646\u0633\u0643\u0627\u0641\u064a\u0629":41,nescafe:42,"\u062c\u0648\u0644\u062f":43,gold:44,"\u0643\u0627\u0628\u062a\u0634\u064a\u0646\u0648":45,cappuccino:46,"\u0627\u0633\u0628\u0631\u0633\u0648":47,espresso:48,"\u0633\u064a\u0631\u064a\u0644\u0627\u0643":49,cerelac:50,"\u0627\u063326":51,"\u0627\u0633-26":52,s26:53,"s-26":54,"\u0628\u0631\u0648\u062c\u0631\u0633":55,"\u0628\u0631\u0648\u0645\u064a\u0644":56,"\u0646\u0633\u0643\u0648\u064a\u0643":57,nesquik:58,"\u0646\u0633\u062a\u0644\u0647":59,"\u0646\u0633\u062a\u0644\u0629":60,"\u0646\u0633\u0644\u0647":61,nestle:62}
B.q=new A.az(B.az,63,t.P)
B.aB={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631":3,"\u062c":4,g:5,gm:6,gr:7,grm:8,"\u0645\u0644":9,ml:10,"\u0644\u062a\u0631":11,l:12}
B.F=new A.az(B.aB,13,t.P)
B.aA={"\u062c\u0645":0,"\u062c\u0631\u0627\u0645":1,"\u062c\u0631\u0627\u0645\u0627\u062a":2,"\u062c\u0631\u0627":3,"\u062c\u0631":4,"\u062c":5,g:6,gm:7,gr:8,grm:9,"\u0645\u0644":10,ml:11,"\u0644\u062a\u0631":12,l:13}
B.G=new A.az(B.aA,14,t.P)
B.aF={"\u0642":0,"\u0642\u0637\u0639":1,"\u0642\u0637\u0639\u0647":2}
B.t=new A.az(B.aF,3,t.P)
B.aM=new A.aw(31,"generic")
B.b6=new A.b2([B.D,B.C,B.E,B.aM],A.a7("b2<aw>"))
B.H=new A.b2(["6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.v)
B.I=new A.b2(["6221155611154","6221155611093"],t.v)
B.aG={"\u0646\u0633\u062a\u0644\u0647":0,"\u0646\u0633\u062a\u0644\u0629":1,"\u0646\u0633\u0644\u0647":2,nestle:3,"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631":4,unilever:5,"\u0627\u0644\u0636\u062d\u0649":6,"\u0627\u0644\u0645\u0631\u0627\u0639\u064a":7,almarai:8,"\u0647\u0627\u064a\u0646\u0632":9,heinz:10}
B.J=new A.az(B.aG,11,t.P)
B.aD={"\u0645\u0635\u0631\u064a":0,"\u0645\u0635\u0631\u0649":1,"\u0641\u0627\u062e\u0631":2,"\u0645\u0645\u062a\u0627\u0632":3,"\u0633\u0627\u062f\u0629":4,"\u0633\u0627\u062f\u0647":5,"\u0637\u0628\u064a\u0639\u064a":6,"\u0637\u0628\u064a\u0639\u0649":7,"\u0627\u0635\u0644\u064a":8,"\u0627\u0635\u0644\u0649":9,"\u0646\u0642\u064a":10,"\u0646\u0642\u0649":11,"\u0639\u0627\u062f\u064a":12,"\u0639\u0627\u062f\u0649":13,"\u0627\u0628\u064a\u0636":14,"\u0628\u0644\u062f\u064a":15,"\u0628\u0644\u062f\u0649":16}
B.K=new A.az(B.aD,17,t.P)
B.b7=new A.b2(["6221155611154","6221155611093","6221155612182","6221155612199","6221155612168","6221155612175","6221155612144"],t.v)
B.aE={"\u0645\u064a\u0646\u064a":0,"\u0645\u064a\u0646\u064a\u0632":1}
B.b8=new A.az(B.aE,2,t.P)
B.b9=A.ba("v7")
B.ba=A.ba("v8")
B.bb=A.ba("q9")
B.bc=A.ba("qa")
B.bd=A.ba("qc")
B.be=A.ba("qd")
B.bf=A.ba("qe")
B.bg=A.ba("l")
B.bh=A.ba("rB")
B.bi=A.ba("rC")
B.bj=A.ba("rD")
B.bk=A.ba("rE")
B.bl=new A.U(B.f,A.u1(),t.ek)
B.bm=new A.U(B.f,A.tY(),A.a7("U<b7(o,H,o,aE,~(b7))>"))
B.bn=new A.U(B.f,A.u5(),A.a7("U<0^(1^)(o,H,o,0^(1^))<l?,l?>>"))
B.bo=new A.U(B.f,A.tZ(),A.a7("U<b7(o,H,o,aE,~())>"))
B.bp=new A.U(B.f,A.u_(),A.a7("U<ay?(o,H,o,l,an?)>"))
B.bq=new A.U(B.f,A.u0(),A.a7("U<o(o,H,o,eo?,A<l?,l?>?)>"))
B.br=new A.U(B.f,A.u2(),A.a7("U<~(o,H,o,a)>"))
B.bs=new A.U(B.f,A.u4(),A.a7("U<0^()(o,H,o,0^())<l?>>"))
B.bt=new A.U(B.f,A.u6(),A.a7("U<0^(o,H,o,0^())<l?>>"))
B.bu=new A.U(B.f,A.u7(),A.a7("U<0^(o,H,o,0^(1^,2^),1^,2^)<l?,l?,l?>>"))
B.bv=new A.U(B.f,A.u8(),A.a7("U<0^(o,H,o,0^(1^),1^)<l?,l?>>"))
B.bw=new A.U(B.f,A.u9(),A.a7("U<~(o,H,o,~())>"))
B.bx=new A.U(B.f,A.u3(),A.a7("U<0^(1^,2^)(o,H,o,0^(1^,2^))<l?,l?,l?>>"))
B.by=new A.eI(null,null,null,null,null,null,null,null,null,null,null,null,null)})();(function staticFields(){$.kX=null
$.aU=A.d([],A.a7("G<l>"))
$.nF=null
$.fY=0
$.cl=A.tz()
$.nb=null
$.na=null
$.oO=null
$.oI=null
$.oU=null
$.lw=null
$.lB=null
$.mT=null
$.l0=A.d([],A.a7("G<m<l>?>"))
$.cx=null
$.dz=null
$.dA=null
$.mM=!1
$.R=B.f
$.l1=null
$.nK=A.uL()
$.nI=80
$.h1=A.K(t.N,t.B)
$.hx=null
$.ia=function(){var s=t.N
return A.K(s,s)}()
$.is=A.K(t.N,t.I)
$.m5=function(){var s=t.N
return A.K(s,s)}()})();(function lazyInitializers(){var s=hunkHelpers.lazyFinal
s($,"vf","p1",()=>A.oN("_$dart_dartClosure"))
s($,"ve","m_",()=>A.oN("_$dart_dartClosure_dartJSInterop"))
s($,"vI","pn",()=>A.d([new J.dV()],A.a7("G<d3>")))
s($,"vs","p9",()=>A.bp(A.kC({
toString:function(){return"$receiver$"}})))
s($,"vt","pa",()=>A.bp(A.kC({$method$:null,
toString:function(){return"$receiver$"}})))
s($,"vu","pb",()=>A.bp(A.kC(null)))
s($,"vv","pc",()=>A.bp(function(){var $argumentsExpr$="$arguments$"
try{null.$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"vy","pf",()=>A.bp(A.kC(void 0)))
s($,"vz","pg",()=>A.bp(function(){var $argumentsExpr$="$arguments$"
try{(void 0).$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"vx","pe",()=>A.bp(A.o6(null)))
s($,"vw","pd",()=>A.bp(function(){try{null.$method$}catch(r){return r.message}}()))
s($,"vB","pi",()=>A.bp(A.o6(void 0)))
s($,"vA","ph",()=>A.bp(function(){try{(void 0).$method$}catch(r){return r.message}}()))
s($,"vC","n_",()=>A.rF())
s($,"vD","pj",()=>{var r=t.z
return A.nu(r,r)})
s($,"vF","m0",()=>A.mW(B.bg))
s($,"vq","cb",()=>{A.qw()
return $.fY})
s($,"vG","pl",()=>Symbol("jsBoxedDartObjectProperty"))
s($,"vO","ps",()=>{var r="\u0643\u064a\u062a \u0643\u0627\u062a (KitKat)",q="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 \u062c\u0648\u0644\u062f (Nescafe Gold)",p="\u0646\u0633\u0643\u0627\u0641\u064a\u0647 (Nescafe)",o="\u0633\u064a\u0631\u064a\u0644\u0627\u0643 (Cerelac)",n="\u0646\u0633\u0643\u0648\u064a\u0643 (Nesquik)",m="\u062f\u064a\u0641\u0627\u062a\u0648\u0644 (Divatol)",l="\u0645\u0627\u0643\u0633\u064a\u0644 \u0645\u0627\u062c\u064a\u0643 (Maxel Magic)",k="\u0641\u0644\u0641\u064a\u062a\u0627 (Velveta)",j="\u0633\u064a\u062f \u0645\u0646\u0638\u0641 (Speed / Sayed)",i="\u0633\u0648\u0628\u0631 \u0645\u0627\u0643\u0633 (Super Max)",h="\u0643\u0644\u0648\u0633 \u0627\u0628 (Closeup)",g="\u0631\u064a\u0643\u0633\u0648\u0646\u0627 (Rexona)",f="\u0635\u0627\u0646\u0633\u064a\u0644\u0643 (Sunsilk)",e="\u062a\u0631\u064a\u0632\u064a\u0645\u064a (Tresemme)",d="\u0644\u0627\u064a\u0641 \u0628\u0648\u064a (Lifebuoy)",c="\u062a\u0648\u064a\u0646\u0643\u064a\u0632 (Twinkies)",b="\u0628\u064a\u0643 \u0631\u0648\u0644\u0632 (Bake Rolz)",a="\u0628\u064a\u0643 \u0633\u062a\u064a\u0643\u0633 (Bake Stix)",a0="\u0628\u0627\u0645\u0628\u0631\u0632 (Pampers)",a1="\u0628\u0627\u0646\u062a\u064a\u0646 (Pantene)",a2="\u0647\u064a\u062f \u0622\u0646\u062f \u0634\u0648\u0644\u062f\u0631\u0632 (Head & Shoulders)",a3="\u062c\u064a\u0644\u064a\u062a (Gillette)",a4="\u0623\u0648\u0631\u0627\u0644 \u0628\u064a (Oral-B)",a5="\u0627\u0644\u0645\u0644\u0643\u0629 (El Maleka)",a6="\u0627\u0644\u0645\u0637\u0628\u062e (El Matbakh)",a7="\u0645\u0643\u0631\u0648\u0646\u062a\u0648 (Macaronto)",a8="\u0628\u064a\u0628\u064a \u0641\u0627\u064a\u0646 (Baby Fine)",a9="\u0641\u0627\u064a\u0646 \u0643\u064a\u0631 (Fine Care)",b0="\u0627\u0644\u0645\u0631\u0627\u0639\u064a (Almarai)",b1="\u062a\u0631\u0648\u0628\u064a\u0643\u0627\u0646\u0627 (Tropicana)",b2="\u062f\u0648\u0645\u062a\u064a \u0628\u0644\u0633 (Domty Plus)",b3="\u062f\u0648\u0645\u062a\u064a \u0633\u0627\u0646\u062f\u0648\u062a\u0634 (Domty Sandwich)",b4="\u0627\u0644\u062f\u0631\u0629 (Al-Durra)",b5="\u0633\u064a\u062f \u0627\u0648\u063a\u0644\u0648 (Seyidoglu)",b6=t.s
return A.a0(["\u0646\u0633\u062a\u0644\u0647",A.d([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"nestle",A.d([r,q,p,o,"\u0627\u0633-26 (S-26)",n,"\u0645\u0627\u062c\u064a (Maggi)","\u0646\u064a\u062f\u0648 (Nido)"],b6),"\u0627\u062f\u0643\u0648",A.d(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"adco",A.d(["\u062f\u064a\u0641\u0627 (Diva)",m,"\u0641\u064a\u0628\u0627 (Feba)",l,k,"\u0643\u0644\u0648\u0631\u064a\u0644 (Clorel)","\u0633\u0628\u064a\u062f (Speed)",j,"\u062c\u0644\u0627\u0633\u064a (Glassy)","\u0631\u0627\u0628\u064a\u062f\u0648 (Rapido)","\u0644\u064a\u062f\u0631 (Leader)",i],b6),"\u064a\u0648\u0646\u064a\u0644\u064a\u0641\u0631",A.d(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"unilever",A.d(["\u0633\u064a\u062c\u0646\u0627\u0644 (Signal)",h,g,"\u0623\u0643\u0633 (Axe)","\u062f\u0648\u0641 (Dove)","\u0644\u0648\u0643\u0633 (Lux)",f,"\u0643\u0644\u064a\u0631 (Clear)",e,d,"\u0643\u0646\u0648\u0631 (Knorr)","\u0644\u064a\u0628\u062a\u0648\u0646 (Lipton)"],b6),"\u0625\u064a\u062f\u064a\u062a\u0627",A.d(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"edita",A.d(["\u0645\u0648\u0644\u062a\u0648 (Molto)","\u0647\u0648\u0647\u0648\u0632 (Hohos)",c,"\u062a\u0648\u062f\u0627\u064a (Todo)","\u0641\u0631\u064a\u0633\u0643\u0627 (Freska)",b,a,"\u0645\u064a\u0645\u064a\u0643\u0633 (Mimix)","\u0623\u0648\u0646\u064a\u0631\u0648 (Oniro)"],b6),"\u0628\u0631\u0648\u0643\u062a\u0631",A.d(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"p&g",A.d(["\u0623\u0631\u064a\u0627\u0644 (Ariel)","\u062a\u0627\u064a\u062f (Tide)","\u0628\u0648\u0646\u0643\u0633 (Bonux)","\u062f\u0627\u0648\u0646\u064a (Downy)","\u0641\u064a\u0631\u064a (Fairy)",a0,a1,a2,"\u0623\u0648\u0644\u0648\u064a\u0632 (Always)",a3,a4],b6),"\u0635\u0627\u0641\u0648\u0644\u0627",A.d(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"savola",A.d(["\u0639\u0627\u0641\u064a\u0629 (Afia)","\u062d\u0644\u0648\u0629 (Helwa)","\u0647\u0646\u0627\u062f\u064a (Hanadi)","\u0633\u0644\u0627\u064a\u062a (Slite)",a5,a6,a7],b6),"\u0641\u0627\u064a\u0646",A.d(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"fine",A.d(["\u0641\u0627\u064a\u0646 (Fine)","\u0641\u0644\u0627\u0641\u064a (Fluffy)",a8,a9],b6),"\u0627\u0644\u0645\u0631\u0627\u0639\u064a",A.d([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"almarai",A.d([b0,"\u0628\u064a\u062a\u064a (Beyti)",b1],b6),"\u062f\u0648\u0645\u062a\u064a",A.d(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"domty",A.d(["\u062f\u0648\u0645\u062a\u064a (Domty)",b2,b3],b6),"\u0647\u0627\u064a\u0646\u0632",A.d(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"heinz",A.d(["\u0647\u0627\u064a\u0646\u0632 (Heinz)","\u0643\u0631\u0627\u0641\u062a (Kraft)","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0647\u0627\u064a\u0646\u0632","\u0643\u0627\u062a\u0634\u0628 \u0647\u0627\u064a\u0646\u0632"],b6),"\u0634\u0648\u0645\u0627\u0646",A.d(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"shoman",A.d(["\u0634\u0648\u0645\u0627\u0646 (Shoman)",b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646","\u0645\u0627\u064a\u0648\u0646\u064a\u0632 \u0634\u0648\u0645\u0627\u0646","\u0635\u0644\u0635\u0629 \u0634\u0648\u0645\u0627\u0646","\u062e\u0644 \u0634\u0648\u0645\u0627\u0646","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629"],b6),"\u0627\u0644\u062f\u0631\u0629",A.d([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6),"dorra",A.d([b4,"\u062f\u0631\u0647 (Dorra)","\u062f\u0631\u0629","\u062f \u0631 \u0647",b5,"\u0633\u064a\u062f \u0623\u0648\u063a\u0644\u0648","\u0634\u0648\u0645\u0627\u0646 (Shoman)","\u0643\u0627\u062a\u0634\u0628 \u0627\u0644\u062f\u0631\u0629","\u0634\u064a\u0644\u064a \u0635\u0648\u0635 \u0627\u0644\u062f\u0631\u0629","\u0645\u0631\u0628\u0649 \u0627\u0644\u062f\u0631\u0629","\u0635\u0644\u0635\u0629 \u0627\u0644\u062f\u0631\u0629","\u062e\u0644 \u0627\u0644\u062f\u0631\u0629","\u0643\u0627\u062a\u0634\u0628 \u0634\u0648\u0645\u0627\u0646"],b6)],t.N,t.r)})
s($,"vl","p5",()=>A.f("(\\d{2,4})\\s*(\u0645\u0644\u0644|\u0645\u0644\u0649|\u0645\u0644\u064a|\u0645\u0644|ml|\u062c\u0631\u0627\u0645|g|\u0644\u062a\u0631|l)\\b",!0,!1))
s($,"vm","p6",()=>A.f("\\b(1000|900|750|700|650|600|550|450|400|360|350|250|220|200|190|180|150)\\b",!0,!1))
s($,"vk","mZ",()=>new A.l())
s($,"vh","p3",()=>A.f("^(\\d+)[.,](\\d{2})$",!0,!1))
s($,"vi","p4",()=>A.f("^\\d{4,7}$",!0,!1))
s($,"vg","p2",()=>A.f("^(.*[^\\d.,\\s])\\s*?(\\d+)(?:[.,](\\d{2}))?$",!0,!1))
s($,"vo","p8",()=>A.f(",\\s*(?:[}\\]]|$)",!0,!1))
s($,"vc","a4",()=>A.f("\\d",!0,!1))
s($,"v9","oZ",()=>A.f("\\d+(?:\\.\\d+)?",!0,!1))
s($,"vd","p0",()=>A.f("^(\\d+(?:\\.\\d+)?)([^\\d.]*)$",!0,!1))
s($,"va","p_",()=>A.f("^\\d+$",!0,!1))
s($,"vb","mY",()=>A.f("\\d\\s*\u0642\\s*\\+",!0,!1))
s($,"vJ","po",()=>{var r,q,p=t.S
p=A.K(p,p)
for(r=0;r<9;)for(q=A.nq(B.au[r]),q=q.gv(q),++r;q.l();)p.m(0,q.gp(),r)
return p})
s($,"vH","pm",()=>A.f("^(\\d+)([^\\d]*)$",!0,!1))
s($,"vN","cC",()=>{var r=A.nq("\u0627\u0648\u064a\u0647")
return r.ek(r)})
s($,"vK","pp",()=>A.f("([0-9\u0660-\u0669]\\s*(?:\u0642|\u0642\u0637\u0639|\u0642\u0637\u0639\u0629|\u0642\u0637\u0639\u0647))\\s+[1-9\u0661-\u0669]\\s*$",!0,!1))
s($,"vn","p7",()=>A.f("\\p{L}",!0,!0))
s($,"vM","pr",()=>A.f("^\\d{12}$",!0,!1))
s($,"vE","pk",()=>A.f("^\\d{13}$",!0,!1))
s($,"vL","pq",()=>A.f("(?:^|\\s)(\\d{1,2}):(\\d{2})(?::\\d{2})?\\s*(am|pm|a\\.m\\.|p\\.m\\.|\u0635|\u0645)?$",!0,!1))})();(function nativeSupport(){!function(){var s=function(a){var m={}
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
hunkHelpers.setOrUpdateInterceptorsByTag({ArrayBuffer:A.ci,SharedArrayBuffer:A.ci,ArrayBufferView:A.cU,DataView:A.e_,Float32Array:A.e0,Float64Array:A.e1,Int16Array:A.e2,Int32Array:A.e3,Int8Array:A.e4,Uint16Array:A.e5,Uint32Array:A.e6,Uint8ClampedArray:A.cV,CanvasPixelArray:A.cV,Uint8Array:A.e7})
hunkHelpers.setOrUpdateLeafTags({ArrayBuffer:true,SharedArrayBuffer:true,ArrayBufferView:false,DataView:true,Float32Array:true,Float64Array:true,Int16Array:true,Int32Array:true,Int8Array:true,Uint16Array:true,Uint32Array:true,Uint8ClampedArray:true,CanvasPixelArray:true,Uint8Array:false})
A.cj.$nativeSuperclassTag="ArrayBufferView"
A.df.$nativeSuperclassTag="ArrayBufferView"
A.dg.$nativeSuperclassTag="ArrayBufferView"
A.cS.$nativeSuperclassTag="ArrayBufferView"
A.dh.$nativeSuperclassTag="ArrayBufferView"
A.di.$nativeSuperclassTag="ArrayBufferView"
A.cT.$nativeSuperclassTag="ArrayBufferView"})()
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
var s=A.uC
if(typeof dartMainRunner==="function"){dartMainRunner(s,[])}else{s([])}})})()